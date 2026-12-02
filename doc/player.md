# PlayerManager 与引擎分发

`PlayerManager` 是播放的唯一门面。UI 只能通过它操作播放器，不要直接拿 `ExoPlayer` 或 `MPV` 的句柄。

## 职责

| 类别 | 方法 / 能力 |
|---|---|
| 生命周期 | `play` `pause` `stop` `release` `isPlaying` `isEmpty` |
| 媒体 | `getUrl` `getKey` `getMetadata` `getHeaders` `getPlaySpec` |
| 进度 | `getPosition` `getDuration` `seekTo` `setEnding` `getPositionTime` |
| 轨道 | `getCurrentTracks` `setTrack` `getAudioChannelCount` `haveTrack` |
| 字幕 | `setSub` `applySubtitleStyle` `getSubtitleContent` `setSubtitleContentEnabled` `setSecondarySubtitleSelection` |
| 解码 | `getDecoderMode` `setDecoderMode` `getSupportedDecoderModes` |
| 画质 | `setVideoSetting` `previewVideoSetting` `refreshVideoSetting` |
| 音效 | `setAudioSetting` `getAudioSettingBands` `setAudioPassThrough` |
| 弹幕 | `getDanmakus` `sendDanmaku` `setDanmakuConfig` `setDanmakuEnabled` |
| 倍速 | `setSpeed` `toggleSpeed` `startSpeedPress` / `endSpeedPress`（长按临时倍速） |
| 扩展 | `runMpvScript` `runExoCommand` `getDiscMenuController` `getTimeshift` |

`PlayerManager.Callback` 是给宿主的回调：状态、错误、轨道变化、首帧、结束。

## 引擎选择

`PlayerEngineFactory` 的规则很明确：

```java
resolve(spec):
  if (CMG 流 || smb:// || DRM 且 MPV 不支持) → EXO
  else if (设置选了 MPV && MPV 可用)          → MPV
  else                                        → EXO
```

- **MPV 不是默认**：`PlayerSetting.getEngine()` 默认 `ENGINE_EXO`，且 `RuntimeModule.MPV.isInstalled()` 为假时引擎数只有 1。
- **`smb://` 永远走 Exo**：MPV 没有 SMB 支持。
- **DRM**：`MpvDrmSupport.supports()` 不支持的 DRM 强制 Exo。
- **`needsRebuild()`**：引擎在同一路径下无法平滑切换音轨 / 输出时返回真，`matches()` 会因此不成立，触发重建。改播放设置时如果画面黑一下，通常就是这里。

`PlayerEngine` 是接口，Exo 与 MPV 各自实现；`Type` 只有 `EXO` / `MPV` 两个值。

## 起播链路

```
VodPlaybackController / LivePlaybackController
  → PlayerManager.start(PlaySpec, startPositionMs)
      → PlayerEngineFactory.create(spec, listener)   # 必要时换引擎
      → engine.setMediaItem(spec, startPositionMs)
      → engine.getPlayer().prepare(); play()
      → PlayerManager.Callback.onStateChanged(...)
```

`PlaySpec` 是一次播放的完整描述：`uri`、`headers`、`drm`、`subs`、`danmaku`、`startPosition`、`key`。所有 URL 变换（代理、header 注入、字幕挂载）都在 `player/media/MediaItemFactory` 完成。

## 轨道与字幕

- 音频 / 字幕 / 视频轨都通过 `Track` bean 表达（`player/track/TrackUtil`、`LangUtil` 做语言匹配与默认选择）。
- `Track` 会持久化到 Room（`TrackDao`），按 `key`（媒体唯一标识）记忆上次选择；`pendingTrackRestore` 负责在轨道就绪后恢复。
- 字幕来源：内嵌轨、外挂文件（`LocalSubtitleScanner`）、在线字幕（`SubtitleApi` + `Sub` 列表）、`addSubtitle()` 手动添加。
- 双字幕：`setSecondarySubtitleSelection`，只有部分引擎支持。

## 弹幕

- 弹幕源由 `DanmakuApi` / 爬虫 `danmaku(id, emit)` 提供，`LiveDanmaku` 处理直播弹幕。
- `Danmaku` bean 统一成时间轴 + 文本 + 样式；`DanmakuSetting` 控制透明度、字号、速度、显示区域。
- 弹幕渲染在 `PlaybackActivity` 的 overlay 层，不归引擎管。

## 画面比例与背景播放

- `PlayerSetting.getScale()`：0 适应 / 1 填充 / 2 裁剪，映射到 `RESIZE_MODE_FIT/FILL/ZOOM`。
- `PlayerSetting.getBackground()`：0 关闭 / 1 后台音频 / 2 画中画。切后台时 `PlaybackService` 保持前台服务，避免被系统杀。
- 画面比例是 `PlayerView` 的属性，不是引擎属性；换引擎后要重新应用。

## 改播放相关 UI 的边界

- **不要直接调 `ExoPlayer`**：所有操作走 `PlayerManager`，否则 MPV 下直接失效。
- **不要假设引擎是 Exo**：`getPlayer()` 返回的是 `androidx.media3.common.Player`，MPV 也实现了它，但部分 `COMMAND_*` 不可用，调用前用 `isCommandAvailable`。
- **不要在 `onStop` 里 `release()`**：播放服务还活着，释放会导致后台播放中断。释放只在 `PlaybackService.onDestroy` 或换引擎时。
- **换引擎会重建 `PlayerView` 绑定**：`bindPlayerView` 要在引擎创建后调用，UI 层不要缓存旧的 `PlayerView` 引用。
- **倍速长按有状态机**（`startSpeedPress` / `endSpeedPress`），遥控器长按与手机长按都走这里，别在 UI 里自己计时。
