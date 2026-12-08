# Blocks IP addresses with too many failed sign-ins in the last hour.
# Save as C:\Scripts\block-rdp-attackers.ps1 and run every 15 minutes (see the article).

$Threshold = 10                         # failed sign-ins per hour before blocking
$NeverBlock = @("203.0.113.10")         # your own IP addresses: never blocked
$RuleName = "Block RDP brute-force IPs"
$LogFile = "C:\Scripts\blocked-ips.log"

$attackers = Get-WinEvent -FilterHashtable @{ LogName = "Security"; Id = 4625; StartTime = (Get-Date).AddHours(-1) } -ErrorAction SilentlyContinue |
    ForEach-Object { (([xml]$_.ToXml()).Event.EventData.Data | Where-Object Name -eq "IpAddress").'#text' } |
    Where-Object { $_ -and $_ -ne "-" -and $_ -notin $NeverBlock -and $_ -notmatch "^(127\.|::1$|10\.|192\.168\.)" } |
    Group-Object | Where-Object Count -ge $Threshold | ForEach-Object Name

if (-not $attackers) { return }

$rule = Get-NetFirewallRule -DisplayName $RuleName -ErrorAction SilentlyContinue
if ($rule) {
    $current = @(($rule | Get-NetFirewallAddressFilter).RemoteAddress) | Where-Object { $_ -ne "Any" }
    $new = @($attackers | Where-Object { $_ -notin $current })
    if ($new.Count -eq 0) { return }
    Set-NetFirewallRule -DisplayName $RuleName -RemoteAddress (@($current) + $new)
} else {
    $new = @($attackers)
    New-NetFirewallRule -DisplayName $RuleName -Direction Inbound -Action Block -RemoteAddress $new | Out-Null
}

Add-Content -Path $LogFile -Value "$(Get-Date -Format 'yyyy-MM-dd HH:mm') blocked: $($new -join ', ')"
