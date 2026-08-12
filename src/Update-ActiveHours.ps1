[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$settingsPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$currentHour = (Get-Date).Hour
$activeHoursStart = ($currentHour + 18) % 24
$activeHoursEnd = ($currentHour + 12) % 24

New-Item -Path $settingsPath -Force | Out-Null
New-ItemProperty -Path $settingsPath -Name 'SetActiveHours' -Value 1 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $settingsPath -Name 'ActiveHoursStart' -Value $activeHoursStart -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $settingsPath -Name 'ActiveHoursEnd' -Value $activeHoursEnd -PropertyType DWord -Force | Out-Null
