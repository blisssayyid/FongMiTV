# 本地 HTTP 服务、网页遥控与 DLNA

`Server` 既是**播放代理**，也是**网页遥控 / 文件传输 / 设备同步 / 投屏**的统一入口。它必须先于配置加载启动。

## 启动与端口

```java
Server.get().start();     // 9978..9998 找第一个可用端口
```

- 端口写入 `Proxy.set(port)`，爬虫拿到的 `proxy://` 会被替换成 `http://127.0.0.1:<port>?<path>`；
- `getAddress(true)` → `127.0.0.1`；`getAddress(false)` → 局域网 IP，给外部播放器 / 手机遥控用；
- `getPageAddress(tab)` → `<地址>/?tab=<tab>`，网页遥控按 tab 切换页面；
- 启动失败（端口全占）不会有明显提示，表现为"投屏打不开、JS 爬虫代理 404"。排查先看 `Server.start()` 返回值。

## 路由

`Nano.serve()` 先处理两个固定路由，再按 `Process` 列表顺序匹配：

| 路径 | 处理类 | 作用 |
|---|---|---|
| `/tvbus` | `LiveConfig.getResp()` | P2P 直播配置下发 |
| `/device` | `Device` | 设备信息（名称、IP、版本） |
| `/action` | `Action` | 远程动作：`sync`（历史 / 收藏同步）、`refresh`（刷新配置）等 |
| `/cache` | `Cache` | 键值缓存读写（爬虫用） |
| `/download/start|status|pause|resume|cancel` | `Fetch` | 断点下载，单任务 |
| `/image` | `Image` | 图片代理（封面、海报） |
| `/file`、`/upload`、`/newFolder`、`/delFolder`、`/delFile`、`/rename`、`/move` | `Local` | 共享存储浏览与文件操作，带路径越界校验 |
| `/media` | `Media` | 本地媒体流（支持 Range） |
| `/log` | `Log` | 播放 / 爬虫日志会话（`LogSession`） |
| `/ocr` | `Ocr` | 字幕 / 图片 OCR（可选运行时） |
| `/parse` | `Parse` | 网页解析入口 |
| `/proxy` | `Proxy` | 爬虫代理（`do=js|py` 或 `siteKey=`） |
| `/remote` | `Remote` | 遥控指令（播放 / 暂停 / 搜索 / 推送） |
| `/spider` | `SpiderTest` | 在线测试爬虫 |
| 其它 | `getAssets(path)` | 内置网页遥控静态资源（`assets/`），空路径回 `index.html` |

`Local` 是所有路由里安全要求最高的：它会校验 canonical path 必须落在共享存储根内、拒绝 `..`、拒绝把目录移进自身。改这块必须保留这些校验。

## 网页遥控

- 入口：`Settings` / 首页的"网页遥控"，或直接访问 `http://<设备IP>:<端口>/`。
- 页面是打进 `assets` 的静态站点，通过 `/remote`、`/action`、`/file` 等接口操作电视。
- 支持推送播放（`ServerEvent.PUSH`）、搜索（`ServerEvent.SEARCH`）、上传文件、查看日志。
- 页面 tab 由 `?tab=` 决定，`HomeActivity` 收到 `ServerEvent` 后转成对应动作。

网页遥控的页面资源属于上游资产，**改 UI 时不要顺手改它**（会与上游冲突），要改就新开一套。

## 设备同步

`/action?sync` 做的是"手机 ↔ TV"的历史与收藏同步，不是云同步：

- `mode`：0 双向 / 1 只接收 / 2 只发送；
- `type`：`history` / `keep`；
- `device`：对端设备标识（`Device` 表）；
- `force`：忽略时间戳强制覆盖。

同步的服务端逻辑在 `Action.sendHistory/receiveHistory/sendKeep/syncKeep`，冲突按 `createTime` 较新者胜。移动端入口是 `SyncDialog` + `RemoteDeviceUrl`。

## DLNA

| 方向 | 实现 | 说明 |
|---|---|---|
| 接收投屏（TV 当渲染器） | `DLNARendererService` + `DLNAAvTransportImpl` / `DLNARenderingControlImpl` | 上游 jUPnP；`CastActivity` 展示"正在投屏" |
| 发送投屏（手机投到 TV） | `DLNACastService` + `DLNACastManager` | 发现局域网设备、选择后推送 URL |
| 流式传输 | `SocketHttpStreamServer` / `OkHttpStreamClient` | 给不支持 Range 的渲染器做本地中转 |

`dlna/` 在两个 flavor 里各有一份，类名相近但职责不同（leanback 是 renderer，mobile 是 cast）。改投屏相关代码先确认 flavor。

## 改这块的边界

- 路由表是 `Process` 列表，新增接口就新增 `Process` 实现并注册；不要往 `Nano.serve()` 里堆 `if`。
- 所有对外接口都可能在**未鉴权**的局域网里被访问；新增写操作必须做来源校验（参考 `Local.isLocal()`）。
- `Server` 与 `PlaybackService` 生命周期不同：服务停了 HTTP 也该停（`Server.stop()` 在 `HomeActivity.releaseResources()` 里）。
