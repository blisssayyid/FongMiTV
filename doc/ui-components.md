# 自定义控件清单

`ui/custom` 是没有统一基类的"工具箱"，按用途分四类。改造时优先复用，不要新建相似控件。

## 共用（`app/src/main/.../ui/custom`）

| 控件 | 用途 | 备注 |
|---|---|---|
| `CustomRecyclerView` | 通用焦点列表（TV 也用） | 统一 `onKeyDown`、边界滚动 |
| `ProgressLayout` | 加载 / 空态 / 内容三态 | `showProgress/showEmpty/showContent` |
| `CustomWallView` | 壁纸层（图片 / GIF / 视频 + 取色） | 在 `BaseActivity.setContentView` 自动插入 |
| `PlaybackButtonsView` | 播放器按钮组（数据驱动） | 监听偏好变化刷新 |
| `PlaybackContentRecyclerView` | 选集 / 线路列表 | 带焦点与选中态 |
| `DialogActionView` | 面板动作按钮 | 焦点 / 选中样式统一 |
| `SpaceItemDecoration` | 列表间距 | TV 网格常用 |
| `BaseInput` | 输入框基类 | 统一 IME 与清空按钮 |
| `CustomMovement` | 手机手势识别 | 单击 / 拖动 / 长按 |
| `BrowserWebView` / `BrowserScripts` / `WebViewRules` / `WebViewClicker` / `WebViewCloudflare` / `WebViewCookies` | 网页嗅探与反爬 | 解析链路专用，改动风险高 |
| `ParseWebView` | 解析用 WebView | 与 `ParseDialog` 配合 |

## TV 专属（`leanback/.../ui/custom`）

| 控件 | 用途 |
|---|---|
| `CustomSelector` | 焦点框（缩放 / 描边 / 阴影），所有卡片共用 |
| `CustomRowPresenter` | Leanback 行布局，统一行高与对齐 |
| `CustomVerticalGridView` | 纵向网格，自带焦点记忆 |
| `CustomHorizontalScrollView` | 横向滚动容器（分类栏） |
| `CustomLeftRightLayout` / `CustomUpDownView` | 左右 / 上下分区导航 |
| `CustomTabLayout` | 顶部 tab（分类 / 设置分类） |
| `CustomTitleView` / `CustomTypeView` | 标题栏、分类栏 |
| `CustomSearchView` | 搜索页输入 + 建议 |
| `CustomKeyboard` + `CustomEditText` | 遥控器虚拟键盘 |
| `CustomLiveListView` | 直播频道列表（分组 + 台标） |
| `CustomMic` | 语音输入按钮 |
| `CustomViewPager` | 横向分页（详情 / 选集） |
| `LeanbackTimeBar` | 进度条（焦点 + 时间预览） |
| `VodInput` / `SeekInput` / `LiveInput` | 按键映射（点播 / 进度 / 直播） |
| `CustomScroller` / `CustomTextListener` | 滚动与文本变化辅助 |

## 手机专属（`mobile/.../ui/custom`）

| 控件 | 用途 |
|---|---|
| `TouchInput` | 手势识别核心（单击 / 拖动 / 长按 / 区域判定） |
| `PinchScale` / `PinchScaleFeedback` | 双指缩放画面 + 提示 |
| `TapSeekFeedback` | 快进 / 快退的浮动提示 |
| `CustomFabBehavior` | 悬浮按钮随滚动隐藏 |
| `CustomViewPager` / `CustomScroller` / `CustomTextListener` | 与 TV 同名但实现不同 |
| `FragmentStateManager` | 首页 7 个 fragment 的显示 / 返回栈 |

## 复用判断

- **要"焦点 + 缩放"** → `CustomSelector`，不要自己写 `StateListAnimator`。
- **要"列表 + 焦点 + 边界"** → `CustomRecyclerView` / `CustomVerticalGridView`。
- **要"加载 / 空 / 内容"** → `ProgressLayout`。
- **要"面板按钮"** → `DialogActionView` + `PlaybackDialogAction` style。
- **要"手势"** → 手机用 `TouchInput`，TV 用 `VodInput` / `SeekInput`，不要混。

## 新增控件的规则

1. 放对应 flavor 的 `ui/custom`，类名以 `Cf` 开头（本分支定制）；
2. 只做一件事，不继承上游的具体控件（继承 `FrameLayout` / `LinearLayout` 更安全）；
3. 焦点行为在控件内部处理完，不要把 `onKeyDown` 散落到 Activity；
4. 新增控件要在本文件补一行，否则半年后没人知道它是干什么的。
