<#
.SYNOPSIS
    把上游 FongMi/TV 的 fongmi 分支同步进当前定制分支（默认 custom）。

.DESCRIPTION
    只做四件事：确保 upstream 远端存在、fetch、报告分叉、merge。
    不自动解决冲突，不自动提交冲突，不 push。

.PARAMETER Check
    只 fetch 并报告差距，不改工作区。

.PARAMETER NoFetch
    跳过 fetch，直接用本地已有的 upstream/fongmi。

.PARAMETER Branch
    允许在哪个分支上执行合并，默认 custom。

.PARAMETER Force
    工作区不干净 / 分支不符时仍然继续（不推荐）。

.EXAMPLE
    .\scripts\sync-upstream.ps1 -Check

.EXAMPLE
    .\scripts\sync-upstream.ps1
#>
[CmdletBinding()]
param(
    [switch]$Check,
    [switch]$NoFetch,
    [string]$Branch = "custom",
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$UpstreamUrl = "https://github.com/FongMi/TV.git"
$UpstreamRef = "upstream/fongmi"

function Invoke-Git {
    param([string[]]$GitArgs)
    $output = & git @GitArgs 2>&1
    $code = $LASTEXITCODE
    return [pscustomobject]@{
        Code   = $code
        Output = ($output | Out-String).Trim()
    }
}

function Write-Step([string]$Text) {
    Write-Host ""
    Write-Host "==> $Text" -ForegroundColor Cyan
}

function Fail([string]$Text) {
    Write-Host ""
    Write-Host "!!  $Text" -ForegroundColor Red
    exit 1
}

$rootResult = Invoke-Git @("rev-parse", "--show-toplevel")
if ($rootResult.Code -ne 0 -or -not $rootResult.Output) { Fail "当前目录不是 git 仓库。" }
$root = $rootResult.Output
Set-Location -LiteralPath $root
Write-Host "仓库：$root"

# 1. upstream 远端
$remote = Invoke-Git @("remote", "get-url", "upstream")
if ($remote.Code -ne 0) {
    Write-Step "未配置 upstream，添加 $UpstreamUrl"
    $added = Invoke-Git @("remote", "add", "upstream", $UpstreamUrl)
    if ($added.Code -ne 0) { Fail "添加 upstream 失败：$($added.Output)" }
} else {
    Write-Host "upstream：$($remote.Output)"
}

# 2. fetch
if (-not $NoFetch) {
    Write-Step "fetch upstream"
    $fetched = Invoke-Git @("fetch", "upstream", "--prune")
    if ($fetched.Code -ne 0) { Fail "fetch 失败（网络或认证问题）：$($fetched.Output)" }
}

$head = Invoke-Git @("log", "-1", "--format=%h %ad %s", "--date=short", $UpstreamRef)
if ($head.Code -ne 0) { Fail "找不到 $UpstreamRef，检查上游分支是否改名。" }
Write-Host "上游 HEAD：$($head.Output)"

# 3. 当前状态
$current = (Invoke-Git @("rev-parse", "--abbrev-ref", "HEAD")).Output
Write-Host "当前分支：$current"
if ($current -ne $Branch -and -not $Force) {
    Fail "当前不在 $Branch 分支。切换后再执行，或加 -Force 明确要在 $current 上合并。"
}

$dirty = (Invoke-Git @("status", "--porcelain")).Output
if ($dirty -and -not $Check) {
    Write-Host "工作区有未提交改动：" -ForegroundColor Yellow
    Write-Host $dirty
    if (-not $Force) { Fail "先提交或 stash，再同步。加 -Force 可跳过此检查（不建议）。" }
}

# 4. 分叉统计
$behind = [int]((Invoke-Git @("rev-list", "--count", "HEAD..$UpstreamRef")).Output)
$ahead = [int]((Invoke-Git @("rev-list", "--count", "$UpstreamRef..HEAD")).Output)

Write-Step "分叉情况"
Write-Host ("上游领先本分支：{0} 个提交" -f $behind)
Write-Host ("本分支领先上游：{0} 个提交（同步负债）" -f $ahead)

if ($behind -gt 0) {
    Write-Host ""
    Write-Host "上游新增（最近 20 条）："
    Write-Host (Invoke-Git @("log", "--oneline", "-20", "HEAD..$UpstreamRef")).Output
}

if ($ahead -gt 0) {
    Write-Host ""
    Write-Host "本分支独有（最近 10 条）："
    Write-Host (Invoke-Git @("log", "--oneline", "-10", "$UpstreamRef..HEAD")).Output
}

if ($Check) {
    Write-Host ""
    Write-Host "仅检查模式，未修改任何文件。" -ForegroundColor Green
    exit 0
}

if ($behind -eq 0) {
    Write-Host ""
    Write-Host "已是最新，无需合并。" -ForegroundColor Green
    exit 0
}

# 5. 合并
Write-Step "merge $UpstreamRef"
$readmeBefore = (Invoke-Git @("rev-parse", "--verify", "--quiet", "HEAD:README.md")).Output
$merge = Invoke-Git @("merge", "--no-edit", $UpstreamRef)
Write-Host $merge.Output

# README.md 是"本地主导"文件：合并后无论自动合并还是冲突，都恢复成本分支版本
if ($readmeBefore) {
    $readmeNow = (Invoke-Git @("hash-object", "README.md")).Output
    if ($readmeNow -and $readmeNow -ne $readmeBefore) {
        $restore = Invoke-Git @("checkout", "ORIG_HEAD", "--", "README.md")
        if ($restore.Code -eq 0) {
            Write-Host ""
            Write-Host "README.md 已按本地主导策略恢复（本次合并没有采纳上游 README）。" -ForegroundColor Yellow
            if ($merge.Code -eq 0) {
                # 合并已生成提交，把恢复后的 README 并入该合并提交，保持工作区干净
                $amend = Invoke-Git @("commit", "--amend", "--no-edit")
                if ($amend.Code -ne 0) {
                    Write-Host "提示：README 的恢复已暂存，但并入合并提交失败，请手动 git commit --amend。" -ForegroundColor Yellow
                }
            }
        }
    }
}

if ($merge.Code -ne 0) {
    $conflicts = (Invoke-Git @("diff", "--name-only", "--diff-filter=U")).Output
    Write-Host ""
    Write-Host "合并中断，冲突文件：" -ForegroundColor Yellow
    if ($conflicts) { Write-Host $conflicts } else { Write-Host "（未能列出冲突文件，检查 git status）" }

    Write-Host ""
    Write-Host "处理方式：" -ForegroundColor Yellow
    Write-Host "  1. 逐个解决冲突，参照 doc/upstream-sync.md 的冲突高发区策略"
    Write-Host "  2. README.md 冲突一律保留本地：git checkout --ours README.md"
    Write-Host "  3. 解决后：git add <files>  →  git commit（或 git merge --continue）"
    Write-Host "  4. 想放弃本次合并：git merge --abort"
    Write-Host ""
    Write-Host "脚本不会自动提交或推送。" -ForegroundColor Yellow
    exit 1
}

# 6. 完成提示
Write-Step "完成"
Write-Host "已把 $UpstreamRef 合并进 $current（$($head.Output)）。" -ForegroundColor Green
Write-Host ""
Write-Host "接下来必须做（详见 doc/upstream-sync.md 的合并后验收清单）："
Write-Host "  1. .\gradlew assembleLeanbackDebug"
Write-Host "  2. 装到设备，跑一遍 浏览 / 点播 / 直播 / 设置"
Write-Host "  3. 确认 README.md 仍是本地版本（被上游覆盖就恢复）"
Write-Host "  4. 有冲突处理的，补一行到 doc/upstream-sync.md 的定制登记表"
Write-Host "  5. git push origin $current"
