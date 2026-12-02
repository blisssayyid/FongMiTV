# 播放服务与 MediaSession

`PlaybackService` 是整个播放体系的生命周期宿主：**播放器不属于 Activity，属于 Service**。Activity 退出、切后台、画中画都不应该中断播放。

## 结构

```
PlaybackService : MediaLibraryService
├─ PlayerManager                # 真正的播放器门面
├─ SessionPlayer                # 把 PlayerManager 的 Player 包成 Media3 Player
├─ MediaLibrarySession          # 系统媒体会话（通知、锁屏、车机、外接屏）
├─ BrowseLibrary                # 给系统媒体浏览器的内容树
├─ LiveMetadata                 # 直播频道 / 节目元数据
├─ MediaClients                 # 已连接控制器管理
└─ NavigationBinding            # 当前"谁在驱动播放"（Activity）
```

`PlaybackService` 同时实现 `PlayerManager.Callback`（接收播放事件）和 `MediaLibrarySession.Callback`（响应系统指令）。

## 绑定与所有权

- `claimBinding(owner, onReplaced)`：Activity 声明"我现在是播放宿主"。换宿主时旧的会收到 `onReplaced()`，用来释放自己的 UI 监听。
- `releaseBinding(owner)`：Activity 销毁时释放；如果它已不是当前宿主，返回 `false`。
- 同一时刻只有一个 `NavigationBinding`，避免两个页面同时改播放状态。
- `PlaybackServiceConnection` 封装 `bindService` + `MediaController` 连接，Activity 通过它拿 `PlayerManager`。

`PlaybackActivity` 在 `onStart` claim、`onStop` release；`HomeActivity` 不 claim，只观察。

## 通知与系统控件

`setupNotification()` 用 `DefaultMediaNotificationProvider`，按钮由 `updateMediaButtons()` 动态组装：

| 按钮 | 条件 |
|---|---|
| 停止 | 恒有 |
| 循环模式 | 恒有，图标随 `isRepeatOne()` 变 |
| 收藏 | 当前有可收藏对象时 |
| 倍速 | 可远程设置倍速时（点播且非直播频道） |

`CommandButton` 走 `SessionCommand`（`COMMAND_REPEAT` / `COMMAND_KEEP` / `COMMAND_SPEED`），由 `onCustomCommand` 处理。

## 元数据

`MediaMetadata` 由播放控制器写入：

- 点播：`VodPlaybackController.publishActivePlaybackMetadata()`，标题、剧集、封面；
- 直播：`LiveMetadata` / `publishPlaybackMetadata(EpgData)`，频道名 + 当前节目。

`ArtworkBitmapLoader` 负责封面加载，避免大图 OOM。Android Auto 依赖 `res/xml/automotive_app_desc.xml` 与 `MediaLibraryService` 声明，改 manifest 时别丢。

## 后台与画中画

- 前台服务类型 `mediaPlayback`，manifest 已声明；Android 14+ 必须保持前台，否则会被杀。
- `PlayerSetting.getBackground()`：1 = 后台音频，2 = 画中画（mobile 有 `supportsPictureInPicture`）。
- 后台播放时 `PlaybackService` 不释放 `PlayerManager`；`HomeActivity.releaseResources()` 会先判断 `PlaybackService.isRunning()`。

## 与爬虫 / 服务的耦合点

- `Server.get().setService(this)`：本地 HTTP 服务拿到播放服务引用，`/remote`、`/action` 才能控制播放。
- `BrowsePlayback`：系统媒体浏览器点播时的播放桥，和 `VodPlaybackController` 共享 `VodHistoryPolicy`，但走的是 MediaItem 参数而不是 Activity。
- `LiveMetadata` 会在频道切换时更新通知与车机显示。

## 常见问题

| 现象 | 原因 |
|---|---|
| 退出播放页音乐还在放 | 正常，Service 还活着；要停就 `stop()` 或退出应用 |
| 通知栏没有封面 | `MediaMetadata` 未设置 artwork，或图片加载失败 |
| 车机显示"无内容" | `BrowseLibrary` 树为空：配置未加载 / 权限缺失 |
| 两个页面互相抢播放 | 没有正确 `claimBinding` / `releaseBinding` |
| 后台一会儿就被杀 | 前台服务未启动或被系统限制（省电策略） |

## 改 UI 的边界

播放页可以自由改布局与控制条，但**不要自己 new Player、不要绕开 Service 直接播放**。一旦绕开，通知、后台、画中画、车机、投屏全部失效，而且很难查。
