# 数据库与备份

## 总览

`db/AppDatabase`：Room，库名 `tv`，当前 `VERSION = 36`，`allowMainThreadQueries()` 打开（上游历史选择，别在 UI 里学）。

7 个实体：

| 实体 | 作用 | 关键字段 |
|---|---|---|
| `Config` | 配置源（点播 / 直播 / 壁纸） | `type` `url` `json` `name` `home` `parse`，唯一索引 `(url,type)` |
| `Site` | 站点 | `key` `name` `api` `ext` `jar` `type` `searchable` `quickSearch` |
| `Live` | 直播源 / 频道组 | `key` `name` `url` `groups` `logo` `epg` `ua` |
| `History` | 播放进度 | 主键 `key`（`siteKey@@vodId@@cid`，分隔符 `AppDatabase.SYMBOL = "@@@"`），`position` `duration` `cid` `speed` `scale` `opening` `ending` |
| `Keep` | 收藏 | `siteId` `vodId` `type` `name` `pic` `remark` |
| `Track` | 音轨 / 字幕选择记忆 | `key` `type` `name` `lang` |
| `Device` | 局域网设备 | 设备名、地址、同步开关 |

DAO 一一对应：`ConfigDao` `SiteDao` `LiveDao` `HistoryDao` `KeepDao` `TrackDao` `DeviceDao`，基类 `BaseDao`。

## 迁移

`Migrations` 里目前有 `30→31` 到 `35→36` 六段。规则：

- **改实体字段必须同时**：升 `VERSION`、加 `Migrations.MIGRATION_x_y`、在 `AppDatabase.create()` 里 `.addMigrations(...)`。
- `fallbackToDestructiveMigration(true)` 是**兜底不是许可**：漏迁移不会崩，但会静默清库。用户丢收藏/历史只会觉得"应用有问题"。
- `allowMainThreadQueries()` 意味着主线程查询不会抛 `IllegalStateException`，但卡顿不会被发现。新增重查询请自己放后台。

## 备份与恢复

`BackupManager`：

- 格式：`<yyyy-MM-dd>.tv`（历史遗留 `tv-*.bk.gz` 会自动迁移成新格式）；
- 保留：最近 7 份（`MAX_BACKUPS`），按修改时间倒序裁剪；
- 触发：`HomeActivity.onDestroy()` 且实例计数归零、非配置变更时备份；也可从设置页手动备份 / 恢复；
- 内容：整库 + 偏好，恢复后需要重新加载配置（`VodConfig.init().load()`）。

恢复是覆盖式，不合并。跨设备同步走的是另一条路（本地 HTTP 的 `/action?sync`），见 [local-server.md](local-server.md)。

## 常见坑

- `History` 的主键不是自增 id，而是字符串 `key`；换站点 key 或配置 id 后，旧历史不会自动迁移，表现是"续播没了"。
- `Config` 的 `notice` / `danmaku` / `assrt` 标了 `@Ignore`，不会落库；从数据库读出来的配置没有这三个字段，需要重新拉远程配置。
- 收藏按 `type` 区分点播与直播；删除配置时 `Config.delete()` 会级联删该配置下的 `History` 与 `Keep`，这是有意的。
- 备份文件里有完整观看历史，属于隐私数据；不要提交、不要上传到公开位置。
