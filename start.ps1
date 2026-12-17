
# Ensure admin rights
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $Script = $MyInvocation.MyCommand.Path
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-ExecutionPolicy RemoteSigned", "-File `"$Script`""
    exit
}

# Execution policy
    Set-ExecutionPolicy -Scope Process Unrestricted -Force

# TLS upgrade
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    
$ScriptRoot = $PSScriptRoot

# raw.githubusercontent.com caches branch URLs for up to 5 minutes; commit URLs are always current.
if (-not $OtherToolboxRefreshed) {
    try { $RepoRef = (Invoke-RestMethod -Uri 'https://api.github.com/repos/Andreas6920/Other/git/ref/heads/main' -Headers @{ 'User-Agent' = 'Other-Toolbox' } -ErrorAction Stop).object.sha }
    catch { $RepoRef = 'main' }
}
$RepoRawRoot = "https://raw.githubusercontent.com/Andreas6920/Other/$RepoRef"

# The launcher URL itself may be cached, so remote runs restart from the current commit.
if (-not $ScriptRoot -and -not $OtherToolboxRefreshed -and $RepoRef -ne 'main') {
    $OtherToolboxRefreshed = $true
    try { Invoke-Expression ([string](Invoke-RestMethod "$RepoRawRoot/start.ps1")) }
    finally { Remove-Variable OtherToolboxRefreshed -ErrorAction SilentlyContinue }
    return
}

$mainMenuBannerPath = if ($ScriptRoot) { Join-Path $ScriptRoot "functions\ascii-toolbox.txt" } else { $null }
if ($mainMenuBannerPath -and (Test-Path -LiteralPath $mainMenuBannerPath)) {
    $mainMenuBanner = Get-Content -LiteralPath $mainMenuBannerPath -Raw
} else {
    $mainMenuBanner = Invoke-RestMethod "$RepoRawRoot/functions/ascii-toolbox.txt"
}
$MenuHelperPath = if ($ScriptRoot) { Join-Path $ScriptRoot "functions\Show-ArrowMenu.ps1" } else { $null }
if ($MenuHelperPath -and (Test-Path -LiteralPath $MenuHelperPath)) {
    . $MenuHelperPath
} else {
    $MenuHelper = Invoke-RestMethod "$RepoRawRoot/functions/Show-ArrowMenu.ps1"
    . ([scriptblock]::Create([string]$MenuHelper))
}
$menuItems = @(
    @{ Name = "Module: WinOptimizer"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/WinOptimizer/main/Winoptimizer.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Module: Windows-Server-Automator"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/Windows-Server-Automator/main/Windows-Server-Automator.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Module: BlueHwk"; Action = { irm "https://raw.githubusercontent.com/Andreas6920/BlueHwk/main/BlueHwk.ps1" | iex }; Executed = $false; SkipPause = $true }
    @{ Name = "Module: Network Tools"; Action = {
        $networkMenuPath = if ($ScriptRoot) { Join-Path $ScriptRoot "network\Start-NetworkMenu.ps1" } else { $null }
        if ($networkMenuPath -and (Test-Path -LiteralPath $networkMenuPath)) {
            & $networkMenuPath
        } else {
            $tempNetworkMenuScript = Join-Path ([IO.Path]::GetTempPath()) ("Start-NetworkMenu-{0}.ps1" -f [guid]::NewGuid().ToString('N'))
            try {
                Invoke-WebRequest -Uri "$RepoRawRoot/network/Start-NetworkMenu.ps1" -OutFile $tempNetworkMenuScript -UseBasicParsing -ErrorAction Stop
                & $tempNetworkMenuScript
            } finally {
                Remove-Item -LiteralPath $tempNetworkMenuScript -Force -ErrorAction SilentlyContinue
            }
        }
    }; Executed = $false; SkipPause = $true }
    @{ Name = "Module: Windows Sandbox Tools"; Action = {
        $sandboxMenuPath = if ($ScriptRoot) { Join-Path $ScriptRoot "sandbox\Start-SandboxMenu.ps1" } else { $null }
        if ($sandboxMenuPath -and (Test-Path -LiteralPath $sandboxMenuPath)) {
            & $sandboxMenuPath
        } else {
            $tempMenuScript = Join-Path ([IO.Path]::GetTempPath()) ("Start-SandboxMenu-{0}.ps1" -f [guid]::NewGuid().ToString('N'))
            try {
                Invoke-WebRequest -Uri "$RepoRawRoot/sandbox/Start-SandboxMenu.ps1" -OutFile $tempMenuScript -UseBasicParsing -ErrorAction Stop
                & $tempMenuScript
            } finally {
                Remove-Item -LiteralPath $tempMenuScript -Force -ErrorAction SilentlyContinue
            }
        }
    }; Executed = $false; SkipPause = $true }
    @{ Name = "Download Windows"; Action = {
        $isoScriptPath = if ($ScriptRoot) { Join-Path $ScriptRoot "scripts\Get-WindowsISO.ps1" } else { $null }
        if ($isoScriptPath -and (Test-Path -LiteralPath $isoScriptPath)) {
            & $isoScriptPath
        } else {
            Invoke-Expression (Invoke-RestMethod "$RepoRawRoot/scripts/Get-WindowsISO.ps1")
        }
    }; Executed = $false }
    @{ Name = "Activate Microsoft Office"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Get-ActivatedOffice.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Activate Windows"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Get-ActivatedWindows.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Install Microsoft Office 2016 Professional Retail"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/WinOptimizer/main/Winoptimizer.ps1" | Invoke-Expression; Install-App -Name Office }; Executed = $false }
    @{ Name = "Install Zero Tier"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Install-ZeroTier.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Install WizTree"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Install-WizTree.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Install Driver Installer"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/SDI-Tool.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Install SpotX (Spotify)"; Action = { iex "& { $(iwr -useb 'https://raw.githubusercontent.com/SpotX-Official/spotx-official.github.io/main/run.ps1') } -confirm_uninstall_ms_spoti -confirm_spoti_recomended_over -podcasts_off -block_update_on -start_spoti -new_theme -adsections_off -lyrics_stat spotify" }; Executed = $false }
    @{ Name = "Install Tron Script"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/TronScript.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Deployment Script (Office, Chrome, 7zip, VLC)"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/deploy-project/refs/heads/main/deployment-general.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Deployment Script, Project"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/deploy-project/refs/heads/main/deployment-project.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Printer Script, Project"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/print_project/refs/heads/main/print-module.psm1" | Invoke-Expression; Install-Printer -Alle -NavisionPrinter }; Executed = $false }
    @{ Name = "Delete digital footprint"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Remove-Traces.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "PC info"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Get-PCInfo.ps1" | Invoke-Expression }; Executed = $false }
    @{ Name = "Exit"; Action = {}; Executed = $false }
)

while ($true) {
    $selectionIndex = Show-ArrowMenu -Title "" -MenuItems $menuItems -Banner $mainMenuBanner
    $selectedItem = $menuItems[$selectionIndex]

    if ($selectedItem.Name -eq "Exit") { break }

    Clear-Host
    Write-Host "Executing selection: $($selectedItem.Name)" -ForegroundColor DarkGray
    Write-Host "----------------------------------------"
    & $selectedItem.Action
    $selectedItem.Executed = $true

    if (-not $selectedItem.SkipPause) {
        Write-Host "`nPress any key to return to the menu..." -ForegroundColor Gray
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    }
}