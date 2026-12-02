# 构建与发布

## 工具链

| 项 | 值 | 来源 |
|---|---|---|
| JDK | 21（`sourceCompatibility` / `targetCompatibility`） | `app/build.gradle` |
| Gradle | 9.7.1 | `gradle/wrapper/gradle-wrapper.properties` |
| AGP | 9.5.1 | `gradle/libs.versions.toml` |
| compileSdk / targetSdk | 37 | 同上 |
| minSdk | 24 | 同上 |
| Build Tools | 37.0.0 | 同上 |
| 应用版本 | `5.9.0 (590)` | `app/build.gradle` |

`gradle.properties` 开了 configuration cache、build cache 和并行。改 Gradle 脚本后若行为诡异，先 `--no-configuration-cache` 复现一次再判断。

## 构建前必须补的两个东西

1. **签名三项**。`app/build.gradle` 直接用 `rootProject.file('local.properties')` 配 `signingConfigs.release`，且 debug 也复用它：

```properties
sdk.dir=C\:\\Android\\Sdk
storeFile=../keystore/release.jks
keyAlias=your_alias
storePassword=your_store_password
```

当前仓库的 `local.properties` 只有 `sdk.dir`，直接打包会在签名阶段失败。

2. **两个 MPV / FFmpeg AAR**。`AbiApkPackaging` 会给每个变体挂 `verify<Variant>MpvNative`，其 `@InputFile` 指向：

```
app/libs/lib-mpvplayer-release.aar
app/libs/lib-decoder-ffmpeg-release.aar
```

它们被 `.gitignore` 的 `lib-*.aar` 排除，仓库里只有 `hook-release.aar` 与 `tvbus-release.aar`。缺文件时 Gradle 会以"property does not exist"直接失败——这是新机器首次构建最常见的坑。从上游发布产物取出这两个文件放进 `app/libs/` 即可。

## 变体与产物

```
flavorDimensions = ["device"]
productFlavors  = leanback（TV）/ mobile（手机、平板）
splits.abi      = arm64-v8a / armeabi-v7a，universalApk = false
```

| 命令 | 产物 |
|---|---|
| `.\gradlew assembleLeanbackDebug` | `app/build/outputs/apk/leanback/debug/app-leanback-arm64-v8a-debug.apk`（另一 ABI 同目录） |
| `.\gradlew assembleMobileDebug` | 同上，`mobile` |
| `.\gradlew assembleLeanbackRelease` | `leanback-arm64_v8a.apk` / `leanback-armeabi_v7a.apk` |
| `.\gradlew assembleRelease` | 两个 flavor × 两个 ABI，并复制到根目录 `Release/apk/` |

发布命名由 `AbiApkPackaging.hostFileName()` 决定：release 是 `设备-ABI.apk`，debug 是 `app-设备-ABI-debug.apk`。不要手工改名后还指望 `exportReleaseApks` 覆盖。

两个 flavor 差异只在 `app/src/leanback` 与 `app/src/mobile`：Java 源、res、manifest 都是分开的，`main` 里放共用代码。见 [ui-architecture.md](ui-architecture.md)。

## 运行时模块（独立 APK）

应用本身不含 Python / Node / QuickJS / Thunder / MPV / BD-J 的二进制，它们由 `runtime/` 工程单独打包，运行时按需下载安装：

```powershell
cd runtime
.\gradlew assembleRelease -PtvRuntimeModule=mpv -PtvRuntimeVersionCode=1 -PtvRuntimeVersionName=1.0.0
```

产物形如 `runtime-mpv-arm64_v8a.apk`。`runtime/settings.gradle` 用 `tvRuntimeModule` 决定把哪个引擎工程（`chaquo` / `nodejs` / `quickjs` / `thunder`）拉进来一起编；`bdj` 与 `mpv` 只打已有产物。模块清单地址由 `-PtvRuntimeCatalog` 覆盖，默认：

```
https://github.com/FongMi/Release/releases/download/module/catalog.json
```

该地址通过 manifest 占位符 `com.fongmi.runtime.catalog` 注入，`RuntimeInstaller` 依据它选择与当前 ABI 匹配的资产。打包细则见 [tooling.md](tooling.md)，运行时机制见 [runtime-modules.md](runtime-modules.md)。

## 构建产物之外的事

- **CI 只有站点**：`.github/workflows/pages.yml` 只在推送到 `fongmi` 且 `website/**` 变化时发布文档站。Android 包没有 CI，本地出包。
- **`buildSrc` 会拒绝旧开关**：`tvRuntimeStandalone`、`tvRuntimeSplits`、`tvQuickJsStandalone` 已移除，传入会直接抛异常，提示改用独立运行时 APK。
- **原生库校验**：`verify<Variant>MpvNative` 不只查文件存在，还会按 ABI 比对 MPV 与 FFmpeg 的 `.so` 清单（`MpvNativeLibraries`）。换 AAR 版本后如果报缺库，先看这个任务。
- **`Release/` 与 `build/` 都在 `.gitignore` 里**，不要把出包结果提交上来。

## 装到设备

```powershell
adb install -r app\build\outputs\apk\leanback\debug\app-leanback-arm64-v8a-debug.apk
```

装 TV 版前确认设备 ABI（`adb shell getprop ro.product.cpu.abi`）。装错 ABI 会 `INSTALL_FAILED_NO_MATCHING_ABIS`。真要播放 MPV 或 JS / Python 爬虫，还得在应用内"设置 → 模块"里装对应运行时 APK，否则只会走 Exo + Jar 爬虫。
