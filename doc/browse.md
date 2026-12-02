# 浏览、搜索与收藏

"浏览"有两套消费者，共用同一份数据：

1. **应用内 UI**：`TypeFragment`（TV）/ `VodFragment`（手机）、`VodActivity`、`SearchActivity`、`KeepActivity`、`HistoryActivity`；
2. **系统媒体浏览器**：`BrowseLibrary`（`MediaLibrarySession`）把内容组织成 `MediaItem` 树，供 Android Auto、系统媒体控件、外接屏使用。

`browse/` 包就是第 2 套的树构建与播放桥，第 1 套直接调 `SiteViewModel` / `VodConfig`。

## `BrowseTree`

```
ROOT（"影視"）
├─ VOD（"點播"）
│   ├─ 站点 → 分类 → 筛选 → 列表 → 详情（可播放）
│   └─ VOD_KEEP（收藏）
└─ LIVE（"直播"）
    ├─ 分组 → 频道
    └─ LIVE_KEEP（收藏）
```

- 节点用 `MediaItem` 表示，`mediaId` 是自造字符串（站点 key、分类 id、详情 id 组合），`BrowsePlayback.from(item)` 能从中还原出播放参数。
- 文件夹节点带 `CONTENT_STYLE_BROWSABLE_HINT` / `CONTENT_STYLE_SINGLE_ITEM_HINT`，告诉系统客户端"这是列表还是单集"。
- 收藏节点 id 固定为 `VOD_KEEP` / `LIVE_KEEP`，与数据库 `Keep` 表对应。

## `BrowseSearch`

系统侧搜索（Android Auto 的搜索框）走这里，和 UI 的 `SearchActivity` 是两套实现：

- 并发向所有可用站点发起搜索，**总超时 5 秒**（`TIMEOUT_SECONDS`），先到的先返回；
- 结果按 `generation` 分代缓存，切关键词会作废旧结果；
- `score()` 按标题匹配度排序，最多保留 50 条候选（`CATALOG_LIMIT`）；
- 分页由 `getResults(query, page, pageSize)` 提供。

UI 侧搜索见 `SiteViewModel.search` 与 `SearchActivity`；两边不要混用缓存。

## 数据流

**分类列表**

```
TypeFragment / VodFragment
  → SiteViewModel.getCategory(tid, pg, filter, extend)
  → SiteApi.categoryContent(site, ...)
  → Spider.categoryContent(...)（jar / js / py / node）
  → Result → 适配器渲染
```

**详情**

```
VodActivity / VideoActivity
  → SiteViewModel.getDetail(id)
  → Spider.detailContent([id])
  → Vod（含 flags → episodes）
```

**收藏与历史**

| 数据 | 表 | 入口 |
|---|---|---|
| 收藏 | `Keep`（`siteId` + `vodId` + `type`） | `KeepActivity`、详情页收藏按钮、`BrowsePlayback.toggleKeep()` |
| 历史 | `History`（按配置 id 隔离） | `HistoryActivity`、播放进度自动写入 |
| 站点缓存 | `Site` | 配置加载时写入，用于"最近使用"排序 |

`History` 默认保留 60 天（`Constant.HISTORY_TIME`），清理在 `HistoryDao` 侧做。

## 无痕模式

`Setting.isIncognito()` 打开后：

- 不写 `History`、不更新 `Keep` 的"最近观看"时间；
- 首页不显示"继续观看"；
- 播放结束不上报进度。

无痕是"读取配置项 + 在写入点判断"，没有独立的存储层。改播放链路时务必保留这些判断，否则会悄悄污染用户历史。

## 改 UI 时的注意点

- **列表项模型不统一**：`Vod`（搜索结果 / 详情）、`Episode`（选集）、`Flag`（线路）、`Channel`（直播频道）是四种 bean，别指望一个 adapter 通吃。
- **分页与筛选状态在 Fragment 里**：TV 的 `TypeFragment` 把 `pg` / `filter` / `extend` 放在自己的字段里，页面重建会重置；如果要做"返回保留位置"，需要自己存 `savedInstanceState`。
- **`Result` 可能带 `list`、`page`、`pagecount`、`limit`、`total`**，列表是否还有下一页要看 `page < pagecount`，不要用 `list.size()` 判断。
- **搜索是并发且可能部分失败的**：某站点超时不应该让整个搜索页报错，按"有结果就展示"处理。
