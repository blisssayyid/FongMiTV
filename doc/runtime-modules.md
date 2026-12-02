# 运行时模块（独立 APK）

应用本体只有 Exo。Python、Node.js、QuickJS、Thunder、MPV、BD-J、OCR 都是**独立安装的 APK**，装完后通过 `DexClassLoader` + 原生库解压加载。这是上游为"安装包体积 + ABI 兼容"做的取舍，不要试图把它们合回主包。

## 七个模块

| 枚举 | id | 包名 | 原生库 | 用途 |
|---|---|---|---|---|
| `PYTHON` | `python` | `com.fongmi.runtime.python` | `libchaquopy_java.so` | `.py` 爬虫（Chaquopy） |
| `NODEJS` | `nodejs` | `com.fongmi.runtime.nodejs` | `libnode.so` | `node:` 爬虫（独立进程） |
| `QUICKJS` | `quickjs` | `com.fongmi.runtime.quickjs` | `libquickjs-wrapper.so` | `.js` 爬虫 |
| `THUNDER` | `thunder` | `com.fongmi.runtime.thunder` | `libxl_thunder_sdk.so` | 迅雷 / ed2k / magnet |
| `MPV` | `mpv` | `com.fongmi.runtime.mpv` | `libplayer.so` | MPV 播放引擎 |
| `BDJ` | `bdj` | `com.fongmi.runtime.bdj` | — | 蓝光菜单（libbluray） |
| `OCR` | `ocr` | `com.fongmi.runtime.ocr` | `libmlkit_google_ocr_pipeline.so` | 字幕 / 图片 OCR（带 assets 模型） |

`getCompatibilityId()` 是"引擎版本兼容标识"，例如 `catvod-python-plugin-v4`、`mpv-jni-ffmpeg-shared-v1`。**它一变，旧模块就不兼容**，必须重新安装。

## 安装与校验

```
ModuleActivity
  → RuntimeInstaller.getCatalog()          # 读 manifest 里的 com.fongmi.runtime.catalog
  → getAsset(module)                       # 按 ABI + 兼容 ID 选资产
  → 下载（Download）+ 校验（RuntimeModule.validate(file)）
  → PackageInstaller 会话安装
  → 广播 RUNTIME_INSTALL_RESULT → App.onActivityResumed 刷新
```

`RuntimeModule.validate(File)` 会检查：

1. **签名**：`getPackageArchiveInfo` 取签名，与宿主信任的签名集合比对；
2. **宿主库**：`verifyHostLibrary(metadata)` 确认模块声明的 `libplayer.so` 等与模块类型匹配；
3. **dex**：`verifyDex(apk)` 检查入口类存在；
4. **payload**：`verifyPayloads(apk, metadata)` 校验大小与摘要。

`refresh()` 遍历七个模块刷新安装状态，`App` 在启动与每次 `onActivityResumed` 都会调。

## 加载

- `prepare()`：把模块 APK 里的 `.so` 解压到私有 native 目录，返回 `File`；已解压则复用。
- `getDirectory()`：返回模块的 dex / 资源目录。
- `entry(RuntimePlugin.class)`：用模块的 `ClassLoader` 载入入口类。
- `SPIDER_LOADER`：一个父类加载器，`loadClass` 时按类名前缀路由到对应模块的 ClassLoader——这样 `catvod` 不需要编译期依赖任何运行时。

`BDJ` 是例外：`prepareInstalled()` 直接抛异常，蓝光准备由播放器侧负责（`DiscMenuController`）。

## 失败表现

| 现象 | 原因 |
|---|---|
| 选 MPV 后仍是 Exo | 模块未安装或 `libplayer.so` 解压失败，`isMpvReady()` 为假 |
| JS 源提示"缺少模块" | `QUICKJS.require()` 抛 `MissingException` |
| Python 源第一次加载很慢 | Chaquopy 首次解压 + 初始化，属正常 |
| 安装后仍提示未安装 | 签名校验失败（用了第三方改包），或 ABI 不匹配 |
| Node 源崩溃但主界面正常 | `:nodejs` 子进程崩溃，主进程不受影响 |

## 与构建的关系

模块 APK 由 `runtime/` 工程单独打包（见 [tooling.md](tooling.md)），应用的 `app/build.gradle` 只注入 catalog 地址，不打包模块。改了任何一个引擎的版本，都要同时：

1. 重新打模块 APK；
2. 更新 catalog（`scripts/runtime_catalog.py`）；
3. 确认 `getCompatibilityId()` 是否需要升版本。

三者不一致时，用户会看到"有新版本但装不上"或"装上了仍提示旧版本"。

## 改 UI 时的注意点

- 模块页（`ModuleActivity` / `ModuleFragment`）的状态来自 `RuntimeModule`，不要自己缓存安装状态；
- 安装需要 `REQUEST_INSTALL_PACKAGES` 权限与用户确认，UI 要能处理"用户取消"；
- 卸载模块后要提示"相关源 / 引擎将不可用"，不要静默。
