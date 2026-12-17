function Show-NumberMenu {
    param(
        [Parameter(Mandatory)]
        [array]$MenuItems,
        [string]$Banner,
        [string]$Submenu,
        [scriptblock]$Header
    )

    # Re-display the menu until the user picks a listed number; [0] returns $null to the caller.
    while ($true) {
        Clear-Host
        if ($Banner) {
            Write-Host ''
            Write-Host $Banner.TrimEnd("`r", "`n") -ForegroundColor Cyan
            Write-Host ''
        }
        if ($Submenu) { Write-Host "Submenu: $Submenu" }
        Write-Host 'Version 1.0'
        Write-Host 'Creator: Andreas6920 | https://github.com/Andreas6920/'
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
                Write-Host "    $($item.Section)" -ForegroundColor Cyan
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

        $selection = ([string](Read-Host 'Select an option')).Trim()
        if ($selection -eq '0') { return $null }

        $selectedItem = $MenuItems | Where-Object { $_.Key -eq $selection } | Select-Object -First 1
        if ($selectedItem) { return $selectedItem }

        Write-Host 'Invalid selection.' -ForegroundColor Red
        Write-Host 'Press any key to continue...' -ForegroundColor Gray
        $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    }
}
