function Show-NumberMenu {
    param(
        [Parameter(Mandatory)]
        [array]$MenuItems,
        [string]$Banner,
        [string]$Submenu,
        [scriptblock]$Header
    )

    # Re-display the menu until the user picks a listed number; [0] returns $null to the caller.
    $separator = '=' * 64
    while ($true) {
        Clear-Host
        if ($Banner) {
            Write-Host ''
            Write-Host $Banner.TrimEnd("`r", "`n") -ForegroundColor Cyan
            Write-Host ''
        }
        Write-Host $separator -ForegroundColor Cyan
        if ($Submenu) { Write-Host "  Location : Main Menu > $Submenu" }
        else { Write-Host '  Version  : 1.0' }
        Write-Host '  Creator  : Andreas6920 | https://github.com/Andreas6920/'
        Write-Host $separator -ForegroundColor Cyan
        Write-Host ''

        if ($Header) {
            & $Header
            Write-Host ''
        }

        $currentSection = $null
        $displayedItem = $false
        foreach ($item in $MenuItems) {
            if ($item.Section -and $item.Section -ne $currentSection) {
                if ($displayedItem) { Write-Host '' }
                Write-Host "  $($item.Section)" -ForegroundColor Cyan
                $currentSection = $item.Section
            }

            $colorParameters = if ($item.Executed) { @{ ForegroundColor = 'DarkGray' } } else { @{} }
            Write-Host "      [$($item.Key)] $($item.Name)" @colorParameters
            $displayedItem = $true
        }

        Write-Host ''
        $backLabel = if ($Submenu) { 'Go back' } else { 'Exit' }
        Write-Host "      [0] $backLabel" -ForegroundColor Yellow
        Write-Host ''
        Write-Host $separator -ForegroundColor Cyan
        Write-Host ''

        Write-Host '  Select an option > ' -NoNewline
        $selection = ([string](Read-Host)).Trim()
        if ($selection -eq '0') { return $null }

        $selectedItem = $MenuItems | Where-Object { $_.Key -eq $selection } | Select-Object -First 1
        if ($selectedItem) { return $selectedItem }

        Write-Host '  Invalid selection.' -ForegroundColor Red
        Write-Host '  Press any key to continue...' -ForegroundColor Gray
        $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    }
}

# Executed marks are stored per user in HKCU so they survive reboots; value names are '<Menu>/<item name>'.
# Items with NoMark (menus/modules rather than scripts) are never marked.
function Import-MenuState {
    param(
        [Parameter(Mandatory)]
        [array]$MenuItems,
        [Parameter(Mandatory)]
        [string]$Menu,
        [switch]$Exclusive
    )

    $stateKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Andreas6920\Other\Executed')
    if (-not $stateKey) { return }
    try {
        $saved = @(
            foreach ($item in $MenuItems) {
                $savedAt = $stateKey.GetValue("$Menu/$($item.Name)")
                if ($savedAt -and -not $item.NoMark) { [pscustomobject]@{ Item = $item; SavedAt = [string]$savedAt } }
            }
        )
        # Exclusive menus (e.g. DNS) only mark the most recent choice.
        if ($Exclusive) { $saved = @($saved | Sort-Object SavedAt | Select-Object -Last 1) }
        foreach ($entry in $saved) { $entry.Item.Executed = $true }
    }
    finally { $stateKey.Dispose() }
}

function Save-MenuState {
    param(
        [Parameter(Mandatory)]
        [hashtable]$Item,
        [Parameter(Mandatory)]
        [string]$Menu,
        [switch]$Exclusive
    )

    $stateKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\Andreas6920\Other\Executed')
    try {
        if ($Exclusive) {
            foreach ($valueName in $stateKey.GetValueNames()) {
                if ($valueName.StartsWith("$Menu/", [System.StringComparison]::OrdinalIgnoreCase)) { $stateKey.DeleteValue($valueName) }
            }
        }
        $stateKey.SetValue("$Menu/$($Item.Name)", (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    }
    finally { $stateKey.Dispose() }
}
