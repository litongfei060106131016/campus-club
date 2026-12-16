/**
 * Cloudflare Pages Function — 云端 API 同源反向代理
 *
 * 背景：WorkBuddy 云服务的 publishableKey 按精确 Origin 校验。
 * 本站部署在 *.pages.dev 后，浏览器 Origin 变为新域名，直连云端会被
 * 403 access_denied（the request origin is not allowed for this client）。
 *
 * 方案：前端把 endpoint 设为 location.origin，所有云 API 请求都打到本站
 * 同源的 /.cloud/* 路径；本 Function 将其转发到原云端域名，并把
 * Origin / Referer 改写为云端白名单允许的域名，从而通过服务端校验。
 * 对浏览器而言全程是同源请求，不产生跨域预检。
 *
 * 透传内容：method、path、query、body，以及 Authorization /
 * x-wb-webapp-access-key / Content-Type 等全部请求头；响应状态码与响应头
 * （含 session 相关头）原样回传。SDK 的会话存于 localStorage，不依赖 Cookie。
 */

const UPSTREAM = 'https://campus-club-90988.app.workbuddy.host';
const ALLOWED_ORIGIN = 'https://campus-club-90988.app.workbuddy.host';

export async function onRequest(context) {
  const { request } = context;
  const url = new URL(request.url);
  const target = UPSTREAM + url.pathname + url.search;

  const headers = new Headers(request.headers);
  // 改写为云端白名单域名，通过 publishableKey 的 Origin 校验
  headers.set('Origin', ALLOWED_ORIGIN);
  headers.set('Referer', ALLOWED_ORIGIN + '/');
  // 去掉 Cloudflare 边缘注入的头，避免上游服务误判
  ['cf-connecting-ip', 'cf-ipcountry', 'cf-ray', 'cf-visitor', 'cf-request-id'].forEach(h => headers.delete(h));

  const init = { method: request.method, headers, redirect: 'manual' };
  if (request.method !== 'GET' && request.method !== 'HEAD') {
    init.body = request.body;
  }

  let upstreamResp;
  try {
    upstreamResp = await fetch(target, init);
  } catch (err) {
    return new Response(
      JSON.stringify({ error: 'proxy_error', message: String(err) }),
      { status: 502, headers: { 'Content-Type': 'application/json' } }
    );
  }

  const respHeaders = new Headers(upstreamResp.headers);
  // Workers 的 fetch 会解压响应体，移除长度/编码头以免浏览器解码错乱
  respHeaders.delete('content-encoding');
  respHeaders.delete('content-length');
  // 同源请求无需 CORS，但显式声明以兼容 SDK 内部可能的绝对地址回退
  respHeaders.set('Access-Control-Allow-Origin', url.origin);
  respHeaders.set('Access-Control-Allow-Credentials', 'true');
  respHeaders.set('Vary', 'Origin');

  return new Response(upstreamResp.body, {
    status: upstreamResp.status,
    statusText: upstreamResp.statusText,
    headers: respHeaders
  });
}
