# UI 改造执行手册

目标不是"换一套皮"，而是**在不破坏播放能力、不增加同步负债的前提下，把首页、详情、播放、设置四个高频页面重做一遍**。

## 验收标准

每批改动都要满足：

- 功能零回退：能浏览、能搜、能播、能换源、能直播、能进设置；
- 焦点零丢失：遥控器从上到下、从左到右走一遍，不出现"卡住 / 跳走 / 回不来"；
- 同步可合并：`git merge origin/fongmi` 不产生业务代码冲突（README 除外）；
- 性能可接受：首页冷启动 < 2s，列表滚动无明显掉帧（低端盒子）；
- 视觉一致：颜色、圆角、间距、字号来自同一套 token，不出现"这个页面 8dp、那个 12dp"。

## 改造顺序

从"影响面小、观感提升大"开始，不要一上来重写首页。

| 批次 | 内容 | 新增 / 修改 | 风险 |
|---|---|---|---|
| 1 | 设计 token：色板、圆角、间距、字号 | 新增 `colors_cf.xml` `dimens_cf.xml` `themes_cf.xml` | 低 |
| 2 | 海报卡片：圆角、阴影、标题遮罩、焦点态 | 新增 `adapter_cf_vod_rect.xml` + `VodRectHolder` 子类；不改上游布局 | 低 |
| 3 | 首页：顶栏、分类栏、网格间距、壁纸层 | 新增定制布局 + 继承 `HomeActivity`；或只改 `activity_home.xml` 的定制副本 | 中 |
| 4 | 详情 / 选集：信息层级、线路 / 剧集样式 | 新增布局 + Presenter；`VodActivity` 尽量不动 | 中 |
| 5 | 播放控制条：按钮排布、进度条、面板 | 改 `view_control_vod_action.xml`（新文件）+ `PlaybackButtonsView` 子类 | 中高 |
| 6 | 设置页：分组、图标、说明文字 | 新增 `activity_cf_setting.xml`，复用现有 Fragment | 低 |
| 7 | 手机端：底部导航、卡片、手势提示 | 新增布局 + `VodFragment` 子类 | 中 |

**每批独立提交、独立验收、独立合并**。一批做完再开下一批，不要把 3 个页面混在一个 commit 里。

## 第一批：token

```
res/values/colors_cf.xml      # 语义色：surface / surfaceVariant / primary / accent / textPrimary / textSecondary / scrim
res/values/dimens_cf.xml      # 间距 4/8/12/16/24/32，卡片圆角 12dp，海报比例 2:3
res/values/themes_cf.xml      # Theme.Cf 继承 Theme.App，覆盖 colorPrimary / colorSurface / shapeAppearance
```

原则：

- 只新增，不改 `colors.xml` / `styles.xml` 里的已有键；
- TV 的 `dp` 按 960×540 设计稿写（见 [ui-theme.md](ui-theme.md)）；
- 色板先定 6 个语义色，不要在布局里写十六进制。

## 第二批：卡片

- 新增 `adapter_cf_vod_rect.xml`：2:3 海报、12dp 圆角、底部渐变遮罩、标题两行、右上角评分 / 备注角标；
- 新增 `CfVodRectHolder extends VodRectHolder`（或独立 Holder），在定制 adapter 里用；
- 焦点态用 `CustomSelector`，不要每个卡片写一份 `StateListDrawable`；
- 图片加载仍走 Glide（`ImgUtil` / `OkGlideModule`），不要换库。

## 第三批：首页

TV 首页的结构是 `toolbar（logo/title/clock）+ TypeFragment`。可选做法，按侵入性从低到高：

1. **只调布局参数**：改 `activity_home.xml` 的间距、toolbar 高度、背景（会碰上游文件，需登记）；
2. **新增定制布局**：`activity_cf_home.xml` + `CfHomeActivity extends HomeActivity`，在 manifest 里给新 Activity 注册 launcher（会多一个入口，需处理启动逻辑）；
3. **替换 TypeFragment**：新增 `CfTypeFragment`，`HomeActivity.createFragment()` 里换（会碰上游方法）。

推荐 1 → 2 渐进：先调参数看效果，稳定后再抽独立 Activity。

## 第四批：详情 / 选集

- 详情页信息多（简介、演职员、线路、剧集），改造重点是**层级**：主标题 > 元信息 > 操作按钮 > 剧集；
- 线路 / 剧集用 `PlaybackContentRecyclerView`，保持焦点行为；
- 不要在 `VodActivity` 里加业务逻辑，它只做展示与转发。

## 第五批：播放控制条

- 按钮组改 `view_control_vod_action.xml` 的副本（`view_cf_control_vod_action.xml`），由 `PlaybackButtonsView` 子类加载；
- 进度条 TV 端是 `LeanbackTimeBar`，改样式改 drawable，不要换控件；
- 面板统一走 `PlaybackDialog*` style，改一处全局生效；
- **不要动 `PlaybackActivity` 的按键分发**。

## 第六批：设置页

- TV 是每个分类一个 Activity，手机是一个 Fragment 列表；
- 改造主要是图标、分组标题、说明文字、开关样式；
- 设置项本身不要动（键名、默认值），否则用户升级后配置丢失。

## 每批的验证清单

- [ ] `assembleLeanbackDebug` / `assembleMobileDebug` 通过
- [ ] 首页：进得去、分类能切、海报能加载、遥控器能走完一屏
- [ ] 搜索：能输入、能出结果、能进详情
- [ ] 详情：线路 / 剧集能切、能起播
- [ ] 播放：控制条能呼出、能暂停、能拖进度、能切集、退出能续播
- [ ] 直播：能进、能换台、能看节目单
- [ ] 设置：五个子页能进能出
- [ ] 截图对比：改前 / 改后各一张，确认不是"改完更丑"
- [ ] `git status` 只有预期文件；改过上游文件的登记到 [upstream-sync.md](upstream-sync.md)

## 与上游同步的节奏

- 每批 UI 改动完成后去 fork 的 `fongmi` 页面看一眼是否落后，或本地 `git fetch origin` 后看 `git log --oneline HEAD..origin/fongmi`；
- 上游有更新就立刻合并，不要攒到"UI 做完再说"——攒三个月的冲突无法人工解决；
- 合并后按 [upstream-sync.md](upstream-sync.md) 的验收清单跑一遍。

## 容易返工的地方

| 问题 | 原因 | 规避 |
|---|---|---|
| 焦点乱跳 | 自定义 View 没实现 `focusSearch` / `onKeyDown` | 先用 `CustomRecyclerView` 跑通，再换 |
| 列表卡顿 | 卡片里用了大图 / 阴影 / 模糊 | 图片按目标尺寸解码，阴影用 9-patch 或静态 drawable |
| 主题改了没生效 | 布局里写了硬编码颜色 | 全部改用 `?attr/` 或 `@color/cf_*` |
| 播放页黑屏 | 改了 `PlayerView` 的容器层级 | 保持 `player` 在 `video` 的最底层，控制层用 `FrameLayout` 叠加 |
| 手机端手势失灵 | 控制层拦截了触摸 | 控制层只在可见时 `clickable`，隐藏时 `GONE` |
| 同步冲突爆炸 | 直接改上游布局 / 样式 | 新增文件优先，见 [upstream-sync.md](upstream-sync.md) |
