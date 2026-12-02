# 主题、配色与尺寸

当前视觉的"难看"主要来自三处：**Dark 固定主题 + 纯黑白 + 直角海报 + 无层次**。改造要在这套已有机制上做，而不是推翻重来。

## 主题定义

主题在两个 flavor 各有一份，`main` 里没有 `Theme.App`：

| flavor | `Theme.Base` 父主题 | 特征 |
|---|---|---|
| leanback | `Theme.Material3.Dark.NoActionBar` | 全屏、无 actionbar、状态栏 / 导航栏半透明 |
| mobile | `Theme.Material3.DynamicColors.DayNight.NoActionBar` | 支持动态取色与日夜切换，系统栏透明 |

派生主题：`Theme.App`（应用默认）、`Theme.Splash`（启动页）、`Theme.Crash`（崩溃页）。

`BaseActivity` 里还有一层动态取色：

```java
int color = Setting.getDynamicColor();
if (color != 0) DynamicColors.applyToActivityIfAvailable(this,
        new DynamicColorsOptions.Builder().setContentBasedSource(color).build());
```

`Setting.getDynamicColor()` 的语义：

| `theme_color` | 行为 |
|---|---|
| `-1` | 不启用动态色，用主题自带配色（"跟随系统"） |
| `0` | 用 `wall_color`（壁纸取色）作为种子色 |
| 其它 ARGB | 用该颜色作为种子色 |

**改配色的正确入口是 `theme_color` + 一套新 style，而不是改 `colors.xml` 里的黑白**。

## 颜色

`main/res/values/colors.xml` 只有两类：

- 透明度阶梯：`black_05` ~ `black_90`、`white_05` ~ `white_90`；
- 纯色：`black`、`white`、`transparent`、`splash_background`（`#141218`，M3 深色表面）。

大量语义色来自 Material 3 属性（`?attr/colorSurface`、`?attr/colorOnSurface`、`?attr/colorPrimary`）与 `materialdesigncolors` 库的 `grey_700/800`、`yellow`、`text` 等。**直接用十六进制会跳过动态取色**，改造时优先用主题属性。

## 壁纸与取色

`CustomWallView`（`ui/custom`）是首页 / 设置页的背景层：

| 设置 | 来源 |
|---|---|
| `Setting.getWall()` | 0 自定义，1~4 内置 `wallpaper_1..4` |
| `Setting.getWallType()` | 0 图片、1 GIF、2 视频 |
| 自定义文件 | `Path.wall(wall)`，缩略缓存 `Path.wallCache()` |

取色流程：解码缩略图 → `Palette.from(bitmap).maximumColorCount(8)` → 优先 `getVibrantSwatch()`，否则 `getDominantSwatch()` → `Setting.putWallColor()`。若 `theme_color == 0`，会发 `RefreshEvent.theme()` 触发 `recreate()`。

要点：

- 视频壁纸用独立 `ExoPlayer`，**静音 + 循环**，在 `onPause` 解绑、`onResume` 重绑；
- GIF 用 `GifDrawable`，注意 `recycle()`；
- 取色只在壁纸变化时做，不要每帧算。

## 尺寸基准

**TV 端是 960×540 设计稿**，由 `AndroidAutoSize` 换算（`leanback/AndroidManifest.xml`）：

```xml
<meta-data android:name="design_width_in_dp" android:value="960" />
<meta-data android:name="design_height_in_dp" android:value="540" />
```

含义：布局里写 `16dp`，在 1080p 上实际是 32px；在 4K 上是 64px。**不要写 `px`，也不要用 `sw600dp` 之类的限定符做 TV 适配**。

手机端是常规 dp，按 360~420dp 宽度设计。

## 字体与圆角

| 项 | 现状 |
|---|---|
| 控制条文字 | 14sp（`Control` style） |
| 手机 toolbar 标题 | 20sp（`ToolbarTextAppearance`） |
| 海报圆角 | `Vod.Grid` / `Vod.Grid.Large` 8dp，`Vod.Circle` 50% |
| 卡片背景 | `selector_chip` / `selector_chip_round`（焦点态在同一 drawable 里） |

TV 端字号普遍偏小是"不好看"的重要原因之一；调大时同步调行高与间距，否则列表会挤。

## 改造建议（不改上游键值）

1. **新增** `res/values/colors_cf.xml`、`themes_cf.xml`、`dimens_cf.xml`，只放新键。
2. 新建 `Theme.Cf` 继承 `Theme.App`，覆盖 `colorPrimary` / `colorSurface` / `colorOnSurface` / `shapeAppearance*`；在定制 Activity 的 manifest 里指定 `android:theme="@style/Theme.Cf"`（新增 Activity 才这么做，改旧 Activity 的 theme 会碰上游 manifest）。
3. 海报卡片换 `Vod.Cf.Grid`（更大圆角 + 阴影 + 渐变遮罩），通过定制 adapter 使用，不动 `adapter_vod_rect.xml`。
4. 配色统一走语义属性，避免 20 处硬编码 `#FFFFFF`。
5. 深浅两套色板都要给（手机端 `DayNight` 会切换），TV 端固定深色即可。

## 已知坑

- `Theme.Splash` 的 `postSplashScreenTheme` 指向 `Theme.App`；换主题名要同步改，否则启动后闪回旧主题。
- `BaseActivity.setContentView` 插入的 `CustomWallView` 在最底层，页面根布局如果设了不透明背景，壁纸就看不见。
- 动态取色在部分国产 ROM 上不可用，`applyToActivityIfAvailable` 会静默跳过，需要保证"不取色也好看"。
- 主题切换会 `recreate()`，播放页正在播放时不要触发；`PlaybackService` 会保住播放，但 Activity 重建会闪一下。
