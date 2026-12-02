# 直播播放流程

直播比点播多三件事：**频道列表是配置驱动的**、**有节目单（EPG）**、**有回看 / 时移**。

## 角色分工

| 角色 | 类 | 职责 |
|---|---|---|
| 宿主 | `LiveActivity`（两 flavor）+ `PlaybackActivity` | 频道列表、分组、节目单、画面 |
| 控制器 | `LivePlaybackController` | 选组 / 选台 / 换线路 / 回看 / 错误回退 / 播下一个节目 |
| 状态 | `LivePlaybackState` | 当前 `Group` / `Channel` / `EpgData` / 线路索引 |
| 数据 | `LiveDataSource` + `LiveConfig` + `LiveParser` | 频道与节目单来源 |
| 元数据 | `LiveMetadata`（service 层） | 把频道 / 节目写进 MediaSession 的 `MediaMetadata` |

## 频道来源

`LiveConfig` 支持三种格式，最终都归一到 `Live` → `Group` → `Channel`：

| 输入 | 解析器 | 说明 |
|---|---|---|
| JSON `lives` / `urls` | `LiveConfig.parse()` | 每个 `lives[i]` 是一个直播源，含 `groups` |
| 纯文本 `名称,url` | `LiveConfig.parseText()` | 一行一个频道，适合个人源 |
| XML（TVBox 风格） | `LiveParser` | `channel` / `group` 节点，可带 `epg` |

`Live.hasUrl()` 决定首页是否出现"直播"入口。`LiveConfig.getHome()` 是当前选中的源，`getHomeIndex()` 给 UI 定位。

## 选台与换台

```
HomeActivity → LiveActivity
  → controller.selectGroup(group)       # 切分组，重置频道索引
  → controller.selectChannel(channel)   # 切台
       ├─ 有回看地址 & 用户在节目单里选了过去的节目 → requestCatchup()
       └─ 否则 → requestLive() → spider.liveContent(url) / 直链 → 起播
```

- `prevChannel()` / `nextChannel()`：在当前分组内循环（`wrap()`）；到边界时 `moveGroup()` 换组。
- `prevLine()` / `nextLine(show)`：同一频道有多条线路时切换；`show=true` 会提示"线路 x/y"。
- `playbackEnded()`：直播流结束通常意味着源断了，`fallbackAfterError()` 会尝试下一条线路，再不行换台。
- `playNextProgram()`：当前节目结束后自动播下一个节目（回看模式下）。

## EPG

- `EpgParser` 解析 XMLTV；`Live.epg` 是节目单地址，可以带 `{date}` 占位。
- `selectEpg(EpgData)` / `selectEpg(EpgData, startPositionMs)`：用户在节目单里点"正在播"或"回看"。
- `onEpgChanged(data)`：节目单刷新后同步给 UI 与 MediaSession。
- EPG 超时 5 秒（`Constant.TIMEOUT_EPG`），失败只影响节目单，不影响直播画面。

## 回看 / 时移

回看是否可用取决于三件事，缺一不可：

1. 频道有 `catchup` 配置（`Catchup` bean：`type` / `source` / `days`）；
2. 节目单里有该节目的起止时间（`EpgData.start/end`）；
3. 源站真的支持（多数只支持 7 天内）。

`requestCatchup(data, startPositionMs)` 会按 `Catchup.type` 拼出回看 URL；`TimeshiftPlayback`（`player/`）负责在播放中做时移缓冲。**时移不是所有引擎都支持**，MPV 与 Exo 行为不同，见 [player-engines.md](player-engines.md)。

## P2P（TVBus）

`tvbus` 提供 P2P 直播加速，桥接类 `com.tvbus.engine.TVCore`（native 方法 + `Listener`）。播放地址走本地端口时，`PlayerManager` 会启动 `TVCore` 并把 `play(port)` 指向它。

这条链路依赖 `tvbus-release.aar` 与设备 ABI（`tvbus/build.gradle` 只编 `armeabi-v7a`）。在 64 位设备上会走 32 位兼容层，某些 TV 盒子直接不可用——这是上游现状，不是本分支引入的问题。

## 改 UI 时的注意点

- **频道列表可能是几百到几千条**：`LiveActivity` 用分组 + 懒加载；不要一次性把所有 `Channel` 塞进 RecyclerView。
- **换台是异步的**：`selectChannel` 之后画面不会立刻变，控制条要显示加载态；连续换台要能取消上一次请求。
- **节目单时间要按本地时区显示**，`EpgData` 内部是时间戳，别直接格式化字符串。
- **收藏频道与收藏点播共用 `Keep` 表**，但 `type` 不同；混用会导致收藏页出现"点播里混进频道"。
