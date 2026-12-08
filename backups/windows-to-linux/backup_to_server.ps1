# Backs up folders from a Windows PC to a Linux server over SSH.
# Each run creates a dated .tar.gz per folder on the server and keeps the newest $KeepCount.
#
# Requirements: Windows 10/11 (built-in tar.exe and OpenSSH client), key-based SSH
# login to the server, and a host alias in ~/.ssh/config.

# ---------- Settings (edit these) ----------
$Sources = @(
    "$env:USERPROFILE\Documents",
    "$env:USERPROFILE\Desktop\projects"
)
$SshHost    = "workstation"                # host alias from ~/.ssh/config
$RemoteDir  = "/data/backups/windows-pc"   # on the server's backup drive
$KeepCount  = 7                            # how many backups to keep per folder
$Exclude    = @("__pycache__", "*.pyc", "My Music", "My Pictures", "My Videos", "desktop.ini")
# -------------------------------------------

$ErrorActionPreference = "Stop"
$LogFile = Join-Path $PSScriptRoot "backup.log"

function Write-Log($msg) {
    $line = "{0}  {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $msg
    Write-Host $line
    Add-Content -Path $LogFile -Value $line -Encoding utf8
}

$stamp  = Get-Date -Format "yyyy-MM-dd_HHmmss"
$failed = 0

Write-Log "=== Backup started ==="

# Make sure the server is reachable and the folder exists
ssh -o BatchMode=yes -o ConnectTimeout=10 $SshHost "mkdir -p '$RemoteDir'"
if ($LASTEXITCODE -ne 0) {
    Write-Log "ERROR: cannot reach $SshHost over SSH. Backup skipped."
    exit 1
}

foreach ($src in $Sources) {
    if (-not (Test-Path $src)) {
        Write-Log "WARNING: source not found, skipping: $src"
        $failed++
        continue
    }

    # Safe name for the archive, e.g. "my-project"
    $name    = (Split-Path $src -Leaf) -replace "[^A-Za-z0-9._-]", "-"
    # Write to a temp file, not a pipe: PowerShell 5.1 pipes corrupt binary data
    $archive = Join-Path $env:TEMP "$name`_$stamp.tar.gz"

    try {
        Write-Log "Packing $src"
        $tarArgs = @("-czf", $archive)
        foreach ($e in $Exclude) { $tarArgs += "--exclude=$e" }
        $tarArgs += @("-C", (Split-Path $src -Parent), (Split-Path $src -Leaf))
        & tar.exe @tarArgs
        if ($LASTEXITCODE -ne 0) { throw "tar failed (exit $LASTEXITCODE)" }

        $sizeKB = [math]::Round((Get-Item $archive).Length / 1KB, 1)
        Write-Log "Uploading $name ($sizeKB KB)"
        scp -q -o BatchMode=yes $archive "${SshHost}:$RemoteDir/"
        if ($LASTEXITCODE -ne 0) { throw "scp failed (exit $LASTEXITCODE)" }

        # Delete old backups beyond $KeepCount for this folder
        $prune = "cd '$RemoteDir' && ls -1t '$name'_*.tar.gz 2>/dev/null | tail -n +$($KeepCount + 1) | xargs -r rm -f"
        ssh -o BatchMode=yes $SshHost $prune

        Write-Log "OK: $name"
    }
    catch {
        Write-Log "ERROR backing up ${src}: $_"
        $failed++
    }
    finally {
        if (Test-Path $archive) { Remove-Item $archive -Force }
    }
}

if ($failed -eq 0) { Write-Log "=== Backup finished OK ===" }
else               { Write-Log "=== Backup finished with $failed problem(s) ==="; exit 1 }
