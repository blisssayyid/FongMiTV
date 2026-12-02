# 解析、嗅探与提取器

点播拿到的不一定是能直接播的地址。中间层做三件事：**判断**（直链还是需要网页）、**解析**（调解析器 / 开 WebView 嗅探）、**提取**（YouTube、迅雷、P2P 等特殊协议）。

## 判定

`player/media/PlaySpec` 与 `utils/Sniffer` 一起判断：

| 输入 | 处理 |
|---|---|
| `.m3u8` / `.mp4` / `.mkv` / `.flv` / `.mp3` / `.m4a` / `.aac` / `.mpd` / `rtmp:` | 视为可播直链（`Sniffer.isVideoFormat`） |
| `parse` 标记为 1，或 URL 是网页 | 走 `ParseJob` |
| `push:` / `webview:` / `video:` / `thunder:` / `magnet:` / `ed2k:` | 交给对应提取器 |

`Sniffer` 的三个正则决定了大部分行为：

- `SNIFFER`：从网页文本里捞视频地址（含 `video/tos` 这类字节系地址）；
- `AI_PUSH`：识别可推送的协议前缀；
- `CLICKER`：识别 `[a=cr:{json}/]文本[/a]` 形式的可点击动作（爬虫返回的"点击解析"按钮）。

配置里的 `rules`（`Rule` bean）可以给特定域名加 `sniffer` 规则，`Sniffer.getRule(uri)` 会按 host 匹配。

## `ParseJob`

一次解析任务，`ParseJob.create(callback).start(result, useParse)`：

```
Result（url + parse 标记）
  → setParse()：按 flag 从 VodConfig.getParses(type, flag) 选解析器
  → execute()
      ├─ 直链 → 直接 complete
      ├─ JSON 解析器 → OkHttp 请求解析接口 → readJsonResult()
      ├─ JSON 扩展（jsonExt / jsonExtMix）→ 走 JarLoader 里的扩展方法
      ├─ 超级解析（superParse）→ 多解析器并发，CountDownLatch 等最快成功
      └─ Web 解析 → startWeb() 打开 ParseWebView，嗅探媒体请求
  → onParseSuccess(headers, url, from) / onParseError()
```

要点：

- **可取消**：`done` 是 `AtomicBoolean`，`stop()` 会取消所有在途 `Call`；连续点不同剧集不会串台。
- **并发取最快**：`superParse` 同时问多个解析器，谁先返回有效地址用谁。
- **header 合并**：`resolveHeaders(parse, result)` 把解析器 header 与 `Result` header 合并，播放时一起带给播放器。
- **解析器来自配置**：`Parse` bean 的 `type`（0 直链 / 1 嗅探 / 2 JSON / 3 聚合…）决定分支，改解析逻辑先看配置里的 type 定义。

## WebView 嗅探

`ui/custom/ParseWebView` + `BrowserWebView`：

- 加载解析页，注入 `BrowserScripts`，监听 `shouldInterceptRequest` 抓媒体 URL；
- 处理 Cloudflare 挑战（`WebViewCloudflare`）与 Cookie（`WebViewCookies`）；
- `WebViewClicker` 模拟点击（配置里的 `click` 选择器）；
- `WebViewRules` 按 `Rule` 做 URL 过滤；
- 用户可见的解析进度在 `ParseDialog`。

WebView 解析最脆弱：站点改版、验证码、UA 检测都会让它失效。**不要把它当成稳定能力**，配置里应优先用 JSON 解析。

## 提取器（`player/extractor`）

| 提取器 | 协议 / 场景 | 依赖 |
|---|---|---|
| `Source` | 统一入口，按 URL 选提取器 | — |
| `Video` | 普通视频直链 | — |
| `YouTube` | `youtube.com` / `youtu.be` | NewPipeExtractor（内置） |
| `Thunder` | `thunder://` / `ed2k://` / `magnet:` | Thunder 运行时 APK |
| `TVBus` | P2P 直播 / `tvbus://` | `tvbus-release.aar`（仅 armeabi-v7a） |
| `Strm` | `.strm` 文件（内容是一行 URL） | — |
| `WebView` | 需要浏览器上下文的地址 | 系统 WebView |
| `Push` | `push://` 推送播放 | `Server` 的 `/action` |

`Source.get().exit()` 在首页销毁时调用，释放提取器持有的进程 / 线程。

## 常见问题

- **解析成功但播放黑屏**：多半是 header 没带过去，或 Referer 被播放器丢了；看 `ParseJob.resolveHeaders` 的结果。
- **嗅探不到地址**：确认 WebView 的 UA（`Setting.getUa()`）、是否被 Cloudflare 拦住、`Rule` 是否把目标 URL 过滤掉了。
- **YouTube 失效**：NewPipeExtractor 版本（`libs.versions.toml` 的 `newpipeextractor`）落后于站点改动，升级依赖通常能修。
- **解析器顺序**：`Result` 可能带多个解析器，按配置顺序尝试；`VodFallbackPolicy` 会在失败后换下一个，不要在这里写死。
