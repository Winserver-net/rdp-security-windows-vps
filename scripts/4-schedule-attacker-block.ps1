# Runs 3-block-rdp-attackers.ps1 automatically every 15 minutes.
# Copies it to C:\Scripts\block-rdp-attackers.ps1 and creates a scheduled task (runs as SYSTEM).
# Run in Windows PowerShell as Administrator, from the folder that contains 3-block-rdp-attackers.ps1.
#
#   .\4-schedule-attacker-block.ps1            # set up (or update) the task
#   .\4-schedule-attacker-block.ps1 -Remove    # remove the task (existing blocks stay)

param([switch]$Remove)

$TaskName = "Block RDP attackers"
$Target   = "C:\Scripts\block-rdp-attackers.ps1"

if ($Remove) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    "Task '$TaskName' removed. IPs already blocked stay blocked (firewall rule 'Block RDP brute-force IPs')."
    return
}

$source = Join-Path $PSScriptRoot "3-block-rdp-attackers.ps1"
if (-not (Test-Path $source)) { throw "3-block-rdp-attackers.ps1 not found next to this script." }

# Stop if the example IP is still in the never-block list
if ((Get-Content $source -Raw) -match '203\.0\.113\.10') {
    "Open 3-block-rdp-attackers.ps1 in Notepad and replace 203.0.113.10 in `$NeverBlock with your own IP address first."
    "(Find it at https://www.whatismyip.com/ on the computer you connect from.)"
    return
}

New-Item -ItemType Directory -Path "C:\Scripts" -Force | Out-Null
Copy-Item $source $Target -Force

$action    = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$Target`""
$trigger   = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 15)
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
$settings  = New-ScheduledTaskSettingsSet -ExecutionTimeLimit (New-TimeSpan -Minutes 10) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null

"Task '$TaskName' created: checks failed sign-ins every 15 minutes."
"Blocked IPs are logged in C:\Scripts\blocked-ips.log"
