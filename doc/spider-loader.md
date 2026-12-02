# 爬虫加载与运行时桥

## 一个站点是怎么变成 `Spider` 的

```
配置 sites[i]  →  Site(key, name, api, ext, jar)
                      │
        BaseLoader.getSpider(key, api, ext, jar)
                      │
     api 前缀判断 ─────┼── node:xxx        → NodeLoader   （Node 进程 + HTTP 桥）
                      ├── xxx.py          → PyLoader     （Chaquopy）
                      ├── xxx.js          → JsLoader     （QuickJS）
                      ├── csp_xxx         → JarLoader    （DexClassLoader）
                      └── 其它            → SpiderNull   （空实现）
```

`Site.spider()` 会缓存实例；`BaseLoader.getSpider(key)` 是"按 key 取已配置站点"的入口，内部先查 `VodConfig`，再查 `LiveConfig`，都没有就返回 `SpiderNull`。

`api` 的分发规则集中在 `BaseLoader` 的 `isNode` / `isPy` / `isJs` / `isCsp` 四个静态方法里，改规则只改这一处。

## 四种加载器

| 加载器 | 运行形态 | 初始化代价 | 适用 |
|---|---|---|---|
| `JarLoader` | `DexClassLoader` 载入 jar，反射实例化 | 中（首次 dex 优化） | Java 爬虫、`csp_` 前缀 |
| `JsLoader` | QuickJS，单实例多 context | 低 | 轻量站点、需要频繁改的源 |
| `PyLoader` | Chaquopy，独立解释器 | 高 | 依赖 Python 库的站点 |
| `NodeLoader` | 独立进程 `:nodejs` + 本地 HTTP 桥 | 最高（进程 + 运行时） | 依赖 npm 生态的站点 |

三者都需要对应的运行时 APK 已安装：`RuntimeModule.QUICKJS.require()` / `PYTHON.require()` / `NODEJS.require()`。**没装会走"缺模块"异常，UI 会提示去模块页安装**，不会静默失败。

`BaseLoader.clear()` 不会立刻销毁旧 loader，而是放进 `retiredLoaders`，在后台线程 `clear()`；只有 `destroy()`（退出应用）才真正 `destroy()`。原因：爬虫可能还有未完成的请求或 JS 定时器，立刻销毁会抛异常。

## `Spider` 契约

`catvod/crawler/Spider` 是抽象类（不是接口），方法都可覆写：

| 方法 | 作用 |
|---|---|
| `homeContent(boolean filter)` | 首页分类 + 筛选器 + 推荐 |
| `homeVideoContent()` | 首页视频块（可选） |
| `categoryContent(tid, pg, filter, extend)` | 分类列表，`extend` 是筛选参数 |
| `detailContent(List<String> ids)` | 详情：简介、演职员、播放线路 `Flags → Episodes` |
| `searchContent(key, quick[, pg])` | 搜索 |
| `playerContent(flag, id, vipFlags)` | 取播放地址 / 解析参数 |
| `liveContent(url)` | 直播频道列表（直播源用） |
| `proxy(Map<String,String>)` | 本地代理回调，返回 `[状态码, mime, 流]` |
| `action(String)` | 自定义动作（收藏同步、签到等） |
| `danmaku(id, emit)` | 弹幕流（可选） |
| `init(Context[, ext])` / `destroy()` | 生命周期 |

`Spider` 还提供 `proxyUrl()`、`danmakuUrl()`、`dialog()`、`getActivity()` 等工具方法，底层都通过 `com.github.catvod.Runtime` 拿上下文。

## 本地代理

`catvod.Proxy` 把 `Server` 的端口写进全局，爬虫拿到的播放地址可以是：

```
http://127.0.0.1:<port>/proxy?do=js&...       # JS 爬虫代理
http://127.0.0.1:<port>/proxy?do=py&...       # Python 爬虫代理
http://127.0.0.1:<port>/proxy?siteKey=xxx&... # 指定站点代理
```

请求进来后由 `Server` → `BaseLoader.proxy(params)` 分发；`requireProxy(url)` 会在真正请求前确保对应运行时已加载。**代理地址只在本机有效**，投屏或外部播放器要用 `Server.getAddress(true)` 的局域网地址。

## `SpiderTest`

`SpiderTestSession` + `server/process/SpiderTest` 支持"不落配置直接试爬虫"：给一段 `api` / `ext`，在临时 key 下实例化并调用方法，结果通过本地 HTTP 返回。`BaseLoader.getSpider(key)` 会优先命中测试会话。

这是调源的主要手段，也是 UI 上"添加站点 → 测试"的实现基础。

## 改这块时的边界

- **不要给 `BaseLoader` 加业务逻辑**。它只做分发；站点行为在 `Spider` 实现里。
- **不要在 UI 线程调 `getSpider`**。首次加载 jar / 启动 Node 可能几百毫秒到数秒。
- **不要缓存 `Spider` 到自己的字段**。配置切换后旧实例会被回收，持有引用会拿到失效对象。
- **`ext` 可能是 JSON 字符串、URL、或空**，解析前先判空与判类型。
