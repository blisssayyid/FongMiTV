# 播放引擎：Exo 与 MPV

两套引擎都实现 `PlayerEngine`，对上层暴露同一个 `Player`。差异集中在**解码、直通、渲染、扩展能力**。

## 能力对照

| 能力 | Exo（`player/exo`） | MPV（`player/mpv`） |
|---|---|---|
| 默认引擎 | 是 | 否，需安装 MPV 运行时并在设置里选中 |
| 流媒体 | HLS / DASH / SmoothStreaming / RTMP / CMG | 主要靠 FFmpeg，HLS 可用，DASH 支持弱 |
| SMB | 支持（`smb://` 强制 Exo） | 不支持 |
| DRM | 支持 Widevine 等 | 仅 `MpvDrmSupport` 白名单内的 |
| 音频直通 | `setAudioPassThrough` | 有独立配置项 |
| tunneling | `setTunnelingEnabled`（需 Surface 渲染） | 无 |
| 杜比视界 | `setDolbyVisionOutputPolicy` | 依赖 MPV 渲染链 |
| 字幕 | `ExoSubtitleController`，支持内嵌 / 外挂 / 双字幕 | libass 渲染，样式更接近播放器习惯 |
| 画质增强 | `ExoVideoEffectController`（锐度、插帧 `FfmpegMotionInterpolationController`） | `MpvVideoEffectController` + FFmpeg filter |
| 音频增强 | `ExoAudioEffectController`（均衡器） | `MpvAudioEffectFilter` |
| 脚本 / 命令 | `ExoCommand`（受限的指令集） | `MpvScripts` + `MpvScriptSession`（Lua 脚本、按键绑定） |
| 蓝光菜单 | 无 | `DiscMenuController`（BD-J 运行时） |
| 预加载 | `ExoDiskPreload`（磁盘缓存预载） | 引擎级 `preload()` |
| 时移 | `TimeshiftPlayback` | 同左，底层实现不同 |

## Exo 侧

- `ExoPlayerEngine`：持有 `ExoPlayer`，负责 `MediaSource` 构建、错误映射（`ExoErrorMessageProvider`）、轨道恢复。
- `ExoMediaSourceFactory`：按 URL 选 `MediaSource`（HLS / DASH / SS / 普通），注入 header、DRM、缓存。
- `ExoCommand`：一套自定义播放指令（类似 mpv 的 `--o` 参数），`ExoCommand.Result` 表示执行结果；`runExoCommand()` 从 `PlayerManager` 暴露。指令集有限，别把它当万能脚本。
- `ExoDiskPreload`：把下一集的关键片段写入磁盘缓存，切集时秒开；受 `PreloadSetting` 控制。
- `ExoUtil`：`RESIZE_MODE`、`DecoderMode` 等常量与工具。
- 直通与 tunneling 是**互斥的渲染路径**：开 tunneling 时若引擎是 Exo，`PlayerSetting.putEngine()` 会把渲染强制回 `RENDER_SURFACE`。

## MPV 侧

- `MpvPlayerEngine`：通过 `androidx.media3.mpvplayer` 适配层把 MPV 包成 `Player`；`MpvUtil.loadRuntime()` 负责装载 `libplayer.so`（由 MPV 运行时 APK 提供）。
- `MpvConfigFile`：生成 / 读取 `mpv.conf`，设置页的"MPV 配置"就是编辑它。
- `MpvScripts` / `MpvScriptSession`：管理与执行 Lua 脚本，支持启动脚本与按键绑定（`getMpvScriptBindings()`）。
- `MpvVideoEffectController` / `MpvAudioEffectFilter`：把画质 / 音效预设翻译成 FFmpeg filter。
- 蓝光：`DiscMenuController` 只在 MPV + BD-J 运行时都可用时非空（`isDiscMenuAvailable()`）。

MPV 的可用性判断是 `MpvPlayerEngine.isAvailable()`：运行时已安装 + 库能加载。**没装运行时不要显示 MPV 选项**，否则用户选了会静默回退。

## 切换引擎

`PlayerManager.setEngine(target)` 会：

1. 保存当前进度、轨道、字幕选择；
2. `release()` 旧引擎；
3. 用 `PlayerEngineFactory.create()` 建新引擎；
4. 恢复进度与轨道，重新 `bindPlayerView`。

`needsRebuild()` 为真时（例如某些解码模式或渲染路径不支持热切换），即使 `target` 与当前相同也会重建。UI 上表现为短暂黑屏，属于预期。

## 排错顺序

| 现象 | 先看 |
|---|---|
| 只有声音没画面 | 渲染模式（Surface / Texture）、tunneling、HDR 策略 |
| 花屏 / 绿屏 | 硬解兼容性 → 切 `DecoderMode` 到 `SOFTWARE` 或换 MPV |
| 4K 卡顿 | 硬解是否生效、tunneling、MPV 的 `hwdec` |
| 直通无声 | 音频直通开关、功放支持、`AudioSetting` |
| 字幕乱码 | 字体 / 编码（`AndroidFontConfig`、`ExternalFont`） |
| 切集黑屏后回首页 | 引擎重建失败，看 `PlaybackLog` |

`PlaybackLog` 与 `PlayerSetting.isDebug()` 是主要观测手段；`getPlaybackLog()` 返回的 JSON 会带引擎、URL 类型、错误码，反馈问题时让用户导出这个。
