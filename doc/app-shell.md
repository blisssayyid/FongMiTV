# 应用外壳：App、启动、更新、外部入口

## `App`（`com.fongmi.android.tv.App`）

`Application` + `ActivityLifecycleCallbacks`，同时是全局 Service Locator 的一部分：

- `App.get()` / `App.gson()` / `App.activity()` / `App.post()`：全局单例、Gson 实例、当前前台 Activity、主线程 Handler。
- `attachBaseContext`：先给 `catvod` 的 `Runtime` 注入 `Context`、`activity()`、`Toast`、`Dialog`（`SpiderDialog`）。**爬虫里弹提示、开网页都靠这四个回调**，改 UI 时不要绕开它们。
- `onCreate` → `initRuntime()`：
  - `MpvLibrary.setLibraryLoader(MpvUtil::loadRuntime)`：MPV 动态库按需装载；
  - `RuntimeModule.refresh()`：刷新七个运行时 APK 的安装状态；
  - `cleanRuntime()`：仅主进程清理运行时缓存（Node 不清，它有自己的生命周期）；
  - `RuntimeReceiver.register(this)`：监听运行时 APK 的安装 / 卸载 / 替换。
- `onActivityResumed`：刷新运行时、恢复未完成的安装、提示模块更新。

`getPackageManager()` / `getPackageName()` 可被 `Hook` 替换。`hook` 是一个 `PackageManager` 实现，用来向爬虫伪装包名与签名（部分站点 SDK 会校验调用方）；它只影响爬虫侧，不影响系统安装。

## `Startup`（`androidx.startup`）

manifest 里通过 `InitializationProvider` 注册，比 `Application.onCreate` 更早：

| 做的事 | 影响 |
|---|---|
| `CaocConfig` 配置崩溃页 | 崩溃后进 `CrashActivity`，而不是系统弹窗 |
| `Logger` + `PrettyFormatStrategy` | 统一日志格式，tag `TV` |
| `EventBus.builder().addIndex(new EventIndex())` | 用注解处理器索引，避免反射扫描 |
| `OkHttp.dns().setDoh(...)` | 读取 `Setting.getDoh()` 注入 DoH |

## `Updater`

- `start(activity, force)`：检查应用新版本；`force` 用于"必须更新"的场景。
- `checkModules()` / `notifyModules()`：遍历已安装运行时模块，对比 catalog 里的 `versionCode`，在 `onActivityResumed` 时提示。模块更新走 `RuntimeInstaller`，不是应用自身的更新。
- 下载、校验、安装都在 `UpdateService` / `UpdatePackage` 里；暂停、继续状态保存在 `Updater`。

应用更新与模块更新是两条独立链路，**改设置页时不要把"检查更新"和"模块管理"合并成一个入口**，它们的状态机不同。

## 权限

| 权限 | 申请位置 | 用途 |
|---|---|---|
| `ACCESS_LOCAL_NETWORK` | `HomeActivity.checkPermission()` | Android 16+ 本地网络访问（本地服务、DLNA、局域网源） |
| `POST_NOTIFICATIONS` | 同上，网络权限之后再申请 | 播放通知、下载进度 |
| `MANAGE_EXTERNAL_STORAGE` | 文件页 / 设置里按需 | 本地文件播放、下载目录 |
| `RECORD_AUDIO` | 仅 leanback manifest | 语音输入（遥控器麦克风） |
| `CAMERA` | 仅 mobile manifest | 扫码添加配置 / 配对 |

`PermissionUtil` 封装了 PermissionX。拒绝本地网络权限会导致应用内 HTTP 服务起不来，表现是"远程遥控打不开、部分源播不了"，不是崩溃。

## 外部入口

| 入口 | 组件 | 行为 |
|---|---|---|
| `ACTION_SEND` / `ACTION_VIEW` | `ExternalActivity`（两 flavor） | 接收文本、视频、m3u8、magnet、smb、rtmp、ed2k 等，转给 `ExternalPlayback` |
| `ACTION_SEARCH` | `HomeActivity` | 走 `SearchActivity`，`SearchManager.QUERY` 取关键词 |
| `${applicationId}.cast` | `CastActivity`（leanback） | 接收投屏请求 |
| 通知栏按钮 | `ActionReceiver` | 停止 / 上一集 / 下一集 / 播放 / 暂停 / 音轨 |
| 开机自启 | `BootReceiver`（leanback） | 配置开启时直达直播 |
| 崩溃 | `CrashActivity`（独立进程） | 展示堆栈，可重启（`RestartActivity`） |

`ExternalActivity` 是 `Theme.NoDisplay`，没有界面。它的 intent-filter 极多（按 mime 与 scheme），改 manifest 时不要动这一块，容易把"从文件管理器打开视频"弄坏。

## 启动即崩的排查顺序

1. `local.properties` 签名是否完整（debug 也用 release 签名）。
2. `app/libs` 两个 MPV/FFmpeg AAR 是否在位。
3. 运行时模块是否装了与 ABI 匹配的版本（`adb shell getprop ro.product.cpu.abi`）。
4. 配置 URL 是否可达；配置加载失败不会崩，但首页会空。
5. `PlaybackService` 是否被系统限制（前台服务类型 `mediaPlayback`）。
