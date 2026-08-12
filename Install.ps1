[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$taskName = 'Windows Update Restart Guard'
$installDirectory = Join-Path $env:ProgramFiles $taskName
$sourceScript = Join-Path $PSScriptRoot 'src\Update-ActiveHours.ps1'
$installedScript = Join-Path $installDirectory 'Update-ActiveHours.ps1'
$backupPath = Join-Path $installDirectory 'ActiveHoursPolicyBackup.json'
$settingsPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$settingsSubKey = 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$settingNames = @('SetActiveHours', 'ActiveHoursStart', 'ActiveHoursEnd')

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
$administratorRole = [Security.Principal.WindowsBuiltInRole]::Administrator

if (-not $principal.IsInRole($administratorRole)) {
    $powerShellPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $process = Start-Process -FilePath $powerShellPath -Verb RunAs -ArgumentList $arguments -Wait -PassThru
    exit $process.ExitCode
}

if (-not (Test-Path -LiteralPath $sourceScript -PathType Leaf)) {
    throw "The update script does not exist: $sourceScript"
}

New-Item -Path $installDirectory -ItemType Directory -Force | Out-Null

if (-not (Test-Path -LiteralPath $backupPath -PathType Leaf)) {
    $registryKey = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($settingsSubKey)

    try {
        $valueNames = if ($null -ne $registryKey) { @($registryKey.GetValueNames()) } else { @() }

        $backup = foreach ($name in $settingNames) {
            $exists = $valueNames -contains $name

            [pscustomobject]@{
                Name = $name
                Exists = $exists
                Value = if ($exists) { $registryKey.GetValue($name) } else { $null }
            }
        }
    }
    finally {
        if ($null -ne $registryKey) {
            $registryKey.Dispose()
        }
    }

    $backup | ConvertTo-Json | Set-Content -LiteralPath $backupPath -Encoding UTF8
}

Copy-Item -LiteralPath $sourceScript -Destination $installedScript -Force

$powerShellPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$actionArguments = "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$installedScript`""
$action = New-ScheduledTaskAction -Execute $powerShellPath -Argument $actionArguments
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Hours 1)
$taskPrincipal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 5)

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Principal $taskPrincipal -Settings $settings -Description 'Keeps the current time inside Windows Update Active Hours.' -Force | Out-Null

$before = Get-ScheduledTaskInfo -TaskName $taskName
Start-ScheduledTask -TaskName $taskName
$deadline = (Get-Date).AddSeconds(15)

do {
    Start-Sleep -Milliseconds 100
    $task = Get-ScheduledTask -TaskName $taskName
    $info = Get-ScheduledTaskInfo -TaskName $taskName
} while (($info.LastRunTime -le $before.LastRunTime -or $task.State -ne 'Ready') -and (Get-Date) -lt $deadline)

if ($info.LastRunTime -le $before.LastRunTime -or $task.State -ne 'Ready') {
    throw "The scheduled task did not finish within 15 seconds: $taskName"
}

if ($info.LastTaskResult -ne 0) {
    $resultCode = '0x{0:X8}' -f [uint32]$info.LastTaskResult
    throw "The scheduled task failed with result $resultCode."
}

$activeHours = Get-ItemProperty -LiteralPath $settingsPath
Write-Host "Installed task: $taskName"
Write-Host "Active Hours: $($activeHours.ActiveHoursStart):00 to $($activeHours.ActiveHoursEnd):00"
Write-Host 'Windows Update remains enabled.'
