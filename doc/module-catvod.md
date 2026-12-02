# `catvod` 模块

`catvod` 是一个可独立复用的爬虫 SDK：不依赖 `app`，只依赖 Android 与 OkHttp。`app`、`quickjs`、`nodejs`、`thunder`、`chaquo` 都引用它。

## 类地图

| 包 | 内容 |
|---|---|
| 根 | `Runtime`（全局上下文注入）、`Proxy`（本地代理地址） |
| `bean` | `Doh` `Header` `Proxy` |
| `crawler` | `Spider`（抽象契约）、`SpiderNull`（空实现）、`SpiderDebug` |
| `net` | `OkHttp`（单例 + DNS + 代理 + 拦截器）、`Net*`（请求选项 / 缓存 / 追踪）、`Download`（断点下载）、`OkAuthenticator` `OkProxySelector` |
| `net.interceptor` | `AuthInterceptor` `RequestInterceptor` `ResponseInterceptor` |
| `runtime` | `RuntimePlugin` + `NodeRuntimeApi` `PythonRuntime` `QuickJsRuntime` `ThunderRuntime` `OcrRuntime` |
| `utils` | `Path` `Prefers` `Task` `Util` `UriUtil` `Json` `Crypto` `Archive` `PackageAbi` `RuntimeModule` `Shell` `Dialog` `Trans` `Local` |

## `Runtime`

不是 Android 的 `Runtime`，是"宿主能力注入点"：

```java
Runtime.set(context, activity, toast, dialog)   // App.attachBaseContext
Runtime.get() / activity() / toast() / dialog()
```

爬虫拿不到 Activity，只能通过这里弹提示、开网页、读配置。

## `Spider`

抽象类，方法见 [spider-loader.md](spider-loader.md)。`catvod` 只定义契约与工具方法，具体站点实现由 jar / js / py / node 提供。

`SpiderNull` 用于"站点存在但爬虫不可用"（例如缺模块、jar 损坏），所有方法返回空结果，不抛异常。UI 上表现为"这个站点没内容"，日志里能看到原因。

## 网络栈

`OkHttp` 是全局单例：

- `OkHttp.dns()`：可注入 DoH；
- `OkHttp.proxy()`：按站点配置的代理（`OkProxySelector`）；
- `OkHttp.cancel(tag)`：按 tag 取消请求，配置加载与解析都靠它做"切了就取消"；
- `NetRequest` / `NetOptions`：请求构造；`NetCache` / `NetStore`：缓存；`NetTrace`：调试。

**不要在 app 里另建 OkHttpClient**。爬虫、解析、下载、图片都共用这个实例的连接池与 DNS，另建会绕过代理与证书配置。

## 运行时桥

| 类 | 作用 |
|---|---|
| `RuntimePlugin` | 模块 APK 的公共入口，读取模块元数据、校验签名 |
| `QuickJsRuntime` | 启停 QuickJS 引擎、执行脚本 |
| `PythonRuntime` | Chaquopy 初始化、执行 Python |
| `NodeRuntimeApi` | 与 `:nodejs` 进程的 HTTP 桥 |
| `ThunderRuntime` | 迅雷 SDK 初始化 |
| `OcrRuntime` | OCR 模型与推理 |

## 工具类要点

- `Path`：所有目录约定的唯一来源（缓存、下载、壁纸、字幕、日志、运行时）。**不要在 app 里拼路径**。
- `Prefers`：SharedPreferences 封装，所有设置项的底层。
- `Task`：线程池。`Task.execute`（IO）、`Task.submit`（可取消）。
- `UriUtil` / `Util`：URL 判断、host 提取、文件大小格式化。
- `Crypto` / `Archive`：AES、MD5、ZIP 解压（运行时模块与备份用）。
- `PackageAbi`：当前设备主 ABI，模块下载按它选包。
- `Shell`：执行 `su` 命令（部分设备的高级设置用），失败要静默降级。

## 改这块的边界

- `catvod` 被多个模块共享，**改一个方法可能同时影响 app、三个爬虫引擎和迅雷**。改前先 grep 调用方。
- 不要把 `app` 的类反向引进 `catvod`（依赖方向会成环）。
- 不要改 `Spider` 的方法签名。爬虫生态（`FongMi/CatVodSpider`）按这个签名编译，改了所有第三方爬虫全部失效。
- 新增网络行为优先用 `NetOptions` / 拦截器，而不是在 `Spider` 里手写 `OkHttpClient`。
