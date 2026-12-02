# 手机端（mobile）页面与手势

## 页面地图

| 页面 | Activity / Fragment | 布局 | 说明 |
|---|---|---|---|
| 首页 | `HomeActivity` | `activity_home.xml` | 底部导航（点播 / 设置 / 直播）+ 内容容器 |
| 点播 | `VodFragment` | `fragment_vod.xml` | 分类 tab + 筛选 + 海报列表 |
| 分类 | `TypeFragment` | `fragment_type.xml` | 单站点分类列表 |
| 搜索 | `SearchActivity` / `SearchFragment` | `activity_search.xml` / `fragment_search.xml` | 搜索词、历史、结果 |
| 详情 / 选集 | `VideoActivity` | `activity_video.xml` | 播放 + 选集（详情信息用 `InfoDialog`） |
| 直播 | `LiveActivity` | `activity_live.xml` | 分组 / 频道 / 节目单，支持 PiP |
| 历史 | `HistoryActivity` | `activity_history.xml` | 继续观看 |
| 收藏 | `KeepActivity` | `activity_keep.xml` | 点播 / 直播 |
| 文件 | `FileActivity` / `FolderActivity` | `activity_file.xml` / `activity_folder.xml` | 本地与网络存储 |
| 扫码 | `ScanActivity` | `activity_scan.xml` | 扫配置二维码 / 配对 |
| 设置 | `SettingFragment` 等 | `fragment_setting*.xml` | 五个子页 + 模块页 |
| 崩溃 | `CrashActivity` | `activity_crash.xml` | 独立进程 |

`HomeActivity` 用 `FragmentStateManager` 管理 7 个 fragment（0 点播、1 设置、2 播放、3 弹幕、4 预加载、5 输出、6 模块），返回键逐级回退：子设置页 → 设置首页 → 点播 → 让应用进后台（如果播放服务在跑）。

## 底部导航

`BottomNavigationView`，菜单项 `vod` / `setting` / `live`：

- `live` 只在 `LiveConfig.hasUrl()` 时可见；
- 长按 `live` 会创建桌面快捷方式（`ShortcutManagerCompat`）；
- 导航状态与 `FragmentStateManager` 同步，不要单独维护选中态。

## 播放页与手势

`VideoActivity` 自己处理触摸，不走系统控制条：

| 手势 | 实现 | 行为 |
|---|---|---|
| 单击 | `TouchInput` | 显示 / 隐藏控制层 |
| 左右拖动 | `TouchInput` | 快进 / 快退（带 `TapSeekFeedback` 提示） |
| 上下拖动（左半屏） | `TouchInput` | 亮度 |
| 上下拖动（右半屏） | `TouchInput` | 音量 |
| 双指缩放 | `PinchScale` | 画面比例（`PinchScaleFeedback` 提示） |
| 长按 | `TouchInput` | 倍速 |

控制层是 `ControlDialog`（不是 Dialog 类，而是浮层）+ `view_control_vod.xml`。选集用 `EpisodeGridDialog` / `EpisodeListDialog`，详情用 `InfoDialog`，弹幕/字幕/音轨都有独立 dialog。

**竖屏**：`PlaybackOrientation` 控制；`VideoActivity` 在 manifest 里没有强制横屏（与 leanback 不同），支持旋转与 PiP。

## 画中画

- `supportsPictureInPicture="true"`，进入 PiP 由 `PiP` 工具类处理；
- 播放设置里 `background=2` 时自动进 PiP；
- PiP 状态下控制按钮由系统提供，应用只保留播放/暂停。

## 扫码与遥控

- `ScanActivity` + `ScanTask`：ZXing 扫码，支持配置 URL、配对二维码；
- `DeviceDialog` / `DeviceConnectDialog` / `ReceiveDialog`：局域网设备发现、连接、接收推送；
- `RemoteDeviceUrl`：拼出对端 TV 的遥控地址；
- `LinkDialog`：手动输入地址。

这条链路依赖本地 HTTP 服务与本地网络权限，权限被拒时表现为"扫不出设备"，不是扫码器坏了。

## 与 TV 端的关键差异

| 维度 | leanback | mobile |
|---|---|---|
| 输入 | 遥控器 / 焦点 | 触摸 / 手势 |
| 首页 | 侧边分类 + 海报墙 | 底部导航 + 分类 tab |
| 播放页 | 独立 Activity + 详情面板 | 同一 Activity + 浮层控制 + 手势 |
| 多任务 | 后台音频为主 | PiP |
| 设置 | 每个分类一个 Activity | 每个分类一个 Fragment |
| 扫码 | 无 | 有 |

两端共用的只有 `main/` 里的播放、配置、数据与服务；**页面代码不要试图共用**，差异比相似多。
