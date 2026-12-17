$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script from an elevated PowerShell session.'
}

$rules = @(
    @{ Name = 'Other-Sandbox-ICMPv4'; Protocol = 'ICMPv4'; Type = 8 }
    @{ Name = 'Other-Sandbox-ICMPv6'; Protocol = 'ICMPv6'; Type = 128 }
)

foreach ($rule in $rules) {
    $existingRule = Get-NetFirewallRule -Name $rule.Name -ErrorAction SilentlyContinue
    if ($existingRule) { $existingRule | Remove-NetFirewallRule }
    New-NetFirewallRule -Name $rule.Name -DisplayName "Sandbox: Allow $($rule.Protocol) echo request (local subnet)" -Direction Inbound -Action Allow -Enabled True -Profile Any -Protocol $rule.Protocol -IcmpType $rule.Type -RemoteAddress LocalSubnet | Out-Null
}

Write-Host 'Inbound IPv4 and IPv6 ping is allowed from the local subnet.' -ForegroundColor Green
Write-Host 'Windows Sandbox uses a virtual network; other PCs still need a route to its IP address.'