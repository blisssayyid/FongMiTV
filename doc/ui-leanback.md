# TV 端（leanback）页面与交互

TV 端的核心不是布局，是**焦点**。所有设计都围绕"遥控器五个方向键 + 确定 + 返回"。

## 页面地图

| 页面 | Activity | 布局 | 说明 |
|---|---|---|---|
| 首页 | `HomeActivity` | `activity_home.xml` | 顶部 toolbar（logo / 标题 / 时钟）+ 内容区 `TypeFragment` |
| 详情 / 选集 | `VodActivity` | `activity_vod.xml` | 海报、简介、线路、剧集网格 |
| 播放 | `VideoActivity` : `PlaybackActivity` | `activity_video.xml` | 全屏画面 + 信息面板 + 选集面板 |
| 直播 | `LiveActivity` | `activity_live.xml` | 分组、频道列表、节目单 |
| 搜索 | `SearchActivity` | `activity_search.xml` | 虚拟键盘 + 搜索词 + 结果 |
| 收藏 | `KeepActivity` | `activity_keep.xml` | 点播 / 直播收藏 |
| 采集 | `CollectActivity` | `activity_collect.xml` | 站点采集入口 |
| 文件 | `FileActivity` | `activity_file.xml` | 本地 / SMB / 网盘浏览 |
| 设置 | `SettingActivity` | `activity_setting.xml` | 分类入口 |
| 播放设置 | `SettingPlayerActivity` | `activity_setting_player.xml` | 引擎、解码、画面 |
| 输出设置 | `SettingOutputActivity` | `activity_setting_output.xml` | 渲染、直通、HDR |
| 预加载 | `SettingPreloadActivity` | `activity_setting_preload.xml` | 缓存与线程 |
| 弹幕设置 | `SettingDanmakuActivity` | `activity_setting_danmaku.xml` | 样式与密度 |
| 模块 | `ModuleActivity` | `activity_module.xml` | 运行时 APK 安装 / 更新 |
| 投屏 | `CastActivity` | `activity_cast.xml` | 接收 DLNA |

首页内容区是 `TypeFragment`：左侧站点 / 分类，右侧海报网格；筛选器用 `FilterPresenter`。底部的"设置 / 直播"入口在 toolbar，不在底栏。

## 焦点模型

| 控件 | 作用 |
|---|---|
| `CustomRecyclerView` | 统一 `onKeyDown`、焦点搜索、滚动边界；替代原生 RecyclerView 的默认行为 |
| `CustomSelector` | 焦点框（缩放 / 描边 / 阴影），所有卡片共用 |
| `CustomRowPresenter` | Leanback 行布局，保证行高与对齐 |
| `CustomVerticalGridView` | 纵向网格，带焦点记忆 |
| `CustomHorizontalScrollView` / `CustomLeftRightLayout` / `CustomUpDownView` | 横向滚动与左右 / 上下分区导航 |
| `CustomTabLayout` / `CustomTitleView` / `CustomTypeView` | 顶部 tab、标题、分类栏 |
| `CustomKeyboard` / `CustomEditText` | 遥控器虚拟键盘与输入框 |
| `VodInput` / `SeekInput` / `LiveInput` | 播放页 / 直播页的按键映射（快进、换台、数字键） |

规则：

- **焦点丢失是 TV 端第一大 bug**。任何 `View.GONE` 都可能让焦点悬空，需要在父容器上 `requestFocus()` 兜底。
- **不要给列表项加 `clickable=false`**：会导致整行无法获得焦点。
- **滚动与焦点要分开处理**：`scrollToPosition` 不会移动焦点，`requestFocus` 不会滚动；两者都要显式调用。
- **返回键**：`BaseActivity` 统一走 `onBackInvoked()`，页面自定义返回逻辑要覆盖它，不要直接 `finish()`。

## 播放页结构（`activity_video.xml`）

```
progressLayout
└─ video
    ├─ player（PlayerView / MPV Surface）
    ├─ widget（view_widget_vod.xml：标题、进度、按钮层）
    └─ control（view_control_vod.xml：控制条）
         └─ progress（进度条）
详情面板（右侧 / 底部，按需显示）
├─ name / remark
├─ row1：site / year / area / type
├─ director / actor
├─ row2：content / keep / change
└─ scroll：flag / quality / episode / array / part / quick
```

`view_control_vod_action.xml` 是控制条的按钮组（播放、上一集、下一集、音轨、字幕、倍速、画面比例、设置）。`view_widget_vod.xml` 是信息层（标题、当前集、时间）。

**详情面板与播放画面是同一个 Activity**，面板显示时画面缩小或加暗；这不是两个页面，改布局时不要拆成新 Activity。

## 常见的 TV 适配点

- **overscan**：部分电视边缘会被裁掉，`BaseActivity.setPadding()` 处理刘海，但 overscan 需要页面自己留边距。
- **分辨率**：设计稿 960×540，实际 1080p / 4K 由 AndroidAutoSize 换算，不要写 `px`。
- **低端盒子**：动画、模糊、大图要克制；`RecyclerView` 的 `itemAnimator` 建议关掉。
- **遥控器长按**：快进 / 倍速都依赖 `onKeyLongPress`，自定义控件要转发 `KeyEvent`，不要吞掉。
- **语音搜索**：`RECORD_AUDIO` 只在 leanback manifest 声明，搜索页的麦克风入口不要放到 mobile。
