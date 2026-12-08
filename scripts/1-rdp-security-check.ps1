# RDP security check for a Windows VPS. Changes nothing.
# Run in Windows PowerShell as Administrator.

"=== Failed sign-in attempts in the last 24 hours ==="
$fails = Get-WinEvent -FilterHashtable @{ LogName = "Security"; Id = 4625; StartTime = (Get-Date).AddHours(-24) } -ErrorAction SilentlyContinue
"Total failed sign-ins: $(@($fails).Count)"
$fails | ForEach-Object {
    $d = ([xml]$_.ToXml()).Event.EventData.Data
    [pscustomobject]@{
        IP   = ($d | Where-Object Name -eq "IpAddress").'#text'
        User = ($d | Where-Object Name -eq "TargetUserName").'#text'
    }
} | Group-Object IP | Sort-Object Count -Descending | Select-Object -First 10 Count, @{ n = "IP address"; e = { $_.Name } } | Format-Table -AutoSize

"=== User names attackers tried most ==="
$fails | ForEach-Object { (([xml]$_.ToXml()).Event.EventData.Data | Where-Object Name -eq "TargetUserName").'#text' } |
    Group-Object | Sort-Object Count -Descending | Select-Object -First 5 Count, Name | Format-Table -AutoSize

"=== Account lockout policy ==="
net accounts

"=== Built-in Administrator account ==="
$admin = Get-LocalUser | Where-Object { $_.SID -like "S-1-5-*-500" }
"Name: $($admin.Name)   Enabled: $($admin.Enabled)"
if ($admin.Name -eq "Administrator") { "Tip: attackers guess 'Administrator' first. Consider renaming it." }

"=== Network Level Authentication (NLA) ==="
$ts = Get-CimInstance -Namespace root\cimv2\terminalservices -ClassName Win32_TSGeneralSetting -Filter "TerminalName='RDP-tcp'"
if ($ts.UserAuthenticationRequired -eq 1) { "NLA is ON" } else { "NLA is OFF: turn it on" }

"=== Remote Desktop port and firewall ==="
$port = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp").PortNumber
"RDP port: $port"
Get-NetFirewallPortFilter | Where-Object { $_.LocalPort -contains "$port" } | Get-NetFirewallRule |
    Where-Object { $_.Direction -eq "Inbound" -and $_.Enabled -eq "True" -and $_.Action -eq "Allow" } |
    ForEach-Object { [pscustomobject]@{ Rule = $_.DisplayName; "Allowed from" = ($_ | Get-NetFirewallAddressFilter).RemoteAddress -join ", " } } |
    Format-Table -AutoSize

"=== Your current Remote Desktop connection comes from ==="
(Get-NetTCPConnection -LocalPort $port -State Established -ErrorAction SilentlyContinue).RemoteAddress | Sort-Object -Unique
