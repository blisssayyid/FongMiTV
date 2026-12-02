# 构建辅助：`buildSrc`、`scripts` 与 `runtime`

主工程的 Gradle 逻辑有一半在 `buildSrc` 里，运行时模块的打包在独立的 `runtime/` 工程里。这两块平时不动，但出包、换引擎、改 ABI 时绕不开。

## `buildSrc`

| 脚本 | 作用 |
|---|---|
| `AbiApkPackaging` | 注册 `export<Variant>Apks` 任务，按 ABI 重命名 / 复制产物；处理 `Release/apk` 目录；校验旧开关（`tvRuntimeStandalone` 等已移除） |
| `MpvNativeLibraries` | MPV 与 FFmpeg 的 `.so` 期望清单（按 ABI），供校验用 |
| `VerifyMpvNativeTask` | `verify<Variant>MpvNative`：检查 `lib-mpvplayer-release.aar` / `lib-decoder-ffmpeg-release.aar` 存在且包含期望的 `.so` |
| `PrepareRuntimeTask` | 把运行时 AAR / 引擎产物准备到中间目录，供 `runtime` 工程使用 |
| `PrepareRuntimeIconTask` | 生成模块图标资源 |
| `PreparePythonAarTask` | 准备 Chaquopy 的 AAR |
| `PythonAppAssetsTask` | 把 Python 源码 / wheels 打进 assets |
| `VerifyPythonWheelsTask` | 校验 Python 依赖与 ABI 匹配 |

`AbiApkPackaging` 是理解产物命名的关键：release 输出 `设备-ABI.apk`，debug 输出 `app-设备-ABI-debug.apk`，并在 `Release/apk` 下汇总两个 flavor × 两个 ABI。

`buildSrc` 里的类都是 Groovy，改完需要重新同步 Gradle，且 configuration cache 可能缓存旧逻辑——排查时先 `--no-configuration-cache`。

## `scripts`

| 脚本 | 作用 |
|---|---|
| `runtime_catalog.py` | 扫描模块 APK，生成 `catalog.json`（版本、ABI、URL、大小、校验值）；可同时产出运行时可用的 AAR |
| `sync_python_runtime.py` | 从 Chaquopy 运行时同步 Python 版本 / 依赖清单，避免主工程与模块不一致 |

`runtime_catalog.py` 的输出就是应用里 `com.fongmi.runtime.catalog` 指向的那份清单。**改模块版本必须重新生成 catalog 并上传**，否则客户端看不到更新。

## `runtime/` 工程

```
runtime/
├─ settings.gradle     # 按 -PtvRuntimeModule 决定引入哪个引擎工程
├─ build.gradle        # 组装模块 APK、写 manifest 占位符、签名
├─ gradle.properties   # 模块版本号默认值
├─ buildSrc/           # 模块侧构建逻辑（与主工程 buildSrc 不同）
└─ src/main/AndroidManifest.xml
```

构建：

```powershell
cd runtime
.\gradlew assembleRelease `
  -PtvRuntimeModule=quickjs `
  -PtvRuntimeVersionCode=13 `
  -PtvRuntimeVersionName=0.17.13
```

- `tvRuntimeModule` 取值：`python` / `nodejs` / `quickjs` / `thunder` / `mpv` / `bdj` / `ocr`；
- 产物命名 `runtime-<id>-<abi>.apk`；
- 模块 manifest 里会写入 `com.fongmi.runtime.id`、版本、兼容 ID，`RuntimeModule` 读取后校验；
- **签名必须与主应用一致**（`RuntimePlugin` 会比对签名），否则安装后仍判定为未安装。

## 典型改动路径

| 需求 | 要改 |
|---|---|
| 升 QuickJS 引擎 | `libs.versions.toml` 的引擎版本 → 重打 `quickjs` 模块 → 更新 catalog |
| 换 MPV / FFmpeg | 替换 `app/libs` 两个 AAR → `MpvNativeLibraries` 清单同步 → `verify*MpvNative` 通过 |
| 新增运行时模块 | `RuntimeModule` 枚举 + `runtime/settings.gradle` 分支 + catalog + 设置页入口 |
| 改 ABI 支持 | `app/build.gradle` 的 `splits.abi` + `MpvNativeLibraries` + 各模块 `abiFilters` |

## 注意

- `runtime/` 是**独立 Gradle 工程**，不在根 `settings.gradle` 里；在根目录跑 `.\gradlew` 不会构建模块。
- `runtime` 的 `buildSrc` 与根 `buildSrc` 同名但不同内容，改的时候确认路径。
- 模块与主应用的 `versionCode` 相互独立；应用更新不会动模块。
- `catalog.json` 里的 URL 必须是公网可访问的直链（`RuntimeInstaller` 用 `Download` 拉取），不要指向局域网。
