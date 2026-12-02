# 上游同步原则

这份 fork 的价值在于"上游继续修 bug、加站点，我继续改 UI"。UI 改造会持续几个月，所以**同步难度必须在第一天就被设计进去**，而不是等冲突爆炸了再补救。

同步只用一种方式：**GitHub 网页把镜像分支快进，本地手动合并进 `custom`**。不依赖脚本，也不在网页上做合并。日常在 Android Studio 里点，冲突也在它的编辑器里解决；命令行的写法作为备选留在下面。

## 一次同步长什么样

1. **网页**：在自己 fork 的 `fongmi` 分支点 **Sync fork → Update branch**。隔一两周点一次，别攒到几个月。
2. **Android Studio**：Fetch（`Ctrl+T`），把远端最新位置拿到本地。
3. **Android Studio**：切到 `custom`，Git 日志里右键 **`origin/fongmi`** → Merge into current。
4. **收尾**：解决冲突（如有）→ 恢复本地 `README.md` → push → 跑一遍验收清单。

下面按这四步展开。

## 分支与远端

```
FongMi/TV (上游)                blisssayyid/FongMiTV (origin)
   fongmi  ──网页 Sync fork──▶  fongmi   ← 远端镜像，只由网页维护
                                  │
                                  │ git merge（本地手动）
                                  ▼
                                custom   ← 唯一工作 / 发布分支
```

- **`origin/fongmi`**：镜像分支。只通过 GitHub 的「Sync fork」快进，不在上面提交。
- **`custom`**：所有定制、文档、发布都在这。`custom` 相对 `origin/fongmi` 的提交数，就是"同步负债"的可观测指标。
- **本地 `fongmi` 分支**：可留可不留。留着容易和 `origin/fongmi` 混淆（网页同步不会更新它），合并时一律用 `origin/fongmi`；嫌乱可以删掉本地分支，远端不受影响：

```powershell
git branch -D fongmi
```

- **`upstream` 远端**：可选。只有想在本地直连上游（不走网页）时才需要配：

```powershell
git remote add upstream https://github.com/FongMi/TV.git
```

## 第一步：网页同步镜像

1. 打开自己 fork 的 `fongmi` 分支页面；
2. 落后时会出现 **Sync fork → Update branch**，点它，快进到上游 HEAD；
3. 同步只改远端，本地要 `git fetch origin` 才看得到。

**只在 `fongmi` 上点这个按钮。** `custom` 上游不存在，没有同步入口；如果哪天在某个分支上看到「Discard commits」，那是删除提交的按钮，永远不要点。

## 第二步：本地合并进 `custom`

日常操作用 Android Studio 就够，冲突也直接在它的冲突编辑器里点。只有两件事必须记牢：**先 fetch**，**合完把 README 改回来**。

### 方式 A：Android Studio（日常走这条）

1. **先 fetch。** 用左侧 Git 面板工具栏的 Fetch，或菜单 `Git → Fetch`。**不要用 `Ctrl+T`（Update Project）**——它按设置可能直接 pull / merge，正好绕过了你要看的中间状态。网页同步只改远端仓库，不 fetch 的话，你右键的那条 `origin/fongmi` 还是本地缓存的旧位置，合并等于没做。
2. **切到 `custom`**，工作区保持干净（有未提交改动先 stash 或提交）。
3. Git 日志里找到 **Remote → origin → fongmi**，右键 → **Merge 'origin/fongmi' into 'custom'**（有些版本显示为 Merge into Current）。
4. 有冲突时 AS 会弹窗列出文件，双击进三方对比，逐个选择接受哪边，全部处理完点 **Merge**。
5. 合并完成后补两条命令，把 README 抢回来（Terminal 面板）：

```powershell
git checkout HEAD^ -- README.md   # HEAD^ = 合并前的 custom
git commit --amend --no-edit
```

6. Push。

这一步的坑在于：AS 的合并在**没有冲突时会直接生成合并提交，不会停下来问你**，上游 README 就这么被带进来了。所以第 5 步不是可选项。`HEAD^` 一定是合并前的 `custom`，因为这时候 HEAD 已经指向合并提交。

**别右键错分支。** 日志里有两个 `fongmi`：Remote 下的 `origin/fongmi`（要合的这个）和本地分支 `fongmi`（网页同步永远不更新它）。嫌容易点错，直接删本地分支：

```powershell
git branch -D fongmi
```

### 方式 B：命令行（想先停住、或冲突多时）

```powershell
git switch custom
git status                                  # 必须干净
git fetch origin
git log --oneline HEAD..origin/fongmi       # 上游新增了什么
git log --oneline origin/fongmi..HEAD       # 我改了什么（同步负债）

git merge --no-commit --no-ff origin/fongmi
git status                                  # 检查有没有 README.md
git checkout HEAD -- README.md              # 有就恢复成本地版本
# 有冲突：在 AS 里解决 → git add → 继续
git commit
git push origin custom
```

`--no-commit` 让合并停在"已暂存未提交"，此时 AS 会把这批冲突文件列出来让你点，README 也还没进提交，所以 `git checkout HEAD -- README.md` 直接生效，不用 `--amend`。冲突多、或者想先看一遍上游到底改了什么再决定，用这条更稳。

冲突时的判定顺序：

1. **只在上游改的文件** → 取上游；
2. **只在我方改的文件** → 保留我方；
3. **双方都改** → 先看是不是"冲突高发区"（下表），按策略处理；拿不准就保留上游代码结构，把我的改动重新叠上去，而不是把两边代码硬拼。

放弃与回滚：

```powershell
git merge --abort           # 还没提交
git reset --hard ORIG_HEAD  # 已提交、未推送
```

## 网页同步能做什么、不能做什么

| 场景 | 网页上的表现 | 实际效果 |
|---|---|---|
| `fongmi` 落后、无独有提交 | Sync fork → Update branch | 快进 `origin/fongmi`，不产生合并提交 |
| `fongmi` 与上游一致 | up to date，无按钮 | 无操作 |
| `fongmi` 有独有提交、又落后（分叉） | 只有 **Discard commits** | 强制重置镜像分支，丢失提交 |
| `custom` | 没有同步入口 | 只能本地合并 |
| 网页已同步、本地没 fetch | 本地仍显示旧状态 | 必须先 `git fetch origin` |

一句话：**网页负责"把镜像拉齐"，git 负责"把上游合进来"。** 两者不能互相替代。

## 冲突最小化的四条手段

按优先级从高到低，能停在前面就不要往后走：

| 优先级 | 手段 | 说明 | 同步冲突 |
|---|---|---|---|
| 1 | **新增文件 / 新增包** | 新页面、新控件、新主题资源都放新文件；从旧类继承或组合，而不是原地重写 | 几乎为零 |
| 2 | **独立命名空间** | 定制 UI 放自己的子包，类名带前缀（如 `Cf`） | 低 |
| 3 | **单点扩展** | 上游已有扩展点（`BaseActivity.customWall()`、`BaseDiffAdapter`、`PlaybackButtonsView`）优先挂在扩展点上 | 中，改动行数少 |
| 4 | **原地修改** | 必须改上游类时：改动集中在一个方法、加 `// custom:` 注释、登记到下面的表 | 高，需要每次同步复查 |

硬规则：**一个定制点只允许落在一个地方**。同一功能既改 `BaseActivity` 又复制一份 `VideoActivity`，同步时会同时踩两个坑。

## 冲突高发区

| 文件 / 目录 | 为什么会冲突 | 同步策略 |
|---|---|---|
| `README.md` | 本仓库整篇重写为索引 | **本地主导**：合并后必须恢复本地版本——AS 路径用 `git checkout HEAD^ -- README.md` 再 `commit --amend`，命令行路径用 `git checkout HEAD -- README.md`；冲突时用 `git checkout --ours README.md` |
| `app/build.gradle` | 版本号、依赖、flavor、签名 | 版本号跟上游；定制依赖单独加行；改动登记 |
| `settings.gradle` | 新增模块 | 只在上游也加模块时冲突，按上游结构合并 |
| `app/src/main/AndroidManifest.xml` | 新增 Activity / 权限 / queries | 新组件尽量放 flavor manifest；主 manifest 改动保持小块 |
| `app/src/main/res/values/*` | 颜色、样式、字符串 | **不要改上游键值**；新增键、新增 style 文件 |
| `app/src/*/java/.../ui/activity/*` | 页面结构与生命周期 | 优先继承 + 覆盖；必须改时集中在一个方法 |
| `app/src/*/res/layout/*` | 布局 | 新建布局给新页面；改旧布局时一次只动一个区块 |
| `app/src/main/java/.../player/*` | 播放链路 | 除非必要不要碰；播放器 UI 走 `ui/` 层 |
| `website/**` | 上游文档站 | 本分支不改站点；要改另起目录 |
| `.gitignore` | 上游忽略 `/docs/` | **不改**。文档放 `doc/`，天然绕开 |

## 文档目录为什么叫 `doc/`

上游 `.gitignore` 第 16 行是 `/docs/`。如果按惯例把文档放 `docs/`，结果只有两种：被 git 忽略（文档进不了仓库），或者改 `.gitignore`（多一个永久冲突点）。所以本仓库统一用 **`doc/`**，并且：

- `doc/` 下全部是新增文件，`merge origin/fongmi` 时不会产生任何冲突；
- 文档里引用路径一律写 `doc/xxx.md`，不要写 `docs/`；
- 如果哪天要写会被构建读取的文档（目前没有），再单独讨论放哪。

## 定制登记表

每次改上游文件都往这里加一行。它的作用是：下次同步出现冲突时，能立刻知道"这块是我改的、为什么改、能不能让"。

| 日期 | 文件 / 位置 | 改了什么 | 原因 | 可让性 |
|---|---|---|---|---|
| 2026-12-02 | `README.md` | 整篇重写为项目索引 | 原 README 只有三行简介，无法承载长期维护信息 | 不可让（本地主导） |
| 2026-12-02 | `doc/`（新增） | 全量源码文档与同步原则 | 长期维护与 UI 改造需要 | 无冲突 |
| 2026-12-02 | `app/src/main/AndroidManifest.xml` | application 主题改为 `Theme.Cf` | 全 App 深色化 | 不可让（1 行） |
| 2026-12-02 | `app/src/{leanback,mobile}/res/values/styles.xml` | `postSplashScreenTheme` 指向 `Theme.Cf`；`Vod.Grid/Large/List` 圆角 12dp | 启动后不闪回浅色、卡片圆角统一 | 可让（上游若重做主题则跟随） |
| 2026-12-02 | `app/src/leanback/res/layout/*`（卡片、首页、详情、控制条、设置） | 间距 / 字号 / 圆角微调 | 深色影院风 | 大部分可让，冲突时保留上游结构、重贴数值 |
| 2026-12-02 | `app/src/leanback/res/drawable/*` + `color/text.xml` | 焦点态与圆角统一、选中色改强调蓝 | 视觉一致 | 可让 |
| 2026-12-02 | `app/src/mobile/res/drawable/*`、`fragment_type.xml`、`adapter_vod_rect.xml` | 圆角与字号跟随 TV | 两端一致 | 可让 |

> 之后每批 UI 改动结束，补一行。日期用提交日期，文件写相对路径，原因一句话。

## 合并后验收清单

同步不是"merge 成功"就结束。每次合并后至少跑一遍：

- [ ] `git status` 干净；`git log --oneline -5` 里能看到合并提交与上游 commit
- [ ] **`README.md` 仍是本地版本**（`git diff origin/fongmi -- README.md` 只反映你的重写）；AS 里合并的，确认那条 `--amend` 已执行，合并提交里没有被带进上游 README
- [ ] `.\gradlew assembleLeanbackDebug` 通过（改了 manifest / gradle 时再跑 `assembleMobileDebug`）
- [ ] 装到 TV：能进首页、能切分类、能搜索
- [ ] 点播：选一部剧 → 选集 → 起播 → 暂停 / 拖动 / 切集 / 退出重进能续播
- [ ] 直播：能进列表、能换台、EPG 不崩
- [ ] 设置：播放器 / 输出 / 弹幕 / 预加载 / 模块五个页面都能进
- [ ] 定制 UI 的关键页面截图对比一次（防止上游样式把定制覆盖掉）
- [ ] 有冲突处理的，补一行到上面的定制登记表
- [ ] `git push origin custom`，提交信息写明同步的上游 commit

## 禁止事项

- 在 `fongmi` 分支上提交、amend 或 rebase（无论本地还是远端）。
- 把本地 `fongmi` 当合并源——它不随网页同步更新，合它等于合一份过期的上游。
- 在网页上点「Discard commits」同步任何分支。
- 对 `custom` 做 `push --force`（除非确认远端只有自己，且已备份）。
- 同步时"顺手"格式化整个文件——这会把上游的每一行都变成冲突。
- 把上游代码整段复制进定制类再改，导致同一逻辑两份实现。
- 为了让构建过而改 `.gitignore` 忽略上游文件。
