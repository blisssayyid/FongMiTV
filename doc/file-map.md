# 文件地图

按"我想改什么"查表。路径均相对仓库根目录。

## 仓库根

| 路径 | 作用 | 详见 |
|---|---|---|
| `app/` | Android 应用（UI、播放、配置、服务） | [architecture.md](architecture.md) |
| `catvod/` | 爬虫 SDK 与网络栈 | [module-catvod.md](module-catvod.md) |
| `chaquo/` `nodejs/` `quickjs/` `thunder/` | 引擎桥接库 | [module-native.md](module-native.md) |
| `runtime/` | 运行时模块 APK 打包工程 | [tooling.md](tooling.md) |
| `buildSrc/` | 主工程 Gradle 逻辑 | [build.md](build.md) |
| `scripts/` | catalog 生成、Python 运行时同步、上游同步 | [tooling.md](tooling.md) |
| `website/` | Next.js 文档站 | [module-website.md](module-website.md) |
| `hook/` `tvbus/` | 预编译 AAR 的源码（不参与主构建） | [module-native.md](module-native.md) |
| `doc/` | 本目录 | — |
| `libs/`（`app/libs`） | `hook` / `tvbus` / MPV / FFmpeg 的 AAR | [build.md](build.md) |

## `app/src/main/java/com/fongmi/android/tv`

| 包 | 放什么 | 常见入口 |
|---|---|---|
| `api/config` | 配置加载器 | `VodConfig` `LiveConfig` `WallConfig` `RuleConfig` `BaseConfig` |
| `api/loader` | 爬虫加载与代理 | `BaseLoader` `JarLoader` `JsLoader` `PyLoader` `NodeLoader` `SpiderNull` |
| `api/node` `api/parser` | Node 桥、解析器实现 | `NodeApi` `ParseJob` 依赖 |
| `bean` | 数据模型 | `Config` `Site` `Vod` `Flag` `Episode` `Live` `History` `Keep` `Track` |
| `browse` | 系统媒体浏览器树 | `BrowseTree` `BrowseLibrary` `BrowsePlayback` `BrowseSearch` |
| `db` / `db/dao` | Room 与 DAO | `AppDatabase` `HistoryDao` `KeepDao` `ConfigDao` |
| `dlna` | 投屏（两 flavor 实现不同） | `DLNARendererService` / `DLNACastService` |
| `event` | EventBus 事件 | `ConfigEvent` `RefreshEvent` `ActionEvent` `ServerEvent` |
| `playback/vod` | 点播状态机 | `VodPlaybackController` `VodPlaybackState` `VodFallbackPolicy` |
| `playback/live` | 直播状态机 | `LivePlaybackController` `LivePlaybackState` `LiveDataSource` |
| `player` | 播放封装 | `PlayerManager` `PlayerEngineFactory` |
| `player/exo` `player/mpv` | 两套引擎实现 | `ExoPlayerEngine` `MpvPlayerEngine` |
| `player/parse` `player/extractor` | 解析与提取器 | `ParseJob` `Source` `YouTube` `Thunder` |
| `player/media` | MediaItem 构建 | `PlaySpec` `MediaItemFactory` |
| `player/subtitle` `player/track` `player/effect` | 字幕、轨道、音画特效 | `SubtitleController` `TrackUtil` `PlayerEffect` |
| `server` / `server/process` / `server/impl` | 本地 HTTP 服务与路由 | `Server` `Nano` `Process` `Local` `Remote` |
| `service` | 播放服务 | `PlaybackService` `PlaybackServiceConnection` |
| `setting` | 偏好读写 | `Setting` `PlayerSetting` `OutputSetting` … |
| `ui/activity` `ui/adapter` `ui/custom` `ui/dialog` | 共用 UI 与控件 | `PlaybackActivity` `WebActivity` `CustomWallView` |
| `utils` | 工具 | `RuntimeInstaller` `Sniffer` `ImgUtil` `BackupManager` `PermissionUtil` |
| `model` | ViewModel / 页面模型 | `SiteViewModel` `ModuleViewModel` |
| `receiver` | 广播接收 | `ActionReceiver` `BootReceiver` `RuntimeReceiver` |
| `exception` | 异常类型 | `MissingException` 等 |

## `app/src/leanback`

| 路径 | 内容 |
|---|---|
| `ui/activity` | `HomeActivity` `VodActivity` `VideoActivity` `LiveActivity` `Setting*Activity` `ModuleActivity` `SearchActivity` `KeepActivity` `FileActivity` `CastActivity` |
| `ui/base` | `BaseActivity` `BaseFragment` |
| `ui/custom` | 焦点控件、键盘、`LeanbackTimeBar` |
| `ui/presenter` / `ui/holder` / `ui/adapter` | Leanback Presenter 与列表 |
| `ui/fragment` | `TypeFragment` `CollectFragment` `FolderFragment` |
| `res/layout` | `activity_home.xml` `activity_video.xml` `view_control_vod*.xml` 等 |

## `app/src/mobile`

| 路径 | 内容 |
|---|---|
| `ui/activity` | `HomeActivity` `VideoActivity` `LiveActivity` `SearchActivity` `HistoryActivity` `KeepActivity` `FileActivity` `FolderActivity` `ScanActivity` |
| `ui/base` | `BaseActivity` `BaseFragment` |
| `ui/custom` | `TouchInput` `PinchScale` `TapSeekFeedback` `FragmentStateManager` |
| `ui/fragment` | `VodFragment` `TypeFragment` `EpisodeFragment` `Setting*Fragment` `ModuleFragment` |
| `res/layout` | `activity_home.xml` `activity_video.xml` `dialog_control.xml` 等 |

## 改东西时去哪

| 目标 | 从哪里开始 |
|---|---|
| 改配色 / 主题 | `leanback/res/values/styles.xml`、`Setting.getDynamicColor()`、[ui-theme.md](ui-theme.md) |
| 改首页布局 | `leanback/res/layout/activity_home.xml` + `HomeActivity` |
| 改卡片样式 | `adapter_vod_rect.xml` / `adapter_vod_list.xml` + `VodRectHolder` |
| 改播放控制条 | `view_control_vod_action.xml` + `PlaybackButtonsView` |
| 加设置项 | 对应 `XxxSetting` + `res/values/arrays.xml` + 设置页 |
| 加解析规则 | `VodConfig` 的 `parses` + `ParseJob` |
| 改本地 API | `server/process/*` + `Nano` 注册 |
| 改同步策略 | `doc/upstream-sync.md` + `scripts/sync-upstream.ps1` |
