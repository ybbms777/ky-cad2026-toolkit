# ============================================================
#  中望机械 CAD 2026 KY 工具包 - 发布（作者本机用）
#
#  仓库 ybbms777/ky-cad2026-toolkit 是公开的，同时也是同事「更新.cmd」的更新源。
#  字体有版权，fonts/ 不进 Git，只打进本地完整安装包。
#
#  在 main 分支、工作区干净时运行，依次：
#    1. 跑离线静态检查
#    2. 重算发给同事的文件的 sha256 -> version.json，把更新说明写进 CHANGELOG.md
#    3. 提交、打 v<版本号> 标签、推送 main 和标签
#    4. 重打含字体的完整安装包（给新同事首次安装用）
#
#  用法：
#    .\publish.ps1 -ZipDir D:\发布                  版本号自动 +1
#    .\publish.ps1 -Version 2.1.0 -Note "修了xx","新增yy"
#    .\publish.ps1 -NoZip                          只发布更新，不打完整包
#  完整包目录也可以用环境变量 KY_ZIP_DIR 指定。
# ============================================================
param(
    [string]$Version,
    [string[]]$Note,
    [switch]$NoZip,
    [string]$ZipDir = $env:KY_ZIP_DIR
)

# git 往 stderr 写进度信息，Stop 模式下会被当成终止错误；所有 git 调用都显式检查退出码。
$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch {}

$root = $PSScriptRoot
$repo = 'ybbms777/ky-cad2026-toolkit'

# 发给同事的文件（进 version.json，由更新器下载）。新增文件类型时在这里加一行。
$allowPatterns = @(
    '^ky-toolkit\.lsp$',
    '^modules/[^/]+\.lsp$',
    '^(install|update)\.ps1$',
    '^(一键安装|更新|取消自动加载)\.cmd$',
    '^(README|CHANGELOG|使用说明)\.md$',
    '^LICENSE$'
)
# 任何时候都不能进公开仓库的扩展名（字体版权 / 客户图纸）。
$forbidExt = @('.ttf', '.ttc', '.otf', '.shx', '.dwg', '.dxf', '.dwt', '.bak', '.zip')

function Say([string]$t, [string]$c = 'Gray') { Write-Host $t -ForegroundColor $c }
function Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower() }
function Git([string[]]$gitArgs) {
    $out = & git -C $root @gitArgs 2>&1 | Out-String
    [pscustomobject]@{ Code = $LASTEXITCODE; Out = ([string]$out).Trim() }
}
function Stop-Publish([string]$msg) { Say ('  ' + $msg) 'Red'; exit 1 }

function Get-PublishFiles {
    $list = @()
    foreach ($rel in (& git -C $root -c core.quotepath=false ls-files)) {
        foreach ($pat in $allowPatterns) { if ($rel -match $pat) { $list += $rel; break } }
    }
    $list | Sort-Object
}

# 字体目录整体指纹：只有它变了，字体版本号才跳。
# 用 XOR 累加，和文件顺序无关 —— 排序规则在不同语言/区域设置下不一样，
# 按顺序拼接会让 PowerShell 和 Python 算出不同的值（踩过这个坑）。
function Get-FontsHash {
    $fontDir = Join-Path $root 'fonts'
    $sha = [Security.Cryptography.SHA256]::Create()
    $acc = [byte[]]::new(32)
    $n = 0
    Get-ChildItem -LiteralPath $fontDir -Recurse -File -Force | ForEach-Object {
        $rel = $_.FullName.Substring($fontDir.Length + 1) -replace '\\', '/'
        $d = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($rel + ':' + (Sha $_.FullName)))
        for ($i = 0; $i -lt 32; $i++) { $acc[$i] = $acc[$i] -bxor $d[$i] }
        $n++
    }
    ((($acc | ForEach-Object { $_.ToString('x2') }) -join '') + '-' + $n)
}

function Next-Version([string]$cur) {
    $p = $cur.Split('.')
    $p[2] = ([int]$p[2] + 1).ToString()
    $p -join '.'
}

# 完整安装包 = 发给同事的文件 + version.json + fonts/。
function New-KitZip([string]$outPath) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop
    $list = @()
    Get-ChildItem -LiteralPath $root -Recurse -File -Force | ForEach-Object {
        $rel = $_.FullName.Substring($root.Length + 1) -replace '\\', '/'
        $ok = ($rel -eq 'version.json' -or $rel -like 'fonts/*')
        foreach ($pat in $allowPatterns) { if ($rel -match $pat) { $ok = $true; break } }
        if ($ok) { $list += $rel }
    }
    $list = $list | Sort-Object
    $tmp = $outPath + '.tmp'
    if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
    $zip = [IO.Compression.ZipFile]::Open($tmp, 'Create')
    try {
        foreach ($rel in $list) {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $zip, (Join-Path $root ($rel -replace '/', '\')), $rel, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    } finally {
        $zip.Dispose()
    }
    Move-Item -LiteralPath $tmp -Destination $outPath -Force
    $list.Count
}

# 把本版更新说明插到 CHANGELOG.md 最上面（最新的在最前）
function Add-Changelog([string]$ver, [string[]]$notes) {
    $path = Join-Path $root 'CHANGELOG.md'
    $t = [IO.File]::ReadAllText($path, [Text.UTF8Encoding]::new($false))
    $i = $t.IndexOf('## ')
    $head = if ($i -ge 0) { $t.Substring(0, $i) } else { $t.TrimEnd() + "`r`n`r`n" }
    $body = if ($i -ge 0) { $t.Substring($i) } else { '' }
    $entry = '## ' + $ver + ' — ' + (Get-Date -Format 'yyyy-MM-dd') + "`r`n" +
             (($notes | ForEach-Object { '- ' + $_ }) -join "`r`n") + "`r`n`r`n"
    [IO.File]::WriteAllText($path, ($head + $entry + $body), [Text.UTF8Encoding]::new($false))
}

Write-Host ''
Write-Host '  KY 工具包 - 发布' -ForegroundColor Cyan
Write-Host '  ------------------------------------------------' -ForegroundColor DarkCyan

# ---------- 0. 前置检查 ----------
if (-not $NoZip -and -not $ZipDir) { Stop-Publish '请用 -ZipDir 或环境变量 KY_ZIP_DIR 指定完整包输出目录，或加 -NoZip。' }
if (-not $NoZip -and -not (Test-Path -LiteralPath (Join-Path $root 'fonts'))) { Stop-Publish '本地没有 fonts 文件夹，打不了完整包。' }
$branch = (Git @('rev-parse', '--abbrev-ref', 'HEAD')).Out
if ($branch -ne 'main') { Stop-Publish ('只能在 main 分支发布，当前是 ' + $branch + '。') }
$dirty = (Git @('status', '--porcelain')).Out
if ($dirty) { Stop-Publish ("工作区有未提交的改动，先提交再发布：`n" + $dirty) }
$leak = @(& git -C $root -c core.quotepath=false ls-files | Where-Object { $forbidExt -contains ([IO.Path]::GetExtension($_).ToLower()) })
if ($leak.Count) { Stop-Publish ('这些文件不能进公开仓库：' + ($leak -join '、')) }

Say '  [1/4] 离线静态检查...' 'Cyan'
& python (Join-Path $root 'tests\static_check.py')
if ($LASTEXITCODE -ne 0) { Stop-Publish '静态检查未通过，已中止。' }

# ---------- 1. 版本清单 ----------
Say '  [2/4] 计算文件指纹、写版本清单...' 'Cyan'
$localJson = Join-Path $root 'version.json'
$old = Get-Content -LiteralPath $localJson -Raw -Encoding UTF8 | ConvertFrom-Json
$files = @(Get-PublishFiles)
if (-not $Version) { $Version = Next-Version $old.version }
$fontsHash = if (Test-Path -LiteralPath (Join-Path $root 'fonts')) { Get-FontsHash } else { $old.fontsHash }
$fontVersion = if ($fontsHash -ne $old.fontsHash) { Get-Date -Format 'yyyy.MM.dd' } else { $old.fontVersion }

$notes = @($Note | Where-Object { $_ })
if (-not $notes.Count) {
    Say '  请输入本版更新说明（每行一条，直接回车结束）:' 'Yellow'
    do { $l = Read-Host '  -'; if ($l) { $notes += $l.Trim() } } while ($l)
    if (-not $notes.Count) { Stop-Publish '没有更新说明，已中止。' }
}
# 先改 CHANGELOG 再算指纹：清单记的必须是发出去的那份文件（1.2.30 / 1.2.32 就栽在顺序反了）。
Add-Changelog $Version $notes
$map = [ordered]@{}
foreach ($rel in $files) { $map[$rel] = Sha (Join-Path $root ($rel -replace '/', '\')) }
$manifest = [ordered]@{
    version     = $Version
    date        = (Get-Date -Format 'yyyy-MM-dd HH:mm')
    fontVersion = $fontVersion
    fontsHash   = $fontsHash
    notes       = $notes
    source      = $repo
    branch      = 'main'
    files       = $map
}
[IO.File]::WriteAllText($localJson, ($manifest | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
Say ('        ' + $old.version + ' -> ' + $Version + '，' + $files.Count + ' 个文件；字体版本 ' + $fontVersion) 'Gray'

# ---------- 2. 提交、打标签、推送 ----------
Say '  [3/4] 提交并推送...' 'Cyan'
foreach ($step in @(@('add', 'version.json', 'CHANGELOG.md'), @('commit', '-q', '-m', ('发布 ' + $Version)), @('tag', ('v' + $Version)), @('push', 'origin', 'main', ('v' + $Version)))) {
    $g = Git $step
    if ($g.Code -ne 0) { Stop-Publish ('git ' + $step[0] + ' 失败：' + $g.Out) }
}
Say ('        已推送 main 和标签 v' + $Version) 'Green'

# ---------- 3. 完整安装包 ----------
$zipName = 'KY工具包' + $Version + '-字体' + $fontVersion + '.zip'
if ($NoZip) {
    Say '  [4/4] 已指定 -NoZip，跳过完整包' 'DarkGray'
} else {
    Say '  [4/4] 打完整安装包（含字体）...' 'Cyan'
    $zipPath = Join-Path $ZipDir $zipName
    $n = New-KitZip $zipPath
    Say ('        ' + $n + ' 个文件，' + [Math]::Round((Get-Item -LiteralPath $zipPath).Length / 1MB, 1) + ' MiB：' + $zipPath) 'Gray'
    # 本地只留最新的完整包
    Get-ChildItem -LiteralPath $ZipDir -Filter 'KY工具包*.zip' -File | Where-Object { $_.Name -ne $zipName } | ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Force
        Say ('        已删除旧包 ' + $_.Name) 'DarkGray'
    }
}

Write-Host ''
Say ('  发布完成：' + $Version) 'Green'
Say '  已装好的同事双击「更新.cmd」拿新版；新同事用完整安装包首次安装。' 'Gray'
Write-Host ''
exit 0
