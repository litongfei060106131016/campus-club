#!/usr/bin/env bash
# ============================================================
# 部署脚本：把分目录工程组装成 Cloudflare Pages 可部署结构
#
# Cloudflare Pages 要求：
#   - 静态 HTML 位于部署根目录
#   - Functions 位于部署根目录的 functions/ 下
# 本工程按 frontend / backend / api 分目录管理，故部署时先组装到 dist/。
#
# 用法： bash .wrangler/deploy.sh
# ============================================================
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"

echo "==> 清理并创建部署目录"
rm -rf "$DIST"
mkdir -p "$DIST/functions/.cloud"

echo "==> 组装静态页面"
cp "$ROOT/frontend/index.html" "$DIST/index.html"
cp "$ROOT/backend/admin.html"  "$DIST/admin.html"

echo "==> 组装 Functions（同源反向代理）"
cp "$ROOT/backend/functions/.cloud/[[path]].js" "$DIST/functions/.cloud/[[path]].js"

echo "==> 组装文档"
cp "$ROOT/api/API.md" "$DIST/API.md"
cp "$ROOT/README.md"  "$DIST/README.md"

echo "==> 部署到 Cloudflare Pages"
cd "$DIST"
# 绕过本机代理（wrangler 走代理会 500）
env -u HTTPS_PROXY -u HTTP_PROXY -u https_proxy -u http_proxy -u ALL_PROXY -u all_proxy \
  wrangler pages deploy . --project-name=campus-club-tongpin --branch=main

echo "==> 完成"
