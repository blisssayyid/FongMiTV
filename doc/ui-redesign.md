# UI 改造执行手册

目标：在不破坏播放能力、不增加同步负债的前提下，把界面改成**深色影院风**——黑底、大圆角卡片、几乎无彩色，观感参考 [Z影视 / TVBox-fashion-UI](https://github.com/zongchenghuan0318/TVBox-fashion-UI) 的“极简沉浸”：留白多、元素少、焦点安静。**只用上游已有的元素。**

明确不做：首屏 banner、顶部 tab 频道栏。这两个都需要新的编排数据，上游没有对应数据源，硬加就是空窗和糊图。

## 设计规范

所有色值、圆角、间距只从 `colors_cf.xml` / `dimens_cf.xml` 取，布局里不写裸十六进制。

| 类别 | 值 | 说明 |
|---|---|---|
| 背景 | `cf_bg #0B0C0F` | 比纯黑略亮一点，避免卡片边界消失 |
| 卡面/面板 | `cf_surface #14161A` | 控制条、对话框 |
| 分隔/描边 | `cf_outline #2C3038` | chips 未选中态 |
| 主文字 | `cf_text_primary #F3F4F6` | |
| 次文字 | `cf_text_secondary #9CA3AF` | 时间、元信息 |
| 强调 | `cf_accent #E6E8EB` | 近白，只用于选中文字与进度，不做大面积填充 |
| 卡片圆角 | 12dp | 海报、剧集卡 |
| 焦点 | 1.5dp 白描边 + 10% 白底 | 不用彩色填充，不用粗边框 |
| 条目圆角 | 10dp | 设置项、控制按钮、chip |
| 屏幕留白 | 32dp（TV）/ 12dp（手机） | |
| 字号 | 标题 22sp、正文 15sp、说明 13sp | TV 以 960×540 设计稿为准 |

## 已落地（2026-12-02）

| 批次 | 内容 | 涉及文件 |
|---|---|---|
| 1 | 深色 token + `Theme.Cf`。application 与 Splash 落地主题都切到 `Theme.Cf`，全 App 变深色，布局零改动 | `colors_cf.xml` `dimens_cf.xml` `themes_cf.xml`（两端）`AndroidManifest.xml` 1 行、两端 `styles.xml` 各 1 行（`postSplashScreenTheme`） |
| 2 | TV 卡片与首页：圆角 8→12dp、焦点描边 2dp、卡片文字 15/13sp、行标题 22sp、左右留白 32dp、筛选 chips 改胶囊 + 焦点填充 | `adapter_vod_rect.xml` `adapter_header.xml` `adapter_filter.xml` `fragment_type.xml` `activity_home.xml` `shape_vod_*` `shape_item_round_*` `styles.xml`（`Vod.Grid/Large/List`） |
| 3 | TV 详情与播放：选中态由黄改蓝、chip 与剧集按钮圆角 10dp、控制条圆角 16dp + 留白 32dp + 按钮间距 10dp | `color/text.xml` `shape_chip_*` `shape_item_*` `shape_controller.xml` `activity_vod.xml` `view_control_vod.xml` `view_control_vod_action.xml` `adapter_episode.xml` |
| 4 | TV 设置页：五个页面留白 32dp、条目字号 17sp | `activity_setting*.xml` |
| 5 | 手机端：海报卡圆角 12dp、名字栏 8dp、条目圆角 10dp、标题 13–15sp、首页留白 12dp | `shape_vod.xml` `shape_vod_name.xml` `shape_item.xml` `adapter_vod_rect.xml` `fragment_type.xml` |

**没有新增或修改任何 Java 文件。** 合并上游时这块不会产生业务冲突。

## 极简五条（对齐 Z影视 的观感）

1. **一屏只有一个视觉重点**：海报。标题不超过一行，不加底板、不加图标。
2. **焦点安静**：1.5dp 白描边 + 轻微提亮，不放大、不变色、不加阴影。
3. **不用彩色分区**：全站只有黑白灰，彩色只出现在进度条。
4. **留白优先**：宁可少放一行，也不要挤满一屏；行距 12dp、屏边 32dp。
5. **顶栏退场**：logo 40dp、时钟隐藏，导航信息只留站点名。

## 硬规则

1. **新资源一律 `cf_` 前缀。** 上游以后新增同名 color/dimen 会直接构建失败，比冲突更难查。
2. **颜色只用 `@color/cf_*` 或 `?attr/`。** 布局里出现 `#RRGGBB` 就算错。
3. **一次只动一个区块。** 同一批里既改卡片又改设置页，出问题无法定位。
4. **不碰 `VideoActivity`、`PlaybackActivity`、`PlayerManager`。** 这三个是上游一年改动最频繁的文件（97/37/46 次）。
5. **不新增数据驱动的结构。** 没有数据源的 banner、推荐位、频道页一律不做。

## 还能继续做的（同样不需要新数据）

- 首页第一行做成“大卡行”：同一条分类数据，把卡片尺寸放大，观感立刻更接近流媒体；
- 卡片焦点放大 1.05（`scaleX/scaleY` + `ViewOutlineProvider`，不要每帧重绘背景）；
- 详情页信息层级重排（标题 / 元信息 / 线路 / 剧集），布局复制后改；
- 播放进度条换 `LeanbackTimeBar` 的 drawable 着色，走强调蓝。

## 验收清单

每批改完至少跑一遍：

- [ ] `assembleLeanbackDebug` / `assembleMobileDebug` 通过
- [ ] TV：首页进得去、分类能切、海报能加载、遥控器能走完一屏
- [ ] TV：焦点描边不被卡片裁掉（`clipChildren=false` 已开）
- [ ] 详情：线路 / 剧集能切、能起播
- [ ] 播放：控制条能呼出、按钮间距不挤、进度条颜色正确
- [ ] 设置：五个子页能进能出，条目文字不被截断
- [ ] 手机：首页、详情、播放、设置四页在深色下无白块
- [ ] 截图对比改前 / 改后
- [ ] `git status` 只有预期文件；动过上游文件的登记到 [upstream-sync.md](upstream-sync.md)

## 与上游同步的节奏

- 每批 UI 改动完成后去 fork 的 `fongmi` 页面看一眼是否落后，或本地 `git fetch origin` 后看 `git log --oneline HEAD..origin/fongmi`；
- 上游有更新就立刻合并，不要攒到“UI 做完再说”；
- 合并后按 [upstream-sync.md](upstream-sync.md) 的验收清单跑一遍。

## 容易返工的地方

| 问题 | 原因 | 规避 |
|---|---|---|
| 焦点描边被裁 | 父容器 `clipChildren=true` | 保持 `false`，或给卡片留 2dp 外边距 |
| 列表卡顿 | 卡片圆角 + 阴影实时渲染 | 圆角走 `shapeAppearance`，阴影用静态 drawable |
| 主题改了没生效 | 布局写死颜色 | 全部改 `@color/cf_*` 或 `?attr/` |
| 播放页黑屏 | 改了容器层级 | 播放页只换控制条，不动 `PlayerView` 层级 |
| 同步冲突 | 直接改上游布局 | 一次只动一块，登记到定制登记表 |
