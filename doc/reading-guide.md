# 阅读指南：怎么读这个仓库

给未来的自己（和任何接手的人）。目标不是"读完 500 个文件"，而是**在需要改某处时，能在 10 分钟内定位到该读的 3 个文件，并判断改动会不会污染上游**。

## 阅读顺序

第一遍只读主干，不碰细节：

1. [architecture.md](architecture.md)：三层结构、启动链路、三条数据流；
2. [build.md](build.md)：怎么编出一个能装的包（这一步跑通，后面才有意义）；
3. [playback-vod.md](playback-vod.md) + [player.md](player.md)：一次点播从点击到出画面；
4. [ui-leanback.md](ui-leanback.md) + [ui-theme.md](ui-theme.md)：界面是怎么拼出来的；
5. [upstream-sync.md](upstream-sync.md)：改任何东西之前先知道代价。

第二遍按需读：要做 UI 就看 `20-ui` 那一组；要调源就看 [spider-loader.md](spider-loader.md) 与 [parsing.md](parsing.md)；要动服务就看 [local-server.md](local-server.md) 与 [media-service.md](media-service.md)。

## 每个包怎么读

不要从第一个文件顺序读。按"入口 → 状态 → 出口"读：

| 包 | 先读 | 再读 | 可以跳过 |
|---|---|---|---|
| `ui/activity` | `onCreate` / `onStart` | 事件回调、`onKeyDown` | 纯布局代码 |
| `playback/*` | `XxxPlaybackController` 的公开方法 | `XxxState`、`XxxPolicy` | 日志与判空 |
| `player/*` | `PlayerManager` | `PlayerEngine` 接口 | 两个引擎的实现细节（除非调播放） |
| `api/config` | `BaseConfig` 生命周期 | 各 `XxxConfig.load` | 字段 getter |
| `api/loader` | `BaseLoader` 的分发 | 单个 loader 的 `getSpider` | JS / Python 桥内部 |
| `server` | `Server.start` + `Nano.serve` | `process/*` 的 `isRequest` | 具体的响应封装 |
| `db` | `AppDatabase` | 用到的 DAO | 迁移历史（除非改表） |
| `bean` | 用到的那个 bean 的字段 | `toJson/fromJson` | 其余 |

## 判断"能不能改"的四问

改任何一段代码前，依次问：

1. **这是上游文件吗？** 是 → 优先找扩展点；没有扩展点就新建子类 / 新文件，最后才原地改。
2. **改完会不会影响另一个 flavor？** 在 `main` 里的改动两端都受影响；只改一端就放 flavor 目录。
3. **这是 UI 还是逻辑？** UI 在 `ui/`，播放规则在 `playback/`，引擎能力在 `player/`。跨层改动要拆成两个提交。
4. **同步时会冲突吗？** 会 → 改动收敛到一个方法、加 `// custom:`、登记到 [upstream-sync.md](upstream-sync.md)。

四问里有一个答不上来，就先读代码，不要动手。

## 怎么验证"我读懂了"

- 能不看代码说出：点播从 `VodActivity` 到出画面经过哪 4 个类；
- 能指出：首页海报的圆角、字号、颜色分别定义在哪个文件；
- 能解释：为什么 MPV 装了却仍走 Exo（`PlayerEngineFactory.resolve` 的四个条件）；
- 能说出：改 `app/build.gradle` 的版本号，同步时会不会冲突、为什么；
- 能画出：`custom` 与 `origin/fongmi` 的分叉关系，以及一次同步的 4 个步骤（网页快进镜像、fetch、merge、验收）。

答不上来的那一条，就是下一篇要读的文档。

## 读代码的三个习惯

1. **先看调用方，再看实现**。`grep` 类名，确认它被谁用、在哪个线程用。
2. **先看生命周期，再看业务**。`onCreate` / `onStart` / `onStop` 的顺序决定了状态什么时候有效。
3. **先看默认值，再看分支**。设置项、开关、`null` 判断决定了"大多数用户实际走哪条路"。

## 不要做的事

- 不要试图"通读并重构"。上游每周都在变，重构等于给自己造冲突。
- 不要相信注释。这个仓库几乎没有注释，以代码为准；本目录的文档也可能滞后，发现不一致先核对代码，再改文档。
- 不要把"我觉得应该这样"写进文档。写"当前代码是这样"，推测标注"待确认"。
