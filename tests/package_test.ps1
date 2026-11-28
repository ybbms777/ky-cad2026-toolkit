param([string]$Repo, [string]$Scratch)
$ErrorActionPreference = 'Stop'
# 相对路径会让 New-KitZip 里 $_.FullName.Substring($root.Length+1) 算错，
# 清单直接变空、断言全 false（CI 上踩过）。统一解析成绝对路径。
$Repo = (Resolve-Path -LiteralPath $Repo).Path
if (-not (Test-Path -LiteralPath $Scratch)) { New-Item -ItemType Directory -Path $Scratch -Force | Out-Null }
$Scratch = (Resolve-Path -LiteralPath $Scratch).Path
$tokens=$null; $errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $Repo 'publish.ps1'),[ref]$tokens,[ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
# Load definitions only: never execute release, sync, commit or push code.
foreach ($name in @('Say','New-KitZip')) {
    $node=$ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$true)
    if (-not $node) { throw ('Missing function: '+$name) }
    . ([scriptblock]::Create($node.Extent.Text))
}
$root=$Repo
# Existing release whitelist, read from the real AST.
$node=$ast.Find({param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$allowPatterns'},$true)
. ([scriptblock]::Create($node.Extent.Text))
$out=Join-Path $Scratch 'package-test.zip'
$count=New-KitZip $out
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::OpenRead($out)
try {
    $entries=@($zip.Entries | ForEach-Object {$_.FullName})
    $bad=@($entries | Where-Object {$_ -match '(^|/)_backup' -or $_ -eq ([char]0x4ea4+[string][char]0x63a5+[char]0x6587+[char]0x6863+'.md') -or $_ -match '^tests/'})
    $expectFonts = Test-Path -LiteralPath (Join-Path $Repo 'fonts')
    $report=[ordered]@{count=$count; actual=$entries.Count; bad=$bad; expectFonts=$expectFonts; hasFonts=(@($entries | Where-Object {$_ -like 'fonts/*'}).Count -gt 0); hasLoader=($entries -contains 'ky-toolkit.lsp'); hasCalculator=($entries -contains 'modules/proccalc.lsp'); hasManifest=($entries -contains 'version.json'); hasPublisher=($entries -contains 'publish.ps1'); hasSelection=($entries -contains 'selection.lsp')}
    $report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $Scratch 'package-result.json') -Encoding UTF8
    $report | ConvertTo-Json -Depth 5
    if ($bad.Count -or $count -ne $entries.Count -or ($expectFonts -and -not $report.hasFonts) -or -not $report.hasLoader -or -not $report.hasCalculator -or -not $report.hasManifest -or $report.hasPublisher -or $report.hasSelection) { exit 1 }
} finally { $zip.Dispose() }
