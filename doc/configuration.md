# 配置体系

配置有三类：**点播聚合源（VOD）**、**直播源（LIVE）**、**壁纸源（WALL）**。三者共用 `Config` 实体与 `BaseConfig` 生命周期，但解析产物不同。

## `Config` 实体

`bean/Config.java`，Room 表，唯一索引 `(url, type)`：

| 字段 | 含义 |
|---|---|
| `type` | `0` 点播、`1` 直播、`2` 壁纸（`BaseConfig.VOD/LIVE/WALL`） |
| `url` | 配置地址；可为空表示"内置 / 手工添加" |
| `json` | 内联配置（用户粘贴的 JSON） |
| `name` / `logo` | 显示名与图标 |
| `home` | 首页站点的 key |
| `parse` | 默认解析的 name |
| `notice` / `danmaku` / `assrt` | 通知、弹幕接口、字幕接口（`@Ignore`，不落库） |
| `time` | 最近一次加载时间 |

选中的配置 URL 另存 `Prefers`：`config_0` / `config_1` / `config_2`。`Config.update()` 同时写库与写偏好，所以"当前生效的配置"以 `Prefers` 为准。

`Config.find(url, type)` 是常用的"取或建"入口：不存在就新建一条空记录，避免调用方到处判空。

## `BaseConfig` 生命周期

`api/config/BaseConfig` 是所有配置加载器的基类，核心是"可取消的异步加载"：

```
ensureLoaded() / load(callback)
        │
        ├─ Server.get().start()      # 本地代理必须先起来，爬虫可能立刻要用
        ├─ load(config)              # 子类实现：取 JSON、解析、写入仓库
        ├─ completeLoad()            # config.update() 落库 + 通知
        └─ postEvent()               # ConfigEvent 广播
```

- `taskId` 自增 + `Future.cancel` + `OkHttp.cancel(tag)`：连续切换配置时只保留最后一次结果，旧结果回来会被 `taskId` 丢弃。
- `isCanceled()` 区分"用户取消"与"超时"：超时要报错，取消不报错。
- `setHeaders` / `setProxy` / `setHosts` 把配置里的 `header`、`proxy`、`hosts` 注入 `OkHttp` 单例——**这是全局副作用**，加载新配置会清空重设。

## `VodConfig`

最重的加载器。一次 `load` 会把同一个 JSON 里的多种段都拆出来：

| JSON 段 | 落到哪里 | 用途 |
|---|---|---|
| `sites` | `List<Site>` + `SiteDao` | 站点列表，`Site.spider()` 取爬虫 |
| `parses` | `List<Parse>`，按 `type` / `flag` 分组 | 解析器（Web / Json / 聚合） |
| `flags` | `List<String>` | 解析器可接受的线路标记 |
| `ads` | `List<String>`，同时进 `RuleConfig` | 广告过滤域名 |
| `doh` | `List<Doh>` + `OkHttp.dns()` | DNS over HTTPS |
| `rules` | `List<Rule>` → `RuleConfig` | 嗅探 / 播放规则 |
| `live` | 转交 `LiveConfig` | 点播配置里内嵌直播源 |
| `wall` | 转交 `WallConfig` | 内嵌壁纸 |

`sites` 里可以写 `"ext"` 内联配置、`"jar"` 远程 jar、`"api"` 为 `csp_xxx` / `.js` / `.py` / `node:`，具体分发见 [spider-loader.md](spider-loader.md)。

`VodConfig.getSite(key)` / `getHome()` / `getParses(type, flag)` / `getFlags()` 是 UI 与播放层最常调用的入口。`getHome()` 由 `Config.home` 指定，为空时取第一个可用站点。

## `LiveConfig`

- 支持三种输入：JSON（`lives` / `urls` 仓库）、纯文本（`名称,url` 每行）、XML（TVBox 风格，`LiveParser` 解析）。
- `hasUrl()` 决定首页是否显示"直播"入口（`HomeActivity.setNavigation()`）。
- `getResp()` 给内置网页遥控的 `/tvbus` 路由用。
- 频道分组、EPG 地址、时移参数都在 `Live` bean 上，见 [playback-live.md](playback-live.md)。

## `WallConfig`

壁纸是"配置 + 本地文件"的混合体：

1. `load()` 下载壁纸到 `Path.wall(0)`，同时生成缩略缓存 `Path.wallCache()`；
2. `CustomWallView` 根据 `Setting.getWall()` / `getWallType()` 决定用内置图、GIF、视频还是下载图；
3. 取色用 `Palette` 从壁纸提主色，写入 `Setting.putWallColor()`，主题色为"跟随壁纸"时生效。

细节见 [ui-theme.md](ui-theme.md)。

## `RuleConfig`

不独立加载，只是把 `VodConfig` 与 `LiveConfig` 的 rules / ads 合并成一份只读视图，供嗅探和广告过滤使用：

```java
rules = new ArrayList<>(VodConfig.get().getRules());
rules.addAll(LiveConfig.get().getRules());
```

改规则相关逻辑时注意：它持有的是合并后的列表，不是实时视图；配置重载后需要重新 `init()`。

## 配置相关的常见坑

- **切换配置后旧爬虫没释放**：`VodConfig.clear()` 会把旧 loader 放进 `retiredLoaders` 延迟销毁（`BaseLoader`），不要自己 `destroy` 单例。
- **`Server` 没起来就加载配置**：`BaseConfig` 已经先 `Server.get().start()`；如果手动调用 `load(config)` 子类方法，要自己保证。
- **配置 URL 带鉴权头**：写在配置 JSON 的 `header` 段，不要硬编码在代码里。
- **备份恢复**：`BackupManager` 备份的是 Room + 偏好，配置 URL 在内；恢复后需要重新 `init().load()` 才会真正拉配置。
