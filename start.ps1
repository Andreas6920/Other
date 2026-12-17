
# Ensure admin rights
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $Script = $MyInvocation.MyCommand.Path
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-ExecutionPolicy RemoteSigned", "-File `"$Script`""
    exit
}

# Execution policy
    Set-ExecutionPolicy -Scope Process Unrestricted -Force

# TLS upgrade
    # Some download hosts (e.g. MajorGeeks' file servers) only accept TLS 1.3, which Windows supports from build 20348.
    $tlsProtocols = [Net.SecurityProtocolType]::Tls12
    if ([Environment]::OSVersion.Version.Build -ge 20348 -and [enum]::GetNames([Net.SecurityProtocolType]) -contains 'Tls13') {
        $tlsProtocols = $tlsProtocols -bor [Net.SecurityProtocolType]::Tls13
    }
    [Net.ServicePointManager]::SecurityProtocol = $tlsProtocols

# English error messages
    [Threading.Thread]::CurrentThread.CurrentUICulture = 'en-US'
    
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
    $mainMenuBanner = Get-Content -LiteralPath $mainMenuBannerPath -Raw -Encoding UTF8
} else {
    $mainMenuBanner = Invoke-RestMethod "$RepoRawRoot/functions/ascii-toolbox.txt"
}
$MenuHelperPath = if ($ScriptRoot) { Join-Path $ScriptRoot "functions\Show-NumberMenu.ps1" } else { $null }
if ($MenuHelperPath -and (Test-Path -LiteralPath $MenuHelperPath)) {
    . $MenuHelperPath
} else {
    $MenuHelper = Invoke-RestMethod "$RepoRawRoot/functions/Show-NumberMenu.ps1"
    . ([scriptblock]::Create([string]$MenuHelper))
}
$menuItems = @(
    @{ Key = '1'; Section = 'Modules'; Name = "WinOptimizer"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/WinOptimizer/main/Winoptimizer.ps1" | Invoke-Expression }; Executed = $false; NoMark = $true }
    @{ Key = '2'; Section = 'Modules'; Name = "Windows-Server-Automator"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/Windows-Server-Automator/main/Windows-Server-Automator.ps1" | Invoke-Expression }; Executed = $false; NoMark = $true }
    @{ Key = '3'; Section = 'Modules'; Name = "BlueHwk"; Action = { irm "https://raw.githubusercontent.com/Andreas6920/BlueHwk/main/BlueHwk.ps1" | iex }; Executed = $false; SkipPause = $true; NoMark = $true }
    @{ Key = '4'; Section = 'Modules'; Name = "Network Tools"; Action = {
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
    }; Executed = $false; SkipPause = $true; NoMark = $true }
    @{ Key = '5'; Section = 'Modules'; Name = "Windows Sandbox Tools"; Action = {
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
    }; Executed = $false; SkipPause = $true; NoMark = $true }
    @{ Key = '11'; Section = 'Windows & Office'; Name = "Download Windows"; Action = {
        $isoScriptPath = if ($ScriptRoot) { Join-Path $ScriptRoot "scripts\Get-WindowsISO.ps1" } else { $null }
        if ($isoScriptPath -and (Test-Path -LiteralPath $isoScriptPath)) {
            & $isoScriptPath
        } else {
            Invoke-Expression (Invoke-RestMethod "$RepoRawRoot/scripts/Get-WindowsISO.ps1")
        }
    }; Executed = $false }
    @{ Key = '12'; Section = 'Windows & Office'; Name = "Install Office"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/WinOptimizer/main/Winoptimizer.ps1" | Invoke-Expression; Install-App -Name Office }; Executed = $false }
    @{ Key = '13'; Section = 'Windows & Office'; Name = "Activate Windows"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Get-ActivatedWindows.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '14'; Section = 'Windows & Office'; Name = "Activate Office"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Get-ActivatedOffice.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '20'; Section = 'Installers'; Name = "Install GitHub Repository"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Install-GitHubRepository.ps1" | Invoke-Expression }; Executed = $false; ExitOnSuccess = $true }
    @{ Key = '21'; Section = 'Installers'; Name = "Install WizTree"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Install-WizTree.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '22'; Section = 'Installers'; Name = "Install Snappy Driver"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/SDI-Tool.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '23'; Section = 'Installers'; Name = "Install SpotX (Spotify)"; Action = { iex "& { $(iwr -useb 'https://raw.githubusercontent.com/SpotX-Official/spotx-official.github.io/main/run.ps1') } -confirm_uninstall_ms_spoti -confirm_spoti_recomended_over -podcasts_off -block_update_on -start_spoti -new_theme -adsections_off -lyrics_stat spotify" }; Executed = $false }
    @{ Key = '24'; Section = 'Installers'; Name = "Install Tron Malware Removal Tool"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/TronScript.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '25'; Section = 'Installers'; Name = "Install ZeroTier"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Install-ZeroTier.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '30'; Section = 'Deployment'; Name = "Deployment Script (Office, Chrome, 7zip, VLC)"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/deploy-project/refs/heads/main/deployment-general.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '31'; Section = 'Deployment'; Name = "Deployment Script, Project"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/deploy-project/refs/heads/main/deployment-project.ps1" | Invoke-Expression }; Executed = $false }
    @{ Key = '32'; Section = 'Deployment'; Name = "Printer Script, Project"; Action = { Invoke-RestMethod "https://raw.githubusercontent.com/Andreas6920/print_project/refs/heads/main/print-module.psm1" | Invoke-Expression; Install-Printer -Alle -NavisionPrinter }; Executed = $false }
    @{ Key = '40'; Section = 'Utilities'; Name = "Delete digital footprint"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Remove-Traces.ps1" | Invoke-Expression }; Executed = $false; SkipState = $true }
    @{ Key = '41'; Section = 'Utilities'; Name = "PC info"; Action = { Invoke-RestMethod "$RepoRawRoot/scripts/Get-PCInfo.ps1" | Invoke-Expression }; Executed = $false }
)
Import-MenuState -MenuItems $menuItems -Menu 'Main'

while ($true) {
    $selectedItem = Show-NumberMenu -MenuItems $menuItems -Banner $mainMenuBanner
    if (-not $selectedItem) { break }

    Clear-Host
    Write-Host "Executing selection: $($selectedItem.Name)" -ForegroundColor DarkGray
    Write-Host "----------------------------------------"
    $succeeded = $false
    try {
        & $selectedItem.Action
        $succeeded = $true
    }
    catch { Write-Host $_ -ForegroundColor Red }

    # Delete digital footprint wipes the saved state, so it must not write it back.
    if ($succeeded) {
        if (-not $selectedItem.NoMark) {
            $selectedItem.Executed = $true
            if (-not $selectedItem.SkipState) { Save-MenuState -Item $selectedItem -Menu 'Main' }
        }
        # Leave the user at a prompt in the location the action set, e.g. a freshly downloaded repository.
        if ($selectedItem.ExitOnSuccess) {
            Write-Host "`nToolbox closed. Current location: $((Get-Location).Path)" -ForegroundColor Green
            break
        }
    }

    if (-not $succeeded -or -not $selectedItem.SkipPause) {
        Write-Host "`nPress any key to continue..." -ForegroundColor Gray
        $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    }
}