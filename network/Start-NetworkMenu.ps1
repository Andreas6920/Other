$ErrorActionPreference = 'Stop'

if (-not $RepoRef) {
    try { $RepoRef = (Invoke-RestMethod -Uri 'https://api.github.com/repos/Andreas6920/Other/git/ref/heads/main' -Headers @{ 'User-Agent' = 'Other-Toolbox' } -ErrorAction Stop).object.sha }
    catch { $RepoRef = 'main' }
}
$repoRawRoot = "https://raw.githubusercontent.com/Andreas6920/Other/$RepoRef"
$repoRoot = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { $null }
$menuHelperPath = if ($repoRoot) { Join-Path $repoRoot 'functions\Show-NumberMenu.ps1' } else { $null }
if ($menuHelperPath -and (Test-Path -LiteralPath $menuHelperPath)) {
    . $menuHelperPath
} else {
    $menuHelper = Invoke-RestMethod "$repoRawRoot/functions/Show-NumberMenu.ps1"
    . ([scriptblock]::Create([string]$menuHelper))
}
$bannerPath = if ($repoRoot) { Join-Path $repoRoot 'functions\ascii-toolbox.txt' } else { $null }
$menuBanner = if ($bannerPath -and (Test-Path -LiteralPath $bannerPath)) { Get-Content -LiteralPath $bannerPath -Raw -Encoding UTF8 } else { [string](Invoke-RestMethod "$repoRawRoot/functions/ascii-toolbox.txt") }

# DNS Configurator is its own menu, so returning from it should not trigger an extra pause.
$menuItems = @(
    @{ Key = '1'; Section = 'Diagnostics'; Name = 'Speed-Test'; Script = 'Install-Speed-Test.ps1'; Executed = $false }
    @{ Key = '2'; Section = 'Diagnostics'; Name = 'Nirsoft IP Scanner'; Script = 'Install-NirsoftIPScanner.ps1'; Executed = $false }
    @{ Key = '3'; Section = 'Diagnostics'; Name = 'Wireshark'; Script = 'Install-Wireshark.ps1'; Executed = $false }
    @{ Key = '10'; Section = 'Configuration & Repair'; Name = 'DNS Configurator'; Script = 'Install-DNSConfigurator.ps1'; Executed = $false; SkipPause = $true; NoMark = $true }
    @{ Key = '11'; Section = 'Configuration & Repair'; Name = 'Complete Internet Repair'; Script = 'Install-CompleteInternetRepair.ps1'; Executed = $false }
)
Import-MenuState -MenuItems $menuItems -Menu 'Network'

while ($true) {
    $selectedItem = Show-NumberMenu -MenuItems $menuItems -Banner $menuBanner -Submenu 'Network Tools'
    if (-not $selectedItem) { break }

    Clear-Host
    Write-Host "Running $($selectedItem.Name)" -ForegroundColor DarkGray
    Write-Host '----------------------------------------'
    $localScript = if ($PSScriptRoot) { Join-Path $PSScriptRoot "scripts\$($selectedItem.Script)" } else { $null }
    $tempScript = $null
    $failed = $false
    try {
        if ($localScript -and (Test-Path -LiteralPath $localScript)) {
            & $localScript
        } else {
            $tempScript = Join-Path ([IO.Path]::GetTempPath()) ("{0}-{1}.ps1" -f [IO.Path]::GetFileNameWithoutExtension($selectedItem.Script), [guid]::NewGuid().ToString('N'))
            Invoke-WebRequest -Uri "$repoRawRoot/network/scripts/$($selectedItem.Script)" -OutFile $tempScript -UseBasicParsing -ErrorAction Stop
            & $tempScript
        }
    }
    catch {
        Write-Host $_ -ForegroundColor Red
        $failed = $true
    }
    finally {
        if ($tempScript) { Remove-Item -LiteralPath $tempScript -Force -ErrorAction SilentlyContinue }
    }
    if (-not $failed -and -not $selectedItem.NoMark) {
        $selectedItem.Executed = $true
        Save-MenuState -Item $selectedItem -Menu 'Network'
    }

    if ($failed -or -not $selectedItem.SkipPause) {
        Write-Host "`nPress any key to continue..." -ForegroundColor Gray
        $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    }
}
