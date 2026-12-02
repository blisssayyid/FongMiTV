# 影視TV · 个人定制分支（custom）

从 [FongMi/TV](https://github.com/FongMi/TV) fork 的 Android TV / 手机播放器。本仓库的主线不是追新功能，而是**在能持续合并上游更新的前提下重做 UI**：上游负责播放内核与爬虫生态，本分支负责界面、交互与体验。

- **上游基线**：`FongMi/TV` 的 `fongmi` 分支。撰写本文时 HEAD 为 `e296b5905`（2026-11-25），应用版本 `5.9.0 (590)`。
- **分支模型**：`fongmi` 只做上游镜像（不提交）；`custom` 是唯一的工作与发布分支。
- **技术栈**：Java 21、AGP 9.5.1、compileSdk / targetSdk 37、minSdk 24；`leanback`（遥控器 / TV）与 `mobile`（触屏）两个 flavor。
- **工程形态**：6 个 Gradle 模块（`app` `catvod` `chaquo` `nodejs` `quickjs` `thunder`）+ 7 个以独立 APK 安装的运行时模块（Python / Node.js / QuickJS / Thunder / MPV / BD-J / OCR）。
- **许可**：GPL-3.0（见 [LICENSE.md](LICENSE.md)），分发修改版需一并提供源码。

## 快速开始

```powershell
# JDK 21 + Android SDK 37；local.properties 里除 sdk.dir 外还需补齐签名三项
.\gradlew assembleLeanbackDebug     # TV 版
.\gradlew assembleMobileDebug       # 手机版
.\gradlew assembleRelease           # 两个 flavor 的 ABI 分包
```

`local.properties` 必须包含 `storeFile` / `keyAlias` / `storePassword`（`app/build.gradle` 读它配置签名），否则打包阶段会失败。完整工具链、ABI 分包与常见坑见 [doc/build.md](doc/build.md)。

## 文档导航

| 文档 | 内容 |
|---|---|
| [doc/architecture.md](doc/architecture.md) | 三层架构（app → catvod → 运行时 APK）、启动链路、进程模型、点播 / 直播 / 配置三条数据流 |
| [doc/build.md](doc/build.md) | 工具链、flavor 与 ABI 分包、签名、`buildSrc` 任务、构建与安装的常见故障 |
| [doc/runtime-modules.md](doc/runtime-modules.md) | 七个运行时模块（Python / Node / QuickJS / Thunder / MPV / BD-J / OCR）的安装、校验与加载 |
| [doc/upstream-sync.md](doc/upstream-sync.md) | 分支模型、网页同步 + 本地合并流程、冲突高发区、定制登记表、合并后验收清单 |
| [doc/conventions.md](doc/conventions.md) | 代码风格现状、命名与日志、事件总线、文档约定、提交规范、改上游文件的纪律 |
| [doc/reading-guide.md](doc/reading-guide.md) | 阅读顺序、每个包的读法、判断"能不能改"的四问、如何验证读懂了 |
| [doc/app-shell.md](doc/app-shell.md) | `App` / `Startup` / `Updater`、Activity 生命周期回调、权限、外部 Intent 入口 |
| [doc/configuration.md](doc/configuration.md) | `Config` 实体、`BaseConfig` 家族、点播 / 直播 / 壁纸配置的加载、同步与落库 |
| [doc/spider-loader.md](doc/spider-loader.md) | `BaseLoader` 分发规则（jar / js / py / node）、`Spider` 生命周期、本地代理与 `SpiderTest` |
| [doc/browse.md](doc/browse.md) | 浏览树、分类与筛选、跨站搜索、收藏、历史与无痕模式 |
| [doc/database.md](doc/database.md) | Room 库 v36 的 7 张表、DAO、迁移策略、备份与恢复、数据保留期 |
| [doc/playback-vod.md](doc/playback-vod.md) | 点播状态机：选集 → 详情 → 解析 → 起播，线路 / 站点回退、续播、预加载 |
| [doc/playback-live.md](doc/playback-live.md) | 直播：频道分组、EPG、时移回看、换台与线路切换 |
| [doc/player.md](doc/player.md) | `PlayerManager` 职责边界、引擎选择、音轨 / 字幕 / 弹幕 / 倍速 / 画面比例 |
| [doc/player-engines.md](doc/player-engines.md) | Exo 与 MPV 两套实现的差异、直通与 tunneling、MPV 脚本与画质特效 |
| [doc/parsing.md](doc/parsing.md) | 解析（parse）、网页嗅探、内置提取器（YouTube / Thunder / TVBus / WebView / Strm） |
| [doc/local-server.md](doc/local-server.md) | 本地 HTTP 服务、路由表（`server/process/*`）、网页遥控、DLNA 投屏与接收 |
| [doc/media-service.md](doc/media-service.md) | `PlaybackService`、MediaSession / MediaLibrary、通知按钮、Android Auto、播放服务连接 |
| [doc/settings.md](doc/settings.md) | 偏好项字典：key、默认值、含义与影响面（改 UI 时的取值来源） |
| [doc/ui-architecture.md](doc/ui-architecture.md) | UI 分层：Activity / Fragment / Holder / Presenter / Dialog，两个 flavor 的共用策略 |
| [doc/ui-leanback.md](doc/ui-leanback.md) | TV 端页面地图、焦点与遥控器模型、首页 / 详情 / 播放 / 直播 / 设置各页结构 |
| [doc/ui-mobile.md](doc/ui-mobile.md) | 手机端页面地图、底部导航、手势、画中画、扫码与遥控 |
| [doc/ui-theme.md](doc/ui-theme.md) | 主题与配色、壁纸与动态取色、960×540 尺寸基准、字号与间距 |
| [doc/ui-player-controls.md](doc/ui-player-controls.md) | 播放控制层：控制条、按钮组、进度条、字幕 / 音轨 / 弹幕 / 倍速面板 |
| [doc/ui-components.md](doc/ui-components.md) | `ui/custom` 自定义控件清单（两套 flavor）与复用建议 |
| [doc/ui-redesign.md](doc/ui-redesign.md) | UI 改造执行手册：改哪里、怎么与上游隔离、每批改动的验证清单 |
| [doc/module-catvod.md](doc/module-catvod.md) | `catvod`：`Spider` 接口契约、网络栈、`Runtime` / `Proxy` 桥接 |
| [doc/module-native.md](doc/module-native.md) | 原生模块：quickjs、nodejs、chaquo（Python）、thunder、tvbus、hook |
| [doc/module-website.md](doc/module-website.md) | `website/` Next.js 开发者门户与 GitHub Pages 发布 |
| [doc/tooling.md](doc/tooling.md) | `scripts/` 与 `buildSrc/`：运行时目录、AAR 打包、ABI 分包、MPV 原生库校验 |
| [doc/file-map.md](doc/file-map.md) | 目录与关键文件速查表 |
| [doc/glossary.md](doc/glossary.md) | 站点、爬虫、线路、解析、运行时模块等术语 |

## 维护铁律

1. **文档放 `doc/`，不放 `docs/`。** 上游 `.gitignore` 忽略了 `/docs/`，用 `docs/` 要么被忽略、要么得改上游文件。
2. **新增优先、改上游次之。** 定制逻辑尽量落在新文件 / 新包里；必须改上游文件时，改动集中、加 `// custom:` 标记，并登记到 [doc/upstream-sync.md](doc/upstream-sync.md) 的定制登记表。
3. **`README.md` 是唯一「本地主导」的上游文件。** 合并时用 `--no-commit` 保留本地版本（流程见 [doc/upstream-sync.md](doc/upstream-sync.md)），再人工读一遍上游 diff，值得吸收的介绍补进来。

## 上游与反馈

- 上游仓库：<https://github.com/FongMi/TV>（分支 `fongmi`）
- 上游使用指南：<https://fongmi.github.io/TV>
- 爬虫开发与示例：<https://github.com/FongMi/CatVodSpider>
- 上游讨论群：<https://t.me/fongmi_official>

本分支的问题请提在本仓库，不要报到上游。
