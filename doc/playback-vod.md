# 点播播放流程

点播是两条链路叠加：**选什么播**（`playback/vod`）和 **怎么播**（`player/PlayerManager` + `PlaybackService`）。本文只讲前者。

## 角色分工

| 角色 | 类 | 职责 |
|---|---|---|
| 宿主 | `PlaybackActivity`（共用）+ `VideoActivity`（flavor） | 播放画面、控制条、详情 / 选集面板、手势或遥控 |
| 控制器 | `VodPlaybackController` | 详情 → 选线路 → 选集 → 解析 → 起播 → 失败回退 |
| 状态 | `VodPlaybackState` | `sources` / `flags` / `failedIds` / `pendingRequest` / `playingRequest` / `quality` / `history` |
| 数据 | `VodDataSource` + `SiteApi` + `Spider` | 拉详情、拉播放地址 |
| 策略 | `VodFallbackPolicy` `VodHistoryPolicy` `VodSkipPolicy` | 回退判定、进度持久化、片头片尾跳过 |
| 预加载 | `VodPreloader` | 下一集提前解析 |

宿主通过 `VodPlaybackHost` 接口拿回调（起播、错误、选集变化、进度），控制器不直接碰 View。

## 主流程

```
进入 VideoActivity(id, siteKey, flag, episodeUrl?)
  → controller.checkId()                 # 校验 / 补全 vodId，必要时走搜索
  → controller.requestDetail()           # spider.detailContent
  → onDetailResult(VodDetailResult)
       ├─ 合并同名片源（多站点 / 多线路）
       ├─ 还原历史（vodFlag + episodeUrl + position）
       └─ 选中线路 → playEpisode()
  → selectFlag(flag) → mergeFlags()
  → selectEpisode(episode)
       → spider.playerContent(flag, id, vipFlags)
       → Result（url / parse / header / danmaku / subs）
       → 判断是否需要解析（parse=1 或 url 非直链）
            ├─ 直链 → startPlayback()
            └─ 需解析 → ParseJob → 拿到真实地址 → startPlayback()
  → PlayerManager.start(url, headers, ...) → 起播
```

`VodPlayRequest` 是一次播放请求的不可变描述（站点、flag、episode、url、parse、headers），`VodPlaybackState` 只保存"当前这次"和"待生效的下一次"，避免 UI 与播放状态互相覆盖。

## 失败回退

`VodPlaybackState.failedIds` 记录已失败的 `站点+剧集` 组合，`VodFallbackPolicy` 决定下一步：

1. **同线路换解析**：`Result` 带多个 parse 时，按 `VodConfig.getParses(type, flag)` 顺序重试；
2. **同站点换线路**：当前 flag 失败 → 试该站点其它 flag；
3. **换站点**：`autoFallback` 为真时，从合并后的 `sources` 里挑下一个站点，重新走详情；
4. **全部失败**：`host.onError()`，UI 提示"切换片源"。

`selectSource(Vod)` 是手动换源入口（详情页的"切换片源"），会重置 `failedIds`。回退过程中 `pendingRequest` 会被替换，旧请求的回调要通过 `isCurrentResult()` 丢弃。

## 进度与续播

`VodHistoryPolicy` 统一处理：

- `findOrCreate(key, mark, vod, history)`：按 `siteKey@@vodId@@配置id` 找历史（`@@` 即 `AppDatabase.SYMBOL`），没有就建；当前线路存在 `vodFlag` 字段里，不是 key 的一部分；
- `saveProgress(history, exit, time, position, duration)`：播放中定期写、退出时强制写；`exit=true` 时同时更新 `createTime`；
- `updateEpisode()`：切集时更新 `episodeUrl` / `vodRemarks`，并保留 `opening` / `ending`；
- 无痕模式下不写。

`History.position` / `duration` 以毫秒存。续播起点小于 5 秒或接近结尾时，`VodHistoryPolicy` 会归零或直接下一集——改这个行为前先确认用户预期。

## 片头片尾与跳过

`VodSkipPolicy` + `History.opening/ending`：

- `opening` / `ending` 存的是"相对片头/片尾的秒数"，`History.AUTO_SKIP = -1` 表示自动跳过；
- `Constant.getOpEdLimit(duration)` 限制可设置的区间：<15 分钟最多 3 分钟，<30 分钟最多 6 分钟，否则 10 分钟；
- UI 入口在播放控制条的"跳过片头/片尾"按钮。

## 预加载

`VodPreloader` 在当前集播放到一定进度后，提前请求下一集的 `playerContent`，把 `Result` 放在 `state.preload`。切集时如果 `preload` 命中就直接起播，省一次解析。

预加载失败只记录，不影响当前播放（`onPreloadError`）。

## 与 UI 的接口

`PlaybackActivity` 负责：

- 绑定 `PlaybackService`（`PlaybackServiceConnection`），拿到 `PlayerManager`；
- 把 `PlayerView` 挂到 `PlayerManager` 的引擎上；
- 监听 `PlayerManager.Callback`（状态、错误、轨道、进度）刷新控制条；
- 把遥控器 / 手势事件转成 `PlaybackAction`。

**改播放 UI 时不要动 `playback/vod`**，除非要改"选源 / 回退 / 解析"规则。画面、按钮、面板都在 `ui/` 层，边界见 [ui-player-controls.md](ui-player-controls.md)。
