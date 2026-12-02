# `website/` 开发者门户

上游的文档站：给爬虫作者与高级用户看的使用说明 / 字段表 / 本地 API / 播放指令。**不进 APK**，独立 npm 工程。

## 技术栈

| 项 | 值 |
|---|---|
| 框架 | Next.js 16.3.4（App Router，`output: "export"` 纯静态） |
| UI | React 19.2 + Tailwind CSS 4 |
| 语言 | TypeScript 5.9 |
| Node | `^22.18.0 || >=24.0.0` |
| 部署 | GitHub Pages，`basePath` 来自 `app/site-config.ts` |

静态导出 + `trailingSlash: true` + `images.unoptimized`：没有服务端，所有数据都是构建时打进页面的 TS 常量。

## 页面

| 路由 | 文件 | 内容 |
|---|---|---|
| `/` | `app/page.tsx` | 首页：快速开始、能力概览 |
| `/spider` | `app/spider/page.tsx` | 爬虫接口与字段（`spider-fields.ts`） |
| `/config` | `app/config/page.tsx` | 配置 JSON 字段（`config-fields.ts`） |
| `/local` | `app/local/page.tsx` | 本地 HTTP API（`local-api.ts`） |
| `/features` | `app/features/page.tsx` | 功能说明（`feature-content.ts`） |
| `/commands` | `app/commands/page.tsx` | 播放指令（`playback-commands.ts`） |

## 组件

`CodeBlock` / `CodeTabs` / `CopyButton`（代码展示）、`FieldTable`（字段表）、`DocsNav` / `SiteNav` / `QuickSearch` / `doc-search`（导航与搜索）、`icons`、`ui`（通用样式）。

字段内容与组件是分离的：**改文档内容只改 `*-fields.ts` / `*-content.ts` / `*-api.ts` / `*-commands.ts`**，不要改页面结构。

## 本地开发

```powershell
cd website
npm ci
npm run dev        # 本地预览
npm run typecheck
npm run build      # 产出 out/
```

`npm start` 跑的是 `scripts/preview.mjs`，不是 `next start`（静态导出没有服务端）。

## 发布

`.github/workflows/pages.yml`：

- 触发：推送到 `fongmi` 分支且 `website/**` 有变化（或手动 `workflow_dispatch`）；
- 步骤：`npm ci` → `npm run build` → 上传 `out/` → 部署 Pages；
- 只发布站点，不产出 APK。

**本分支不改站点**：`custom` 上的提交不会触发发布（workflow 只监听 `fongmi`），这是有意的——站点属于上游内容，改了会和上游冲突。要看站点效果，本地 `npm run dev`。

## 与主工程的关系

- 站点的字段表描述的是 `catvod` 的 `Spider` 契约与配置格式；主工程改了字段，站点需要上游同步更新；
- 站点里的本地 API 文档对应 `doc/local-server.md` 的路由表，两边不一致时以代码为准；
- 站点不引用 APK 版本号，避免每次发版都改。

## 注意

- `next.config.ts` 的 `basePath` 必须与 GitHub Pages 的仓库路径一致，改仓库名要同步改 `site-config.ts`；
- 静态导出不能用 `next/image` 的优化、Server Actions、动态路由参数（除非 `generateStaticParams`）；
- `package-lock.json` 已提交，CI 用 `npm ci`，不要删。
