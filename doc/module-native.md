# 原生与桥接模块

这几个模块要么把第三方引擎（QuickJS、Node、Chaquopy、迅雷、P2P）包成 `Spider` / `Player` 能用的形态，要么给系统打补丁（hook）。

## `quickjs`

| 类 | 作用 |
|---|---|
| `QuickJSLoader` | 加载 `libquickjs-wrapper.so`，创建引擎实例 |
| `RuntimeEntry` | 模块 APK 入口，暴露给 `RuntimePlugin` |
| `crawler/Loader` | 把配置里的 `.js` 交给 `Spider` |
| `crawler/Spider` | JS 爬虫的 Java 侧实现，方法转发到 JS |
| `method/Global` `Network` `Cache` `Dialogs` `Sockets` `Streams` `ProxyBody` | 注入到 JS 的宿主能力（`req`、`cache`、`cookie`、`sock`、`stream` 等） |
| `utils/HtmlQuery` `Module` `Scripts` `Connect` | JS 侧常用工具（DOM 选择器、模块加载、脚本拼接） |

要点：

- 脚本运行在 QuickJS 里，**没有 DOM 与浏览器 API**；需要网页解析时用 `HtmlQuery`（jsoup 风格）。
- `Network` 提供同步 `req`，最终走 `catvod` 的 `OkHttp`，所以代理与 DNS 配置同样生效。
- 一个引擎实例复用多个 context，脚本之间通过 key 隔离；不要假设全局变量跨脚本共享。

## `nodejs`

| 类 | 作用 |
|---|---|
| `NodeService` | `:nodejs` 进程内的 Service，启动 Node 运行时 |
| `NodeClient` | 宿主侧 HTTP 客户端，调 Node 暴露的接口 |
| `NodeBridge` / `NodeRoute` / `NodeBundle` / `NodeManifest` | 模块注册、路由、打包清单 |
| `NodeConfigMapper` | 把站点配置映射成 Node 侧参数 |
| `NodeSpider` | `Spider` 的 Node 实现 |
| `RuntimeEntry` | 模块 APK 入口 |

要点：

- Node **独立进程**，崩溃不影响主进程；`stopWithTask="true"`。
- 进程启动慢（数百毫秒到数秒），首次加载站点要有加载态。
- 宿主与 Node 通过本地 HTTP 通信，端口由 `NodeService` 分配；`NodeClient` 负责超时与重试。
- 改了 `NodeBridge` 的协议，模块 APK 必须同步升版本（`getCompatibilityId()`）。

## `chaquo`（Python）

| 类 | 作用 |
|---|---|
| `Loader` | 初始化 Chaquopy 解释器 |
| `Spider` | Python 爬虫的 Java 侧实现 |
| `Platform` / `Streams` / `StreamReader` / `ProxyBody` | 平台适配与流式响应 |
| `CacheException` | 缓存异常（Python 侧 `cache` 调用） |
| `RuntimeEntry` | 模块入口 |

要点：

- 首次初始化最慢，且占内存；低端盒子同时开 Python + Node 容易 OOM。
- Python 依赖必须在模块构建时打进 APK，运行时不能 `pip install`。
- 代理返回大文件时走 `ProxyBody` 流式转发，不要一次性读入内存。

## `thunder`

`com.xunlei.downloadlib` 是迅雷 SDK 的 Java 包装：`XLDownloadManager`（native 下载器）、`XLTaskHelper`（任务封装）、`XLTaskFactory`、参数类（`MagnetTaskParam` `BtTaskParam` `EmuleTaskParam` `P2spTaskParam`）、`RuntimeEntry`。

- `Thunder` 提取器把 `thunder://` / `magnet:` / `ed2k://` 交给它，下载到本地后交给播放器；
- 需要 Thunder 运行时 APK；
- 只支持 ARM，x86 模拟器上不可用。

## `tvbus`

`TVCore`（`nativeInit` / `nativeStart` / `nativeStop` / `nativeSearch` / `play`）+ `Listener`（`onInetState` / `onTraffic` / `onStreamStart` 等）。

- 提供 P2P 直播流，`PlayerManager` 在地址是 tvbus 时启动它并播本地端口；
- 只有 `armeabi-v7a`（`tvbus/build.gradle` 的 `abiFilters`），64 位设备走兼容层；
- 预编译为 `app/libs/tvbus-release.aar`，源码目录不参与主构建。

## `hook`

| 类 | 作用 |
|---|---|
| `Hook` | `PackageManager` 的代理实现，替换包名 / 签名 / `getPackageInfo` 等 |
| `Chromium` | 处理系统 WebView 包（`com.google.android.webview` / `com.android.webview`）的查询 |

用途：部分站点 SDK 会校验"调用方是不是官方 App"，`Hook` 让爬虫在查询包信息时拿到伪造结果。它只影响 `App.getPackageManager()` 的返回值，**不修改系统、不需要 root**。

`app/libs/hook-release.aar` 是预编译产物。改 `Hook` 后要重新出 aar 并替换，否则改动不生效。

## 共同约定

- 这些模块都以 `RuntimeEntry` 为入口，由 `RuntimePlugin` 通过 `DexClassLoader` 加载；
- **不要在主工程直接 import 它们的实现类**（除了 `quickjs` / `nodejs` / `chaquo` / `thunder` 四个 Gradle 模块的公开 API），否则主包会把它们编进去；
- 模块之间不要互相依赖；
- 改任何一个模块的公开协议（路由、方法名、返回结构），必须同步升 `RuntimeModule.getCompatibilityId()`。
