# RDP Security Scripts for Windows VPS (PowerShell)

PowerShell scripts to **check and harden Remote Desktop (RDP) on a Windows VPS or Windows Server**: see who is attacking you, allow RDP only from your own IP address, and automatically block IP addresses that keep guessing passwords.

Full step-by-step guide: **[ARTICLE TITLE](ARTICLE-URL)**

## What's in this repository

| Script | What it does | Changes your server? |
|---|---|---|
| `1-rdp-security-check.ps1` | Shows failed sign-ins in the last 24 hours (top IPs and user names tried), lockout policy, the built-in Administrator account, Network Level Authentication (NLA), the RDP port and who the firewall allows | No |
| `2-limit-rdp-to-my-ip.ps1` | Allows Remote Desktop only from the IP addresses you list. **Undoes itself after 10 minutes** unless you confirm, so you can't lock yourself out | Yes |
| `3-block-rdp-attackers.ps1` | Blocks IP addresses with 10+ failed sign-ins in the last hour, in a firewall rule, and logs them | Yes |
| `4-schedule-attacker-block.ps1` | Runs script 3 every 15 minutes as a scheduled task (`-Remove` to stop) | Yes |

## Requirements

- Windows Server 2016 or later (also works on Windows 10/11)
- **Windows PowerShell as Administrator**
- Your own public IP address, for scripts 2 and 3. Check it at [whatismyip.com](https://www.whatismyip.com/) on the computer you connect from

## Quick start

Click **Code → Download ZIP** and extract it. Open **PowerShell as Administrator** in the `scripts` folder:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

# 1. See where you stand (changes nothing)
.\1-rdp-security-check.ps1
```

## Allow RDP only from your IP address

1. Open `2-limit-rdp-to-my-ip.ps1` in Notepad and replace `203.0.113.10` in `$AllowedIPs` with your own IP address.
2. Run it:

```powershell
.\2-limit-rdp-to-my-ip.ps1
```

3. **Keep your current window open** and start a **new** Remote Desktop connection to the server.
4. If the new connection works, confirm the change:

```powershell
Unregister-ScheduledTask -TaskName 'Undo RDP IP limit' -Confirm:$false
```

If you can't connect, do nothing: RDP reopens to everyone after 10 minutes.

**If your home or office IP changes** (many internet providers change it from time to time), you won't be able to connect. Use your VPS provider's web console to sign in and run the script again with your new IP.

## Block attackers automatically

1. Open `3-block-rdp-attackers.ps1` in Notepad and replace `203.0.113.10` in `$NeverBlock` with your own IP address, so you're never blocked by your own typos.
2. Schedule it:

```powershell
.\4-schedule-attacker-block.ps1
```

Blocked IPs are listed in `C:\Scripts\blocked-ips.log` and in the Windows Firewall rule **Block RDP brute-force IPs**.

## Troubleshooting

| Problem | Fix |
|---|---|
| "Running scripts is disabled on this system" | Run `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force` in the same window |
| Locked out after script 2 | Wait 10 minutes, or sign in through your VPS provider's web console and run `Get-NetFirewallRule -DisplayGroup 'Remote Desktop' \| Set-NetFirewallRule -RemoteAddress Any` |
| You blocked yourself with script 3 | From the web console: open **Windows Defender Firewall with Advanced Security → Inbound Rules → Block RDP brute-force IPs**, open **Scope** and remove your IP. Then add it to `$NeverBlock` |
| Script 1 shows 0 failed sign-ins | Failed sign-in auditing may be off. Check with `auditpol /get /subcategory:"Logon"` and turn it on with `auditpol /set /subcategory:"Logon" /failure:enable` |
| Script 4 says to edit the script first | Replace the example IP `203.0.113.10` in `3-block-rdp-attackers.ps1` with your own |

## License

[MIT](LICENSE). Provided as-is, without warranty. Test on a non-production server first.

---

Maintained by [Winserver](https://www.winserver.net/), Windows VPS hosting in Osaka, Japan. More scripts: [github.com/Winserver-net](https://github.com/Winserver-net)
