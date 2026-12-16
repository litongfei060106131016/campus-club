# 同频 · 校园社团交友平台 — API 接口说明

本项目为 Serverless 架构：无需自建服务器，前端通过 WorkBuddy 云 SDK 直接访问云端「数据库 / 认证 / 存储」三大服务。所有前端代码内嵌于单个 HTML 文件，本文件说明其调用的 API 接口与数据表结构，便于二次开发。

## 一、云客户端初始化

CDN 引入（单文件无需构建）：

```html
<script src="https://cdn.jsdelivr.net/npm/@tencent-ai/workbuddy-cloud-sdk@dev/lib/index.global.js"></script>
```

初始化（endpoint / publishableKey 来自应用 publicConfig， Origin 由服务端校验）：

```js
const cloud = WorkBuddyCloud.createWorkBuddyCloud({
  endpoint: "https://campus-club-90988.app.workbuddy.host",
  oauthRelayBaseUrl: "https://www.workbuddy.cn/v2/as/genie-baas/oauth",
  publishableKey: "wbpk_ccA0KBRDGeF6yuwISiwPmb_aJD6eA1tb7K6uFSxwvlmqJP6UgR0ZLp1"
});
```

## 二、数据表结构（cloud.database）

| 表 | 字段 | 读权限 | 写权限 |
|---|---|---|---|
| `clubs` 社团 | id, owner_id, owner_name, name, category, description, cover_path, tags[], member_count, status, created_at | 公开 | 登录用户增；本人改删 |
| `activities` 活动 | id, owner_id, club_id, title, description, location, event_time, cover_path, signup_count, status, created_at | 公开 | 登录用户增；本人改删 |
| `profiles` 资料 | id(=uid), display_name, avatar_path, bio, school, major, grade, interests[], gender, created_at | 仅本人 | 仅本人 |
| `memberships` 加入记录 | id, club_id, user_id, user_name, status, created_at | 公开 | 本人增删（club_id+user_id 唯一） |
| `messages` 留言 | id, owner_id, owner_name, subject, content, contact, status, created_at | 公开 | 登录用户增；本人删 |
| `club_posts` 社团讨论 | id, club_id, owner_id, owner_name, content, created_at | 公开 | 仅该社团成员可发；本人删 |
| `conversations` 私信会话 | id, user_a, user_b, user_a_name, user_b_name, club_id, last_message, last_at, created_at | 仅双方 | 双方建/改摘要（user_a<user_b 规范化） |
| `direct_messages` 私信消息 | id, conversation_id, sender_id, sender_name, content, read_at, created_at | 仅会话双方 | 发送者本人增；双方可改（已读） |

所有表已启用 RLS（行级安全），`owner_id`/`user_id` 默认 `auth.uid()` 服务端填充，客户端不可伪造。私信两张表通过 `EXISTS` 子查询校验会话参与者身份，服务端强制隔离，任何人无法读取与自己无关的会话。

## 三、前端封装 API（index.html / admin.html 内的 API 对象）

### 认证 Auth
| 方法 | SDK 调用 | 说明 |
|---|---|---|
| `getSession()` | `cloud.auth.getSession()` | 获取当前会话 |
| `sendPhoneCode(phone)` | `cloud.auth.sendOtp({phone})` | 发送短信验证码 |
| `verifyPhone(...)` | `cloud.auth.verifyOtp({phone,verificationId,isExistingUser,token})` | 校验验证码并登录/注册 |
| `wechatLogin()` | `cloud.auth.signInWithOAuth({provider:'wechat',redirectTo})` | 微信网页授权登录 |
| `handleAuthCallback()` | `handleWechatWebCallback()` / `handleWorkBuddyCallback()` | 处理登录回调 |
| `signOut()` | `cloud.auth.signOut()` | 退出登录 |

### 数据库 Database
| 方法 | SDK 调用 | 说明 |
|---|---|---|
| `listClubs()` | `from('clubs').select('*').order('member_count')` | 社团列表 |
| `listActivities()` | `from('activities').select('*')` | 活动列表 |
| `getMyProfile(uid)` | `from('profiles').select('*').eq('id',uid).maybeSingle()` | 我的资料 |
| `upsertProfile(data)` | `from('profiles').upsert(data)` | 保存资料 |
| `joinClub / leaveClub` | `from('memberships').insert / delete` | 加入/退出社团 |
| `submitMessage(data)` | `from('messages').insert(data)` | 提交留言 |
| `listClubPosts(clubId)` | `from('club_posts').select('*').eq('club_id',clubId)` | 社团讨论列表 |
| `addClubPost(clubId,content,name)` | `from('club_posts').insert(...)` | 成员发帖 |
| `deleteClubPost(id)` | `from('club_posts').delete().eq('id',id)` | 删除本人帖 |
| `clubMembers(clubId)` | `from('memberships').select('*').eq('club_id',clubId)` | 社团成员（发起私信）|
| `listConversations(uid)` | `from('conversations').select('*').or(...)` | 我的会话列表 |
| `findConversation(a,b)` | `from('conversations').select('*').eq(...).maybeSingle()` | 查双方会话 |
| `createConversation(a,b,clubId,nameA,nameB)` | `from('conversations').insert(...)` | 建会话（去重）|
| `listMessages(convId)` | `from('direct_messages').select('*').eq('conversation_id',convId)` | 会话消息 |
| `sendMessage(convId,senderId,name,content)` | `from('direct_messages').insert(...)` | 发私信 |
| `markConversation(convId,lastMessage)` | `from('conversations').update(...)` | 更新会话摘要 |
| `list / insert / update / remove`（后台） | 通用 CRUD | 后台管理 |

### 存储 Storage
| 方法 | SDK 调用 | 说明 |
|---|---|---|
| `uploadAvatar(uid,file)` | `cloud.storage.userPath()` + `upload()` + `createSignedUrl()` | 头像上传至 `users/<uid>/avatars/`，返回 3600 秒有效签名 URL |

存储路径遵循 `users/<uid>/...`（本人读写）与 `shared/<uid>/...`（登录用户可读）隔离模型。

## 四、安全要点
- 数据库写权限由 RLS 在服务端强制，前端无需也无法传递身份 ID。
- 存储签名 URL 为短时凭证，不落库、不打印日志。
- 每个 API 返回 `{ data, error }` 结构，调用方统一处理错误分支。
- 微信登录回调需发布后的 HTTPS 域名（localhost / 预览地址不支持）。

## 五、前端页面
- `frontend/index.html` — 前台：首页 / 社团广场 / 活动 / 关于我们 / 服务 / 联系我们 / 个人中心
- `backend/admin.html` — 后台：数据概览 / 社团 / 活动 / 成员 / 留言管理

## 六、同源反向代理（部署相关）
Cloudflare Pages 部署在 `*.pages.dev` 时，云端 publishableKey 按精确 Origin 校验会拒绝新域名。
工程通过 `backend/functions/.cloud/[[path]].js`（Cloudflare Pages Function）拦截本站 `/.cloud/*`
请求，转发到原云端并把 Origin 改写为白名单域名。前端 `PUB.endpoint` 自动判断：
- 原 WorkBuddy 域名 → 直连云端
- 其他域名（pages.dev / 本地） → 走 location.origin 同源代理

部署由 `.wrangler/deploy.sh` 组装 `dist/` 后执行，详见根目录 `README.md`。
