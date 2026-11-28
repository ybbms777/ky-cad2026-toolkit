# ============================================================
#  中望机械 CAD 2026 实机冒烟测试（需要已运行的 CAD，且已执行过 install.ps1）
#
#  在正在运行的 CAD 里新建一张空白图，检查：
#    1. 启动组是否已自动加载 ky-toolkit.lsp（没加载就手动加载，并记为失败）
#    2. 全部 KY 命令已定义；原生 ZD / GC / FE / JSQ 没被 LISP 覆盖
#    3. KYJSQN 的算例输出与 tests/golden/kyjsqn.txt 一致（-UpdateGolden 时改写基准）
#    4. 工具包字体能被 CAD 找到
#  结束时关闭这张测试图且不保存，不碰其它已打开的图纸。
# ============================================================
param([switch]$UpdateGolden)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$golden = Join-Path $PSScriptRoot 'golden\kyjsqn.txt'
$work = Join-Path $env:TEMP ('ky-smoke-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$result = Join-Path $work 'result.txt'
function L([string]$p) { '"' + ($p -replace '\\', '/') + '"' }

$cad = [Runtime.InteropServices.Marshal]::GetActiveObject('ZWCAD.Application.2026')
$doc = $cad.Documents.Add()
try {
    Start-Sleep -Seconds 2
    $fonts = @(Get-ChildItem -LiteralPath (Join-Path $repo 'fonts') -File -Filter *.shx | ForEach-Object { $_.Name })
    $cmds = 'KYKITCHECK KYTK KYBTK KYTKE KYBKE KYZF KYZFD KYBZ KYBZD KYFH KYJSQ KYJSQP KYJSQN'.Split(' ')
    $lisp = @"
(progn
  (setq ky:smoke-f (open $(L $result) "w"))
  (write-line (strcat "AUTOLOADED=" (if c:KYKITCHECK "YES" "NO")) ky:smoke-f)
  (if (not c:KYKITCHECK) (load $(L (Join-Path $repo 'ky-toolkit.lsp'))))
  (foreach c '($(($cmds | ForEach-Object { 'c:' + $_ }) -join ' '))
    (write-line (strcat "CMD " (vl-symbol-name c) "=" (if (eval c) "OK" "MISSING")) ky:smoke-f))
  (foreach c '(c:ZD c:GC c:FE c:JSQ c:TR c:EX)
    (write-line (strcat "NATIVE " (vl-symbol-name c) "=" (if (eval c) "OVERRIDDEN" "OK")) ky:smoke-f))
  (foreach f '($(($fonts | ForEach-Object { '"' + $_ + '"' }) -join ' '))
    (write-line (strcat "FONT " f "=" (if (findfile f) "OK" "MISSING")) ky:smoke-f))
  (c:KYJSQN)
  (write-line "DONE" ky:smoke-f)
  (close ky:smoke-f)
  (princ))
"@
    $doc.SendCommand(($lisp -replace "`r?`n", ' ') + "`n")
    $until = (Get-Date).AddSeconds(30)
    while ((Get-Date) -lt $until -and -not ((Test-Path -LiteralPath $result) -and ((Get-Content -LiteralPath $result -Encoding UTF8) -contains 'DONE'))) { Start-Sleep -Milliseconds 300 }
    if (-not (Test-Path -LiteralPath $result)) { throw 'CAD 没有写出结果文件，可能命令行正被占用。' }
}
finally {
    $doc.Close($false)
}

$lines = @(Get-Content -LiteralPath $result -Encoding UTF8)
$fail = @($lines | Where-Object { $_ -match '=(NO|MISSING|OVERRIDDEN)$' })
if ($lines -notcontains 'DONE') { $fail += '结果文件不完整（KYJSQN 可能出错）' }
$lines | ForEach-Object { Write-Host $_ }

$calc = Join-Path $env:TEMP 'zwk-proccalc-test.txt'
$actual = [IO.File]::ReadAllBytes($calc)
if ($UpdateGolden) {
    New-Item -ItemType Directory -Path (Split-Path $golden) -Force | Out-Null
    [IO.File]::WriteAllBytes($golden, $actual)
    Write-Host "已改写基准：$golden"
} elseif (-not (Test-Path -LiteralPath $golden)) {
    $fail += '缺少 tests/golden/kyjsqn.txt，请先确认算例正确后用 -UpdateGolden 生成'
} elseif ([Convert]::ToBase64String($actual) -ne [Convert]::ToBase64String([IO.File]::ReadAllBytes($golden))) {
    $fail += 'KYJSQN 输出与基准不一致'
}

Write-Host ('TOTAL FAILED ' + $fail.Count)
$fail | ForEach-Object { Write-Host "FAIL $_" }
exit ([int]($fail.Count -gt 0))
