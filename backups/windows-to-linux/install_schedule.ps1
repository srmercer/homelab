# Registers a Windows scheduled task that runs the backup every day.
# Run once:  powershell -ExecutionPolicy Bypass -File install_schedule.ps1
# Remove:    Unregister-ScheduledTask -TaskName "Backup to Server" -Confirm:$false

$TaskName = "Backup to Server"
$Time     = "8:00PM"
$Script   = Join-Path $PSScriptRoot "backup_to_server.ps1"

$action   = New-ScheduledTaskAction -Execute "powershell.exe" `
            -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$Script`""
$trigger  = New-ScheduledTaskTrigger -Daily -At $Time
# StartWhenAvailable = if the PC was off at 8 PM, run as soon as it's back on
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -RunOnlyIfNetworkAvailable `
            -ExecutionTimeLimit (New-TimeSpan -Hours 2)

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger `
    -Settings $settings -Description "Backs up files to the Linux server over SSH" -Force | Out-Null

Write-Host "Scheduled '$TaskName' daily at $Time."
