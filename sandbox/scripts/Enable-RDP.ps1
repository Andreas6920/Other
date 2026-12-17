$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script from an elevated PowerShell session.'
}

$edition = (Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name EditionID).EditionID
if ($edition -match '^(Core|Starter)') { throw 'This Windows edition does not support hosting Remote Desktop.' }
$null = Get-Service -Name TermService

$terminalServerPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
$rdpListenerPath = Join-Path $terminalServerPath 'WinStations\RDP-Tcp'
$rdpPort = (Get-ItemProperty -LiteralPath $rdpListenerPath -Name PortNumber).PortNumber
if (-not $rdpPort -or $rdpPort -lt 1 -or $rdpPort -gt 65535) { throw 'The RDP listener port is invalid.' }

Write-Host 'Network Level Authentication (NLA):'
Write-Host '  [1] Enable NLA (recommended)'
Write-Host '  [2] Disable NLA'
do {
    $key = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown').Character
} until ($key -in '1', '2')
$nlaEnabled = $key -eq '1'

Set-ItemProperty -LiteralPath $rdpListenerPath -Name UserAuthentication -Value ([int]$nlaEnabled)
Set-ItemProperty -LiteralPath $terminalServerPath -Name fDenyTSConnections -Value 0
Set-Service -Name TermService -StartupType Automatic
Restart-Service -Name TermService -Force

foreach ($protocol in @('TCP', 'UDP')) {
    $ruleName = "Other-Sandbox-RDP-$protocol"
    $existingRule = Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue
    if ($existingRule) { $existingRule | Remove-NetFirewallRule }
    New-NetFirewallRule -Name $ruleName -DisplayName "Sandbox: Allow RDP $protocol (local subnet)" -Direction Inbound -Action Allow -Enabled True -Profile Any -Protocol $protocol -LocalPort $rdpPort -Service TermService -RemoteAddress LocalSubnet | Out-Null
}

$nlaState = if ($nlaEnabled) { 'enabled' } else { 'disabled' }
Write-Host "Remote Desktop enabled on port $rdpPort for the local subnet, with NLA $nlaState." -ForegroundColor Green
Write-Host 'Sign in using an account with a password and Remote Desktop permission (for example an administrator).'
Write-Host 'Windows Sandbox uses a virtual network; other PCs still need a route to its IP address.'
Write-Host 'Domain policies and explicit firewall block rules can override these settings.'