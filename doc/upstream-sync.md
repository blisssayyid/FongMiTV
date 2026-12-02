# 上游同步原则

这份 fork 的价值在于"上游继续修 bug、加站点，我继续改 UI"。UI 改造会持续几个月，所以**同步难度必须在第一天就被设计进去**，而不是等冲突爆炸了再补救。

## 分支模型

```
FongMi/TV (upstream)          blisssayyid/FongMiTV (origin)
      fongmi  ────fetch────▶  fongmi   ← 只做上游镜像，永不提交
        │                       │
        │                    merge（单向）
        ▼                       ▼
   上游持续前进            custom     ← 唯一工作 / 发布分支
```

- **`fongmi`**：本地镜像，只允许 `git merge --ff-only upstream/fongmi` 或脚本里的 fetch 更新。任何提交都不许落在这条分支上。
- **`custom`**：所有定制、文档、发布都在这。`custom` 相对 `upstream/fongmi` 的提交数，就是"同步负债"的可观测指标。
- **不用 rebase 同步**。`custom` 已推送过，rebase 会重写历史，之后每次同步都要 force push，风险远大于收益。统一用 merge。

## 远端配置

```powershell
git remote add upstream https://github.com/FongMi/TV.git   # 只需一次
git fetch upstream --prune
git remote -v
```

`origin` 指向自己的 fork，`upstream` 指向上游。不要给 `origin` 配 push 到 upstream 的 URL，也不要把 `upstream` 当成可推送远端。

## 同步流程

推荐用脚本（`scripts/sync-upstream.ps1`，见下），它只做 fetch、报告分叉、merge，**不自动解冲突、不自动 push**：

```powershell
# 只看差距，不动工作区
.\scripts\sync-upstream.ps1 -Check

# fetch + 合并 upstream/fongmi 到当前 custom
.\scripts\sync-upstream.ps1
```

脚本的确定性行为：

- 分支不是 `custom`、或工作区不干净时直接退出（`-Force` 可跳过，不推荐）；
- 合并后如果 `README.md` 被上游改动（无论自动合并还是冲突），自动恢复成本分支版本；合并成功时把恢复并入合并提交，保持工作区干净；
- 有冲突时列出冲突文件、打印处理步骤，以退出码 1 结束，把合并状态留给你处理。

等价的纯手工流程：

```powershell
git switch custom
git status                       # 必须干净；有未提交改动先提交或 stash
git fetch upstream --prune
git log --oneline HEAD..upstream/fongmi     # 上游新增了什么
git log --oneline upstream/fongmi..HEAD     # 我改了什么（同步负债）
git merge upstream/fongmi --no-edit
# 有冲突：逐个解决 → git add → git commit（或 git merge --continue）
git push origin custom
```

冲突时的判定顺序：

1. **只在上游改的文件** → 直接取上游。
2. **只在我方改的文件** → 保留我方。
3. **双方都改** → 先看是不是"高冲突区"（下表），按策略处理；拿不准就保留上游代码结构，把我的改动重新叠上去，而不是把两边代码硬拼。

放弃本次合并：`git merge --abort`。已经 commit 但没 push：`git reset --hard ORIG_HEAD`。

## 冲突最小化的四条手段

按优先级从高到低，能停在前面就不要往后走：

| 优先级 | 手段 | 说明 | 同步冲突 |
|---|---|---|---|
| 1 | **新增文件 / 新增包** | 新页面、新控件、新主题资源都放新文件；从旧类继承或组合，而不是原地重写 | 几乎为零 |
| 2 | **独立命名空间** | 定制 UI 放 `ui/custom/` 下自己的子包或新目录，类名带前缀（如 `Cf` / `Mine`） | 低 |
| 3 | **单点扩展** | 上游已有扩展点（`BaseActivity.customWall()`、`BaseDiffAdapter`、`PlaybackButtonsView`、`SettingPanelViews`）优先挂在扩展点上 | 中，改动行数少 |
| 4 | **原地修改** | 必须改上游类时：改动集中在一个方法、加 `// custom:` 注释、登记到下面的表 | 高，需要每次同步复查 |

硬规则：**一个定制点只允许落在一个地方**。同一功能既改 `BaseActivity` 又复制一份 `VideoActivity`，同步时会同时踩两个坑。

## 冲突高发区

| 文件 / 目录 | 为什么会冲突 | 同步策略 |
|---|---|---|
| `README.md` | 本仓库整篇重写为索引 | **本地主导**：脚本会自动恢复成本地版本；手工合并时用 `git checkout --ours README.md`，再读上游 diff，值得吸收的补进索引 |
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

- `doc/` 下全部是新增文件，`merge upstream/fongmi` 时不会产生任何冲突；
- 文档里引用路径一律写 `doc/xxx.md`，不要写 `docs/`；
- 如果哪天要写会被构建读取的文档（目前没有），再单独讨论放哪。

## 定制登记表

每次改上游文件都往这里加一行。它的作用是：下次同步出现冲突时，能立刻知道"这块是我改的、为什么改、能不能让"。

| 日期 | 文件 / 位置 | 改了什么 | 原因 | 可让性 |
|---|---|---|---|---|
| 2026-12-02 | `README.md` | 整篇重写为项目索引 | 原 README 只有三行简介，无法承载长期维护信息 | 不可让（本地主导） |
| 2026-12-02 | `doc/`（新增） | 全量源码文档与同步原则 | 长期维护与 UI 改造需要 | 无冲突 |
| 2026-12-02 | `scripts/sync-upstream.ps1`（新增） | 同步脚本 | 降低同步操作成本 | 无冲突 |

> 之后每批 UI 改动结束，补一行。日期用提交日期，文件写相对路径，原因一句话。

## 合并后验收清单

同步不是"merge 成功"就结束。每次合并后至少跑一遍：

- [ ] `git status` 干净，`git log --oneline -5` 里能看到上游 commit
- [ ] `.\gradlew assembleLeanbackDebug` 通过（首次或改了 manifest / gradle 时再跑 `assembleMobileDebug`）
- [ ] 装到 TV：能进首页、能切分类、能搜索
- [ ] 点播：选一部剧 → 选集 → 起播 → 暂停 / 拖动 / 切集 / 退出重进能续播
- [ ] 直播：能进列表、能换台、EPG 不崩
- [ ] 设置：播放器 / 输出 / 弹幕 / 预加载 / 模块五个页面都能进
- [ ] 定制 UI 的关键页面截图对比一次（防止上游样式把定制覆盖掉）
- [ ] `README.md` 仍是本地版本；`doc/` 未被上游改动影响
- [ ] `git push origin custom`，并在提交信息里写明同步的上游 commit

## 禁止事项

- 在 `fongmi` 分支上提交、amend 或 rebase。
- 对 `custom` 做 `push --force`（除非确认远端只有自己，且已备份）。
- 同步时"顺手"格式化整个文件——这会把上游的每一行都变成冲突。
- 把上游代码整段复制进定制类再改，导致同一逻辑两份实现。
- 为了让构建过而改 `.gitignore` 忽略上游文件。
