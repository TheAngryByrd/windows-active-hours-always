# Windows Update Restart Guard

Windows Update Restart Guard reduces automatic restart interruptions during normal computer use.

The tool keeps the current time inside Windows Update Active Hours. It does not pause, disable, or uninstall Windows Update.

## Important limits

- Windows can still download and install updates.
- Windows policy deadlines can override Active Hours.
- Installed security updates can require a restart before their fixes become active.
- Microsoft recommends Group Policy or mobile device management instead of direct registry changes.
- An organization can override these settings on a managed computer.

Restart Windows regularly so installed updates can finish.

## How it works

The installer copies `Update-ActiveHours.ps1` into `C:\Program Files\Windows Update Restart Guard`.

The installer creates an hourly scheduled task named `Windows Update Restart Guard`. The task runs as `SYSTEM` in a noninteractive Windows session.

Each run creates an 18-hour Active Hours period. The period starts six hours before the current hour and ends 12 hours after it.

The scheduled task cannot create or focus a console window on the user desktop.

## Requirements

- Windows 10 or Windows 11
- An administrator account
- Windows PowerShell 5.1

## Install

1. Download or copy this repository to a local folder.
2. Open PowerShell in the repository folder.
3. Run this command:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Install.ps1
```

4. Approve the User Account Control prompt.

The installer runs the task once and checks its result.

## Verify

Open PowerShell as Administrator.

Run this command to inspect the task:

```powershell
Get-ScheduledTask -TaskName 'Windows Update Restart Guard'
Get-ScheduledTaskInfo -TaskName 'Windows Update Restart Guard'
```

Run this command to inspect the policy values:

```powershell
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' |
    Select-Object SetActiveHours, ActiveHoursStart, ActiveHoursEnd
```

## Uninstall

1. Open PowerShell in the repository folder.
2. Run this command:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Uninstall.ps1
```

3. Approve the User Account Control prompt.

The uninstaller removes the task and installed script. It restores the policy values that existed before installation.

## Files

| File | Purpose |
| --- | --- |
| `Install.ps1` | Installs and verifies the scheduled task. |
| `Uninstall.ps1` | Removes the task and restores prior policy values. |
| `src/Update-ActiveHours.ps1` | Refreshes the Active Hours policy values. |

## Microsoft documentation

- [Manage device restarts after updates](https://learn.microsoft.com/windows/deployment/update/waas-restart)
- [Windows Update Policy CSP](https://learn.microsoft.com/windows/client-management/mdm/policy-csp-update#activehoursstart)

## License

This project uses the MIT License. See `LICENSE`.
