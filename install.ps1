# ============================================================
#  中望机械 CAD 2026 KY 工具包 - 安装 / 卸载（不需要管理员权限）
#
#  Install   把 ky-toolkit.lsp 登记到 CAD「启动组」，每张图纸打开时自动加载；
#            把工具包目录写到 HKCU\Software\KYToolkit\Root；
#            安装本机缺少的字体：SHX 放进 CAD 用户支持目录，TrueType 装成当前用户字体。
#  Uninstall 去掉启动组登记和目录登记。字体可能已被图纸用到，保留不删。
#
#  CAD 退出时会把启动组写回注册表，所以安装和卸载都要求先关闭 CAD。
# ============================================================
param([ValidateSet('Install', 'Uninstall')][string]$Mode = 'Install', [switch]$NoUI)
$ErrorActionPreference = 'Stop'

$kitRoot = $PSScriptRoot
$logPath = Join-Path $kitRoot 'install.log'
$loader = Join-Path $kitRoot 'ky-toolkit.lsp'
$cadUserKey = 'HKCU:\Software\ZWSOFT\ZWCADM\2026\zh-CN'
$cadMachineKey = 'HKLM:\SOFTWARE\ZWSOFT\ZWCADM\2026\zh-CN'
$kitKey = 'HKCU:\Software\KYToolkit'

function Log([string]$s) {
    Add-Content -LiteralPath $logPath -Value ((Get-Date -Format s) + ' ' + $s) -Encoding UTF8
    Write-Output $s
}

function Get-CadDir {
    if (-not (Test-Path -LiteralPath $cadMachineKey)) { throw '本机没有安装中望机械 CAD 2026。' }
    [string](Get-ItemProperty -LiteralPath $cadMachineKey -Name Location).Location
}

function Get-StartupKey {
    if (-not (Test-Path -LiteralPath "$cadUserKey\Profiles")) { throw '没有找到中望机械 CAD 2026 的用户配置，请先打开并关闭一次 CAD。' }
    $profileName = [string](Get-Item -LiteralPath "$cadUserKey\Profiles").GetValue('')
    if (-not $profileName) { throw '没有找到中望机械 CAD 2026 的当前配置名，请先打开并关闭一次 CAD。' }
    $key = "$cadUserKey\Profiles\$profileName\Dialogs\Appload\Startup"
    if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
    $key
}

# 启动组的注册表格式：NumStartup = "N"，1Startup .. NStartup = 文件完整路径（都是字符串）。
function Get-StartupItems([string]$key) {
    $k = Get-Item -LiteralPath $key
    $n = [int]$k.GetValue('NumStartup', '0')
    $items = @()
    for ($i = 1; $i -le $n; $i++) { $items += [string]$k.GetValue("${i}Startup") }
    $items
}

function Set-StartupItems([string]$key, [string[]]$items) {
    foreach ($name in (Get-Item -LiteralPath $key).GetValueNames()) {
        if ($name -match '^\d+Startup$') { Remove-ItemProperty -LiteralPath $key -Name $name }
    }
    for ($i = 0; $i -lt $items.Count; $i++) {
        New-ItemProperty -LiteralPath $key -Name ('{0}Startup' -f ($i + 1)) -Value $items[$i] -PropertyType String -Force | Out-Null
    }
    New-ItemProperty -LiteralPath $key -Name NumStartup -Value ([string]$items.Count) -PropertyType String -Force | Out-Null
}

# 按文件名认本工具包的登记，工具包目录挪过位置再装也能替换掉旧登记。
function Remove-KitItems([string[]]$items) {
    @($items | Where-Object { $_ -and ([IO.Path]::GetFileName($_) -ine 'ky-toolkit.lsp') })
}

function Install-Fonts([string]$cadDir) {
    Add-Type -AssemblyName System.Drawing
    Add-Type -Namespace KY -Name Native -MemberDefinition @'
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)] public static extern int AddFontResourceW(string file);
[DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
'@
    $userSupport = Join-Path ([string](Get-ItemProperty -LiteralPath $cadUserKey -Name RoamableRootFolder).RoamableRootFolder) 'Support'
    $shxDirs = @((Join-Path $cadDir 'fonts'), (Join-Path $cadDir 'Zwcadm\Fonts'), $userSupport)
    $sysFonts = Join-Path $env:WINDIR 'Fonts'
    $userFonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    New-Item -ItemType Directory -Path $userFonts -Force | Out-Null
    $families = @{}
    foreach ($f in (New-Object System.Drawing.Text.InstalledFontCollection).Families) { $families[$f.Name] = $true }

    $added = 0; $ttfAdded = 0
    foreach ($f in Get-ChildItem -LiteralPath (Join-Path $kitRoot 'fonts') -File) {
        $ext = $f.Extension.ToLower()
        if ($ext -eq '.shx') {
            if (@($shxDirs | Where-Object { Test-Path -LiteralPath (Join-Path $_ $f.Name) }).Count) { continue }
            # CAD 安装目录多在 Program Files 下，普通用户写不进去；用户支持目录在 CAD 搜索路径里，而且总能写。
            Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $userSupport $f.Name)
            Log ('已安装 SHX 字体：' + $f.Name)
            $added++
        } elseif ($ext -in '.ttf', '.ttc', '.otf') {
            $pfc = New-Object System.Drawing.Text.PrivateFontCollection
            $pfc.AddFontFile($f.FullName)
            $names = @($pfc.Families | ForEach-Object { $_.Name })
            $pfc.Dispose()
            $present = (Test-Path -LiteralPath (Join-Path $sysFonts $f.Name)) -or (Test-Path -LiteralPath (Join-Path $userFonts $f.Name)) -or @($names | Where-Object { $families[$_] }).Count
            if ($present) { continue }
            $dest = Join-Path $userFonts $f.Name
            Copy-Item -LiteralPath $f.FullName -Destination $dest
            New-ItemProperty -LiteralPath 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts' -Name (($names -join ' & ') + ' (TrueType)') -Value $dest -PropertyType String -Force | Out-Null
            if ([KY.Native]::AddFontResourceW($dest) -eq 0) { throw ('系统没有接受字体文件：' + $dest) }
            Log ('已安装字体：' + $f.Name + '（' + ($names -join '、') + '）')
            $added++; $ttfAdded++
        }
    }
    if ($ttfAdded) {
        $r = [IntPtr]::Zero
        [KY.Native]::SendMessageTimeout([IntPtr]0xffff, 0x001D, [IntPtr]::Zero, [IntPtr]::Zero, 2, 2000, [ref]$r) | Out-Null
    }
    Log ('字体检查完成，新装 ' + $added + ' 个，其余本机已有。')
}

try {
    $cadDir = Get-CadDir
    if (Get-Process -Name zwcad -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($cadDir.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase) }) {
        throw '中望机械 CAD 2026 正在运行。请保存图纸、关闭 CAD 后再运行。'
    }
    $startupKey = Get-StartupKey
    $items = Remove-KitItems (Get-StartupItems $startupKey)

    if ($Mode -eq 'Install') {
        if (-not (Test-Path -LiteralPath $loader)) { throw ('工具包文件缺失：' + $loader) }
        Set-StartupItems $startupKey (@($items) + $loader)
        New-Item -Path $kitKey -Force | Out-Null
        New-ItemProperty -LiteralPath $kitKey -Name Root -Value ($kitRoot -replace '\\', '/') -PropertyType String -Force | Out-Null
        Log ('已登记自动加载：' + $loader)
        Install-Fonts $cadDir
        $done = '安装完成。打开中望机械 CAD 2026 后输入 KYKITCHECK 确认。'
    } else {
        Set-StartupItems $startupKey $items
        if (Test-Path -LiteralPath $kitKey) { Remove-Item -LiteralPath $kitKey -Recurse }
        $done = '已取消自动加载。工具包文件和字体保留。'
    }
    Log $done
    if (-not $NoUI) { Add-Type -AssemblyName System.Windows.Forms; [Windows.Forms.MessageBox]::Show($done, 'KY 工具包') | Out-Null }
    exit 0
} catch {
    Log ('失败：' + $_.Exception.Message)
    if (-not $NoUI) { Add-Type -AssemblyName System.Windows.Forms; [Windows.Forms.MessageBox]::Show($_.Exception.Message, 'KY 工具包：未完成') | Out-Null }
    exit 1
}
