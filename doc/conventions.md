# 代码与文档约定

上游是"能跑就行"的风格：几乎不写注释、不做分层抽象、一个类几百行。本分支不打算整体重构（那会让同步变成灾难），但**新写的定制代码必须比上游克制**。下面是本仓库的约定，和上游冲突时，新文件按本约定，改旧文件按上游风格。

## Java 代码

- **语言级别**：Java 21。可以用 `var`、`switch` 表达式、`record`、模式匹配；上游已在用 `switch` 表达式与 `instanceof` 模式。
- **缩进**：4 空格，不用 tab；单行 `if` 也带花括号（上游不完全遵守，新代码遵守）。
- **命名**：类 `UpperCamel`，方法与字段 `lowerCamel`，常量 `UPPER_SNAKE`。UI 类沿用上游后缀：`XxxActivity` / `XxxFragment` / `XxxDialog` / `XxxAdapter` / `XxxHolder` / `XxxPresenter`。
- **成员顺序**：静态常量 → 静态单例 `Loader` → 字段 → 生命周期 → 公开方法 → 私有方法。与上游保持一致，便于 diff。
- **单例**：沿用 `private static class Loader { static final X INSTANCE = new X(); }`，不要引入新框架。
- **异步**：`Task.execute` / `Task.submit`（`catvod` 的线程池）；主线程回调用 `App.post`。不要自己 `new Thread`，除非是长驻运行时（如 Node 启动线程）。
- **提示**：`Notify.show()`；错误文案走 `R.string`，不要硬编码中文。
- **日志**：`PlaybackLog` / `Logger` 已在用；调试日志上线前删掉，或收进 `PlayerSetting.isDebug()`。

## 定制代码的隔离

1. **新页面 / 新控件放新文件**，类名带 `Cf` 前缀（Custom Fongmi）或放在 `ui/custom/cf/` 子包，便于一眼认出"这是我加的"。
2. **必须改上游文件时**：
   - 改动尽量收敛到一个方法；
   - 加一行标记注释，格式固定：

```java
// custom: 首页改为横向卡片，原逻辑见 upstream fongmi 分支
```

   - 在 [upstream-sync.md](upstream-sync.md) 的定制登记表补一行。
3. **不要复制上游类再改**。复制等于把未来的上游修复永久冻结在副本里。优先继承、组合、或在上游扩展点上挂。
4. **不要批量重排 import / 格式化**。一格式化，整个文件在 merge 时都算改动。

## 资源与主题

- **不要改上游已有的颜色、尺寸、style 键值**。要换配色就新增 `colors_cf.xml` / `themes_cf.xml`，在定制 style 里引用。
- **不要改 `strings.xml` 里已有的文案键**。要改文案就新增键，或在定制页面里用自己的键。
- **新布局命名**：`activity_cf_xxx.xml` / `view_cf_xxx.xml` / `adapter_cf_xxx.xml`，和上游布局区分。
- **尺寸单位**：TV 端是 960×540 设计稿（AndroidAutoSize），写 `dp` 时按这个基准换算；手机端是常规 dp。详见 [ui-theme.md](ui-theme.md)。

## 事件与状态

- 跨页面通知优先用已有事件（`ConfigEvent` / `RefreshEvent` / `StateEvent`），不要新造一套观察者。
- `BaseActivity` 已经 `EventBus.register(this)`，子类不要再注册；`BaseFragment` 同理，先看基类。
- 事件只传"发生了什么"，不传大对象；需要数据就回查 `VodConfig` / `PlayerManager`。
- `RefreshEvent.theme()` 会触发页面 `recreate()`，不要在主题刷新回调里再发主题事件。

## 数据库

- 改动实体或表结构必须升 `AppDatabase.VERSION` 并补 `Migrations`；当前版本 36。
- 升级策略里有 `fallbackToDestructiveMigration(true)`，意味着漏写迁移不会崩，但会**清空用户数据**。发布前必须补迁移。
- 查询沿用 DAO 注解；不要在 UI 层拼 SQL。

## 提交规范

```
<type>(<scope>): <一句话>

<body：为什么改，改了什么边界>

<footer：同步提交写 Upstream-Commit: <sha>>
```

- `type`：`feat` `fix` `refactor` `style` `docs` `chore` `build` `sync`
- `scope`：`ui-leanback` `ui-mobile` `player` `config` `doc` `sync` 等
- 一次提交只做一件事；UI 改造按批次提交，便于单独回滚
- 同步上游用 `sync: merge upstream/fongmi @<sha>`，body 列出冲突文件与处理方式
- 不提交 `local.properties`、`Release/`、`build/`、`*.jks`

## 文档约定

- **目录**：`doc/`，扁平结构，kebab-case 文件名，不建子目录（与轻阅读一致）。
- **语言**：简体中文；类名、路径、命令、配置键保持原文。
- **结构**：H1 标题 + 开头一句话结论；正文用表格和短段落；结尾不写"最后更新/作者"，时间由 git 记录。
- **链接**：仓库内链接一律相对路径 `doc/xxx.md`；不要写 `docs/`。
- **事实优先**：写"当前代码里是什么"，不写"应该是什么"。推测必须标注"待确认"。
- **同步维护**：改了某块代码，顺手改对应文档；新增页面/模块时同步更新 [README.md](../README.md) 的文档导航和 [file-map.md](file-map.md)。
- **不重复上游**：爬虫协议、配置字段这类上游已维护的内容，只写"在哪、怎么用、和本分支的关系"，不复述全文；需要细节时链到上游站点。
