# Delete files

# Configuration
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$userRoot = "C:\Users\$env:USERNAME"

$DefaultUserFolders = @(
    'documents', 'my documents', 'dokumenter', '3d objects', '3d-objekter', 'contacts', 'kontakter',
    'desktop', 'skrivebord', 'downloads', 'overførsler', 'overforsler', 'favorites', 'favoritter',
    'links', 'music', 'musik', 'pictures', 'billeder', 'saved games', 'gemte spil',
    'searches', 'søgninger', 'soegninger', 'videos', 'videoer'
)

$DefaultSystemFolders = @(
    'appdata', 'application data', 'cookies', 'local settings', 'lokale indstillinger',
    'start menu', 'menuen start', 'printers', 'printere', 'andre computere',
    'sendto', 'recent', 'templates', 'nethood', 'printhood'
)

# Set common case for identical comparison
$UserAllow  = $DefaultUserFolders   | ForEach-Object { $_.ToLowerInvariant() }
$SystemKeep = $DefaultSystemFolders | ForEach-Object { $_.ToLowerInvariant() }

# Emptying Windows default user folders
Write-Host "  - Deleting personal files:" -ForegroundColor Yellow

Get-ChildItem $userRoot -Directory -Force | ForEach-Object {
    $name = $_.Name.ToLowerInvariant()
    if ($UserAllow -contains $name -and $SystemKeep -notcontains $name) {
        Get-ChildItem $_.FullName -Force | ForEach-Object {
            if ($_.Name -ne 'desktop.ini') {
                Write-Host "`t  $($_.FullName)"
                Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }
}

# Delete personal folders and files in userRoot that aren't system folders
Write-Host "  - Deleting personal folders:" -ForegroundColor Yellow
Get-ChildItem $userRoot -Force | ForEach-Object {
    $name = $_.Name.ToLowerInvariant()
    if ($_.PSIsContainer) {
        if (($UserAllow -notcontains $name) -and ($SystemKeep -notcontains $name)) {
            Write-Host "`t  $($_.FullName)"
            Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    else {
        if ($name -notlike 'ntuser.dat*' -and $name -ne 'ntuser.ini') {
            Write-Host "`t  $($_.FullName)"
            Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
        }
    }
}

# Delete the toolbox's saved menu history
Write-Host "  - Deleting toolbox menu history:" -ForegroundColor Yellow
Remove-Item -LiteralPath 'HKCU:\Software\Andreas6920\Other' -Recurse -Force -ErrorAction SilentlyContinue
$vendorKey = Get-Item -LiteralPath 'HKCU:\Software\Andreas6920' -ErrorAction SilentlyContinue
if ($vendorKey -and $vendorKey.SubKeyCount -eq 0 -and $vendorKey.ValueCount -eq 0) { Remove-Item -LiteralPath $vendorKey.PSPath -Force -ErrorAction SilentlyContinue }


# Delete logs

# Configuration
$DownloadPage  = 'https://www.bleachbit.org/download/windows'
$TempPath      = [System.IO.Path]::GetTempPath()
$extractFolder = Join-Path $TempPath "BleachBit_Temp_$(Get-Random)"

$LogsWindows = @(
    'system.clipboard', 'system.custom', 'system.logs', 'system.memory_dump', 'system.muicache',
    'system.prefetch', 'system.recycle_bin', 'system.tmp', 'deepscan.backup', 'deepscan.ds_store',
    'deepscan.thumbs_db', 'deepscan.tmp', 'windows_explorer.mru', 'windows_explorer.recent_documents',
    'windows_explorer.run', 'windows_explorer.search_history', 'windows_explorer.shellbags', 'windows_explorer.thumbnails'
)

$LogsChrome = @(
    'google_chrome.cache', 'google_chrome.cookies', 'google_chrome.dom', 'google_chrome.form_history',
    'google_chrome.history', 'google_chrome.passwords', 'google_chrome.search_engines', 'google_chrome.session',
    'google_chrome.site_preferences', 'google_chrome.sync', 'google_chrome.vacuum', 'google_toolbar.search_history'
)

$LogsEdge = @(
    'microsoft_edge.cache', 'microsoft_edge.cookies', 'microsoft_edge.dom', 'microsoft_edge.form_history',
    'microsoft_edge.history', 'microsoft_edge.passwords', 'microsoft_edge.search_engines', 'microsoft_edge.session',
    'microsoft_edge.site_preferences', 'microsoft_edge.sync', 'microsoft_edge.vacuum'
)

$LogsIExplorer = @(
    'internet_explorer.cache', 'internet_explorer.cookies', 'internet_explorer.downloads',
    'internet_explorer.forms', 'internet_explorer.history', 'internet_explorer.logs'
)

$LogsBrave = @(
    'brave.cache', 'brave.cookies', 'brave.dom', 'brave.form_history', 'brave.history',
    'brave.passwords', 'brave.search_engines', 'brave.session', 'brave.site_preferences', 'brave.sync', 'brave.vacuum'
)

$LogsFirefox = @(
    'firefox.backup', 'firefox.cache', 'firefox.cookies', 'firefox.crash_reports', 'firefox.dom',
    'firefox.forms', 'firefox.passwords', 'firefox.session_restore', 'firefox.site_preferences', 'firefox.url_history', 'firefox.vacuum'
)

$LogsLibreWolf = @(
    'libreoffice.history', 'librewolf.backup', 'librewolf.cache', 'librewolf.cookies', 'librewolf.crash_reports',
    'librewolf.dom', 'librewolf.forms', 'librewolf.passwords', 'librewolf.session_restore', 'librewolf.site_preferences',
    'librewolf.url_history', 'librewolf.vacuum'
)

$LogsOther = @(
    'adobe_reader.cache', 'adobe_reader.mru', 'adobe_reader.tmp',
    'microsoft_office.debug_logs', 'microsoft_office.mru',
    'openofficeorg.cache', 'openofficeorg.recent_documents',
    'opera.cache', 'opera.cookies', 'opera.dom', 'opera.form_history', 'opera.history',
    'opera.passwords', 'opera.session', 'opera.site_preferences', 'opera.vacuum',
    'paint.mru', 'realplayer.cookies', 'realplayer.history', 'realplayer.logs',
    'safari.cache', 'safari.cookies', 'safari.history', 'safari.vacuum',
    'screenlets.logs', 'skype.chat_logs', 'skype.installers',
    'slack.cache', 'slack.cookies', 'slack.history', 'slack.vacuum',
    'teamviewer.logs', 'teamviewer.mru',
    'windows_media_player.cache', 'windows_media_player.mru',
    'winrar.history', 'winrar.temp', 'winzip.mru', 'wordpad.mru',
    'zoom.cache', 'zoom.logs', 'zoom.recordings',
    'system.free_disk_space'
)

$Cleaners = $LogsWindows + $LogsChrome + $LogsEdge + $LogsIExplorer + $LogsBrave + $LogsFirefox + $LogsLibreWolf + $LogsOther

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'

# Grab link from official website that includes portable.zip
$Html = Invoke-WebRequest -Uri $DownloadPage -UseBasicParsing -Headers @{ 'User-Agent' = $UserAgent }
$RelativeUrl = ($Html.Links | Where-Object { $_.href -match 'portable\.zip' } | Select-Object -First 1).href

if (-not $RelativeUrl) {
    throw "Could not find a BleachBit portable download link on the page."
}

if ($RelativeUrl -match 'file=([^&]+)') {
    $FileName = $Matches[1]
}
else {
    $FileName = [System.IO.Path]::GetFileName($RelativeUrl)
}

$FileUrl = "https://download.bleachbit.org/$FileName"
$zipFile = Join-Path $TempPath $FileName

# Download to temp via WebClient
Write-Host "  - Downloading $FileName..." -ForegroundColor Yellow
$WebClient = New-Object System.Net.WebClient
$WebClient.Headers.Add('User-Agent', $UserAgent)
try {
    $WebClient.DownloadFile($FileUrl, $zipFile)
}
finally {
    $WebClient.Dispose()
}

# Validate ZIP signature ('PK')
$Bytes = [System.IO.File]::ReadAllBytes($zipFile)
if ($Bytes.Length -lt 4 -or $Bytes[0] -ne 0x50 -or $Bytes[1] -ne 0x4B) {
    throw "The file downloaded from $FileUrl is not a valid ZIP file."
}

# Extract folder to temp subfolder
New-Item -ItemType Directory -Path $extractFolder -Force | Out-Null
Expand-Archive -LiteralPath $zipFile -DestinationPath $extractFolder -Force

# Find and execute recursively
$exe = (Get-ChildItem -Path $extractFolder -Filter 'bleachbit_console.exe' -Recurse | Select-Object -First 1).FullName

$ErrorActionPreference = 'Continue'
if ($exe) {
    foreach ($c in $Cleaners) {
        Write-Host "Cleaning Program: $c" -ForegroundColor Yellow
        & $exe --clean $c 2>&1 | ForEach-Object { "$c`t$_" }
    }
}
else {
    Write-Warning "Could not find bleachbit_console.exe in the extracted folder."
}

# Cleanup temporary files
Remove-Item $zipFile -Force -ErrorAction SilentlyContinue
Remove-Item $extractFolder -Recurse -Force -ErrorAction SilentlyContinue