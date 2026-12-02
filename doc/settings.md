# 偏好项字典

所有偏好都在 `catvod` 的 `Prefers`（SharedPreferences 封装）里，由 `setting/` 下的类统一读写。**改 UI 时取值一律走这些静态方法，不要自己 `getSharedPreferences`**，否则默认值与范围校验会对不上。

约定：默认值来自 `Prefers.getXxx(key, default)`；下表"默认"列写的是代码里的兜底值。

## 通用（`Setting`）

| key | 默认 | 含义 |
|---|---|---|
| `doh` | 空 | DoH 地址（JSON），启动时注入 `OkHttp.dns()` |
| `ua` | 空 | 全局 User-Agent，爬虫与 WebView 共用 |
| `keyword` | 空 | 首页搜索框的占位 / 初始词 |
| `hot` | 空 | 热搜地址 |
| `wall` | 1 | 壁纸索引（0 自定义，1~4 内置） |
| `wall_type` | 0 | 0 图片、1 GIF、2 视频 |
| `theme_color` | -1 | -1 跟随系统、0 跟随壁纸、其它为 ARGB |
| `wall_color` | 0 | 壁纸取色结果，`CustomWallView` 写入 |
| `site_mode` | 0 | 站点列表模式（0 单列 / 1 双列） |
| `sync_mode` | 0 | 设备同步模式（0 双向 / 1 接收 / 2 发送） |
| `incognito` | false | 无痕模式 |
| `update` | true | 启动检查应用更新 |
| `adblock` | true | 广告过滤 |
| `zhuyin` | false | 注音搜索（台湾用户） |

## 播放器（`PlayerSetting`）

| key | 默认 | 含义 |
|---|---|---|
| `player_engine` | 0 | 0 Exo、1 MPV（MPV 未安装时上限为 0） |
| `player_debug` | false | 播放调试日志 |
| `size` | 2 | 画面尺寸档位（0~3） |
| `scale` | 0 | 0 适应、1 填充、2 裁剪 |
| `background` | 2 | 0 关闭、1 后台音频、2 画中画 |
| `buffer` | 0 | 缓冲秒数（1~10） |
| `decode_exo_audio_mode` / `decode_exo_video_mode` | AUTO | Exo 解码模式 |
| `decode_mpv_video_mode` | AUTO | MPV 解码模式（不支持 SOFTWARE） |

## 输出（`OutputSetting`）

| key | 默认 | 含义 |
|---|---|---|
| `output_render` | 0 | 0 Surface、1 Texture |
| `output_tunnel` | false | tunneling（仅 Exo） |
| `output_audio_pass_through` | true | 音频直通 |
| `output_dolby_vision_policy` | AUTO | 杜比视界输出策略 |
| `output_motion` | 0 | 运动补偿 / 插帧档位 |
| `output_mpv_gpu_next` | false | MPV `gpu-next` 渲染 |
| `output_mpv_vulkan` | false | MPV Vulkan |
| `output_prefer_aac` | false | 优先 AAC 编码 |

注意 `PlayerSetting.putEngine()` 在"Exo + tunneling"组合下会把渲染强制回 Surface。

## 预加载（`PreloadSetting`）

| key | 默认 | 含义 |
|---|---|---|
| `preload` | false | 开启预加载 |
| `preload_next_episode` | false | 预加载下一集 |
| `preload_decoder_prewarming` | true | 解码器预热 |
| `preload_threads` | 最小值 | 并发线程数 |
| `preload_size` | 最小 MB | 缓存大小上限 |
| `preload_time` | 最大秒数 | 预加载时长 |

## 倍速（`SpeedSetting`）

| key | 默认 | 含义 |
|---|---|---|
| `speed` | 1.0 | 常规倍速 |
| `speed_long_press` | 同 `speed` | 长按临时倍速 |
| `speed_skip_silence` | false | 跳过静音段 |

## 字幕（`SubtitleSetting`）

| key | 默认 | 含义 |
|---|---|---|
| `subtitle_style` | 0 | 0 原始、1 自定义 |
| `subtitle_scale` / `subtitle_position` | 代码默认 | 字号与纵向位置 |
| `subtitle_foreground_color` / `subtitle_background_color` | 代码默认 | 前景 / 背景色 |
| `subtitle_edge_type` / `subtitle_edge_color` / `subtitle_edge_width` / `subtitle_shadow` | 代码默认 | 描边与阴影 |
| `subtitle_font` | 空 | 外挂字体路径（`ExternalFont`） |
| `subtitle_secondary_track` / `subtitle_secondary_position` | 代码默认 | 第二字幕 |
| `subtitle_search_token` | 空 | 在线字幕（Assrt）Token |

## 弹幕（`DanmakuSetting`）

分为几组，键名都以 `danmaku_` 开头：

- 开关：`danmaku_load`（自动加载）、`danmaku_auto`（自动开启）、`danmaku_show`（默认 true）、`danmaku_spider_first`（爬虫优先）；
- 源：`danmaku_api_url`；
- 样式：`danmaku_text_scale`、`danmaku_transparency`、`danmaku_text_bold`、`danmaku_font`、`danmaku_style_mode`（描边 / 阴影）、`danmaku_color_mode`、`danmaku_stroke_width_multiplier`；
- 布局：`danmaku_duration`（滚动 8s）、`danmaku_fixed_duration`（固定 5s）、`danmaku_max_on_screen`（150）、`danmaku_scroll_area_ratio`、`danmaku_max_scroll_lines`、`danmaku_max_top_lines`、`danmaku_max_bottom_lines`、`danmaku_line_spacing`、`danmaku_scroll_gap_ratio`；
- 类型过滤：`danmaku_show_scroll` / `_top` / `_bottom` / `_reverse` / `_positioned` / `_subtitle` / `_special`；
- 投屏：`danmaku_projection_offset_x` / `_y` / `_transparency`。

## 音效与画质

`AudioSetting`：`audio_enabled`、`audio_preset`、`audio_stability`、`audio_dialogue`、`audio_boost`、`audio_preamp`、`audio_loudness`、`audio_center_gain`、`audio_balance`、`audio_channel_mode`。

`VideoSetting`：`video_enabled`、`video_preset`、`video_saturation`、`video_contrast`、`video_brightness`、`video_sharpness`、`video_shadow`、`video_gamma`、`video_hue`、`video_temperature`。

两者都只在对应引擎能力可用时显示（`canSetAudioSetting()` / `canSetVideoSetting()`）。

## 直播（`LiveSetting`）

| key | 默认 | 含义 |
|---|---|---|
| `boot_live` | false | 开机自启直达直播 |
| `across` | true | 跨分组换台 |
| `change` | true | 自动换线路 |
| `invert` | false | 上下键反向 |
| `scale_live` | 跟随 `scale` | 直播画面比例 |

## 加新偏好的规则

1. 在对应 `XxxSetting` 里加 `get/put`，带默认值与 `Math.clamp` 范围校验；
2. 设置页只调这两个方法，不直接碰 `Prefers`；
3. 需要重启生效的，明确写进 UI 文案（现有偏好多数是即时读取，不需要重启）；
4. 不要复用上游已有的 key 去存不同语义，同步时会和上游默认值打架。
