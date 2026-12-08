# Allows Remote Desktop only from the IP addresses you list.
# Includes a safety net: the change is undone automatically after 10 minutes
# unless you confirm it. Run in Windows PowerShell as Administrator.

# Your own IP address(es). Separate several with commas: "203.0.113.10", "198.51.100.25"
$AllowedIPs = @("203.0.113.10")

$port = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp").PortNumber

# 1. Safety net: a scheduled task that reopens RDP to everyone in 10 minutes
$undo = "Get-NetFirewallPortFilter | Where-Object { `$_.LocalPort -contains '$port' } | Get-NetFirewallRule | Where-Object Direction -eq 'Inbound' | Set-NetFirewallRule -RemoteAddress Any"
$encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($undo))
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -EncodedCommand $encoded"
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(10)
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
Register-ScheduledTask -TaskName "Undo RDP IP limit" -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null

# 2. Limit the Remote Desktop firewall rules to your IP address(es)
Get-NetFirewallPortFilter | Where-Object { $_.LocalPort -contains "$port" } | Get-NetFirewallRule |
    Where-Object { $_.Direction -eq "Inbound" -and $_.Action -eq "Allow" } |
    Set-NetFirewallRule -RemoteAddress $AllowedIPs

"Remote Desktop now only accepts connections from: $($AllowedIPs -join ', ')"
""
"NOW: open a NEW Remote Desktop connection to this server to test it."
"If it works, confirm the change with:"
"    Unregister-ScheduledTask -TaskName 'Undo RDP IP limit' -Confirm:`$false"
"If you do nothing, the limit is removed automatically in 10 minutes."
