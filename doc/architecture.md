# 架构总览

一句话：**`app` 是外壳与全部 UI，`catvod` 是爬虫契约与网络栈，运行时能力（Python / Node / QuickJS / MPV / Thunder / BD-J / OCR）不在 APK 里，而是通过签名校验后动态加载的独立插件 APK 提供。**

## 模块地图

```
TV/ (rootProject)
├─ app/            Android 应用：UI、播放、配置、数据库、本地服务、更新
├─ catvod/         爬虫 SDK：Spider 契约、OkHttp 网络栈、Proxy、Runtime、运行时模块管理
├─ chaquo/         Python 运行时（Chaquopy）桥接库
├─ nodejs/         Node.js 运行时桥接库（独立进程 :nodejs）
├─ quickjs/        QuickJS 引擎与 JS Spider 桥接
├─ thunder/        迅雷下载 SDK 桥接
├─ hook/           PackageManager 伪装（编译为 hook-release.aar，源码保留，未纳入 settings.gradle）
├─ tvbus/          P2P 直播引擎 JNI 桥（编译为 tvbus-release.aar，同上）
├─ runtime/        独立 Gradle 工程：把上面各引擎打成可安装的运行时 APK
├─ buildSrc/       构建插件：ABI 分包、运行时 AAR 准备、MPV 原生库校验
├─ scripts/        运行时目录生成、Python 运行时同步
└─ website/        Next.js 开发者门户（独立 npm 工程，不进 APK）
```

`app/libs/*.aar` 目前只有 `hook-release.aar` 与 `tvbus-release.aar`：这两个能力以预编译产物参与构建，源码目录用于阅读与回溯，改动后需要自行重新出包替换。

## 三层职责

| 层 | 位置 | 负责 | 不负责 |
|---|---|---|---|
| 应用层 | `app/src/main/java/com/fongmi/android/tv` | 页面、播放器封装、配置装载、Room、本地 HTTP、更新 | 爬虫协议实现、具体站点逻辑 |
| SDK 层 | `catvod` | `Spider` 抽象、`OkHttp` 单例与拦截器、`Proxy`、`Runtime` 上下文、`RuntimeModule` | UI、业务状态 |
| 运行时层 | `chaquo` `nodejs` `quickjs` `thunder` + `runtime/` | 执行 JS / Python / Node 爬虫、MPV 解码、迅雷 / P2P | 业务编排 |

依赖方向是单向的：`app → catvod → runtime plugin`。反向依赖只通过 `com.github.catvod.Runtime` 的回调（`context` / `activity` / `toast` / `dialog`）注入，见 `App.attachBaseContext`。

## 启动链路

1. **`Startup`**（`androidx.startup`，见 manifest 的 `InitializationProvider`）先跑：崩溃页 `CaocConfig`、Logger、EventBus 索引 `EventIndex`、DoH 注入。
2. **`App.onCreate`**：`initRuntime()` → 设置 MPV 库加载器、`RuntimeModule.refresh()`、清理非 Node 的运行时缓存、注册 `RuntimeReceiver`（监听运行时 APK 的安装 / 卸载）。
3. **`HomeActivity.onCreate`**：安装 SplashScreen → 初始化底部导航 / 侧边栏 → `Updater.start()` → 申请本地网络权限 → `VodConfig.init().load()`、`LiveConfig.init().load()`、`WallConfig.init()`。
4. 配置就绪后才消费外部 Intent（`ACTION_SEND` / `ACTION_VIEW` / `ACTION_SEARCH`），避免"先起播再读配置"。

`App` 同时实现 `ActivityLifecycleCallbacks`：`onActivityResumed` 时刷新运行时模块、恢复未完成的模块安装、提示模块更新。这是"模块装完回到应用立刻可用"的关键。

## 进程模型

| 进程 | 承载 | 说明 |
|---|---|---|
| 默认进程 | 全部 Activity、`PlaybackService`、`Server` | 播放、配置、UI 都在这里 |
| `:nodejs` | `api.node.NodeService` | Node 运行时，`stopWithTask`；崩溃只杀自己 |
| `:error_activity` | `CrashActivity` | 崩溃页独立进程，主进程挂了也能显示 |
| `:restart` | `RestartActivity` | 无界面，用于重启主进程 |

`App.cleanRuntime()` 只在主进程执行，避免子进程删掉正在使用的运行时文件。

## 三条主数据流

**配置**：`Config`（Room + `Prefers`）→ `BaseConfig.load()`（`VodConfig` / `LiveConfig` / `WallConfig` / `RuleConfig`）→ 解析 JSON → 写入 `Site` / `Live` / `Rule` 仓库 → `ConfigEvent` 广播 → UI 刷新。详见 [configuration.md](configuration.md)。

**点播**：`VodActivity`（选集）→ `VideoActivity` / `PlaybackActivity` → `VodPlaybackController`（详情 → 线路 → 解析 → 起播）→ `PlayerManager` → `PlaybackService` 对外暴露 MediaSession。详见 [playback-vod.md](playback-vod.md)。

**直播**：`LiveActivity` → `LivePlaybackController` → 频道 URL / 时移地址 → `PlayerManager`；EPG 由 `EpgParser` 单独拉取。详见 [playback-live.md](playback-live.md)。

## 事件总线

全局状态用 EventBus（`org.greenrobot`，索引类 `EventIndex`），集中在 `event/`：

| 事件 | 用途 |
|---|---|
| `ConfigEvent` | 配置加载完成、壁纸变更、启动直达直播 |
| `RefreshEvent` | 首页 / 主题 / 收藏状态刷新 |
| `StateEvent` | 空态、加载态 |
| `ActionEvent` | 播放动作（播放 / 暂停 / 上一集 / 下一集 / 倍速） |
| `ServerEvent` | 本地服务推送（`PUSH` 起播、`SEARCH` 搜索） |
| `CastEvent` | 投屏状态 |

改 UI 时常见坑：`BaseActivity` 默认注册 EventBus，子类若自己再 `register` 会重复收事件；`RefreshEvent.theme()` 会触发 `recreate()`，主题相关改动要确认不会死循环。

## 边界约定

- **不要在 `app` 里直连站点**。所有站点请求走 `SiteApi` / `BaseLoader` / `Spider`。
- **不要在 UI 层碰 `Player`**。统一经 `PlayerManager`；它持有引擎、轨道、字幕、弹幕与恢复逻辑。
- **不要给运行时模块加编译期依赖**。它们是独立 APK，只能通过 `RuntimeModule`、`RuntimePlugin`、`Proxy` 通信。
- **配置加载是异步且可取消的**（`BaseConfig.taskId` 自增 + `Future.cancel`），不要在回调里假设顺序。
