# 术语表

| 术语 | 含义 | 对应代码 |
|---|---|---|
| 配置（config） | 一份 JSON / TXT / XML，描述站点、解析器、直播源、壁纸 | `Config` `VodConfig` `LiveConfig` |
| 聚合源 | 一个配置文件里包含多个站点 | `VodConfig.getSites()` |
| 站点（site） | 一个内容提供方 | `Site`，key 唯一 |
| 爬虫（spider） | 站点的实现：jar / js / py / node | `Spider` |
| 分类（type / tid） | 站点内的类型（电影、剧集…） | `Type`，`tid` 是 id |
| 筛选（filter / extend） | 分类下的二级条件（年份、地区…） | `Filter`，`extend` 是 JSON 字符串 |
| 线路（flag） | 同一部剧的不同播放源 | `Flag` |
| 剧集（episode） | 线路下的一集 | `Episode` |
| 详情（detail） | 剧的元数据 + 线路 + 剧集 | `Vod` `VodDetailResult` |
| 解析（parse） | 把网页地址转成可播地址 | `Parse` `ParseJob` |
| 嗅探（sniff） | 用 WebView 监听媒体请求找地址 | `Sniffer` `BrowserWebView` |
| 直链 | 可直接播放的媒体 URL | `Sniffer.isVideoFormat()` |
| 提取器（extractor） | 处理特殊协议（YouTube / 迅雷 / P2P / strm） | `player/extractor` |
| 本地代理 | 本机 HTTP 端口，转发爬虫请求与播放流 | `Server` `Proxy` |
| 运行时模块 | 独立安装的引擎 APK | `RuntimeModule` |
| 引擎（engine） | 播放实现：Exo 或 MPV | `PlayerEngine` |
| 直通（pass-through） | 音频不解码，直接送功放 | `OutputSetting.isAudioPassThrough()` |
| tunneling | 音视频走同一隧道，降低延迟 | `OutputSetting.isTunnel()` |
| 硬件解码 / 软解 | 解码方式 | `DecoderMode` |
| 画面比例 | 适应 / 填充 / 裁剪 | `PlayerSetting.getScale()` |
| 时移（timeshift） | 直播暂停 / 回退 | `TimeshiftPlayback` |
| 回看（catchup） | 播放已结束的节目 | `Catchup` `LivePlaybackController` |
| EPG | 节目单 | `EpgData` `EpgParser` |
| P2P | 观众间互相加速的直播 | `TVCore` |
| 投屏（cast） | DLNA 推送 / 接收 | `dlna/` |
| 遥控（remote） | 手机网页 / 局域网控制 TV | `Server` 的 `/remote` |
| 无痕（incognito） | 不写历史与收藏 | `Setting.isIncognito()` |
| 预加载（preload） | 提前解析 / 缓存下一集 | `VodPreloader` `PreloadSetting` |
| 收藏（keep） | 用户标记的剧 / 频道 | `Keep` |
| 历史（history） | 播放进度记录 | `History` |
| 海报（pic） | 竖版封面 | `Vod.getPic()` |
| 备注（remarks） | 更新到第几集等角标文字 | `Vod.getRemarks()` |
| 模块兼容 ID | 引擎与宿主协议的版本标识 | `RuntimeModule.getCompatibilityId()` |
| 定制登记表 | 记录所有改上游文件的地方 | [upstream-sync.md](upstream-sync.md) |
