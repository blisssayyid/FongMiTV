# 播放控制层

播放页的视觉重心是控制层。这块两个 flavor 都改，但结构不同：TV 是"信息 + 按钮条 + 面板"，手机是"浮层 + 手势提示"。

## 布局组成

| 文件 | 归属 | 内容 |
|---|---|---|
| `activity_video.xml` | leanback | `progressLayout` → `video`（player / widget / control / progress）+ 详情面板 |
| `activity_video.xml` | mobile | 全屏 `PlayerView` + 控制浮层 + 手势回调区 |
| `view_control_vod.xml` | 两 flavor 各一份 | 点播控制条：播放 / 上一集 / 下一集 / 进度 / 时间 / 按钮组 |
| `view_control_vod_action.xml` | 两 flavor | 按钮组：音轨、字幕、倍速、比例、设置、详情 |
| `view_control_live.xml` / `_action.xml` | 两 flavor | 直播控制条：频道、线路、节目单、时移 |
| `view_widget_vod.xml` / `view_widget_live.xml` | 两 flavor | 信息层：标题、当前集、状态 |
| `view_control_right.xml` | mobile | 右侧快捷按钮 |
| `view_progress.xml` | leanback | 加载 / 缓冲指示 |
| `exo_player_seek_view.xml` | leanback | 可聚焦进度条（带时间预览） |

`ProgressLayout`（`ui/custom`）是通用状态容器：`showProgress()` / `showEmpty()` / `showContent()`，首页与播放页都用它，不要在页面里另写一套 loading。

## 自定义控件

| 控件 | 作用 |
|---|---|
| `PlaybackButtonsView` | 动态按钮组：读取设置与 MPV 脚本，生成播放器按钮；监听偏好变化自动刷新 |
| `DialogActionView` | 面板里的动作按钮（带焦点态） |
| `PlaybackContentRecyclerView` | 选集 / 线路面板里的列表 |
| `ProgressLayout` | 加载 / 空态 / 内容三态 |
| `LeanbackTimeBar` | TV 进度条（焦点 + 时间预览） |
| `SeekInput` / `VodInput` | 遥控器按键映射：左右快进、长按倍速、菜单键呼出面板 |
| `CustomMovement` | 手机端手势识别（单击 / 拖动 / 长按） |

`PlaybackButtonsView` 是"按钮由数据驱动"的例子：`updateVisibility(manager)` 根据当前是否有音轨、字幕、弹幕、章节、版本、MPV 脚本决定显示哪些按钮。加新按钮就加一项，不要写死一排在布局里。

## 面板与弹窗

播放页的面板分两类：

**内嵌 Panel**（作为控制层的一部分，TV 与手机容器不同）

| 面板 | 内容 |
|---|---|
| `PlaybackContentPanel` | 选集 / 线路 / 清晰度 |
| `AudioSettingPanel` | 音效预设与均衡器 |
| `VideoSettingPanel` | 画质预设与参数 |
| `SubtitleSettingPanel` / `SubtitleOffsetPanel` | 字幕样式与偏移 |
| `DanmakuSettingPanel` | 弹幕样式与密度 |
| `SpeedSettingPanel` | 倍速 |
| `MotionSettingPanel` | 运动补偿 |
| `PlaybackButtonsPanel` | 按钮管理 |

**Dialog**（独立弹层）

`PlaybackDialog`（壳）、`PlaybackContentDialog`、`TrackDialog`、`SubtitleSearchDialog`、`DanmakuDialog` / `DanmakuSearchDialog`、`ChapterDialog`、`EditionDialog`、`ParseDialog`、`PlayerEngineDialog`、`DecoderSettingDialog`、`BufferDialog`。

改样式时：Panel 改 `view_*.xml`，Dialog 改 `dialog_*.xml`，两边不要混。

## 交互规则

**TV**

- 单击确定：显示 / 隐藏控制条；
- 左右：快退 / 快进 10 秒（`Constant.INTERVAL_SEEK`）；
- 上下：呼出选集 / 频道，或调节（按页面）；
- 长按左右：连续快进；
- 菜单键：详情面板；
- 5 秒无操作自动隐藏（`Constant.INTERVAL_HIDE`）。

**手机**

- 单击：显示 / 隐藏；
- 横向拖动：快进 / 快退（松手生效，带目标时间提示）；
- 左侧竖拖：亮度；右侧竖拖：音量；
- 双指：缩放画面；
- 长按：倍速。

两端的"隐藏控制条后焦点去哪"必须显式处理：TV 隐藏时把焦点还给 `player`，否则遥控器会失灵。

## 改这块的建议

1. **先改 `view_control_vod_action.xml` 的按钮排布**，成本最低、观感提升最大；`PlaybackButtonsView` 只负责显隐，不管位置。
2. **进度条是两套实现**：TV 用 `LeanbackTimeBar` / `exo_player_seek_view`，手机用 Material `Slider`。想统一，得分别改，不要指望一个自定义 View 通吃。
3. **面板背景与圆角**统一走 `PlaybackDialog*` 系列 style，改一处即可影响所有面板。
4. **不要动 `PlaybackActivity` 的事件分发**（`onKeyDown` / `dispatchKeyEvent`），它同时服务两端；要加按键就在 `VodInput` / `SeekInput` 里加。
5. 控制条上的"更多"入口已经承载了大部分功能，新增功能优先塞进面板，而不是继续加按钮。
