$ErrorActionPreference = 'Stop'

if (-not $RepoRef) {
    try { $RepoRef = (Invoke-RestMethod -Uri 'https://api.github.com/repos/Andreas6920/Other/git/ref/heads/main' -Headers @{ 'User-Agent' = 'Other-Toolbox' } -ErrorAction Stop).object.sha }
    catch { $RepoRef = 'main' }
}
$repoRawRoot = "https://raw.githubusercontent.com/Andreas6920/Other/$RepoRef"
$repoRoot = if ($PSScriptRoot) { Split-Path -Parent $PSScriptRoot } else { $null }
$menuHelperPath = if ($repoRoot) { Join-Path $repoRoot 'functions\Show-ArrowMenu.ps1' } else { $null }
if ($menuHelperPath -and (Test-Path -LiteralPath $menuHelperPath)) {
    . $menuHelperPath
} else {
    $menuHelper = Invoke-RestMethod "$repoRawRoot/functions/Show-ArrowMenu.ps1"
    . ([scriptblock]::Create([string]$menuHelper))
}

$scriptsPath = if ($PSScriptRoot) { Join-Path $PSScriptRoot 'scripts' } else { $null }
if ($scriptsPath -and (Test-Path -LiteralPath $scriptsPath)) {
    $appScripts = Get-ChildItem -LiteralPath $scriptsPath -Filter 'Install-*.ps1' -File | Sort-Object Name | ForEach-Object {
        [pscustomobject]@{ Name = $_.Name; ScriptPath = $_.FullName; DownloadUrl = $null }
    }
} else {
    # Fetch script metadata when the menu is running from a temporary copy via the remote launcher.
    $remoteApps = Invoke-RestMethod -Uri "https://api.github.com/repos/Andreas6920/Other/contents/network/scripts?ref=$RepoRef" -Headers @{ 'User-Agent' = 'Other-Network-Menu' } -ErrorAction Stop
    $appScripts = @(
        foreach ($remoteApp in $remoteApps) {
            if ($remoteApp.type -eq 'file' -and $remoteApp.name -like 'Install-*.ps1') {
                [pscustomobject]@{
                    Name = [string]$remoteApp.name
                    ScriptPath = $null
                    DownloadUrl = [string]$remoteApp.download_url
                }
            }
        }
    )
}
if (-not $appScripts) { throw 'No Install-*.ps1 scripts were found in the Network Tools scripts folder.' }

$menuItems = @(
    foreach ($appScript in $appScripts) {
        $scriptName = $appScript.Name
        $displayName = if ($scriptName -eq 'Install-NirsoftIPScanner.ps1') {
            'Nirsoft IP Scanner'
        } elseif ($scriptName -eq 'Install-Speed-Test.ps1') {
            'Speed-Test'
        } elseif ($scriptName -eq 'Install-DNSConfigurator.ps1') {
            'DNS Configurator'
        } else {
            [IO.Path]::GetFileNameWithoutExtension($scriptName) -creplace '^Install-', '' -creplace '(?<=[a-z0-9])(?=[A-Z])', ' '
        }
        @{
            Name = $displayName
            ScriptPath = $appScript.ScriptPath
            DownloadUrl = $appScript.DownloadUrl
            Executed = $false
        }
    }
    @{ Name = 'Return'; Action = {}; Executed = $false }
)

while ($true) {
    $selectionIndex = Show-ArrowMenu -Title 'Network Tools' -MenuItems $menuItems
    $selectedItem = $menuItems[$selectionIndex]
    if ($selectedItem.Name -eq 'Return') { break }

    Clear-Host
    Write-Host "Running $($selectedItem.Name)" -ForegroundColor DarkGray
    Write-Host '----------------------------------------'
    $tempScript = $null
    try {
        if ($selectedItem.DownloadUrl) {
            $tempScript = Join-Path ([IO.Path]::GetTempPath()) ("{0}-{1}.ps1" -f $selectedItem.Name.Replace(' ', ''), [guid]::NewGuid().ToString('N'))
            Invoke-WebRequest -Uri ([string]$selectedItem.DownloadUrl) -OutFile $tempScript -UseBasicParsing -ErrorAction Stop
            & $tempScript
        } else {
            & $selectedItem.ScriptPath
        }
    }
    catch { Write-Host $_ -ForegroundColor Red }
    finally {
        if ($tempScript) { Remove-Item -LiteralPath $tempScript -Force -ErrorAction SilentlyContinue }
    }
    $selectedItem.Executed = $true

    Write-Host "`nPress any key to return to the menu..." -ForegroundColor Gray
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
}
