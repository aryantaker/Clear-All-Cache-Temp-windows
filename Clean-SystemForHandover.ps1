#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Safely removes temp/cache files, browser data and user activity history
  from a Windows PC before handing it to a customer, then restarts.

.PARAMETER DryRun               Report only, delete nothing, no reboot.
.PARAMETER Yes                  Skip the YES confirmation prompt.
.PARAMETER ClearEventLogs       Also clear Windows event logs.
.PARAMETER ClearBrowserPasswords Also delete saved browser passwords (Chromium Login Data).
.PARAMETER ComponentCleanup     Run DISM StartComponentCleanup (safe, no /ResetBase).
.PARAMETER NoReboot             Do not restart at the end.
.PARAMETER RebootDelay          Seconds before restart (default 10).

NOT touched: WinSxS, Windows\Installer, SoftwareDistribution\DataStore,
system registry, drivers, system ACLs, system/AV processes.
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$Yes,
    [switch]$ClearEventLogs,
    [switch]$ClearBrowserPasswords,
    [switch]$ComponentCleanup,
    [switch]$NoReboot,
    [int]$RebootDelay = 10
)

$ErrorActionPreference = 'SilentlyContinue'
$sysDrive = $env:SystemDrive
$logDir   = "$sysDrive\CleanupLogs"
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$logFile  = Join-Path $logDir ("Cleanup_{0:yyyyMMdd_HHmmss}.log" -f (Get-Date))

function Log($m) {
    $line = "{0:HH:mm:ss}  {1}" -f (Get-Date), $m
    Write-Host $line
    Add-Content -Path $logFile -Value $line
}

# Do not let THIS session write new PowerShell history to disk
Set-PSReadLineOption -HistorySaveStyle SaveNothing

if (-not $Yes -and -not $DryRun) {
    Write-Host "This will permanently delete temp files, caches, browser data and history, then restart." -ForegroundColor Yellow
    if ((Read-Host "Type YES to continue") -ne 'YES') { Write-Host "Cancelled."; return }
}

$script:Locked = New-Object System.Collections.Generic.List[string]
$script:DryBytes = 0
$freeBefore = (Get-PSDrive ($sysDrive.TrimEnd(':'))).Free

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class MF {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern bool MoveFileEx(string a, string b, int f);
}
"@

function Get-Size($p) {
    if (Test-Path -LiteralPath $p -PathType Container) {
        (Get-ChildItem -LiteralPath $p -Recurse -Force -File | Measure-Object Length -Sum).Sum
    } else { (Get-Item -LiteralPath $p -Force).Length }
}

function Remove-Target($p) {
    if (-not (Test-Path -LiteralPath $p)) { return }
    if ($DryRun) { $script:DryBytes += [int64](Get-Size $p); Log "[DRY] $p"; return }
    Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $p) { $script:Locked.Add($p) }
}

function Clear-Contents($dir, $filter = '*') {
    if (-not (Test-Path -LiteralPath $dir)) { return }
    Get-ChildItem -LiteralPath $dir -Force -Filter $filter | ForEach-Object { Remove-Target $_.FullName }
}

function Schedule-DeleteAtReboot($p) {
    # children first (deepest first), then the root itself
    if (Test-Path -LiteralPath $p -PathType Container) {
        Get-ChildItem -LiteralPath $p -Recurse -Force |
            Sort-Object { $_.FullName.Length } -Descending |
            ForEach-Object { [void][MF]::MoveFileEx($_.FullName, $null, 4) }
    }
    [void][MF]::MoveFileEx($p, $null, 4)
}

# ---------------------------------------------------------------- 1) close user apps
Log "== Step 1: closing user applications (allow-list only) =="
$apps = 'chrome','msedge','firefox','brave','opera','iexplore','outlook','winword','excel',
        'powerpnt','onenote','msaccess','teams','ms-teams','thunderbird','skype','telegram','whatsapp'
foreach ($a in $apps) {
    if (Get-Process -Name $a -ErrorAction SilentlyContinue) {
        Log "Stopping process tree: $a"
        if (-not $DryRun) { & taskkill.exe /F /T /IM "$a.exe" | Out-Null }
    }
}
Start-Sleep -Seconds 2

# ---------------------------------------------------------------- 2) Windows Update leftovers
Log "== Step 2: Windows Update download cache =="
$svc = 'wuauserv','bits','dosvc'
if (-not $DryRun) { foreach ($s in $svc) { Stop-Service $s -Force } }
Clear-Contents "$env:windir\SoftwareDistribution\Download"
Clear-Contents "$env:ProgramData\Microsoft\Windows\DeliveryOptimization\Cache"
if (-not $DryRun) { foreach ($s in $svc) { Start-Service $s } }

# ---------------------------------------------------------------- 3) system temp / reports / dumps
Log "== Step 3: system temp, error reports, crash dumps =="
Clear-Contents "$env:windir\Temp"
Clear-Contents "$env:ProgramData\Microsoft\Windows\WER\ReportArchive"
Clear-Contents "$env:ProgramData\Microsoft\Windows\WER\ReportQueue"
Clear-Contents "$env:ProgramData\Microsoft\Windows\WER\Temp"
Clear-Contents "$env:windir\Minidump"
Remove-Target  "$env:windir\MEMORY.DMP"
if (-not $DryRun) { Clear-RecycleBin -Force -ErrorAction SilentlyContinue }

# ---------------------------------------------------------------- 4) per-user cleanup
$userRel = @(
  'AppData\Local\Temp',
  'AppData\Local\Microsoft\Windows\INetCache',
  'AppData\Local\Microsoft\Windows\WER',
  'AppData\Local\CrashDumps',
  'AppData\Local\D3DSCache',
  'AppData\Local\Microsoft\Office\16.0\OfficeFileCache',
  'AppData\Roaming\Microsoft\Windows\Recent',
  'AppData\Roaming\Microsoft\Teams\Cache',
  'AppData\Roaming\Microsoft\Teams\tmp',
  'AppData\Roaming\Microsoft\Teams\blob_storage',
  'AppData\Roaming\Microsoft\Teams\GPUCache'
)
$chromiumBases = @(
  'AppData\Local\Google\Chrome\User Data',
  'AppData\Local\Microsoft\Edge\User Data',
  'AppData\Local\BraveSoftware\Brave-Browser\User Data'
)
$chromiumItems = @('History','History-journal','Visited Links','Top Sites','Favicons','Cookies',
  'Network\Cookies','Web Data','Cache','Code Cache','GPUCache','Service Worker\CacheStorage',
  'Session Storage','Sessions','Current Session','Last Session','Shortcuts','Media Cache')
if ($ClearBrowserPasswords) { $chromiumItems += 'Login Data','Login Data-journal' }

$regKeys = @(
  'Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU',
  'Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths',
  'Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs',
  'Software\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery',
  'Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\OpenSavePidlMRU',
  'Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\LastVisitedPidlMRU',
  'Software\Microsoft\Windows\CurrentVersion\Explorer\Map Network Drive MRU',
  'Software\Microsoft\Internet Explorer\TypedURLs'
)

function Clear-UserRegistry($root) {
    foreach ($k in $regKeys) {
        $p = "$root\$k"
        if (Test-Path $p) {
            if ($DryRun) { Log "[DRY] reg $p" }
            else { Remove-Item -Path $p -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }
}

Log "== Step 4: user profiles =="
$profiles = Get-CimInstance Win32_UserProfile |
    Where-Object { -not $_.Special -and $_.LocalPath -like "$sysDrive\Users\*" }

foreach ($up in $profiles) {
    $home = $up.LocalPath
    Log "-- Profile: $home"

    foreach ($rel in $userRel) { Clear-Contents (Join-Path $home $rel) }

    # Explorer history + thumbnail cache
    Clear-Contents (Join-Path $home 'AppData\Roaming\Microsoft\Windows\Recent\AutomaticDestinations')
    Clear-Contents (Join-Path $home 'AppData\Roaming\Microsoft\Windows\Recent\CustomDestinations')
    Clear-Contents (Join-Path $home 'AppData\Local\Microsoft\Windows\Explorer') 'thumbcache_*.db'

    # PowerShell command history
    Remove-Target (Join-Path $home 'AppData\Roaming\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt')

    # Chromium browsers (Chrome / Edge / Brave)
    foreach ($b in $chromiumBases) {
        $base = Join-Path $home $b
        if (-not (Test-Path -LiteralPath $base)) { continue }
        Get-ChildItem -LiteralPath $base -Directory -Force |
            Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' } |
            ForEach-Object {
                $pd = $_.FullName
                foreach ($it in $chromiumItems) { Remove-Target (Join-Path $pd $it) }
            }
    }
    # Opera
    $op = Join-Path $home 'AppData\Roaming\Opera Software\Opera Stable'
    foreach ($it in $chromiumItems) { Remove-Target (Join-Path $op $it) }

    # Firefox (note: places.sqlite holds history AND bookmarks)
    Get-ChildItem -LiteralPath (Join-Path $home 'AppData\Roaming\Mozilla\Firefox\Profiles') -Directory -Force |
        ForEach-Object {
            foreach ($f in 'places.sqlite','places.sqlite-wal','cookies.sqlite','formhistory.sqlite','sessionstore-backups','sessionstore.jsonlz4') {
                Remove-Target (Join-Path $_.FullName $f)
            }
        }
    Clear-Contents (Join-Path $home 'AppData\Local\Mozilla\Firefox\Profiles')

    # Per-user registry history (explorer MRU lists)
    if ($up.Loaded) {
        Clear-UserRegistry "Registry::HKEY_USERS\$($up.SID)"
    } elseif (Test-Path (Join-Path $home 'NTUSER.DAT')) {
        if ($DryRun) { Log "[DRY] registry hive of $home" }
        else {
            & reg.exe load HKU\CLN_TMP (Join-Path $home 'NTUSER.DAT') | Out-Null
            Clear-UserRegistry 'Registry::HKEY_USERS\CLN_TMP'
            [gc]::Collect(); Start-Sleep -Milliseconds 500
            & reg.exe unload HKU\CLN_TMP | Out-Null
        }
    }
}

# ---------------------------------------------------------------- 5) optional extras
if ($ComponentCleanup -and -not $DryRun) {
    Log "== DISM component cleanup =="
    & dism.exe /Online /Cleanup-Image /StartComponentCleanup | Out-Null
}
if ($ClearEventLogs -and -not $DryRun) {
    Log "== Clearing event logs =="
    & wevtutil.exe el | ForEach-Object { & wevtutil.exe cl "$_" 2>$null }
}

# ---------------------------------------------------------------- 6) session history
if (-not $DryRun) {
    Clear-History
    & doskey.exe /reinstall | Out-Null
}

# ---------------------------------------------------------------- 7) locked leftovers
Log "== Step 7: locked leftovers =="
$remaining = $script:Locked | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -Unique
foreach ($p in $remaining) {
    Log "Locked, scheduled for deletion at reboot: $p"
    Schedule-DeleteAtReboot $p
}

# ---------------------------------------------------------------- summary
if ($DryRun) {
    Log ("DRY RUN finished. Estimated reclaimable: {0:N1} MB. Nothing was deleted." -f ($script:DryBytes / 1MB))
} else {
    $freeAfter = (Get-PSDrive ($sysDrive.TrimEnd(':'))).Free
    Log ("Done. Space freed so far: {0:N1} MB. Locked items queued for reboot: {1}" -f (($freeAfter - $freeBefore) / 1MB), @($remaining).Count)
    if (-not $NoReboot) {
        Log "Restarting in $RebootDelay seconds..."
        & shutdown.exe /r /f /t $RebootDelay
    }
}
