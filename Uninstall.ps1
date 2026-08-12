[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$taskName = 'Windows Update Restart Guard'
$installDirectory = Join-Path $env:ProgramFiles $taskName
$backupPath = Join-Path $installDirectory 'ActiveHoursPolicyBackup.json'
$settingsPath = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$restoredPolicy = $false

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
$administratorRole = [Security.Principal.WindowsBuiltInRole]::Administrator

if (-not $principal.IsInRole($administratorRole)) {
    $powerShellPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $process = Start-Process -FilePath $powerShellPath -Verb RunAs -ArgumentList $arguments -Wait -PassThru
    exit $process.ExitCode
}

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue

if ($null -ne $task) {
    if ($task.State -eq 'Running') {
        Stop-ScheduledTask -TaskName $taskName
    }

    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
}

if (Test-Path -LiteralPath $backupPath -PathType Leaf) {
    $backup = Get-Content -LiteralPath $backupPath -Raw | ConvertFrom-Json

    foreach ($setting in $backup) {
        if ($setting.Exists) {
            New-Item -Path $settingsPath -Force | Out-Null
            New-ItemProperty -Path $settingsPath -Name $setting.Name -Value ([int]$setting.Value) -PropertyType DWord -Force | Out-Null
        }
        elseif (Test-Path -LiteralPath $settingsPath) {
            Remove-ItemProperty -LiteralPath $settingsPath -Name $setting.Name -ErrorAction SilentlyContinue
        }
    }

    $restoredPolicy = $true
}
elseif (Test-Path -LiteralPath $installDirectory) {
    Write-Warning 'The policy backup is missing. The Active Hours policy values were not changed.'
}

$programFilesRoot = [IO.Path]::GetFullPath($env:ProgramFiles).TrimEnd('\') + '\'
$resolvedInstallDirectory = [IO.Path]::GetFullPath($installDirectory).TrimEnd('\')

if (-not $resolvedInstallDirectory.StartsWith($programFilesRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw "The install directory is outside Program Files: $resolvedInstallDirectory"
}

if (Test-Path -LiteralPath $resolvedInstallDirectory) {
    Remove-Item -LiteralPath $resolvedInstallDirectory -Recurse -Force
}

Write-Host "Removed task: $taskName"

if ($restoredPolicy) {
    Write-Host 'Restored the previous Active Hours policy values.'
}
