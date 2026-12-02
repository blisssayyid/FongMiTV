# UI 分层与两套变体

## 目录切分

```
app/src/
├─ main/        共用：PlaybackActivity、WebActivity、CrashActivity、全部 setting/player/api/db
├─ leanback/    TV：遥控器、焦点、960×540、无触摸手势
└─ mobile/      手机 / 平板：底部导航、手势、画中画、扫码
```

flavor 目录里是**完整的 Java 源 + res + manifest 片段**，不是简单的资源覆盖。同名类（如 `HomeActivity`、`VideoActivity`、`BaseActivity`）在两个 flavor 各有一份，编译时只取其一。

判断一个类该放哪：

| 放 `main` | 放 flavor |
|---|---|
| 两端逻辑一致（播放、配置、数据库、服务） | 页面结构差异大（首页、播放页、设置页） |
| 只是 UI 细节不同（用资源区分） | 需要不同的基类 / 生命周期 / 输入模型 |
| 被两端共同引用 | 只被单端引用 |

`PlaybackActivity` 是例外：它在 `main` 里，两个 flavor 的 `VideoActivity` 都继承它，只在子类里加自己的面板与手势。

## 基类

| 基类 | 作用 |
|---|---|
| `BaseActivity` | `enableEdgeToEdge()`、动态取色、`EventBus.register`、返回键回调、`CustomWallView` 背景、刘海 padding |
| `BaseFragment` | ViewBinding 生命周期、懒加载、EventBus |
| `BaseBottomSheetDialog` | BottomSheet 高度 / 键盘 inset / 返回键分发 |
| `BaseSideSheetDialog` | 侧边抽屉（TV 设置页常用） |
| `BaseAlertDialog` | 确认框、单输入框 |
| `BaseDiffAdapter` / `BaseItemCallback` | `DiffUtil` 列表基类 |
| `BaseVodHolder` / `BaseEpisodeHolder` | 列表项绑定基类 |

`BaseActivity.setContentView()` 会自动在最底层插入 `CustomWallView`（`customWall()` 返回 false 可关闭）。**改页面背景不要直接设 `windowBackground`**，先把壁纸层关掉或换成自己的实现，否则会盖住壁纸。

## 三种列表写法

上游混用了三套，改的时候按页面现状走，别强行统一：

1. **RecyclerView + Adapter + Holder**（mobile 主流）：`VodAdapter` + `VodRectHolder` 等；
2. **Leanback Presenter**（TV 主流）：`ArrayObjectAdapter` + `Presenter` + `PresenterSelector`，如 `VodPresenter` / `TypeAdapter`；
3. **手写 Grid**（个别页面）：`CustomVerticalGridView` + 自定义 layout manager。

TV 端列表的焦点、滚动、`RowPresenter` 对齐都依赖 Leanback 那套，替换成 RecyclerView 要自己补焦点记忆与 `setOnKeyListener`，成本比看起来高。

## 弹窗体系

`ui/dialog` 下类很多，但只有四种形态：

| 形态 | 基类 | 例子 |
|---|---|---|
| 底部弹层 | `BaseBottomSheetDialog` | `PlaybackContentDialog`、`SpeedSettingDialog` |
| 侧边抽屉 | `BaseSideSheetDialog` | TV 的设置面板 |
| 确认 / 输入 | `BaseAlertDialog` | `PassDialog`、`SiteDialog` |
| 全屏 WebView | `DialogFragment` + `ParseWebView` | `ParseDialog`、`CloudflareDialog` |

播放页的"面板"（`XxxPanel`）不是 Dialog，而是塞进控制层里的 View，复用于手机与 TV 的不同容器。改样式时 `Panel` 与 `Dialog` 要分别改。

## 主题刷新

`RefreshEvent.theme()` → `HomeActivity.recreate()`。这条链路会重建所有页面，**代价高**：

- `CustomWallView` 取色完成后如果主题是"跟随壁纸"，会触发一次 `recreate()`；
- 不要在 `recreate()` 后立刻再发主题事件，会循环；
- 动态取色本身由 `DynamicColors.applyToActivityIfAvailable()` 在 `BaseActivity.onCreate` 完成，改主题只需改 `Setting` 的键值，不需要改 style。

## 改 UI 时的结构性约束

- **一个页面一个 Activity**：上游没有单 Activity + Navigation 的架构，不要为了"现代"去重构路由，同步会崩。
- **ViewBinding 是默认**：新页面用 ViewBinding，不要 `findViewById`。
- **不要跨 flavor 引用类**：`main` 里不能 import `leanback` / `mobile` 的类，编译会失败；需要共用就抽到 `main`。
- **资源同名覆盖要小心**：flavor 里的 `colors.xml` 会覆盖 `main`，改颜色先确认改的是哪一份。
