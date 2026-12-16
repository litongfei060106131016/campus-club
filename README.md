# 同频 · 校园社团交友平台

一个移动优先、简约大气的校园社团交友网站。前端为单文件静态页面（CSS / JS 全部内嵌），数据、登录与文件存储由 WorkBuddy 云服务提供，属于典型的 Jamstack 架构，部署在 GitHub + Cloudflare Pages。

## 🌐 在线访问

| 入口 | 地址 |
|---|---|
| 前台首页 | https://campus-club-tongpin.pages.dev/ |
| 管理后台 | https://campus-club-tongpin.pages.dev/admin （`/admin.html` 会 308 跳转至此）|
| GitHub 仓库 | https://github.com/litongfei060106131016/campus-club |

## 📁 工程结构

```
campus-club/
├── .wrangler/                  Cloudflare 部署配置与脚本
│   ├── wrangler.toml           Pages 项目配置
│   └── deploy.sh               组装 dist/ 并部署到 Cloudflare Pages
├── api/                        API 接口工程
│   └── API.md                  接口与数据表结构说明
├── backend/                    后端工程
│   ├── admin.html              管理后台（单文件，CSS/JS 内嵌）
│   ├── database/
│   │   ├── schema.sql          数据表 + RLS 策略（建库迁移脚本）
│   │   └── seed.sql            演示种子数据
│   └── functions/
│       └── .cloud/[[path]].js  Cloudflare 同源反向代理 Function
├── frontend/                   前端工程
│   └── index.html              前台单文件（CSS/JS 内嵌）
└── README.md                   本文件
```

> 说明：Cloudflare Pages 要求静态文件在部署根目录、Functions 在 `functions/` 下。本仓库按职责分目录管理源码，部署时由 `.wrangler/deploy.sh` 自动组装成合规结构，无需手动调整。

## ✨ 特性

- **移动优先**：320px 起，576 / 768 / 992 断点渐进增强
- **设计系统**：靛蓝主色 `#4F46E5` + 琥珀强调 `#F59E0B` + Slate 中性灰
- **无障碍**：焦点可见、跳转链接、减弱动效适配
- **用户登录**：手机号验证码 + 微信网页授权
- **云端数据**：社团 / 活动 / 资料 / 加入记录 / 留言 / 社团讨论 / 私信，行级安全 RLS
- **社团交流**：加入社团后进入「社团空间」，成员可在讨论区发帖、查看成员列表
- **私信**：成员间一对一私信，会话与消息仅双方可见（RLS 强制），支持会话列表与实时轮询
- **云端存储**：头像上传，签名 URL 私密访问
- **同源代理**：Cloudflare Function 改写 Origin，解决新域名下 publishableKey 白名单校验

## 🚀 部署

```bash
# 需已登录 wrangler（wrangler login）
bash .wrangler/deploy.sh
```

脚本会把 `frontend/`、`backend/` 组装到 `dist/`，再部署到 Cloudflare Pages 项目 `campus-club-tongpin`。

> 注意：登录（短信 / 微信 OAuth）依赖 HTTPS 正式域名，本地 `file://` 打开时数据功能不可用属正常现象。微信登录需在云端 OAuth 配置中把 pages.dev 域名加入回调白名单。
