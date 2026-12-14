@echo off
rem =====================================================================
rem  System Cleanup for Handover
rem  Created by Aryan  |  Developed by Aryan
rem  [hidden signature] created by kouchaki | developed by kouchaki
rem
rem  Usage:  Clean-SystemForHandover.bat
rem          Clean-SystemForHandover.bat /log:"D:\MyLogs"   (custom log folder)
rem          Clean-SystemForHandover.bat /nogui             (text-only menus)
rem  Works from CMD, PowerShell, Windows Terminal or double-click.
rem  Windows 7/8/10/11 and Windows Server 2008 R2 or newer (PowerShell 2.0+).
rem
rem  SAFETY NET (3 layers):
rem    1) PowerShell + graphical window
rem    2) PowerShell + text menus   (automatic if the window cannot be shown)
rem    3) pure Command Prompt QUICK CLEAN (automatic if PowerShell is missing or fails)
rem  NOTE: this batch part is kept pure ASCII on purpose (UTF-8 + cmd can break labels).
rem        Persian texts for layer 3 are stored as #FA|ID|text lines at the end of the file.
rem =====================================================================
setlocal
chcp 65001 >nul 2>&1
title System Cleanup for Handover  -  Created by Aryan
set "CLN_SELF=%~f0"
set "CLN_SELFDIR=%~dp0"
set "CLN_ARGS=%*"

rem ---- always use the NATIVE PowerShell (a 32-bit CMD would otherwise start 32-bit PowerShell) ----
set "PSEXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "PSEXE=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
set "HAVEPS=1"
if not exist "%PSEXE%" set "HAVEPS=0"

rem ---- Administrator rights are required: auto-elevate if needed ----
fltmc >nul 2>&1
if errorlevel 1 (
    echo Requesting Administrator rights...
    if "%HAVEPS%"=="1" (
        "%PSEXE%" -NoProfile -ExecutionPolicy Bypass -Command "$a=$env:CLN_ARGS; if ($a) { Start-Process -FilePath $env:CLN_SELF -ArgumentList $a -Verb RunAs } else { Start-Process -FilePath $env:CLN_SELF -Verb RunAs }"
        if not errorlevel 1 exit /b
    )
    echo.
    echo Could not get Administrator rights automatically.
    echo Please right-click this file and choose "Run as administrator".
    pause
    exit /b 1
)

rem ---- no PowerShell at all: go straight to the Command Prompt mode ----
if "%HAVEPS%"=="0" goto :CMDMODE

rem ---- Hybrid launcher: the PowerShell part is read from this file and run in memory,
rem ---- with the execution policy bypassed for THIS process only.
"%PSEXE%" -NoProfile -STA -ExecutionPolicy Bypass -Command "$s=[IO.File]::ReadAllText($env:CLN_SELF,[Text.Encoding]::UTF8); $i=$s.LastIndexOf('###PSBEGIN###'); . ([scriptblock]::Create($s.Substring($i)))"
set "RC=%errorlevel%"
rem exit codes of the PowerShell part: 0 = finished/cancelled, 2 = system busy, 4 = error after cleaning started
if "%RC%"=="0" exit /b 0
if "%RC%"=="2" exit /b 2
if "%RC%"=="4" exit /b 4
echo.
echo [!] The PowerShell mode could not run (code %RC%). Switching to basic Command Prompt mode...
echo.
goto :CMDMODE

rem =====================================================================
rem  LAYER 3 - pure Command Prompt QUICK CLEAN (no PowerShell needed)
rem =====================================================================
:CMDMODE
set "CLN_FA=0"
set "CLNLOG=%CLN_SELFDIR%Cleanup_CMD.log"
if not defined ProgramData set "ProgramData=%ALLUSERSPROFILE%"
echo ====================================================================
echo   BASIC MODE (Command Prompt)
echo   Created by Aryan  ^|  Developed by Aryan
echo ====================================================================
echo.
echo   Persian text:   [1] Persian + English      [2] English only
echo   (if you see boxes or question marks instead of Persian, choose 2)
set "ANS="
set /p ANS=  Enter 1 or 2: 
if "%ANS%"=="1" set "CLN_FA=1"
echo.
call :SAY B01 "BASIC MODE - PowerShell could not be used. Only QUICK CLEAN is available here."
call :SAY B99 "Created by Aryan  /  Developed by Aryan"
echo.

call :SAY B02 "Checking that Windows is not installing or updating..."
set "BUSY="
for %%P in (TiWorker.exe wusa.exe SetupHost.exe setupprep.exe dism.exe cleanmgr.exe) do (
    tasklist /fi "imagename eq %%P" 2>nul | find /i "%%P" >nul && set "BUSY=1"
)
sc query TrustedInstaller 2>nul | find "RUNNING" >nul && set "BUSY=1"
sc query msiserver 2>nul | find "RUNNING" >nul && set "BUSY=1"
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending" >nul 2>&1 && set "BUSY=1"
reg query "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired" >nul 2>&1 && set "BUSY=1"
if defined BUSY (
    echo.
    call :SAY B03 "SYSTEM IS BUSY - cleanup cannot start: an installation or update is in progress or a restart is pending."
    call :SAY B04 "Finish the installation / updates, RESTART the computer, then run this script again."
    pause
    exit /b 2
)

echo.
call :SAY B05 "Quick clean will FORCE-STOP browsers, updaters and the Store, then delete temp files, caches and old logs. Online accounts are not touched."
set "ANS="
set /p ANS=  Type YES to continue: 
if /i not "%ANS%"=="YES" (
    call :SAY B06 "Cancelled. Nothing was changed."
    pause
    exit /b 0
)

echo.
call :SAY B07 "Force-stopping applications and services..."
for %%A in (chrome msedge firefox brave opera vivaldi iexplore outlook olk winword excel powerpnt onenote mspub teams ms-teams thunderbird skype OneDrive WinStore.App StoreExperienceHost GoogleUpdate MicrosoftEdgeUpdate) do (
    taskkill /f /t /im %%A.exe >nul 2>&1
)
for %%S in (wuauserv UsoSvc bits dosvc InstallService WSearch WerSvc DiagTrack edgeupdate edgeupdatem gupdate gupdatem GoogleChromeElevationService MicrosoftEdgeElevationService BraveElevationService brave bravem) do (
    net stop %%S /y >nul 2>&1
    sc stop %%S >nul 2>&1
)
ping -n 3 127.0.0.1 >nul

call :SAY B08 "Cleaning system folders..."
call :CLEAN "%windir%\Temp"
call :CLEAN "%windir%\SoftwareDistribution\Download"
call :CLEAN "%ProgramData%\Microsoft\Windows\WER\ReportArchive"
call :CLEAN "%ProgramData%\Microsoft\Windows\WER\ReportQueue"
call :CLEAN "%ProgramData%\Microsoft\Windows\WER\Temp"
call :CLEAN "%windir%\Logs\CBS"
call :CLEAN "%windir%\Logs\DISM"
call :CLEAN "%windir%\Logs\WindowsUpdate"
call :CLEAN "%windir%\Minidump"
call :CLEAN "%windir%\LiveKernelReports"
call :CLEAN "%windir%\ServiceProfiles\LocalService\AppData\Local\Temp"
call :CLEAN "%windir%\ServiceProfiles\NetworkService\AppData\Local\Temp"
call :CLEAN "%ProgramData%\Microsoft\Windows\DeliveryOptimization\Cache"
call :CLEAN "%ProgramData%\Microsoft\Diagnosis\ETLLogs"
call :CLEAN "%ProgramData%\NVIDIA Corporation\NV_Cache"
if exist "%windir%\MEMORY.DMP" del /f /q /a "%windir%\MEMORY.DMP" >nul 2>&1

call :SAY B09 "Cleaning user profiles..."
for /d %%U in ("%SystemDrive%\Users\*") do (
    if /i not "%%~nxU"=="Public" if /i not "%%~nxU"=="Default" if /i not "%%~nxU"=="Default User" if /i not "%%~nxU"=="All Users" call :CLEANUSER "%%~fU"
)

echo.
call :SAY B10 "Finished. Items locked by Windows may remain until the next restart."
call :SAY B11 "A restart is recommended so stopped services start again and locked items can be removed."
call :SAY B99 "Created by Aryan  /  Developed by Aryan"
echo   Log: %CLNLOG%
set "ANS="
set /p ANS=  Restart now? (Y/N): 
if /i "%ANS%"=="Y" (
    shutdown /r /f /t 20 /c "System cleanup finished - restarting (Created by Aryan)"
) else (
    net start WSearch >nul 2>&1
    net start wuauserv >nul 2>&1
    net start bits >nul 2>&1
)
pause
exit /b 0

:SAY
echo %~2
2>nul >>"%CLNLOG%" echo %~2
if "%CLN_FA%"=="1" for /f "usebackq tokens=1,2* delims=|" %%a in (`findstr /b /c:"#FA|%~1|" "%CLN_SELF%"`) do echo %%c
goto :eof

:CLEAN
if not exist "%~1\" goto :eof
echo "%CLN_SELFDIR%" | find /i "%~1" >nul && goto :eof
echo   %~1
del /f /s /q /a "%~1\*" >nul 2>&1
for /d %%D in ("%~1\*") do rd /s /q "%%D" >nul 2>&1
dir /b "%~1" 2>nul | findstr "^" >nul && (
    ping -n 2 127.0.0.1 >nul
    del /f /s /q /a "%~1\*" >nul 2>&1
    for /d %%D in ("%~1\*") do rd /s /q "%%D" >nul 2>&1
)
goto :eof

:CLEANUSER
echo   User: %~nx1
call :CLEAN "%~1\AppData\Local\Temp"
call :CLEAN "%~1\AppData\Local\Microsoft\Windows\INetCache"
call :CLEAN "%~1\AppData\Local\Microsoft\Windows\WER"
call :CLEAN "%~1\AppData\Local\CrashDumps"
call :CLEAN "%~1\AppData\Local\D3DSCache"
call :CLEAN "%~1\AppData\Local\NVIDIA\DXCache"
call :CLEAN "%~1\AppData\Local\NVIDIA\GLCache"
call :CLEAN "%~1\AppData\Local\AMD\DxCache"
call :CLEAN "%~1\AppData\Local\AMD\GLCache"
call :CLEAN "%~1\AppData\Local\Google\Chrome\User Data\Default\Cache"
call :CLEAN "%~1\AppData\Local\Google\Chrome\User Data\Default\Code Cache"
call :CLEAN "%~1\AppData\Local\Google\Chrome\User Data\Default\GPUCache"
call :CLEAN "%~1\AppData\Local\Microsoft\Edge\User Data\Default\Cache"
call :CLEAN "%~1\AppData\Local\Microsoft\Edge\User Data\Default\Code Cache"
call :CLEAN "%~1\AppData\Local\Microsoft\Edge\User Data\Default\GPUCache"
goto :eof

###PSBEGIN###
# =====================================================================
#  System Cleanup for Handover  -  PowerShell part  (PowerShell 2.0+ compatible)
#  پاکسازی سیستم برای تحویل به مشتری
#  Created by Aryan  |  Developed by Aryan
#  [hidden signature] created by kouchaki | developed by kouchaki
#
#  SAFETY RULES OF THIS SCRIPT
#   * never changes permissions (ACL / owner) - no takeown / icacls
#   * file attributes are restored whenever a delete fails
#   * System Restore points / shadow copies are NEVER touched
#   * the script itself and its own log files are protected from deletion
#   * sensitive options exist ONLY in Manual / Advanced mode, never in Clean ALL
# =====================================================================
if (-not $PSVersionTable) { Write-Host 'PowerShell 2.0 or newer is required.'; [void](Read-Host 'Press Enter'); exit 1 }
$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
$__sig    = 'created by kouchaki | developed by kouchaki'          # hidden signature
$__sigB64 = 'Y3JlYXRlZCBieSBrb3VjaGFraSB8IGRldmVsb3BlZCBieSBrb3VjaGFraQ=='                                              # hidden signature (base64)

# ---------------------------------------------------------------- 1) custom output path
# If empty, logs and reports are saved next to this script.
# Example of a custom path: "C:\program files\output"      (or run with  /log:"D:\MyLogs")
$CustomOutputPath = ""

# ---- force-stop settings ------------------------------------------------------------
# $true  = before cleaning, ALL user-session applications are force-stopped (taskkill + Stop-Process),
#          except system / security / remote-support tools, anything running from C:\Windows, and this script.
# $false = only the known list (browsers, Office, Teams, Store, updaters ...) is force-stopped.
$ForceStopAllUserApps = $true
# extra process names (without .exe) that must NEVER be killed, e.g.  @('MyRemoteTool','Notepad++')
$KeepProcessNames = @()

$cmdArgs = ''
if ($env:CLN_ARGS) { $cmdArgs = [string]$env:CLN_ARGS }
$m = [regex]::Match($cmdArgs, '/log:"([^"]+)"')
if (-not $m.Success) { $m = [regex]::Match($cmdArgs, '/log:(\S+)') }
if ($m.Success) { $CustomOutputPath = $m.Groups[1].Value }

# ---------------------------------------------------------------- 2) script folder (PowerShell 2.0+ safe)
$ScriptDir = $null
if ($env:CLN_SELFDIR) {
    $ScriptDir = $env:CLN_SELFDIR.TrimEnd('\')
    if ($ScriptDir.Length -eq 2 -and $ScriptDir.EndsWith(':')) { $ScriptDir = $ScriptDir + '\' }
}
elseif ($PSScriptRoot) { $ScriptDir = $PSScriptRoot }
elseif ($MyInvocation.MyCommand.Path) { $ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
else { $ScriptDir = (Get-Location).Path }

# ---------------------------------------------------------------- 3) final folder
if ($CustomOutputPath) { $BaseFolder = $CustomOutputPath } else { $BaseFolder = $ScriptDir }

# ---------------------------------------------------------------- 4) create it if missing (fallback if not writable)
if (-not (Test-Path -LiteralPath $BaseFolder)) {
    try { New-Item -ItemType Directory -Path $BaseFolder -Force -ErrorAction Stop | Out-Null } catch {}
}
$LogNote = $false
$okw = $false
try {
    $tf = Join-Path $BaseFolder ('.w' + [guid]::NewGuid().ToString('N'))
    [IO.File]::WriteAllText($tf, 'x'); [IO.File]::Delete($tf); $okw = $true
} catch {}
if (-not $okw) {
    $BaseFolder = Join-Path $env:SystemDrive 'CleanupLogs'
    $null = New-Item -ItemType Directory -Path $BaseFolder -Force -ErrorAction SilentlyContinue
    $LogNote = $true
}

# ---------------------------------------------------------------- global state
$G = @{}
$G.Drive    = $env:SystemDrive
$G.Base     = $BaseFolder
$stamp      = Get-Date -Format 'yyyyMMdd_HHmmss'
$G.LogFile  = Join-Path $G.Base "Cleanup_${stamp}.log"
$G.HtmlFile = Join-Path $G.Base "Cleanup_${stamp}_Report.html"
$G.Protect  = @($env:CLN_SELF, $G.LogFile, $G.HtmlFile)
$G.Persian  = $false
$G.Mode     = 'EN'
$G.Dry      = $false
$G.Sel      = @{}
$G.cb       = @{}
$G.S        = @{ Files = 0; Dirs = 0; Bytes = [int64]0 }
$G.Issues   = New-Object System.Collections.ArrayList
$G.Pending  = New-Object System.Collections.ArrayList
$G.Blocked  = New-Object System.Collections.ArrayList
$G.StoppedSet = @{}
$G.Orig     = @{}
$G.AttrRestored = 0
$G.NoNative = $false
$G.NoGui    = $false
$G.inSens   = $false
$G.CreditEn = 'Created by Aryan  |  Developed by Aryan'
$G.CreditFa = 'ساخته‌شده توسط آرین  |  توسعه‌یافته توسط آرین'
$G.RPBefore = -1
$G.RPAfter  = -1
$G.RPCreated = $false
$G.OSVer    = [Environment]::OSVersion.Version
$G.IsServer = $false
$G.HiveName = 'CLN_TMP'
$G.Started   = $false      # becomes $true when the first destructive step starts
$G.Quick     = $false      # Quick clean mode
$G.Force     = $false      # force mode (kill lockers, schedule protected items for deletion at restart)
$G.OwnPids   = $null
$G.FreeBefore = -1
$G.FreeAfter  = -1
$G.QuickSysKeys = @('SysTemp','WUCache','GfxCache','UserTemp','AppCache')
$G.QuickSysDirs = @('Logs\CBS','Logs\DISM','Logs\WindowsUpdate')   # relative to %windir% (Quick clean only)

$G.SysKeys  = @('SysTemp','WUCache','Recycle','UserTemp','AppCache','GfxCache','ExplorerHist','ShellHist','Traces','SearchIdx','DISM','Cleanmgr')
$G.SensKeys = @('S_Desktop','S_Downloads','S_Events','S_Creds','S_Wifi')
$G.EvKeys   = @('EvApp','EvSys','EvSec','EvSetup','EvOther')
$G.UserKeys = @('UserTemp','AppCache','GfxCache','ExplorerHist','ShellHist','Traces','S_Desktop','S_Downloads','S_Creds')
$G.Browsers = @('Chrome','Edge','Brave','Opera','Vivaldi','Yandex','Firefox')
$G.BTypes   = @('History','Cache','Cookies','Passwords','Autofill','Bookmarks')
# History and Cache are safe (Clean ALL). The rest are SENSITIVE: Manual mode only, with a red 10-second warning.
$G.BTypesSens = @('Cookies','Passwords','Autofill','Bookmarks')
$G.BtWarned = @{}
$G.BrRoot   = @{
    Chrome  = 'AppData\Local\Google\Chrome\User Data'
    Edge    = 'AppData\Local\Microsoft\Edge\User Data'
    Brave   = 'AppData\Local\BraveSoftware\Brave-Browser\User Data'
    Vivaldi = 'AppData\Local\Vivaldi\User Data'
    Yandex  = 'AppData\Local\Yandex\YandexBrowser\User Data'
}
$G.OperaDirs = @('AppData\Roaming\Opera Software\Opera Stable','AppData\Local\Opera Software\Opera Stable','AppData\Roaming\Opera Software\Opera GX Stable','AppData\Local\Opera Software\Opera GX Stable')
$G.ChrItems = @{
    History   = @('History','History-journal','Visited Links','Top Sites','Top Sites-journal','Favicons','Favicons-journal','Shortcuts','Shortcuts-journal','Sessions','Current Session','Current Tabs','Last Session','Last Tabs')
    Cache     = @('Cache','Code Cache','GPUCache','DawnCache','Media Cache','Service Worker\CacheStorage','Service Worker\ScriptCache')
    Cookies   = @('Cookies','Cookies-journal','Network\Cookies','Network\Cookies-journal','Local Storage','IndexedDB','Session Storage')
    Passwords = @('Login Data','Login Data-journal','Login Data For Account','Login Data For Account-journal')
    Autofill  = @('Web Data','Web Data-journal','Account Web Data','Account Web Data-journal')
    Bookmarks = @('Bookmarks','Bookmarks.bak')
}
$G.UserTempDirs = @(
    'AppData\Local\Temp',
    'AppData\Local\Microsoft\Windows\INetCache',
    'AppData\Local\Microsoft\Windows\WER',
    'AppData\Local\CrashDumps',
    'AppData\Local\D3DSCache'
)
$G.AppCacheDirs = @(
    'AppData\Local\Microsoft\Office\16.0\OfficeFileCache',
    'AppData\Roaming\Microsoft\Teams\Cache',
    'AppData\Roaming\Microsoft\Teams\tmp',
    'AppData\Roaming\Microsoft\Teams\blob_storage',
    'AppData\Roaming\Microsoft\Teams\GPUCache',
    'AppData\Local\Packages\Microsoft.WindowsStore_8wekyb3d8bbwe\LocalCache'
)
$G.GfxUserDirs = @(
    'AppData\Local\NVIDIA\DXCache','AppData\Local\NVIDIA\GLCache','AppData\LocalLow\NVIDIA\PerDriverVersion\DXCache',
    'AppData\Local\NVIDIA Corporation\NV_Cache','AppData\Local\AMD\DxCache','AppData\Local\AMD\GLCache','AppData\Local\AMD\VkCache',
    'AppData\Local\Intel\ShaderCache','AppData\LocalLow\Intel\ShaderCache'
)
$G.TraceDirs = @(
    'AppData\Local\Microsoft\Terminal Server Client\Cache',
    'AppData\Roaming\Microsoft\Office\Recent',
    'AppData\Local\Packages\Microsoft.WindowsNotepad_8wekyb3d8bbwe\LocalState\TabState',
    'AppData\Local\Packages\Microsoft.WindowsNotepad_8wekyb3d8bbwe\LocalState\WindowState'
)
$G.TraceFiles = @('Documents\Default.rdp')
$G.RegKeysExplorer = @(
    'Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU',
    'Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths',
    'Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs',
    'Software\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery',
    'Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\OpenSavePidlMRU',
    'Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\LastVisitedPidlMRU',
    'Software\Microsoft\Windows\CurrentVersion\Explorer\Map Network Drive MRU',
    'Software\Microsoft\Internet Explorer\TypedURLs'
)
$G.RegKeysTraces = @(
    'Software\Microsoft\Terminal Server Client',
    'Software\Microsoft\Windows\CurrentVersion\Applets\Paint\Recent File List',
    'Software\Microsoft\Windows\CurrentVersion\Applets\Wordpad\Recent File List'
)
# services stopped first (they lock caches / recreate files). Startup types are NOT changed.
$G.SvcList = @('wuauserv','UsoSvc','bits','dosvc','InstallService','WSearch','WerSvc','DiagTrack',
               'edgeupdate','edgeupdatem','gupdate','gupdatem','GoogleChromeElevationService','MicrosoftEdgeElevationService','BraveElevationService','brave','bravem')
# applications force-stopped by image name (taskkill /F /T /IM) - process only; sign-in data is never touched
$G.KillApps = @('chrome','msedge','firefox','brave','opera','vivaldi','iexplore','outlook','olk','winword','excel','powerpnt','onenote','msaccess','mspub','visio','teams','ms-teams','thunderbird','skype','OneDrive','WinStore.App','StoreExperienceHost','GoogleUpdate','MicrosoftEdgeUpdate')
# never killed by the generic sweep (shell, consoles, remote-support tools, VM tools ...). AV / critical lists are added in code.
$G.KeepNames = '^(Idle|System|Registry|MemCompression|explorer|dwm|winlogon|csrss|wininit|services|lsass|lsaiso|smss|svchost|sihost|ctfmon|fontdrvhost|taskhostw|RuntimeBroker|ShellExperienceHost|StartMenuExperienceHost|SearchHost|SearchApp|SearchUI|TextInputHost|ApplicationFrameHost|SystemSettings|LockApp|LogonUI|userinit|conhost|cmd|powershell|powershell_ise|pwsh|WindowsTerminal|wt|OpenConsole|dllhost|WmiPrvSE|audiodg|spoolsv|SecurityHealthSystray|SecurityHealthService|taskmgr|AnyDesk|TeamViewer.*|tv_w32|tv_x64|rustdesk|ScreenConnect.*|winvnc|tvnserver|vncserver|UltraVNC.*|Splashtop.*|SRService|SRManager|mstsc|rdpclip|rdpinit|LiteManager.*|Supremo.*|AmmyyAdmin|vmtoolsd|VBoxTray|VBoxService|VGAuthService|qemu-ga|prl_.*)$'
# cleanmgr handlers. NOT included on purpose: 'DownloadsFolder' (user files), 'Windows ESD installation files'
# (needed for Reset this PC), 'Device Driver Packages', 'Recycle Bin' (done separately). Restore points are never touched.
$G.CleanmgrHandlers = @('Previous Installations','Temporary Setup Files','Setup Log Files','Windows Upgrade Log Files','Update Cleanup','Windows Error Reporting Files','Delivery Optimization Files','Old ChkDsk Files','Thumbnail Cache','System error memory dump files','Downloaded Program Files','Internet Cache Files','Temporary Files')
$G.AVRegex = '^(MsMpEng|NisSrv|MsSense|SenseIR|avp|avpui|avast.*|AvastSvc|aswEngSrv|avg.*|ekrn|egui|bdagent|bdservicehost|vsserv|mfe.*|McShield|masvc|NortonSecurity|nsWscSvc|ccSvcHst|SavService|sophos.*|ntrtscan|tmbmsrv|PccNTMon|coreServiceShell|PSANHost|PSUAService|mbamservice|mbam|CylanceSvc|CSFalconService|SentinelAgent|SentinelServiceHost|WRSA|fshoster.*|fsav.*|drweb.*|kaspersky.*|klnagent|ksde|cmdagent|cavwp|zsa.*)$'
$G.CritRegex = '^(System|Registry|Idle|smss|csrss|wininit|winlogon|services|lsass|lsaiso|svchost|fontdrvhost|dwm|TrustedInstaller|TiWorker|WmiPrvSE|SearchIndexer|SecurityHealthService|SgrmBroker|audiodg|spoolsv|MemCompression|MoUsoCoreWorker|usocoreworker|msiexec|WaaSMedic|WaasMedicSvc|wuauclt|sihost|taskhostw|lsm)$'

# ---------------------------------------------------------------- GUI availability
if ($cmdArgs -match '(?i)/nogui') { $G.NoGui = $true }
else {
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        [System.Windows.Forms.Application]::EnableVisualStyles()
    } catch { $G.NoGui = $true }
}
try { $G.IsServer = (@(Get-WmiObject Win32_OperatingSystem -ErrorAction Stop)[0].ProductType -ne 1) } catch {}

# ---------------------------------------------------------------- UI strings  (EN, FA)
$TX = @{
    title        = @('System Cleanup for Handover','پاکسازی سیستم برای تحویل به مشتری')
    mode_all     = @('Clean ALL  (everything safe, all users, all browsers - NO sign-out, NO passwords/bookmarks/cookies, no sensitive options)','پاکسازی کامل  (همه موارد امن، همه کاربران، همه مرورگرها - بدون Sign out، بدون پسورد/بوکمارک/کوکی و بدون گزینه‌های حساس)')
    mode_manual  = @('Manual select / Advanced mode  (I choose exactly what to delete; sensitive options live here)','انتخاب دستی / حالت پیشرفته  (خودم دقیق انتخاب می‌کنم؛ گزینه‌های حساس فقط اینجاست)')
    mode_quick   = @('Quick clean  (safe temp files and caches only - forced and verified. No history, passwords, sign-out or sensitive options)','پاکسازی سریع  (فقط فایل‌های موقت و کش‌های بی‌خطر - اجباری و راستی‌آزمایی‌شده. بدون تاریخچه، پسورد، Sign out و گزینه‌های حساس)')
    confirm_quick = @('Quick clean will FORCE-STOP browsers, updaters and the Store, then delete temp files, caches and old logs (CBS, WER, Windows Update download cache). Locked items are removed at the next restart. Online accounts are not touched. Continue?','پاکسازی سریع مرورگرها، آپدیترها و Store را به‌اجبار متوقف می‌کند، سپس فایل‌های موقت، کش‌ها و لاگ‌های قدیمی (CBS، WER، کش دانلود آپدیت) را پاک می‌کند. موارد قفل‌شده در ریستارت بعدی پاک می‌شوند. اکانت‌های آنلاین دست‌نخورده می‌مانند. ادامه می‌دهید؟')
    adv_note     = @('Advanced mode contains SENSITIVE options (Desktop, Downloads, Event logs, Credential Manager, Wi-Fi/network passwords, browser cookies/passwords/autofill/bookmarks). They are NEVER used in Clean ALL mode.','حالت پیشرفته شامل گزینه‌های حساس است (Desktop، Downloads، لاگ‌های رویداد، Credential Manager، پسوردهای Wi-Fi و شبکه، کوکی/پسورد/Autofill/بوکمارک مرورگرها). این گزینه‌ها هرگز در حالت پاکسازی کامل اجرا نمی‌شوند.')
    tab_sys      = @('System and user files','فایل‌های سیستم و کاربر')
    tab_br       = @('Browsers','مرورگرها')
    tab_users    = @('User accounts','حساب‌های کاربری')
    tab_sens     = @('SENSITIVE (Advanced)','حساس (پیشرفته)')
    cat_SysTemp      = @('Windows Temp, error reports, crash dumps, telemetry logs','فایل‌های Temp ویندوز، گزارش خطا، کرش‌دامپ و لاگ‌های تله‌متری')
    cat_WUCache      = @('Windows Update download cache (incomplete updates)','کش دانلود آپدیت ویندوز (آپدیت‌های ناقص)')
    cat_Recycle      = @('Recycle Bin (all drives)','سطل بازیافت (همه درایوها)')
    cat_UserTemp     = @('User Temp, internet cache, app crash data','فایل‌های Temp کاربران، کش اینترنت و داده‌های کرش برنامه‌ها')
    cat_AppCache     = @('Office, Teams and Microsoft Store caches','کش Office و Teams و Microsoft Store')
    cat_GfxCache     = @('Graphics shader caches (NVIDIA / AMD / Intel / DirectX)','کش شیدر و فایل‌های موقت گرافیک (NVIDIA / AMD / Intel / DirectX)')
    cat_ExplorerHist = @('Explorer history (recent files, Run box, searches, thumbnails)','تاریخچه Explorer (فایل‌های اخیر، Run، جستجوها، بندانگشتی‌ها)')
    cat_ShellHist    = @('PowerShell / CMD command history','تاریخچه دستورات PowerShell و CMD')
    cat_Traces       = @('Other traces (RDP history, activity history, clipboard, DNS cache, Notepad tabs)','سایر ردپاها (تاریخچه RDP، Activity History، کلیپ‌بورد، کش DNS، تب‌های Notepad)')
    cat_SearchIdx    = @('Windows Search index (rebuilt automatically after restart)','ایندکس جستجوی ویندوز (بعد از ریستارت خودکار بازسازی می‌شود)')
    cat_DISM         = @('Windows component store cleanup (DISM - slow but safe, Windows 8 and newer)','پاکسازی انبار کامپوننت ویندوز با DISM (کند ولی امن، ویندوز 8 به بعد)')
    cat_Cleanmgr     = @('Windows Disk Cleanup (cleanmgr: Windows.old, setup leftovers, update cleanup)','پاکسازی دیسک ویندوز (cleanmgr: پوشه Windows.old، پس‌مانده‌های نصب، Update Cleanup)')
    cat_S_Desktop    = @('Desktop: delete ALL files of the selected users','Desktop: پاک شدن تمام فایل‌های Desktop کاربران انتخاب‌شده')
    cat_S_Downloads  = @('Downloads: delete ALL files of the selected users','Downloads: پاک شدن تمام فایل‌های Downloads کاربران انتخاب‌شده')
    cat_S_Events     = @('Event Viewer logs (choose which ones below)','لاگ‌های Event Viewer (بخش‌ها را پایین‌تر انتخاب کنید)')
    cat_S_Creds      = @('Credential Manager (saved Windows credentials)','Credential Manager (اعتبارنامه‌ها و پسوردهای ذخیره‌شده ویندوز)')
    cat_S_Wifi       = @('Saved Wi-Fi profiles/passwords and network connections / mapped drives','پروفایل و پسوردهای ذخیره‌شده Wi-Fi و اتصال‌های شبکه / درایوهای مپ‌شده')
    cat_EvApp        = @('Application log','لاگ Application')
    cat_EvSys        = @('System log','لاگ System')
    cat_EvSec        = @('Security log','لاگ Security')
    cat_EvSetup      = @('Setup log','لاگ Setup')
    cat_EvOther      = @('All other logs (Microsoft-Windows-* etc.)','سایر لاگ‌ها (Microsoft-Windows-* و ...)')
    bt_History   = @('History','تاریخچه')
    bt_Cache     = @('Cache','کش')
    bt_Cookies   = @('Cookies and sessions','کوکی‌ها و نشست‌ها')
    bt_Passwords = @('Saved passwords','پسوردهای ذخیره‌شده')
    bt_Autofill  = @('Autofill / forms','فرم‌ها و اطلاعات خودکار')
    bt_Bookmarks = @('Bookmarks','بوکمارک‌ها')
    ff_note      = @('Note: Firefox keeps history and bookmarks in ONE file. They are removed together only (tick both); otherwise Firefox history is kept.','توجه: فایرفاکس تاریخچه و بوکمارک را در یک فایل نگه می‌دارد. فقط وقتی هر دو انتخاب شوند پاک می‌شوند؛ در غیر این صورت تاریخچه فایرفاکس نگه داشته می‌شود.')
    sens_head    = @('Every option on this tab is SENSITIVE and can destroy important user data. A warning with a 10-second wait appears for each one.','تمام گزینه‌های این تب حساس هستند و ممکن است اطلاعات مهم کاربر را نابود کنند. برای هر کدام یک هشدار با ده ثانیه انتظار نمایش داده می‌شود.')
    opt_dry      = @('Preview only (Dry run): delete nothing, just report','فقط پیش‌نمایش: چیزی پاک نشود، فقط گزارش بده')
    reboot_note  = @('The computer will be RESTARTED automatically when finished (mandatory - protects user profiles).','در پایان، سیستم به‌صورت خودکار ریستارت می‌شود (اجباری است و از آسیب به پروفایل کاربران جلوگیری می‌کند).')
    warn_apps    = @('Before cleaning, ALL running user applications and update/Store services are FORCE-STOPPED (system, security and remote-support tools are kept). Save your work first. Online accounts are never touched.','قبل از پاکسازی، تمام برنامه‌های در حال اجرای کاربر و سرویس‌های آپدیت/Store به‌اجبار متوقف می‌شوند (ابزارهای سیستمی، امنیتی و ریموت حفظ می‌شوند). کارهای خود را ذخیره کنید. اکانت‌های آنلاین هرگز دست‌خورده نمی‌شوند.')
    btn_start    = @('Start','شروع')
    btn_cancel   = @('Cancel','انصراف')
    confirm      = @('The selected data will be PERMANENTLY deleted. Continue?','اطلاعات انتخاب‌شده برای همیشه پاک می‌شوند. ادامه می‌دهید؟')
    none_sel     = @('Nothing is selected.','هیچ موردی انتخاب نشده است.')
    need_user    = @('Select at least one user account (Users tab) for the chosen options.','برای گزینه‌های انتخاب‌شده حداقل یک حساب کاربری را (در تب حساب‌های کاربری) انتخاب کنید.')
    need_ev      = @('Event Viewer is ticked but no log type is selected.','Event Viewer تیک خورده ولی هیچ نوع لاگی انتخاب نشده است.')
    sw_head      = @('WARNING - SENSITIVE OPTION','هشدار - گزینه حساس')
    sw_S_Desktop = @('By enabling this option ALL files and folders on the Desktop of the selected users will be PERMANENTLY deleted (OneDrive-synced Desktop folders included - this may also remove them from the cloud). This script and its log files are protected.','با فعال کردن این گزینه تمامی فایل‌ها و پوشه‌های Desktop کاربران انتخاب‌شده برای همیشه پاک می‌شود (Desktop همگام‌شده با OneDrive هم شامل می‌شود و ممکن است از فضای ابری هم حذف شود). خود این اسکریپت و فایل‌های لاگ آن محافظت می‌شوند.')
    sw_S_Downloads = @('By enabling this option ALL files and folders in the Downloads folder of the selected users will be PERMANENTLY deleted. This script and its log files are protected.','با فعال کردن این گزینه تمامی فایل‌ها و پوشه‌های Downloads کاربران انتخاب‌شده برای همیشه پاک می‌شود. خود این اسکریپت و فایل‌های لاگ آن محافظت می‌شوند.')
    sw_S_Events  = @('The selected Windows Event Viewer logs will be PERMANENTLY cleared. All troubleshooting history in those logs will be lost.','لاگ‌های انتخاب‌شده Event Viewer ویندوز برای همیشه پاک می‌شوند. تمام تاریخچه عیب‌یابی آن لاگ‌ها از بین می‌رود.')
    sw_S_Creds   = @('ALL saved Windows credentials (Credential Manager: network logins, RDP, Office/Teams sign-ins, Git, etc.) will be deleted. Users must sign in again everywhere.','تمام اعتبارنامه‌های ذخیره‌شده ویندوز (Credential Manager: لاگین‌های شبکه، RDP، ورود Office/Teams، Git و ...) پاک می‌شود. کاربران باید همه‌جا دوباره وارد شوند.')
    sw_S_Wifi    = @('ALL saved Wi-Fi profiles and passwords and ALL network connections / mapped drives will be deleted. The computer will lose its Wi-Fi connection and must be reconnected manually. Make sure you know the Wi-Fi password or have a cable.','تمام پروفایل‌ها و پسوردهای ذخیره‌شده Wi-Fi و تمام اتصال‌های شبکه / درایوهای مپ‌شده پاک می‌شود. اتصال Wi-Fi قطع می‌شود و باید دستی دوباره وصل شود. مطمئن شوید پسورد Wi-Fi را می‌دانید یا کابل دارید.')
    sw_btn_ok    = @('I understand - Confirm','متوجه هستم - تأیید')
    sw_btn_no    = @('Cancel (keep it OFF)','انصراف (غیرفعال بماند)')
    br_sens_note = @('RED rows are SENSITIVE and work in Manual mode only: cookies/sessions can sign users OUT of Gmail and all websites; autofill data also holds the browser sign-in tokens.','ردیف‌های قرمز حساس هستند و فقط در حالت دستی کار می‌کنند: کوکی‌ها و نشست‌ها ممکن است کاربر را از جیمیل و همه سایت‌ها خارج (Sign out) کنند؛ داده‌های Autofill هم توکن ورود مرورگر را دارند.')
    sw_BT_Cookies = @('WARNING: deleting cookies, sessions, local storage and IndexedDB will SIGN THE USER OUT of Gmail and ALL websites. If the customer forgot a password or cannot pass 2-step verification, they may be locked out of their accounts. Continue only if you are sure.','هشدار: پاک کردن کوکی‌ها، نشست‌ها، Local Storage و IndexedDB کاربر را از جیمیل و همه سایت‌ها خارج (Sign out) می‌کند. اگر مشتری رمز عبور را فراموش کرده باشد یا نتواند تأیید دو مرحله‌ای را انجام دهد، ممکن است دسترسی‌اش به اکانت‌ها قطع شود. فقط در صورت اطمینان ادامه دهید.')
    sw_BT_Passwords = @('WARNING: ALL saved browser passwords will be PERMANENTLY deleted. If the customer has forgotten any password it can NOT be recovered and they may be locked out of their accounts.','هشدار: تمام پسوردهای ذخیره‌شده مرورگر برای همیشه پاک می‌شود. اگر مشتری رمزی را فراموش کرده باشد قابل بازیابی نیست و ممکن است دسترسی‌اش به اکانت‌ها قطع شود.')
    sw_BT_Autofill = @('WARNING: Autofill data (Web Data) ALSO contains the browser sign-in / sync tokens in Chromium browsers. Deleting it can SIGN OUT the browser account (Chrome / Edge sync) and removes saved addresses, cards and form data.','هشدار: داده‌های Autofill (فایل Web Data) در مرورگرهای کرومیومی توکن ورود / همگام‌سازی مرورگر را هم نگه می‌دارد. پاک کردن آن ممکن است اکانت مرورگر (Sync کروم / اج) را Sign out کند و آدرس‌ها، کارت‌ها و اطلاعات فرم‌ها را هم پاک می‌کند.')
    sw_BT_Bookmarks = @('WARNING: ALL browser bookmarks (and Firefox bookmark backups) will be PERMANENTLY deleted. If sync is off they can NOT be recovered.','هشدار: تمام بوکمارک‌های مرورگر (و بکاپ بوکمارک فایرفاکس) برای همیشه پاک می‌شود. اگر Sync خاموش باشد قابل بازیابی نیست.')
    wait_msg     = @('You can confirm in {0} seconds...','تا {0} ثانیه دیگر می‌توانید تأیید کنید...')
    wait_ready   = @('You may confirm now.','اکنون می‌توانید تأیید کنید.')
}
function T([string]$k) { $v = $TX[$k]; if ($G.Persian) { return $v[1] } else { return $v[0] } }
function TB([string]$k) { $v = $TX[$k]; if ($G.Persian) { return ($v[0] + "`r`n" + $v[1]) } else { return $v[0] } }

# ---------------------------------------------------------------- native helpers
$cs = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
public static class NativeHelper {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern bool MoveFileEx(string existing, string newName, int flags);

  [StructLayout(LayoutKind.Sequential)]
  struct RM_UNIQUE_PROCESS { public int dwProcessId; public System.Runtime.InteropServices.ComTypes.FILETIME ProcessStartTime; }

  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  struct RM_PROCESS_INFO {
    public RM_UNIQUE_PROCESS Process;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=256)] public string strAppName;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=64)] public string strServiceShortName;
    public int ApplicationType;
    public uint AppStatus;
    public uint TSSessionId;
    [MarshalAs(UnmanagedType.Bool)] public bool bRestartable;
  }

  [DllImport("rstrtmgr.dll", CharSet=CharSet.Unicode)]
  static extern int RmStartSession(out uint h, int flags, StringBuilder key);
  [DllImport("rstrtmgr.dll")]
  static extern int RmEndSession(uint h);
  [DllImport("rstrtmgr.dll", CharSet=CharSet.Unicode)]
  static extern int RmRegisterResources(uint h, uint nFiles, string[] files, uint nApps, RM_UNIQUE_PROCESS[] apps, uint nSvcs, string[] svcs);
  [DllImport("rstrtmgr.dll")]
  static extern int RmGetList(uint h, out uint needed, ref uint count, [In, Out] RM_PROCESS_INFO[] info, ref uint reasons);

  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  struct CREDENTIAL {
    public uint Flags; public uint Type; public IntPtr TargetName; public IntPtr Comment;
    public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
    public uint CredentialBlobSize; public IntPtr CredentialBlob; public uint Persist;
    public uint AttributeCount; public IntPtr Attributes; public IntPtr TargetAlias; public IntPtr UserName;
  }
  [DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  static extern bool CredEnumerate(string filter, int flag, out int count, out IntPtr pCredentials);
  [DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  static extern bool CredDelete(string target, int type, int flags);
  [DllImport("advapi32.dll")]
  static extern void CredFree(IntPtr buffer);

  // Returns "type|target" for every saved credential of the current account (language independent)
  public static string[] ListCreds() {
    List<string> res = new List<string>();
    int count; IntPtr p;
    if (!CredEnumerate(null, 0, out count, out p)) return res.ToArray();
    try {
      for (int i = 0; i < count; i++) {
        IntPtr cp = Marshal.ReadIntPtr(p, i * IntPtr.Size);
        CREDENTIAL c = (CREDENTIAL)Marshal.PtrToStructure(cp, typeof(CREDENTIAL));
        res.Add(c.Type + "|" + Marshal.PtrToStringUni(c.TargetName));
      }
    } finally { CredFree(p); }
    return res.ToArray();
  }
  public static bool DeleteCred(string target, int type) { return CredDelete(target, type, 0); }

  // Returns "pid|appName|serviceName" for every process that has the file open
  public static string[] WhoLocks(string path) {
    List<string> res = new List<string>();
    uint h = 0;
    StringBuilder key = new StringBuilder(64);
    if (RmStartSession(out h, 0, key) != 0) return res.ToArray();
    try {
      if (RmRegisterResources(h, 1, new string[] { path }, 0, null, 0, null) != 0) return res.ToArray();
      uint needed = 0, count = 0, reasons = 0;
      int r = RmGetList(h, out needed, ref count, null, ref reasons);
      if (r == 234 && needed > 0) {
        RM_PROCESS_INFO[] info = new RM_PROCESS_INFO[needed];
        count = needed;
        r = RmGetList(h, out needed, ref count, info, ref reasons);
        if (r == 0) {
          for (int i = 0; i < count; i++)
            res.Add(info[i].Process.dwProcessId + "|" + info[i].strAppName + "|" + info[i].strServiceShortName);
        }
      }
    } finally { RmEndSession(h); }
    return res.ToArray();
  }
}
'@
try { Add-Type -TypeDefinition $cs -ErrorAction Stop } catch { $G.NoNative = $true }

# ---------------------------------------------------------------- logging / screen output
function Out-Con([string]$text, [string]$color = 'Gray', [switch]$Fa) {
    if ($Fa -and $G.Mode -eq 'RTL') {
        try { $w = $Host.UI.RawUI.WindowSize.Width - 2; if ($text.Length -lt $w) { $text = $text.PadLeft($w) } } catch {}
    }
    Write-Host $text -ForegroundColor $color
}

# Every message is written to the log file in BOTH languages.
# On screen: English always + Persian as well when the chosen display mode supports it.
function Log([string]$en, [string]$fa, [string]$lvl = 'INFO', [switch]$NoScreen) {
    $ts = Get-Date -Format 'HH:mm:ss'
    try { Add-Content -LiteralPath $G.LogFile -Value @("[$ts] [$lvl] EN: $en", "[$ts] [$lvl] FA: $fa") -Encoding UTF8 } catch {}
    if ($NoScreen) { return }
    $col = switch ($lvl) { 'ERROR' { 'Red' } 'WARN' { 'Yellow' } 'OK' { 'Green' } 'STEP' { 'Cyan' } default { 'Gray' } }
    Out-Con $en $col
    if ($G.Persian) { Out-Con $fa $col -Fa }
}

function Show-Credit {
    Out-Con ('  ' + $G.CreditEn) 'DarkCyan'
    if ($G.Persian) { Out-Con ('  ' + $G.CreditFa) 'DarkCyan' -Fa }
}

function Banner([string]$en, [string]$fa) {
    $w = 78
    try { $w = $Host.UI.RawUI.WindowSize.Width - 2 } catch {}
    if ($w -lt 40) { $w = 78 }
    if ($w -gt 100) { $w = 100 }
    $line = '=' * $w
    Write-Host $line -ForegroundColor Cyan
    Out-Con ('  ' + $en) 'Cyan'
    if ($G.Persian) { Out-Con $fa 'Cyan' -Fa }
    Show-Credit
    Write-Host $line -ForegroundColor Cyan
}

function Add-Issue([string]$path, [string]$status, [string]$en, [string]$fa) {
    if ($G.Dry) { $en = 'PREVIEW: ' + $en; $fa = 'پیش‌نمایش: ' + $fa }
    $o = New-Object PSObject -Property @{ Path = $path; Status = $status; En = $en; Fa = $fa }
    [void]$G.Issues.Add($o)
    $n = $G.Issues.Count
    if ($n -le 40) { Log "$en  [$path]" "$fa  [$path]" 'WARN' }
    else {
        if ($n -eq 41) { Log 'More issues are written to the log/report only.' 'موارد بیشتر فقط در فایل لاگ و گزارش ثبت می‌شوند.' 'WARN' }
        Log "$en  [$path]" "$fa  [$path]" 'WARN' -NoScreen
    }
}

# ---------------------------------------------------------------- error analysis
function Unwrap($e) {
    while ($e.InnerException -and $e.GetType().FullName -like 'System.Management.Automation.*') { $e = $e.InnerException }
    return $e
}
function Get-HR($ex) {
    try { return ([Runtime.InteropServices.Marshal]::GetHRForException($ex) -band 0xFFFF) } catch { return 0 }
}
function Get-ProcClass([string]$name, [string]$svc) {
    if ($name -match $G.AVRegex) { return 'AV' }
    if ($name -match $G.CritRegex) { return 'CRIT' }
    return 'OTHER'
}
function Get-Lockers([string]$path) {
    $out = @()
    if ($G.NoNative) { return $out }
    try {
        foreach ($r in [NativeHelper]::WhoLocks($path)) {
            $p = $r.Split('|')
            $procId = [int]$p[0]
            $name = $p[1]
            $gp = Get-Process -Id $procId -ErrorAction SilentlyContinue
            if ($gp) { $name = $gp.ProcessName }
            $out += New-Object PSObject -Property @{ ProcId = $procId; Name = $name; Svc = $p[2] }
        }
    } catch {}
    return $out
}
function Schedule-AtReboot([string]$path) {
    if ($G.Dry) { return $true }
    if ($G.NoNative) { return $false }
    try { return [NativeHelper]::MoveFileEx($path, $null, 4) } catch { return $false }
}

# returns the final status: SKIPPED / SCHEDULED / FAILED
function Handle-Failure([string]$path, $raw) {
    $ex = Unwrap $raw
    $hr = Get-HR $ex
    $msg = $ex.Message
    if ($ex -is [UnauthorizedAccessException]) {
        # Force mode: Windows deletes it at the next boot (smss runs as SYSTEM) - permissions are NOT changed
        if ($G.Force -and (Schedule-AtReboot $path)) {
            Add-Issue $path 'SCHEDULED' 'Access denied now - will be deleted at the next restart by Windows itself (no permission was changed).' 'در حال حاضر دسترسی ممنوع است - در ریستارت بعدی توسط خود ویندوز پاک می‌شود (هیچ پرمیشنی تغییر نکرد).'
            return 'SCHEDULED'
        }
        Add-Issue $path 'SKIPPED' 'Access denied (file permissions/ACL or system protection). The script never changes permissions - NOT changed.' 'دسترسی ممنوع است (پرمیشن/ACL یا محافظت سیستم). اسکریپت هرگز پرمیشن‌ها را تغییر نمی‌دهد - تغییری ایجاد نشد.'
        return 'SKIPPED'
    }
    if ($hr -eq 32 -or $hr -eq 33) {
        $holders = @(Get-Lockers $path)
        if ($holders.Count -eq 0) {
            if (Schedule-AtReboot $path) {
                Add-Issue $path 'SCHEDULED' 'In use by an unidentified process. Will be deleted at the next restart.' 'توسط یک پردازش ناشناس در حال استفاده است. در ریستارت بعدی پاک خواهد شد.'
                return 'SCHEDULED'
            }
            Add-Issue $path 'FAILED' 'In use by an unidentified process and could not be scheduled for deletion - NOT changed.' 'توسط یک پردازش ناشناس در حال استفاده است و امکان زمان‌بندی حذف نبود - تغییری ایجاد نشد.'
            return 'FAILED'
        }
        $desc = ($holders | ForEach-Object { "$($_.Name) (PID $($_.ProcId))" }) -join ', '
        $cls = @($holders | ForEach-Object { Get-ProcClass $_.Name $_.Svc })
        if ($cls -contains 'AV') {
            [void]$G.Blocked.Add($path)
            Add-Issue $path 'SKIPPED' "In use by ANTIVIRUS: $($desc). NOT changed." "توسط آنتی‌ویروس در حال استفاده است: $($desc). تغییری ایجاد نشد."
            return 'SKIPPED'
        }
        if ($cls -contains 'CRIT' -and $G.Force -and (Schedule-AtReboot $path)) {
            Add-Issue $path 'SCHEDULED' "In use by a Windows process/service: $($desc). Will be deleted at the next restart." "توسط پردازش/سرویس ویندوز در حال استفاده است: $($desc). در ریستارت بعدی پاک خواهد شد."
            return 'SCHEDULED'
        }
        if ($cls -contains 'CRIT') {
            [void]$G.Blocked.Add($path)
            Add-Issue $path 'SKIPPED' "In use by a CRITICAL Windows process/service: $($desc). NOT changed." "توسط پردازش/سرویس حیاتی ویندوز در حال استفاده است: $($desc). تغییری ایجاد نشد."
            return 'SKIPPED'
        }
        if (Schedule-AtReboot $path) {
            Add-Issue $path 'SCHEDULED' "In use by: $($desc). Will be deleted at the next restart." "توسط $($desc) در حال استفاده است. در ریستارت بعدی پاک خواهد شد."
            return 'SCHEDULED'
        }
        Add-Issue $path 'FAILED' "In use by: $($desc). Could not be scheduled for deletion - NOT changed." "توسط $($desc) در حال استفاده است. امکان زمان‌بندی حذف نبود - تغییری ایجاد نشد."
        return 'FAILED'
    }
    Add-Issue $path 'FAILED' "Error: $msg  - NOT changed." "خطا: $msg  - تغییری ایجاد نشد."
    return 'FAILED'
}

# Force mode: kill the NON-critical programs that hold a file open (never AV, critical, shell, remote tools, or this script)
function Stop-Lockers([string]$path) {
    if (-not $G.OwnPids) { $G.OwnPids = Get-OwnPids }
    $any = $false
    foreach ($h in @(Get-Lockers $path)) {
        if ($G.OwnPids.ContainsKey([int]$h.ProcId)) { continue }
        if ((Get-ProcClass $h.Name $h.Svc) -ne 'OTHER') { continue }
        if ($h.Name -match $G.KeepNames) { continue }
        $pp = Get-Process -Id $h.ProcId -ErrorAction SilentlyContinue
        if ($pp -and (Stop-ProcForce $pp)) {
            $any = $true
            Log "Force mode: stopped $($h.Name) (PID $($h.ProcId)) that was holding a file" "حالت اجباری: $($h.Name) (PID $($h.ProcId)) که فایلی را نگه داشته بود متوقف شد" 'INFO' -NoScreen
        }
    }
    if ($any) { Start-Sleep -Milliseconds 300 }
    return $any
}

# ---------------------------------------------------------------- protection of the script and its logs
function Test-Protected([string]$p) {
    foreach ($x in $G.Protect) { if ($x -and ($p -ieq $x)) { return $true } }
    return $false
}
function Test-AncestorOfProtected([string]$d) {
    foreach ($x in $G.Protect) { if ($x -and $x.StartsWith(($d.TrimEnd('\') + '\'), [StringComparison]::OrdinalIgnoreCase)) { return $true } }
    return $false
}

# ---------------------------------------------------------------- deletion primitives (attributes are restored on failure)
function Restore-Attr([string]$path) {
    if ($G.Orig.ContainsKey($path)) {
        try { [IO.File]::SetAttributes($path, [IO.FileAttributes][int]$G.Orig[$path]); [void]$G.Orig.Remove($path); $G.AttrRestored++ } catch {}
    }
}

function Remove-FileSafe([string]$path) {
    if (Test-Protected $path) { Log "Protected (script / log file) - skipped: $path" "محافظت‌شده (اسکریپت / فایل لاگ) - رد شد: $path" 'INFO' -NoScreen; return }
    $len = [int64]0
    try { $len = (New-Object IO.FileInfo $path).Length } catch {}
    if ($G.Dry) {
        # read-only probe: can the file be opened exclusively? (no change is made)
        try { $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None); $fs.Close(); $G.S.Files++; $G.S.Bytes += $len }
        catch { [void](Handle-Failure $path $_.Exception) }
        return
    }
    $orig = $null
    try { $orig = [int][IO.File]::GetAttributes($path) } catch {}
    try {
        if ($orig -ne $null -and ($orig -band 7) -ne 0) {
            $G.Orig[$path] = $orig
            [IO.File]::SetAttributes($path, [IO.FileAttributes]::Normal)
        }
        [IO.File]::Delete($path)
        [void]$G.Orig.Remove($path)
        $G.S.Files++; $G.S.Bytes += $len
    }
    catch {
        $ex = Unwrap $_.Exception
        if ($ex -is [IO.PathTooLongException]) {
            try { [IO.File]::Delete('\\?\' + $path); [void]$G.Orig.Remove($path); $G.S.Files++; $G.S.Bytes += $len; return } catch { $ex = Unwrap $_.Exception }
        }
        if ($G.Force -and ((Get-HR $ex) -eq 32 -or (Get-HR $ex) -eq 33)) {
            if (Stop-Lockers $path) {
                try { [IO.File]::Delete($path); [void]$G.Orig.Remove($path); $G.S.Files++; $G.S.Bytes += $len; return } catch { $ex = Unwrap $_.Exception }
            }
        }
        $st = Handle-Failure $path $ex
        if ($st -eq 'SCHEDULED') { [void]$G.Orig.Remove($path) } else { Restore-Attr $path }
    }
}

function Remove-DirSafe([string]$dir) {
    if ($G.Dry) { return }
    $da = $null
    try { $da = [int][IO.File]::GetAttributes($dir) } catch {}
    $ro = ($da -ne $null -and ($da -band 1) -ne 0)
    try {
        if ($ro) { [IO.File]::SetAttributes($dir, [IO.FileAttributes]($da -band (-bnot 1))) }
        [IO.Directory]::Delete($dir)
        $G.S.Dirs++
    }
    catch {
        $ex = Unwrap $_.Exception
        if ($ro) { try { [IO.File]::SetAttributes($dir, [IO.FileAttributes]$da) } catch {} }
        if ((Get-HR $ex) -eq 145) { [void]$G.Pending.Add($dir) }   # not empty: children already reported
        else { [void](Handle-Failure $dir $ex) }
    }
}

function Clear-Dir([string]$dir, [bool]$removeSelf, $keep) {
    $ev = $null
    $items = @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue -ErrorVariable ev)
    if ($ev) { Add-Issue $dir 'SKIPPED' 'Cannot read this folder (access denied). NOT changed.' 'پوشه قابل خواندن نیست (دسترسی ممنوع). تغییری ایجاد نشد.' }
    $kept = $false
    foreach ($it in $items) {
        if ($keep -and ($keep -contains $it.Name)) { $kept = $true; continue }
        $isLink = (($it.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0)
        if ($it.PSIsContainer -and -not $isLink) { Clear-Dir $it.FullName $true $null }
        elseif ($it.PSIsContainer -and $isLink) {
            # junction / symlink folder: remove the link only, never follow it
            if (-not $G.Dry) { try { [IO.Directory]::Delete($it.FullName) } catch { [void](Handle-Failure $it.FullName $_.Exception) } }
        }
        else { Remove-FileSafe $it.FullName }
    }
    if ($removeSelf -and -not $G.Dry -and -not $kept) { Remove-DirSafe $dir }
}

function Remove-Smart([string]$p) {
    if (-not (Test-Path -LiteralPath $p)) { return }
    $item = Get-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
    if (-not $item) { return }
    if ($item.PSIsContainer) {
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            if (-not $G.Dry) { try { [IO.Directory]::Delete($p) } catch { [void](Handle-Failure $p $_.Exception) } }
        } else { Clear-Dir $p $true $null }
    } else { Remove-FileSafe $p }
}

function Clear-Contents([string]$dir, [string]$filter = '*', $keep = $null) {
    if (-not (Test-Path -LiteralPath $dir)) { return }
    $ev = $null
    $items = @(Get-ChildItem -LiteralPath $dir -Force -Filter $filter -ErrorAction SilentlyContinue -ErrorVariable ev)
    if ($ev) { Add-Issue $dir 'SKIPPED' 'Cannot read this folder (access denied). NOT changed.' 'پوشه قابل خواندن نیست (دسترسی ممنوع). تغییری ایجاد نشد.' }
    foreach ($it in $items) {
        if ($keep -and ($keep -contains $it.Name)) { continue }
        Remove-Smart $it.FullName
    }
}

function Remove-SqliteSet([string]$dir, [string]$name) {
    foreach ($suffix in '', '-wal', '-shm', '-journal') { Remove-Smart (Join-Path $dir ($name + $suffix)) }
}

# ---------------------------------------------------------------- first screen: display mode (like SecureDiskWipe)
function Select-Mode {
    Clear-Host
    try { $w = $Host.UI.RawUI.WindowSize.Width } catch { $w = 80 }
    if ($w -lt 40) { $w = 80 }
    $line = '=' * [Math]::Min($w - 1, 72)
    $sample = 'این یک متن آزمایشی فارسی است - 1234'
    Write-Host $line -ForegroundColor Cyan
    Write-Host '  SYSTEM CLEANUP FOR HANDOVER' -ForegroundColor Cyan
    Write-Host '  Choose how Persian text is displayed on this screen' -ForegroundColor Cyan
    Write-Host ('  ' + $G.CreditEn) -ForegroundColor DarkCyan
    Write-Host $line -ForegroundColor Cyan
    Write-Host ''
    Write-Host '  Look at the sample line under each option and pick the one that looks correct.'
    Write-Host '  If you see boxes / ? marks / reversed letters, choose 3 (English only).'
    Write-Host '  Logs and reports are ALWAYS saved in both Persian and English.'
    Write-Host '  In options 1 and 2 every message is shown in English AND Persian.'
    Write-Host ''
    Write-Host '  [1]  Persian - RIGHT aligned' -ForegroundColor Yellow
    Write-Host ($sample.PadLeft($w - 3))
    Write-Host ''
    Write-Host '  [2]  Persian - LEFT aligned' -ForegroundColor Yellow
    Write-Host ('  ' + $sample)
    Write-Host ''
    Write-Host '  [3]  English only  (no Persian font / unreadable)' -ForegroundColor Yellow
    Write-Host '  Everything on screen will be shown in English.'
    Write-Host ''
    do { $c = Read-Host '  Enter 1, 2 or 3' } until ($c -match '^[123]$')
    switch ($c) { '1' { return 'RTL' } '2' { return 'LTR' } default { return 'EN' } }
}

# ---------------------------------------------------------------- simple message box (GUI) / console text
function Show-Msg([string]$en, [string]$fa, [string]$btn = 'OK', [string]$icon = 'Information') {
    $txt = $en
    if ($G.Persian) { $txt = $en + "`r`n`r`n" + $fa }
    if (-not $G.NoGui) {
        try {
            $opt = [System.Windows.Forms.MessageBoxOptions]0
            if ($G.Mode -eq 'RTL') { $opt = [System.Windows.Forms.MessageBoxOptions]'RightAlign,RtlReading' }
            $r = [System.Windows.Forms.MessageBox]::Show($txt, ($TX['title'][0] + '  -  Created by Aryan'), $btn, $icon, 'Button1', $opt)
            return [string]$r
        } catch {
            $G.NoGui = $true
            Log 'The graphical window failed - switching to text mode automatically.' 'پنجره گرافیکی کار نکرد - به‌صورت خودکار به حالت متنی تغییر می‌کنیم.' 'WARN'
        }
    }
    Write-Host ''; Write-Host $txt -ForegroundColor Yellow
    if ($btn -eq 'YesNo') { $a = Read-Host '  Y / N'; if ($a -match '^[Yy]') { return 'Yes' } else { return 'No' } }
    return 'OK'
}

# ---------------------------------------------------------------- generic choice dialog (with optional countdown)
# returns the index of the pressed button. waitIdx = button that stays disabled for waitSec seconds.
function Tick-Dlg {
    $G.dlgLeft = $G.dlgLeft - 1
    if ($G.dlgLeft -le 0) {
        $G.dlgTimer.Stop()
        try { $G.dlgBtn.Enabled = $true } catch {}
        $G.dlgWL.Text = (TB 'wait_ready')
        $G.dlgWL.ForeColor = [System.Drawing.Color]::DarkGreen
    } else {
        $t = [string]::Format($TX['wait_msg'][0], $G.dlgLeft)
        if ($G.Persian) { $t = $t + "`r`n" + [string]::Format($TX['wait_msg'][1], $G.dlgLeft) }
        $G.dlgWL.Text = $t
    }
}

function Show-ChoiceConsole([string]$caption, [string]$en, [string]$fa, $btnEn, $btnFa, [int]$waitSec = 0, [int]$waitIdx = -1, [int]$cancelIdx = -1, [bool]$danger = $true) {
    $text = $en
    if ($G.Persian) { $text = $en + "`r`n`r`n" + $fa }
    $n = @($btnEn).Count
        Write-Host ''; Write-Host ('=' * 70) -ForegroundColor Red
        Write-Host ('  ' + $caption) -ForegroundColor Red
        Write-Host ''; Write-Host $text -ForegroundColor Yellow; Write-Host ''
        for ($i = 0; $i -lt $n; $i++) {
            $l = '  [' + ($i + 1) + ']  ' + $btnEn[$i]
            if ($G.Persian) { $l = $l + '   /   ' + $btnFa[$i] }
            Write-Host $l
        }
        if ($waitSec -gt 0) {
            Write-Host ''
            for ($s = $waitSec; $s -gt 0; $s--) { Write-Host ("  Please wait / لطفاً صبر کنید ... $s") -NoNewline; Write-Host "`r" -NoNewline; Start-Sleep -Seconds 1 }
            Write-Host ''
        }
        do { $c = Read-Host '  Enter number' } until ($c -match '^\d+$' -and [int]$c -ge 1 -and [int]$c -le $n)
        return ([int]$c - 1)
}

function Show-ChoiceGui([string]$caption, [string]$en, [string]$fa, $btnEn, $btnFa, [int]$waitSec = 0, [int]$waitIdx = -1, [int]$cancelIdx = -1, [bool]$danger = $true) {
    $text = $en
    if ($G.Persian) { $text = $en + "`r`n`r`n" + $fa }
    $n = @($btnEn).Count
    $rtl = ($G.Mode -eq 'RTL')
    $fontName = 'Segoe UI'
    if ($G.Persian) { $fontName = 'Tahoma' }
    $W = 640
    $f = New-Object System.Windows.Forms.Form
    $f.Text = $caption
    $f.StartPosition = 'CenterScreen'; $f.FormBorderStyle = 'FixedDialog'
    $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.TopMost = $true
    $f.Font = New-Object System.Drawing.Font($fontName, 10)
    if ($cancelIdx -lt 0) { $f.ControlBox = $false }
    if ($rtl) { $f.RightToLeft = 'Yes'; $f.RightToLeftLayout = $true }

    $hdr = New-Object System.Windows.Forms.Label
    $hdr.Text = $caption; $hdr.TextAlign = 'MiddleCenter'
    $hdr.Font = New-Object System.Drawing.Font($fontName, 11, [System.Drawing.FontStyle]::Bold)
    if ($danger) { $hdr.BackColor = [System.Drawing.Color]::DarkRed } else { $hdr.BackColor = [System.Drawing.Color]::SteelBlue }
    $hdr.ForeColor = [System.Drawing.Color]::White
    $hh = 40; if ($G.Persian) { $hh = 58 }
    $hdr.SetBounds(0, 0, $W, $hh)

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $text; $lbl.AutoSize = $true
    $lbl.MaximumSize = New-Object System.Drawing.Size(($W - 40), 0)
    if ($danger) { $lbl.ForeColor = [System.Drawing.Color]::DarkRed }
    $sz = $lbl.GetPreferredSize((New-Object System.Drawing.Size(($W - 40), 0)))
    $lblH = [Math]::Max(40, $sz.Height + 6)
    $lbl.AutoSize = $false
    $lbl.SetBounds(20, ($hh + 12), ($W - 40), $lblH)

    $y = $hh + 12 + $lblH + 10
    $wl = $null
    if ($waitSec -gt 0 -and $waitIdx -ge 0) {
        $wl = New-Object System.Windows.Forms.Label
        $wl.ForeColor = [System.Drawing.Color]::DarkOrange
        $t = [string]::Format($TX['wait_msg'][0], $waitSec)
        if ($G.Persian) { $t = $t + "`r`n" + [string]::Format($TX['wait_msg'][1], $waitSec) }
        $wl.Text = $t
        $wh = 24; if ($G.Persian) { $wh = 46 }
        $wl.SetBounds(20, $y, ($W - 40), $wh)
        $y = $y + $wh + 8
    }
    $bh = 34; if ($G.Persian) { $bh = 52 }
    $btns = @()
    for ($i = 0; $i -lt $n; $i++) {
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $btnEn[$i]
        if ($G.Persian) { $b.Text = $btnEn[$i] + "`r`n" + $btnFa[$i] }
        $b.Tag = $i
        $b.SetBounds(20, $y, ($W - 40), $bh)
        $b.Add_Click({ param($s, $e) $G.dlgResult = [int]$s.Tag; $G.dlgForm.Close() })
        $btns += $b
        $y = $y + $bh + 8
    }
    $f.ClientSize = New-Object System.Drawing.Size($W, ($y + 10))
    $f.Controls.Add($hdr); $f.Controls.Add($lbl)
    if ($wl) { $f.Controls.Add($wl) }
    foreach ($b in $btns) { $f.Controls.Add($b) }
    if ($cancelIdx -ge 0) { $f.AcceptButton = $btns[$cancelIdx]; $f.CancelButton = $btns[$cancelIdx] }

    $G.dlgForm = $f
    $G.dlgResult = $cancelIdx
    $tm = $null
    if ($wl) {
        $btns[$waitIdx].Enabled = $false
        $G.dlgLeft = $waitSec; $G.dlgBtn = $btns[$waitIdx]; $G.dlgWL = $wl
        $tm = New-Object System.Windows.Forms.Timer
        $tm.Interval = 1000
        $G.dlgTimer = $tm
        $tm.Add_Tick({ Tick-Dlg })
        $tm.Start()
    }
    [void]$f.ShowDialog()
    if ($tm) { try { $tm.Stop(); $tm.Dispose() } catch {} }
    $res = $G.dlgResult
    $f.Dispose()
    return $res
}

function Show-Choice([string]$caption, [string]$en, [string]$fa, $btnEn, $btnFa, [int]$waitSec = 0, [int]$waitIdx = -1, [int]$cancelIdx = -1, [bool]$danger = $true) {
    if (-not $G.NoGui) {
        try { return (Show-ChoiceGui $caption $en $fa $btnEn $btnFa $waitSec $waitIdx $cancelIdx $danger) }
        catch {
            $G.NoGui = $true
            Log 'The graphical window failed - switching to text mode automatically.' 'پنجره گرافیکی کار نکرد - به‌صورت خودکار به حالت متنی تغییر می‌کنیم.' 'WARN'
        }
    }
    return (Show-ChoiceConsole $caption $en $fa $btnEn $btnFa $waitSec $waitIdx $cancelIdx $danger)
}

# 10-second sensitive warning. returns $true only if the user confirmed after the wait.
function Show-SensWarning([string]$key) {
    $v = $TX["sw_$key"]
    $r = Show-Choice (TB 'sw_head') ($v[0]) ($v[1]) @($TX['sw_btn_ok'][0], $TX['sw_btn_no'][0]) @($TX['sw_btn_ok'][1], $TX['sw_btn_no'][1]) 10 0 1 $true
    return ($r -eq 0)
}

function Set-EvSubEnabled([bool]$on) {
    foreach ($k in $G.EvKeys) { if ($G.cb.ContainsKey($k)) { $G.cb[$k].Enabled = $on; if (-not $on) { $G.cb[$k].Checked = $false } } }
}
function Handle-SensCheck($c) {
    if ($G.inSens) { return }
    $key = [string]$c.Tag
    if (-not $c.Checked) { if ($key -eq 'S_Events') { Set-EvSubEnabled $false }; return }
    $G.inSens = $true
    try {
        if (Show-SensWarning $key) { if ($key -eq 'S_Events') { Set-EvSubEnabled $true } }
        else { $c.Checked = $false }
    } finally { $G.inSens = $false }
}

# browser SENSITIVE rows: one red 10-second warning per data type (asked again after the whole row was unticked)
function Handle-BtCheck($c) {
    if ($G.inSens) { return }
    $key = [string]$c.Tag
    if (-not $c.Checked) {
        $t = $key.Substring(3); $any = $false
        foreach ($b in $G.Browsers) { if ($G.cb["B_${b}_${t}"].Checked) { $any = $true } }
        if (-not $any) { $G.BtWarned[$key] = $false }
        return
    }
    if ($G.BtWarned[$key]) { return }
    $G.inSens = $true
    try { if (Show-SensWarning $key) { $G.BtWarned[$key] = $true } else { $c.Checked = $false } }
    finally { $G.inSens = $false }
}

function New-Cb([string]$text, [bool]$checked) {
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $text
    $c.AutoSize = $true
    $c.Checked = $checked
    $c.Margin = New-Object System.Windows.Forms.Padding(8, 7, 8, 2)
    return $c
}

# ---------------------------------------------------------------- selection GUI
function Show-SelectionGui($profiles) {
    $rtl = ($G.Mode -eq 'RTL')
    $fontName = 'Segoe UI'
    if ($G.Persian) { $fontName = 'Tahoma' }
    $rh = 24; if ($G.Persian) { $rh = 44 }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = ((T 'title') + '  -  Created by Aryan')
    $form.StartPosition = 'CenterScreen'
    $form.FormBorderStyle = 'FixedDialog'
    $form.MaximizeBox = $false; $form.MinimizeBox = $false; $form.TopMost = $true
    $form.Font = New-Object System.Drawing.Font($fontName, 9.5)
    if ($rtl) { $form.RightToLeft = 'Yes'; $form.RightToLeftLayout = $true }
    $G.form = $form

    $y = 10
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = (T 'title')
    $lbl.Font = New-Object System.Drawing.Font($fontName, 13, [System.Drawing.FontStyle]::Bold)
    $lbl.SetBounds(20, $y, 760, 30); $y += 30
    $cr = New-Object System.Windows.Forms.Label
    $cr.Text = $G.CreditEn; $cr.ForeColor = [System.Drawing.Color]::DarkCyan
    $crh = 18; if ($G.Persian) { $cr.Text = $G.CreditEn + "`r`n" + $G.CreditFa; $crh = 38 }
    $cr.SetBounds(20, $y, 760, $crh); $y += $crh + 6

    $rbQuick = New-Object System.Windows.Forms.RadioButton
    $rbQuick.Text = (TB 'mode_quick'); $rbQuick.Checked = $true; $rbQuick.SetBounds(24, $y, 750, $rh); $y += $rh + 2
    $G.rbQuick = $rbQuick
    $rbAll = New-Object System.Windows.Forms.RadioButton
    $rbAll.Text = (TB 'mode_all'); $rbAll.SetBounds(24, $y, 750, $rh); $y += $rh + 2
    $rbMan = New-Object System.Windows.Forms.RadioButton
    $rbMan.Text = (TB 'mode_manual'); $rbMan.SetBounds(24, $y, 750, $rh); $y += $rh + 2
    $G.rbAll = $rbAll; $G.rbMan = $rbMan
    $adv = New-Object System.Windows.Forms.Label
    $adv.Text = (TB 'adv_note'); $adv.ForeColor = [System.Drawing.Color]::DarkRed
    $advh = 36; if ($G.Persian) { $advh = 66 }
    $adv.SetBounds(26, $y, 750, $advh); $y += $advh + 6

    $tabs = New-Object System.Windows.Forms.TabControl
    $tabs.SetBounds(20, $y, 760, 300); $y += 306
    $tabs.Enabled = $false
    if ($rtl) { $tabs.RightToLeftLayout = $true }
    $G.tabs = $tabs

    # --- tab 1: system and user files
    $tp1 = New-Object System.Windows.Forms.TabPage; $tp1.Text = (T 'tab_sys')
    $flow = New-Object System.Windows.Forms.FlowLayoutPanel
    $flow.Dock = 'Fill'; $flow.FlowDirection = 'TopDown'; $flow.WrapContents = $false; $flow.AutoScroll = $true
    foreach ($k in $G.SysKeys) {
        $cb = New-Cb (TB "cat_$k") $true
        $G.cb[$k] = $cb
        $flow.Controls.Add($cb)
    }
    $tp1.Controls.Add($flow)

    # --- tab 2: browsers x data types matrix
    $tp2 = New-Object System.Windows.Forms.TabPage; $tp2.Text = (T 'tab_br')
    $tbl = New-Object System.Windows.Forms.TableLayoutPanel
    $tbl.Dock = 'Fill'; $tbl.AutoScroll = $true
    $tbl.ColumnCount = 1 + $G.Browsers.Count
    $tbl.RowCount = 3 + $G.BTypes.Count
    for ($c = 0; $c -lt $G.Browsers.Count; $c++) {
        $h = New-Object System.Windows.Forms.Label
        $h.Text = $G.Browsers[$c]; $h.AutoSize = $true; $h.Anchor = 'None'
        $h.Font = New-Object System.Drawing.Font($fontName, 9, [System.Drawing.FontStyle]::Bold)
        $h.Margin = New-Object System.Windows.Forms.Padding(4, 8, 4, 8)
        $tbl.Controls.Add($h, $c + 1, 0)
    }
    for ($r = 0; $r -lt $G.BTypes.Count; $r++) {
        $t = $G.BTypes[$r]
        $rl = New-Object System.Windows.Forms.Label
        $rl.Text = (TB "bt_$t"); $rl.AutoSize = $true; $rl.Margin = New-Object System.Windows.Forms.Padding(8, 8, 14, 8)
        if ($G.BTypesSens -contains $t) { $rl.ForeColor = [System.Drawing.Color]::DarkRed }
        $tbl.Controls.Add($rl, 0, $r + 1)
        $isSens = ($G.BTypesSens -contains $t)
        for ($c = 0; $c -lt $G.Browsers.Count; $c++) {
            $b = $G.Browsers[$c]
            $cb = New-Cb '' (-not $isSens)
            $cb.Anchor = 'None'
            if ($isSens) {
                $cb.Tag = 'BT_' + $t
                $cb.ForeColor = [System.Drawing.Color]::DarkRed
                $cb.Add_CheckedChanged({ param($s, $e) Handle-BtCheck $s })
            }
            $G.cb["B_${b}_${t}"] = $cb
            $tbl.Controls.Add($cb, $c + 1, $r + 1)
        }
    }
    $note = New-Object System.Windows.Forms.Label
    $note.Text = (TB 'ff_note'); $note.AutoSize = $true; $note.MaximumSize = New-Object System.Drawing.Size(690, 0)
    $note.ForeColor = [System.Drawing.Color]::DarkRed; $note.Margin = New-Object System.Windows.Forms.Padding(8, 14, 8, 8)
    $tbl.Controls.Add($note, 0, $G.BTypes.Count + 1)
    $tbl.SetColumnSpan($note, $tbl.ColumnCount)
    $note2 = New-Object System.Windows.Forms.Label
    $note2.Text = (TB 'br_sens_note'); $note2.AutoSize = $true; $note2.MaximumSize = New-Object System.Drawing.Size(690, 0)
    $note2.ForeColor = [System.Drawing.Color]::DarkRed; $note2.Font = New-Object System.Drawing.Font($fontName, 9, [System.Drawing.FontStyle]::Bold)
    $note2.Margin = New-Object System.Windows.Forms.Padding(8, 4, 8, 8)
    $tbl.Controls.Add($note2, 0, $G.BTypes.Count + 2)
    $tbl.SetColumnSpan($note2, $tbl.ColumnCount)
    $tp2.Controls.Add($tbl)

    # --- tab 3: user accounts
    $tp3 = New-Object System.Windows.Forms.TabPage; $tp3.Text = (T 'tab_users')
    $clb = New-Object System.Windows.Forms.CheckedListBox
    $clb.Dock = 'Fill'; $clb.CheckOnClick = $true
    foreach ($p in $profiles) { [void]$clb.Items.Add(($p.Name + '    (' + $p.Path + ')')) }
    for ($i = 0; $i -lt $clb.Items.Count; $i++) { $clb.SetItemChecked($i, $true) }
    $tp3.Controls.Add($clb)
    $G.clb = $clb

    # --- tab 4: SENSITIVE (manual mode only)
    $tp4 = New-Object System.Windows.Forms.TabPage; $tp4.Text = (T 'tab_sens')
    $tp4.BackColor = [System.Drawing.Color]::MistyRose
    $fl4 = New-Object System.Windows.Forms.FlowLayoutPanel
    $fl4.Dock = 'Fill'; $fl4.FlowDirection = 'TopDown'; $fl4.WrapContents = $false; $fl4.AutoScroll = $true
    $sh = New-Object System.Windows.Forms.Label
    $sh.Text = (TB 'sens_head'); $sh.ForeColor = [System.Drawing.Color]::DarkRed
    $sh.Font = New-Object System.Drawing.Font($fontName, 9.5, [System.Drawing.FontStyle]::Bold)
    $sh.AutoSize = $true; $sh.MaximumSize = New-Object System.Drawing.Size(690, 0)
    $sh.Margin = New-Object System.Windows.Forms.Padding(8, 8, 8, 4)
    $fl4.Controls.Add($sh)
    foreach ($k in $G.SensKeys) {
        $cb = New-Cb (TB "cat_$k") $false
        $cb.ForeColor = [System.Drawing.Color]::DarkRed
        $cb.Tag = $k
        $cb.Add_CheckedChanged({ param($s, $e) Handle-SensCheck $s })
        $G.cb[$k] = $cb
        $fl4.Controls.Add($cb)
        if ($k -eq 'S_Events') {
            foreach ($ek in $G.EvKeys) {
                $ecb = New-Cb (TB "cat_$ek") $false
                $ecb.Margin = New-Object System.Windows.Forms.Padding(44, 4, 8, 2)
                $ecb.Enabled = $false
                $G.cb[$ek] = $ecb
                $fl4.Controls.Add($ecb)
            }
        }
    }
    $tp4.Controls.Add($fl4)

    $tabs.TabPages.AddRange(@($tp1, $tp2, $tp3, $tp4))

    $cbDry = New-Cb (TB 'opt_dry') $false
    $cbDry.SetBounds(24, $y, 750, $rh); $y += $rh + 4
    $rn = New-Object System.Windows.Forms.Label
    $rn.Text = (TB 'reboot_note'); $rn.ForeColor = [System.Drawing.Color]::DarkRed
    $rnh = 22; if ($G.Persian) { $rnh = 40 }
    $rn.SetBounds(26, $y, 750, $rnh); $y += $rnh + 2
    $warn = New-Object System.Windows.Forms.Label
    $warn.Text = (TB 'warn_apps'); $warn.ForeColor = [System.Drawing.Color]::DarkRed
    $wh = 40; if ($G.Persian) { $wh = 74 }
    $warn.SetBounds(26, $y, 750, $wh); $y += $wh + 8

    $btnStart = New-Object System.Windows.Forms.Button
    $btnStart.Text = (TB 'btn_start'); $btnStart.SetBounds(590, $y, 190, 40)
    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Text = (TB 'btn_cancel'); $btnCancel.SetBounds(390, $y, 180, 40)
    $btnCancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.CancelButton = $btnCancel
    $y += 52
    $form.ClientSize = New-Object System.Drawing.Size(800, $y)

    $rbMan.Add_CheckedChanged({ $G.tabs.Enabled = $G.rbMan.Checked })
    $btnStart.Add_Click({
        if ($G.rbMan.Checked) {
            $anyCat = $false; $needUser = $false
            foreach ($k in $G.SysKeys) { if ($G.cb[$k].Checked) { $anyCat = $true; if ($G.UserKeys -contains $k) { $needUser = $true } } }
            foreach ($b in $G.Browsers) { foreach ($t in $G.BTypes) { if ($G.cb["B_${b}_${t}"].Checked) { $anyCat = $true; $needUser = $true } } }
            foreach ($k in $G.SensKeys) {
                if ($G.cb[$k].Checked) {
                    if ($k -eq 'S_Events') {
                        $e1 = $false; foreach ($ek in $G.EvKeys) { if ($G.cb[$ek].Checked) { $e1 = $true } }
                        if (-not $e1) { [void](Show-Msg $TX['need_ev'][0] $TX['need_ev'][1] 'OK' 'Warning'); return }
                    }
                    $anyCat = $true
                    if ($G.UserKeys -contains $k) { $needUser = $true }
                }
            }
            if (-not $anyCat) { [void](Show-Msg $TX['none_sel'][0] $TX['none_sel'][1] 'OK' 'Warning'); return }
            if ($needUser -and $G.clb.CheckedItems.Count -eq 0) { [void](Show-Msg $TX['need_user'][0] $TX['need_user'][1] 'OK' 'Warning'); return }
        }
        $G.form.DialogResult = [System.Windows.Forms.DialogResult]::OK
    })

    $form.Controls.AddRange(@($lbl, $cr, $rbQuick, $rbAll, $rbMan, $adv, $tabs, $cbDry, $rn, $warn, $btnStart, $btnCancel))
    $res = $form.ShowDialog()

    $sel = $null
    if ($res -eq [System.Windows.Forms.DialogResult]::OK) {
        $quick = $rbQuick.Checked
        $all = $rbAll.Checked
        $man = $rbMan.Checked
        $sel = @{}
        foreach ($k in $G.SysKeys) {
            if ($quick) { $sel[$k] = ($G.QuickSysKeys -contains $k) }
            elseif ($all) { $sel[$k] = $true }
            else { $sel[$k] = $G.cb[$k].Checked }
        }
        foreach ($b in $G.Browsers) { foreach ($t in $G.BTypes) {
            if ($quick) { $sel["B_${b}_${t}"] = ($t -eq 'Cache') }
            elseif ($all) { $sel["B_${b}_${t}"] = ($G.BTypesSens -notcontains $t) }
            else { $sel["B_${b}_${t}"] = $G.cb["B_${b}_${t}"].Checked }
        } }
        # sensitive options can ONLY be active in Manual / Advanced mode
        foreach ($k in $G.SensKeys) { $sel[$k] = ($man -and $G.cb[$k].Checked) }
        foreach ($k in $G.EvKeys)   { $sel[$k] = ($man -and $sel['S_Events'] -and $G.cb[$k].Checked) }
        $sel.Dry = $cbDry.Checked
        $sel.All = $all
        $sel.Quick = $quick
        $chosen = @()
        for ($i = 0; $i -lt $profiles.Count; $i++) { if ($all -or $quick -or $clb.GetItemChecked($i)) { $chosen += $profiles[$i] } }
        $sel.Profiles = $chosen
    }
    $form.Dispose()
    return $sel
}

# ---------------------------------------------------------------- console fallback (Server Core / no GUI / /nogui)
function Toggle-List([string]$headEn, [string]$headFa, $items) {
    while ($true) {
        Write-Host ''; Write-Host ('  ' + $headEn) -ForegroundColor Cyan
        if ($G.Persian) { Out-Con $headFa 'Cyan' -Fa }
        for ($i = 0; $i -lt $items.Count; $i++) {
            $mark = '[ ]'; if ($items[$i].On) { $mark = '[x]' }
            Write-Host ('   {0,2}. {1} {2}' -f ($i + 1), $mark, $items[$i].En)
            if ($G.Persian) { Out-Con ('        ' + $items[$i].Fa) 'Gray' -Fa }
        }
        $a = Read-Host '  Numbers to toggle (e.g. 1 3 5), Enter = continue / شماره‌ها برای تغییر، Enter = ادامه'
        if (-not $a) { return }
        foreach ($tok in ($a -split '[ ,;]+')) { if ($tok -match '^\d+$') { $ix = [int]$tok - 1; if ($ix -ge 0 -and $ix -lt $items.Count) { $items[$ix].On = (-not $items[$ix].On) } } }
    }
}
function New-Item2([string]$key, [string]$en, [string]$fa, [bool]$on) { return (New-Object PSObject -Property @{ Key = $key; En = $en; Fa = $fa; On = $on }) }

function Show-SelectionConsole($profiles) {
    Banner 'SELECT WHAT TO CLEAN' 'انتخاب موارد پاکسازی'
    Write-Host ('  [1]  ' + $TX['mode_quick'][0])
    if ($G.Persian) { Out-Con ('       ' + $TX['mode_quick'][1]) 'Gray' -Fa }
    Write-Host ('  [2]  ' + $TX['mode_all'][0])
    if ($G.Persian) { Out-Con ('       ' + $TX['mode_all'][1]) 'Gray' -Fa }
    Write-Host ('  [3]  ' + $TX['mode_manual'][0])
    if ($G.Persian) { Out-Con ('       ' + $TX['mode_manual'][1]) 'Gray' -Fa }
    do { $c = Read-Host '  Enter 1, 2 or 3' } until ($c -match '^[123]$')
    $quick = ($c -eq '1')
    $all = ($c -eq '2')
    $sel = @{}
    foreach ($k in $G.SensKeys) { $sel[$k] = $false }
    foreach ($k in $G.EvKeys) { $sel[$k] = $false }
    if ($all -or $quick) {
        foreach ($k in $G.SysKeys) { if ($quick) { $sel[$k] = ($G.QuickSysKeys -contains $k) } else { $sel[$k] = $true } }
        foreach ($b in $G.Browsers) { foreach ($t in $G.BTypes) { if ($quick) { $sel["B_${b}_${t}"] = ($t -eq 'Cache') } else { $sel["B_${b}_${t}"] = ($G.BTypesSens -notcontains $t) } } }
        $sel.Profiles = @($profiles)
    } else {
        $it = @(); foreach ($k in $G.SysKeys) { $it += (New-Item2 $k $TX["cat_$k"][0] $TX["cat_$k"][1] $true) }
        Toggle-List 'SYSTEM AND USER FILES' 'فایل‌های سیستم و کاربر' $it
        foreach ($x in $it) { $sel[$x.Key] = $x.On }
        foreach ($b in $G.Browsers) { foreach ($t in $G.BTypes) { $sel["B_${b}_${t}"] = $false } }
        $it = @(); foreach ($t in $G.BTypes) { if ($G.BTypesSens -notcontains $t) { $it += (New-Item2 $t $TX["bt_$t"][0] $TX["bt_$t"][1] $true) } }
        Toggle-List 'BROWSER DATA - safe (applies to ALL browsers)' 'اطلاعات مرورگر - امن (برای همه مرورگرها)' $it
        foreach ($b in $G.Browsers) { foreach ($x in $it) { $sel["B_${b}_$($x.Key)"] = $x.On } }
        foreach ($t in $G.BTypesSens) {
            $a = Read-Host ('  SENSITIVE browser data - enable?  ' + $TX["bt_$t"][0] + '   (y/N)')
            if ($a -match '^[Yy]') { if (Show-SensWarning ('BT_' + $t)) { foreach ($b in $G.Browsers) { $sel["B_${b}_${t}"] = $true } } }
        }
        $it = @(); foreach ($p in $profiles) { $it += (New-Item2 $p.Name ($p.Name + '  (' + $p.Path + ')') ($p.Name + '  (' + $p.Path + ')') $true) }
        Toggle-List 'USER ACCOUNTS' 'حساب‌های کاربری' $it
        $ch = @(); for ($i = 0; $i -lt $profiles.Count; $i++) { if ($it[$i].On) { $ch += $profiles[$i] } }
        $sel.Profiles = $ch
        Write-Host ''; Write-Host '  --- SENSITIVE OPTIONS / گزینه‌های حساس ---' -ForegroundColor Red
        foreach ($k in $G.SensKeys) {
            $a = Read-Host ('  Enable?  ' + $TX["cat_$k"][0] + '   (y/N)')
            if ($a -match '^[Yy]') { if (Show-SensWarning $k) { $sel[$k] = $true } }
        }
        if ($sel['S_Events']) {
            $it = @(); foreach ($k in $G.EvKeys) { $it += (New-Item2 $k $TX["cat_$k"][0] $TX["cat_$k"][1] $false) }
            Toggle-List 'EVENT LOGS TO CLEAR' 'لاگ‌های قابل پاک شدن' $it
            foreach ($x in $it) { $sel[$x.Key] = $x.On }
        }
    }
    $d = Read-Host '  Preview only / Dry run? (y/N)'
    $sel.Dry = ($d -match '^[Yy]')
    $sel.All = $all
    $sel.Quick = $quick
    return $sel
}

# GUI first; if anything goes wrong (even 1%), fall back to the text menus automatically
function Invoke-Selection($profiles) {
    if (-not $G.NoGui) {
        try {
            $r = @(Show-SelectionGui $profiles)
            $h = $r | Where-Object { $_ -is [hashtable] } | Select-Object -Last 1
            return $h
        } catch {
            $G.NoGui = $true
            Log "The graphical window failed ($($_.Exception.Message)) - switching to text mode automatically." "پنجره گرافیکی کار نکرد ($($_.Exception.Message)) - به‌صورت خودکار به حالت متنی تغییر می‌کنیم." 'WARN'
        }
    }
    return (Show-SelectionConsole $profiles)
}

# ---------------------------------------------------------------- profiles
function Get-Profiles {
    $list = @()
    try {
        $list = @(Get-WmiObject Win32_UserProfile -ErrorAction Stop | Where-Object { (-not $_.Special) -and $_.LocalPath -and ($_.LocalPath -like "$($G.Drive)\Users\*") } |
            ForEach-Object { New-Object PSObject -Property @{ Name = (Split-Path $_.LocalPath -Leaf); Path = $_.LocalPath; Sid = $_.SID; Loaded = [bool]$_.Loaded } })
    } catch {}
    if ($list.Count -eq 0) {
        $skip = 'Public', 'Default', 'Default User', 'All Users', 'desktop.ini'
        $list = @(Get-ChildItem -LiteralPath "$($G.Drive)\Users" -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer -and ($skip -notcontains $_.Name) } |
            ForEach-Object { New-Object PSObject -Property @{ Name = $_.Name; Path = $_.FullName; Sid = ''; Loaded = $false } })
    }
    return $list
}

# ---------------------------------------------------------------- pre-flight: is Windows busy installing / updating?
function Bi([string]$en, [string]$fa) { if ($G.Persian) { return ($en + "`r`n" + $fa) } else { return $en } }

function New-Reason([string]$en, [string]$fa) { return (New-Object PSObject -Property @{ En = $en; Fa = $fa }) }

function Get-BusyReasons {
    $r = @()
    # 1) Windows Installer (MSI) is running an installation
    $busy = $false
    try { $mx = [Threading.Mutex]::OpenExisting('Global\_MSIExecute'); $mx.Close(); $busy = $true }
    catch [UnauthorizedAccessException] { $busy = $true }
    catch {}
    if ($busy) { $r += New-Reason 'A program is being installed or uninstalled right now (Windows Installer / MSI is busy).' 'در حال حاضر یک برنامه در حال نصب یا حذف شدن است (Windows Installer / MSI مشغول است).' }
    # 2) Windows servicing / update processes
    $procs = @(
        @('TiWorker',  'Windows is installing or configuring updates (Windows Modules Installer Worker: TiWorker.exe is running).', 'ویندوز در حال نصب یا پیکربندی به‌روزرسانی است (Windows Modules Installer Worker: TiWorker.exe در حال اجراست).'),
        @('wusa',      'A Windows update package is being installed (wusa.exe is running).', 'یک بسته به‌روزرسانی ویندوز در حال نصب است (wusa.exe در حال اجراست).'),
        @('SetupHost', 'A Windows upgrade / setup is running (SetupHost.exe).', 'ارتقا یا نصب ویندوز در حال اجراست (SetupHost.exe).'),
        @('setupprep', 'A Windows upgrade / setup is running (setupprep.exe).', 'ارتقا یا نصب ویندوز در حال اجراست (setupprep.exe).'),
        @('dism',      'Another DISM operation is running (dism.exe).', 'یک عملیات DISM دیگر در حال اجراست (dism.exe).'),
        @('cleanmgr',  'Disk Cleanup (cleanmgr.exe) is already running.', 'پاکسازی دیسک (cleanmgr.exe) از قبل در حال اجراست.')
    )
    foreach ($p in $procs) {
        if (Get-Process -Name $p[0] -ErrorAction SilentlyContinue) { $r += New-Reason $p[1] $p[2] }
    }
    $ti = Get-Service -Name 'TrustedInstaller' -ErrorAction SilentlyContinue
    if ($ti -and $ti.Status -eq 'Running') { $r += New-Reason 'Service "Windows Modules Installer" (TrustedInstaller) is running: Windows is modifying system components / updates.' 'سرویس Windows Modules Installer (TrustedInstaller) در حال اجراست: ویندوز در حال تغییر کامپوننت‌ها / آپدیت‌هاست.' }
    # 3) a restart is already pending
    $rb = @(
        @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending', 'Windows servicing is waiting for a RESTART (Component Based Servicing).', 'سرویس‌دهی ویندوز منتظر ریستارت است (Component Based Servicing).'),
        @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\PackagesPending', 'Windows has update packages pending (PackagesPending).', 'بسته‌های به‌روزرسانی ویندوز در انتظار نصب هستند (PackagesPending).'),
        @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired', 'Windows Update requires a RESTART to finish updates.', 'Windows Update برای تکمیل آپدیت‌ها به ریستارت نیاز دارد.')
    )
    foreach ($x in $rb) { if (Test-Path -LiteralPath $x[0]) { $r += New-Reason $x[1] $x[2] } }
    try {
        $si = New-Object -ComObject Microsoft.Update.SystemInfo
        if ($si.RebootRequired) { $r += New-Reason 'Windows Update reports that a RESTART is required.' 'Windows Update گزارش می‌دهد که ریستارت لازم است.' }
    } catch {}
    return $r
}

function Wait-NotBusy {
    while ($true) {
        $r = @(Get-BusyReasons)
        if ($r.Count -eq 0) { Log 'Pre-flight check passed: no installation or update is in progress.' 'بررسی اولیه موفق بود: هیچ نصب یا به‌روزرسانی‌ای در حال انجام نیست.' 'OK'; return $true }
        Banner 'SYSTEM IS BUSY - cleanup cannot start' 'سیستم مشغول است - پاکسازی قابل شروع نیست'
        foreach ($x in $r) { Log ('- ' + $x.En) ('- ' + $x.Fa) 'WARN' }
        Log 'Finish the installation / updates first, RESTART the computer, then run this script again.' 'ابتدا نصب یا به‌روزرسانی را کامل کنید، سیستم را ریستارت کنید و سپس اسکریپت را دوباره اجرا کنید.' 'WARN'
        $a = Read-Host '  [R] Re-check now / بررسی مجدد     [Q] Quit / خروج'
        if ($a -match '^[Qq]') { return $false }
    }
}

# ---------------------------------------------------------------- restore point
function Get-RPList { try { return @(Get-ComputerRestorePoint -ErrorAction Stop) } catch { return @() } }
function Get-RPMax {
    $m = 0
    foreach ($x in @(Get-RPList)) { if ([int]$x.SequenceNumber -gt $m) { $m = [int]$x.SequenceNumber } }
    return $m
}

function New-RestorePointSafe {
    $key = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $fn  = 'SystemRestorePointCreationFrequency'
    $had = $null
    try { $had = (Get-ItemProperty -LiteralPath $key -Name $fn -ErrorAction Stop).$fn } catch {}
    # Windows skips a new restore point if one was created in the last 24h: lift that limit temporarily
    try { New-ItemProperty -LiteralPath $key -Name $fn -Value 0 -PropertyType DWord -Force -ErrorAction Stop | Out-Null } catch {}
    $before = Get-RPMax
    $desc = 'Before Handover Cleanup ' + (Get-Date -Format 'yyyy-MM-dd HH:mm')
    try { Checkpoint-Computer -Description $desc -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop }
    catch {
        Log "Restore point attempt failed: $($_.Exception.Message). Trying to enable System Protection..." "ساخت نقطه بازیابی ناموفق بود: $($_.Exception.Message). تلاش برای روشن کردن System Protection..." 'WARN'
        try { Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction Stop; Checkpoint-Computer -Description $desc -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop } catch {}
    }
    # restore the registry value exactly as it was
    try {
        if ($had -ne $null) { New-ItemProperty -LiteralPath $key -Name $fn -Value $had -PropertyType DWord -Force -ErrorAction Stop | Out-Null }
        else { Remove-ItemProperty -LiteralPath $key -Name $fn -ErrorAction Stop }
    } catch {}
    $after = Get-RPMax
    return ($after -gt $before)
}

# returns $true to continue, $false to cancel
function Invoke-RestorePointFlow {
    if ($G.IsServer) {
        $r = Show-Choice (Bi 'BACKUP REMINDER (Windows Server)' 'یادآوری پشتیبان‌گیری (ویندوز سرور)') 'This is Windows Server: System Restore points are NOT available. Before continuing, take a full backup (Windows Server Backup) or a VM snapshot / checkpoint so you can roll back if anything goes wrong.' 'این ویندوز سرور است: نقاط بازیابی (System Restore) در دسترس نیست. قبل از ادامه حتماً یک پشتیبان کامل (Windows Server Backup) یا اسنپ‌شات / چک‌پوینت ماشین مجازی بگیرید تا در صورت بروز مشکل بتوانید برگردید.' @('Continue - backup / snapshot is ready', 'Cancel') @('ادامه - پشتیبان / اسنپ‌شات آماده است', 'انصراف') 0 -1 1 $true
        if ($r -ne 0) { return $false }
        Log 'Server: user confirmed that a backup/snapshot exists.' 'سرور: کاربر تأیید کرد که پشتیبان / اسنپ‌شات وجود دارد.' 'INFO'
        return $true
    }
    $G.RPBefore = @(Get-RPList).Count
    $r = Show-Choice (Bi 'IMPORTANT - CREATE A RESTORE POINT FIRST' 'مهم - ابتدا یک نقطه بازیابی بسازید') 'Before cleaning, you MUST have a System Restore point so the computer can be rolled back if anything goes wrong. This script NEVER deletes restore points. If you already created one manually, choose Skip.' 'قبل از پاکسازی حتماً باید یک نقطه بازیابی (Restore Point) داشته باشید تا اگر مشکلی پیش آمد بتوانید سیستم را برگردانید. این اسکریپت هرگز نقاط بازیابی را پاک نمی‌کند. اگر قبلاً دستی ساخته‌اید، گزینه رد کردن را بزنید.' @('Create a restore point now (recommended)', 'Skip - I already created one manually', 'Cancel') @('ساخت نقطه بازیابی (توصیه می‌شود)', 'رد کردن - خودم دستی ساخته‌ام', 'انصراف') 0 -1 2 $true
    if ($r -eq 2) { return $false }
    if ($r -eq 1) { Log 'Restore point skipped by the user (created manually).' 'نقطه بازیابی توسط کاربر رد شد (دستی ساخته شده).' 'WARN'; return $true }
    Log 'Creating a restore point... (may take a minute)' 'در حال ساخت نقطه بازیابی... (ممکن است یک دقیقه طول بکشد)' 'STEP'
    if (New-RestorePointSafe) {
        $G.RPCreated = $true
        Log 'Restore point created and verified.' 'نقطه بازیابی ساخته و راستی‌آزمایی شد.' 'OK'
        return $true
    }
    Log 'The restore point could NOT be created.' 'ساخت نقطه بازیابی ممکن نشد.' 'ERROR'
    $r2 = Show-Choice (Bi 'RESTORE POINT FAILED' 'ساخت نقطه بازیابی ناموفق بود') 'A restore point could NOT be created (System Protection may be disabled by policy). Continue WITHOUT a restore point?' 'ساخت نقطه بازیابی ممکن نشد (ممکن است System Protection توسط پالیسی خاموش باشد). بدون نقطه بازیابی ادامه می‌دهید؟' @('Continue anyway (I accept the risk)', 'Cancel') @('به هر حال ادامه بده (ریسک را می‌پذیرم)', 'انصراف') 0 -1 1 $true
    if ($r2 -ne 0) { return $false }
    Log 'User continued without a restore point.' 'کاربر بدون نقطه بازیابی ادامه داد.' 'WARN'
    return $true
}

# ---------------------------------------------------------------- services / apps
function Stop-SvcTracked([string]$name) {
    $svc = Get-Service -Name $name -ErrorAction SilentlyContinue
    if (-not $svc) { return }
    if ($svc.Status -eq 'Stopped') { return }
    if ($G.Dry) { Log "Preview: service $name would be stopped." "پیش‌نمایش: سرویس $name متوقف می‌شد." 'INFO' -NoScreen; return }
    & net.exe stop $name /y 2>&1 | Out-Null                                  # method 1: net stop
    $svc.Refresh()
    if ($svc.Status -ne 'Stopped') {
        & sc.exe stop $name 2>&1 | Out-Null                                  # method 2: sc stop + Stop-Service
        try { Stop-Service -Name $name -Force -ErrorAction Stop } catch {}
        try { $svc.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(15)) } catch {}
        $svc.Refresh()
    }
    if ($svc.Status -ne 'Stopped') {                                         # method 3: kill the service's OWN process (never svchost / critical)
        try {
            $w = Get-WmiObject Win32_Service -Filter "Name='$name'" -ErrorAction Stop
            $procId = [int]$w.ProcessId
            if ($procId -gt 0) {
                $pr = Get-Process -Id $procId -ErrorAction SilentlyContinue
                if ($pr -and $pr.ProcessName -notmatch '^(svchost|services|lsass|System)$' -and $pr.ProcessName -notmatch $G.AVRegex -and $pr.ProcessName -notmatch $G.CritRegex) {
                    & taskkill.exe /F /T /PID $procId 2>&1 | Out-Null
                    Start-Sleep -Milliseconds 500
                    $svc.Refresh()
                }
            }
        } catch {}
    }
    if ($svc.Status -eq 'Stopped') {
        $G.StoppedSet[$name] = $true
        Log "Service stopped: $name" "سرویس متوقف شد: $name" 'INFO'
    } else {
        Add-Issue "service:$name" 'SKIPPED' "Service $name could not be stopped (protected / in use by Windows). Its files may stay unchanged." "سرویس $name متوقف نشد (محافظت‌شده یا در حال استفاده توسط ویندوز). فایل‌های آن ممکن است تغییری نکنند."
    }
}
function Stop-Services { foreach ($s in $G.SvcList) { Stop-SvcTracked $s } }
function Restore-Services { foreach ($n in @($G.StoppedSet.Keys)) { try { Start-Service -Name $n -ErrorAction Stop } catch {} } }

# this script and its parent chain (powershell <- cmd <- terminal) must never be killed
function Get-OwnPids {
    $set = @{}
    $id = $PID
    for ($i = 0; $i -lt 12 -and $id; $i++) {
        $set[[int]$id] = $true
        $w = @(Get-WmiObject Win32_Process -Filter "ProcessId=$id" -ErrorAction SilentlyContinue)
        if ($w.Count -eq 0) { break }
        $id = [int]$w[0].ParentProcessId
        if ($id -le 0) { break }
    }
    return $set
}

# two independent methods: taskkill /F /T  then  Stop-Process -Force.  returns $true if the process is gone
function Stop-ProcForce($p) {
    $id = $p.Id
    & taskkill.exe /F /T /PID $id 2>&1 | Out-Null
    Start-Sleep -Milliseconds 150
    if (Get-Process -Id $id -ErrorAction SilentlyContinue) {
        try { Stop-Process -Id $id -Force -ErrorAction Stop } catch {}
        Start-Sleep -Milliseconds 150
    }
    return (-not (Get-Process -Id $id -ErrorAction SilentlyContinue))
}

# Force-stops applications and services so that almost every file is free. Account sign-in data is NOT touched (only processes die).
function Invoke-AppSweep([string]$tag, [switch]$Quiet) {
    if ($Quiet) { Log "Re-sweep ($tag)" "بررسی مجدد ($tag)" 'INFO' -NoScreen }
    else { Log "Force-stopping applications and services ($tag): taskkill + Stop-Process for programs, net stop + sc stop for services" "توقف اجباری برنامه‌ها و سرویس‌ها ($tag): taskkill و Stop-Process برای برنامه‌ها، net stop و sc stop برای سرویس‌ها" 'STEP' }
    # 1) known applications by image name
    foreach ($n in $G.KillApps) {
        if (Get-Process -Name $n -ErrorAction SilentlyContinue) {
            if ($G.Dry) { Log "Preview: $n would be force-stopped." "پیش‌نمایش: $n به‌اجبار متوقف می‌شد." 'INFO' -NoScreen; continue }
            & taskkill.exe /F /T /IM ($n + '.exe') 2>&1 | Out-Null
        }
    }
    # 2) services
    Stop-Services
    # 3) generic sweep of everything else running in user sessions
    if ($ForceStopAllUserApps -and -not $G.Quick) {
        $own = Get-OwnPids
        $done = @{}; $fails = @()
        foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
            try { if ($p.SessionId -le 0) { continue } } catch { continue }
            if ($own.ContainsKey([int]$p.Id)) { continue }
            $nm = $p.ProcessName
            if ($nm -match $G.KeepNames -or $nm -match $G.AVRegex -or $nm -match $G.CritRegex) { continue }
            if ($KeepProcessNames -contains $nm) { continue }
            $path = $null
            try { $path = $p.Path } catch {}
            if (-not $path) { continue }
            if ($path.StartsWith($env:windir, [StringComparison]::OrdinalIgnoreCase)) { continue }
            if ($path -like '*\Windows Defender*' -or $path -like '*\Windows Security*') { continue }
            if ($G.Dry) { $done[$nm] = $true; continue }
            if (Stop-ProcForce $p) { $done[$nm] = $true } else { $fails += ($nm + ' (PID ' + $p.Id + ')') }
        }
        $lst = (@($done.Keys) | Sort-Object) -join ', '
        if ($done.Count -gt 0) {
            if ($G.Dry) { Log "Preview: these programs would be force-stopped: $lst" "پیش‌نمایش: این برنامه‌ها به‌اجبار متوقف می‌شدند: $lst" 'INFO' }
            else { Log "Force-stopped programs: $lst" "برنامه‌های متوقف‌شده به‌اجبار: $lst" 'INFO' }
        }
        foreach ($f in $fails) { Add-Issue $f 'SKIPPED' "Could not force-stop $f. Its files may stay locked." "توقف اجباری $f ممکن نشد. فایل‌های آن ممکن است قفل بمانند." }
    }
}

# ---------------------------------------------------------------- stages
function Stage-System {
    if ($G.Sel.SysTemp) {
        Log 'Windows Temp, error reports, crash dumps, telemetry logs' 'فایل‌های Temp ویندوز، گزارش خطا، کرش‌دامپ و لاگ‌های تله‌متری' 'STEP'
        Clear-Contents (Join-Path $env:windir 'Temp')
        foreach ($d in 'ReportArchive', 'ReportQueue', 'Temp') { Clear-Contents (Join-Path $env:ProgramData ('Microsoft\Windows\WER\' + $d)) }
        Clear-Contents (Join-Path $env:windir 'Minidump')
        Clear-Contents (Join-Path $env:windir 'LiveKernelReports')
        Remove-Smart (Join-Path $env:windir 'MEMORY.DMP')
        foreach ($sp in 'LocalService', 'NetworkService') { Clear-Contents (Join-Path $env:windir ('ServiceProfiles\' + $sp + '\AppData\Local\Temp')) }
        Clear-Contents (Join-Path $env:ProgramData 'Microsoft\Diagnosis\ETLLogs')
    }
    if ($G.Quick) {
        Log 'Old logs (CBS, DISM, Windows Update)' 'لاگ‌های قدیمی (CBS، DISM، Windows Update)' 'STEP'
        foreach ($d in $G.QuickSysDirs) { Clear-Contents (Join-Path $env:windir $d) }
    }
    if ($G.Sel.WUCache) {
        Log 'Windows Update download cache (incomplete updates)' 'کش دانلود آپدیت ویندوز (آپدیت‌های ناقص)' 'STEP'
        Stop-Services     # again: some update services restart themselves
        Clear-Contents (Join-Path $env:windir 'SoftwareDistribution\Download')
        Clear-Contents (Join-Path $env:ProgramData 'Microsoft\Windows\DeliveryOptimization\Cache')
        Clear-Contents (Join-Path $env:windir 'ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache')
    }
    if ($G.Sel.GfxCache) {
        Log 'Graphics shader caches (system level)' 'کش شیدر گرافیک (سطح سیستم)' 'STEP'
        Clear-Contents (Join-Path $env:ProgramData 'NVIDIA Corporation\NV_Cache')
    }
    if ($G.Sel.Recycle) {
        Log 'Emptying Recycle Bin' 'خالی کردن سطل بازیافت' 'STEP'
        if ($G.Dry) { Log 'Preview: Recycle Bin would be emptied.' 'پیش‌نمایش: سطل بازیافت خالی می‌شد.' 'INFO' }
        else {
            if (Get-Command Clear-RecycleBin -ErrorAction SilentlyContinue) { try { Clear-RecycleBin -Force -ErrorAction Stop } catch {} }
            $drives = @(Get-WmiObject Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue)
            foreach ($d in $drives) {
                $rb = Join-Path ($d.DeviceID + '\') '$Recycle.Bin'
                if (Test-Path -LiteralPath $rb) {
                    & cmd.exe /c "rd /s /q `"$rb`"" 2>&1 | Out-Null
                    $left = @(Get-ChildItem -LiteralPath $rb -Force -ErrorAction SilentlyContinue)
                    if ($left.Count -gt 0) { Add-Issue $rb 'SKIPPED' 'Some Recycle Bin items could not be removed (permissions/in use). NOT changed.' 'برخی موارد سطل بازیافت پاک نشدند (پرمیشن یا در حال استفاده). تغییری ایجاد نشد.' }
                }
            }
        }
    }
}

function Clear-UserRegistry([string]$root, $keys) {
    foreach ($k in $keys) {
        $p = "$root\$k"
        if (Test-Path -LiteralPath $p) {
            if ($G.Dry) { continue }
            try { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction Stop }
            catch { Add-Issue $p 'FAILED' "Could not remove registry history key: $($_.Exception.Message)" "پاک کردن کلید تاریخچه رجیستری ممکن نشد: $($_.Exception.Message)" }
        }
    }
}

# unloading must succeed, otherwise the user could get a TEMPORARY profile at next logon
function Unload-Hive {
    $ok = $false
    for ($n = 0; $n -lt 6 -and -not $ok; $n++) {
        [GC]::Collect(); [GC]::WaitForPendingFinalizers(); Start-Sleep -Milliseconds 700
        & reg.exe unload "HKU\$($G.HiveName)" 2>&1 | Out-Null
        $ok = ($LASTEXITCODE -eq 0)
    }
    return $ok
}

function Invoke-UserRegistry($pf, $keys) {
    if ($pf.Loaded -and $pf.Sid) { Clear-UserRegistry "Registry::HKEY_USERS\$($pf.Sid)" $keys; return }
    $nt = Join-Path $pf.Path 'NTUSER.DAT'
    if (-not (Test-Path -LiteralPath $nt)) { return }
    if ($G.Dry) { Log "Preview: registry history of $($pf.Name) would be cleared." "پیش‌نمایش: تاریخچه رجیستری $($pf.Name) پاک می‌شد." 'INFO'; return }
    & reg.exe load "HKU\$($G.HiveName)" $nt 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Add-Issue $nt 'SKIPPED' 'User registry hive could not be loaded (in use). Registry history NOT changed.' 'هایو رجیستری کاربر بارگذاری نشد (در حال استفاده). تاریخچه رجیستری تغییری نکرد.'
        return
    }
    Clear-UserRegistry "Registry::HKEY_USERS\$($G.HiveName)" $keys
    if (-not (Unload-Hive)) {
        Add-Issue $nt 'FAILED' 'The user registry hive could NOT be unloaded. RESTART IS MANDATORY before this user logs on (otherwise a temporary profile may be created).' 'هایو رجیستری کاربر آزاد نشد. ریستارت قبل از ورود این کاربر اجباری است (در غیر این صورت ممکن است پروفایل موقت ساخته شود).'
    }
}

function Process-Firefox([string]$up, $types) {
    $roam  = Join-Path $up 'AppData\Roaming\Mozilla\Firefox\Profiles'
    $local = Join-Path $up 'AppData\Local\Mozilla\Firefox\Profiles'
    $hist = ($types -contains 'History'); $bm = ($types -contains 'Bookmarks')
    if (($hist -xor $bm) -and (Test-Path -LiteralPath $roam)) {
        Add-Issue $roam 'SKIPPED' 'Firefox history/bookmarks share one file; only one of them was selected, so places.sqlite was NOT changed.' 'تاریخچه و بوکمارک فایرفاکس در یک فایل هستند؛ فقط یکی انتخاب شده بود، پس places.sqlite تغییری نکرد.'
    }
    foreach ($pd in @(Get-ChildItem -LiteralPath $roam -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer })) {
        $d = $pd.FullName
        if ($hist -and $bm) { Remove-SqliteSet $d 'places.sqlite'; Remove-SqliteSet $d 'favicons.sqlite'; Remove-Smart (Join-Path $d 'bookmarkbackups') }
        if ($hist) { Remove-Smart (Join-Path $d 'sessionstore-backups'); Remove-Smart (Join-Path $d 'sessionstore.jsonlz4') }
        if ($types -contains 'Cookies')   { Remove-SqliteSet $d 'cookies.sqlite'; Remove-SqliteSet $d 'webappsstore.sqlite'; Remove-Smart (Join-Path $d 'storage') }
        if ($types -contains 'Passwords') { foreach ($f in 'logins.json', 'logins-backup.json', 'key4.db', 'key3.db', 'signons.sqlite') { Remove-Smart (Join-Path $d $f) } }
        if ($types -contains 'Autofill')  { Remove-SqliteSet $d 'formhistory.sqlite' }
    }
    if ($types -contains 'Cache') {
        foreach ($pd in @(Get-ChildItem -LiteralPath $local -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer })) {
            foreach ($f in 'cache2', 'startupCache', 'thumbnails', 'OfflineCache', 'jumpListCache') { Remove-Smart (Join-Path $pd.FullName $f) }
        }
    }
}

function Del-ChromiumProfile([string]$dir, $types) {
    if (-not (Test-Path -LiteralPath $dir)) { return }
    foreach ($t in $types) { foreach ($item in $G.ChrItems[$t]) { Remove-Smart (Join-Path $dir $item) } }
}

function Process-Browsers([string]$up) {
    foreach ($b in $G.Browsers) {
        $types = @($G.BTypes | Where-Object { $G.Sel["B_${b}_$_"] })
        if ($types.Count -eq 0) { continue }
        Log "Browser: $b  [$($types -join ', ')]" "مرورگر: $b  [$($types -join ', ')]" 'INFO'
        if ($b -eq 'Firefox') { Process-Firefox $up $types }
        elseif ($b -eq 'Opera') { foreach ($r in $G.OperaDirs) { Del-ChromiumProfile (Join-Path $up $r) $types } }
        else {
            $base = Join-Path $up $G.BrRoot[$b]
            if (Test-Path -LiteralPath $base) {
                foreach ($pd in @(Get-ChildItem -LiteralPath $base -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer -and ($_.Name -eq 'Default' -or $_.Name -like 'Profile *') })) {
                    Del-ChromiumProfile $pd.FullName $types
                }
            }
        }
    }
}

function Process-Profile($pf) {
    $up = $pf.Path
    Log "User profile: $($pf.Name)" "پروفایل کاربر: $($pf.Name)" 'STEP'
    if ($G.Sel.UserTemp) { foreach ($r in $G.UserTempDirs) { Clear-Contents (Join-Path $up $r) } }
    if ($G.Sel.AppCache) { foreach ($r in $G.AppCacheDirs) { if ($G.Quick -and $r -like '*OfficeFileCache*') { continue }; Clear-Contents (Join-Path $up $r) } }
    if ($G.Sel.GfxCache) { foreach ($r in $G.GfxUserDirs) { Clear-Contents (Join-Path $up $r) } }
    if ($G.Quick) { Clear-Contents (Join-Path $up 'AppData\Local\Microsoft\Windows\Explorer') 'thumbcache_*.db' }
    if ($G.Sel.ExplorerHist) {
        Clear-Contents (Join-Path $up 'AppData\Roaming\Microsoft\Windows\Recent')
        Clear-Contents (Join-Path $up 'AppData\Local\Microsoft\Windows\Explorer') 'thumbcache_*.db'
    }
    if ($G.Sel.Traces) {
        foreach ($r in $G.TraceDirs)  { Clear-Contents (Join-Path $up $r) }
        foreach ($r in $G.TraceFiles) { Remove-Smart (Join-Path $up $r) }
    }
    $regKeys = @()
    if ($G.Sel.ExplorerHist) { $regKeys += $G.RegKeysExplorer }
    if ($G.Sel.Traces) { $regKeys += $G.RegKeysTraces }
    if ($regKeys.Count -gt 0) { Invoke-UserRegistry $pf $regKeys }
    if ($G.Sel.ShellHist) { Remove-Smart (Join-Path $up 'AppData\Roaming\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt') }
    Process-Browsers $up
    # ---- SENSITIVE (Manual / Advanced mode only; never in Clean ALL)
    if ($G.Sel.S_Desktop) {
        Log "SENSITIVE: deleting Desktop contents of $($pf.Name)" "حساس: پاک کردن محتویات Desktop کاربر $($pf.Name)" 'WARN'
        $dirs = @((Join-Path $up 'Desktop'))
        foreach ($od in @(Get-ChildItem -LiteralPath $up -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer -and $_.Name -like 'OneDrive*' })) { $dirs += (Join-Path $od.FullName 'Desktop') }
        foreach ($d in $dirs) { Clear-Contents $d '*' @('desktop.ini') }
    }
    if ($G.Sel.S_Downloads) {
        Log "SENSITIVE: deleting Downloads contents of $($pf.Name)" "حساس: پاک کردن محتویات Downloads کاربر $($pf.Name)" 'WARN'
        Clear-Contents (Join-Path $up 'Downloads') '*' @('desktop.ini')
    }
    if ($G.Sel.S_Creds) {
        Log "SENSITIVE: deleting credential files of $($pf.Name)" "حساس: پاک کردن فایل‌های اعتبارنامه کاربر $($pf.Name)" 'WARN'
        Clear-Contents (Join-Path $up 'AppData\Local\Microsoft\Credentials')
        Clear-Contents (Join-Path $up 'AppData\Roaming\Microsoft\Credentials')
    }
}

function Stage-Extras {
    if ($G.Sel.Traces) {
        Log 'Flushing DNS cache and clipboard' 'پاک کردن کش DNS و کلیپ‌بورد' 'STEP'
        if (-not $G.Dry) { & ipconfig.exe /flushdns 2>&1 | Out-Null; & cmd.exe /c 'echo off | clip' 2>&1 | Out-Null }
    }
    if ($G.Sel.SearchIdx) {
        Log 'Resetting the Windows Search index' 'ریست کردن ایندکس جستجوی ویندوز' 'STEP'
        Stop-SvcTracked 'WSearch'
        Clear-Contents (Join-Path $env:ProgramData 'Microsoft\Search\Data\Applications\Windows')
    }
    if ($G.Sel.S_Events) {
        Log 'SENSITIVE: clearing the selected Windows event logs' 'حساس: پاک کردن لاگ‌های انتخاب‌شده رویداد ویندوز' 'STEP'
        $names = @(& wevtutil.exe el 2>$null)
        $todo = @()
        foreach ($n in $names) {
            $grp = 'EvOther'
            switch ($n) { 'Application' { $grp = 'EvApp' } 'System' { $grp = 'EvSys' } 'Security' { $grp = 'EvSec' } 'Setup' { $grp = 'EvSetup' } }
            if ($G.Sel[$grp]) { $todo += $n }
        }
        if ($G.Dry) { Log "Preview: $($todo.Count) event logs would be cleared." "پیش‌نمایش: $($todo.Count) لاگ رویداد پاک می‌شد." 'INFO' }
        else {
            $fail = 0
            foreach ($n in $todo) { & wevtutil.exe cl $n 2>$null; if ($LASTEXITCODE -ne 0) { $fail++ } }
            Log "Event logs cleared: $($todo.Count - $fail) of $($todo.Count)" "لاگ‌های پاک‌شده: $($todo.Count - $fail) از $($todo.Count)" 'INFO'
            if ($fail -gt 0) { Add-Issue 'EventLogs' 'SKIPPED' "$fail event logs could not be cleared (in use by Windows or protected). NOT changed." "$fail لاگ رویداد پاک نشد (در حال استفاده توسط ویندوز یا محافظت‌شده). تغییری ایجاد نشد." }
        }
    }
    if ($G.Sel.DISM) {
        if ($G.OSVer.Major -lt 6 -or ($G.OSVer.Major -eq 6 -and $G.OSVer.Minor -lt 2)) {
            Log 'DISM component cleanup is not supported on this Windows version - skipped.' 'پاکسازی کامپوننت با DISM روی این نسخه ویندوز پشتیبانی نمی‌شود - رد شد.' 'INFO'
        } else {
            Log 'DISM component cleanup (may take several minutes - please wait)' 'پاکسازی کامپوننت‌ها با DISM (ممکن است چند دقیقه طول بکشد - لطفاً صبر کنید)' 'STEP'
            if (-not $G.Dry) {
                & dism.exe /Online /Cleanup-Image /StartComponentCleanup 2>&1 | Out-Null
                if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne 3010) { Add-Issue 'DISM' 'FAILED' "DISM finished with error code $LASTEXITCODE. Component store NOT changed." "DISM با کد خطای $LASTEXITCODE پایان یافت. انبار کامپوننت تغییری نکرد." }
            }
        }
    }
}

# Windows' own Disk Cleanup at the very end (Windows.old, setup leftovers, update cleanup ...). Restore points are NOT touched.
function Stage-Cleanmgr {
    if (-not $G.Sel.Cleanmgr) { return }
    Log 'Windows Disk Cleanup (cleanmgr) - includes Windows.old. Restore points are kept.' 'پاکسازی دیسک ویندوز (cleanmgr) - شامل Windows.old. نقاط بازیابی حفظ می‌شوند.' 'STEP'
    $exe = Join-Path $env:windir 'System32\cleanmgr.exe'
    if (-not (Test-Path -LiteralPath $exe)) { Log 'cleanmgr.exe is not installed on this system (Server without Desktop Experience) - skipped.' 'cleanmgr.exe روی این سیستم نصب نیست (سرور بدون Desktop Experience) - رد شد.' 'INFO'; return }
    $vc = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'
    $set = @()
    foreach ($h in $G.CleanmgrHandlers) { if (Test-Path -LiteralPath "$vc\$h") { $set += $h } }
    if ($set.Count -eq 0) { Log 'No cleanmgr handlers found on this Windows version - skipped.' 'هیچ هندلر cleanmgr روی این نسخه ویندوز پیدا نشد - رد شد.' 'INFO'; return }
    Log ("cleanmgr handlers: " + ($set -join ', ')) ("هندلرهای cleanmgr: " + ($set -join ', ')) 'INFO'
    if ($G.Dry) { Log 'Preview: cleanmgr would be run.' 'پیش‌نمایش: cleanmgr اجرا می‌شد.' 'INFO'; return }
    foreach ($h in $set) { try { New-ItemProperty -LiteralPath "$vc\$h" -Name 'StateFlags0777' -Value 2 -PropertyType DWord -Force -ErrorAction Stop | Out-Null } catch {} }
    try {
        $p = Start-Process -FilePath $exe -ArgumentList '/sagerun:777' -PassThru
        if (-not $p.WaitForExit(45 * 60 * 1000)) { Add-Issue 'cleanmgr' 'FAILED' 'cleanmgr did not finish within 45 minutes.' 'cleanmgr در ۴۵ دقیقه تمام نشد.' }
    } catch { Add-Issue 'cleanmgr' 'FAILED' "cleanmgr could not be started: $($_.Exception.Message)" "اجرای cleanmgr ممکن نشد: $($_.Exception.Message)" }
    foreach ($h in $set) { try { Remove-ItemProperty -LiteralPath "$vc\$h" -Name 'StateFlags0777' -ErrorAction Stop } catch {} }
}

# network / credentials - last stage because it may cut the Wi-Fi connection
function Stage-Net {
    if ($G.Sel.S_Creds) {
        Log 'SENSITIVE: deleting saved Windows credentials (Credential Manager)' 'حساس: پاک کردن اعتبارنامه‌های ذخیره‌شده ویندوز (Credential Manager)' 'STEP'
        if ($G.NoNative) { Add-Issue 'CredentialManager' 'SKIPPED' 'Native helper unavailable; credentials of the current account were NOT removed.' 'ابزار native در دسترس نبود؛ اعتبارنامه‌های حساب جاری پاک نشدند.' }
        else {
            $ok = 0; $bad = 0
            foreach ($c in [NativeHelper]::ListCreds()) {
                $ix = $c.IndexOf('|'); $ty = [int]$c.Substring(0, $ix); $tg = $c.Substring($ix + 1)
                if ($G.Dry) { $ok++; continue }
                if ([NativeHelper]::DeleteCred($tg, $ty)) { $ok++ } else { $bad++ }
            }
            Log "Credentials removed: $ok, failed: $bad" "اعتبارنامه‌های پاک‌شده: $ok ، ناموفق: $bad" 'INFO'
            if ($bad -gt 0) { Add-Issue 'CredentialManager' 'FAILED' "$bad credentials could not be removed." "$bad اعتبارنامه پاک نشد." }
        }
    }
    if ($G.Sel.S_Wifi) {
        Log 'SENSITIVE: deleting saved Wi-Fi profiles and network connections' 'حساس: پاک کردن پروفایل‌های Wi-Fi و اتصال‌های شبکه' 'STEP'
        if ($G.Dry) { Log 'Preview: Wi-Fi profiles and mapped drives would be deleted.' 'پیش‌نمایش: پروفایل‌های Wi-Fi و درایوهای مپ‌شده پاک می‌شد.' 'INFO' }
        else {
            & net.exe use * /delete /y 2>&1 | Out-Null
            & netsh.exe wlan delete profile name=* i=* 2>&1 | Out-Null
            Log "netsh wlan finished (exit code $LASTEXITCODE; a non-zero code usually means there is no Wi-Fi adapter)." "netsh wlan پایان یافت (کد خروج $LASTEXITCODE ؛ کد غیرصفر معمولاً یعنی کارت Wi-Fi وجود ندارد)." 'INFO'
        }
    }
}

function Finalize-Pending {
    Log 'Finalizing: items locked by non-critical programs are scheduled for deletion at restart' 'مرحله پایانی: موارد قفل‌شده توسط برنامه‌های غیرحیاتی برای حذف در ریستارت زمان‌بندی می‌شوند' 'STEP'
    if ($G.Dry) { return }
    $dirs = @($G.Pending | Select-Object -Unique | Sort-Object { $_.Length } -Descending)
    foreach ($d in $dirs) {
        if (-not (Test-Path -LiteralPath $d)) { continue }
        if (Test-AncestorOfProtected $d) { continue }
        $blocked = $false
        foreach ($b in $G.Blocked) { if ($b.StartsWith($d, [StringComparison]::OrdinalIgnoreCase)) { $blocked = $true; break } }
        if (-not $blocked) { [void](Schedule-AtReboot $d) }
    }
}

# every attribute we touched must be back to its original value
function Verify-Attributes {
    Log 'Verifying that all file attributes are back to their original values' 'بررسی اینکه تمام attributeهای فایل‌ها به حالت اولیه برگشته‌اند' 'STEP'
    $left = 0
    foreach ($p in @($G.Orig.Keys)) {
        if (Test-Path -LiteralPath $p) { Restore-Attr $p; if ($G.Orig.ContainsKey($p)) { $left++; Add-Issue $p 'FAILED' 'File attributes could not be restored to the original value.' 'برگرداندن attributeهای فایل به مقدار اولیه ممکن نشد.' } }
        else { [void]$G.Orig.Remove($p) }
    }
    Log "Attributes restored on files that could not be deleted: $($G.AttrRestored); unresolved: $left" "attributeهای برگردانده‌شده روی فایل‌هایی که پاک نشدند: $($G.AttrRestored) ؛ حل‌نشده: $left" 'INFO'
}

function Get-FreeGB { try { return [Math]::Round((New-Object IO.DriveInfo $G.Drive).AvailableFreeSpace / 1GB, 2) } catch { return -1 } }

function Get-LeftCount([string]$dir) {
    if (-not (Test-Path -LiteralPath $dir)) { return 0 }
    $n = 0
    foreach ($i in @(Get-ChildItem -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue)) { if (-not (Test-Protected $i.FullName)) { $n++ } }
    return $n
}
# Quick clean: re-scan the main targets so we KNOW what is really gone
function Verify-Quick {
    Log 'Verifying the result: re-scanning the main cleaned folders' 'راستی‌آزمایی نتیجه: بررسی مجدد پوشه‌های اصلی پاکسازی‌شده' 'STEP'
    $targets = @((Join-Path $env:windir 'Temp'), (Join-Path $env:windir 'SoftwareDistribution\Download'), (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportArchive'), (Join-Path $env:windir 'Logs\CBS'))
    foreach ($pf in $G.Sel.Profiles) { $targets += (Join-Path $pf.Path 'AppData\Local\Temp') }
    $sched = @($G.Issues | Where-Object { $_.Status -eq 'SCHEDULED' }).Count
    $total = 0
    foreach ($t in $targets) {
        $c = Get-LeftCount $t
        $total += $c
        if ($c -eq 0) { Log "Clean: $t" "پاک است: $t" 'OK' -NoScreen }
        else { Log "Remaining items in $t : $c" "موارد باقی‌مانده در $t : $c" 'WARN' -NoScreen }
    }
    if ($total -eq 0) { Log 'Verification passed: all main folders are empty.' 'راستی‌آزمایی موفق بود: تمام پوشه‌های اصلی خالی هستند.' 'OK' }
    else { Log "Verification: $total item(s) remain; $sched are scheduled to be deleted by Windows at the next restart." "راستی‌آزمایی: $total مورد باقی مانده؛ $sched مورد برای حذف توسط ویندوز در ریستارت بعدی زمان‌بندی شده است." 'WARN' }
}

# ---------------------------------------------------------------- HTML report
function Enc($s) { return ([string]$s).Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;') }

function Write-HtmlReport {
    $sb = New-Object Text.StringBuilder
    $cnt = @{}
    foreach ($s in 'SKIPPED', 'SCHEDULED', 'FAILED') { $cnt[$s] = @($G.Issues | Where-Object { $_.Status -eq $s }).Count }
    $mb = [Math]::Round($G.S.Bytes / 1MB, 1)
    [void]$sb.AppendLine('<!DOCTYPE html><html><head><meta charset="utf-8"><title>Cleanup Report</title><style>body{font-family:Tahoma,"Segoe UI",Arial,sans-serif;margin:24px}table{border-collapse:collapse;width:100%;margin-bottom:24px}td,th{border:1px solid #bbb;padding:6px;vertical-align:top}th{background:#eee}.fa{direction:rtl;text-align:right}.SKIPPED{background:#fff4d6}.FAILED{background:#fde0e0}.SCHEDULED{background:#e0f0ff}.cr{color:#066;font-size:12px}</style></head><body>')
    [void]$sb.AppendLine('<h2>System Cleanup Report &nbsp;/&nbsp; <span dir="rtl">گزارش پاکسازی سیستم</span></h2>')
    [void]$sb.AppendLine('<p class="cr">Created by Aryan | Developed by Aryan &nbsp;/&nbsp; <span dir="rtl">ساخته‌شده توسط آرین | توسعه‌یافته توسط آرین</span></p>')
    [void]$sb.AppendLine('<table><tr><th>English</th><th>فارسی</th><th>Value</th></tr>')
    $mode = 'Real run / اجرای واقعی'
    if ($G.Dry) { $mode = 'Preview (Dry run) - statuses show what WOULD happen / پیش‌نمایش - وضعیت‌ها نشان می‌دهند چه اتفاقی می‌افتاد' }
    $mm = 'Manual / Advanced'; if ($G.Sel.All) { $mm = 'Clean ALL' }; if ($G.Quick) { $mm = 'Quick clean' }
    $fs = 'n/a'; if ($G.FreeBefore -ge 0 -and $G.FreeAfter -ge 0) { $fs = "$($G.FreeBefore) -> $($G.FreeAfter)" }
    $rp = 'n/a'
    if ($G.RPAfter -ge 0) { $rp = "before: $($G.RPBefore) / after: $($G.RPAfter)  (created by script: $($G.RPCreated))" }
    $rows = @(
        @('Computer', 'کامپیوتر', $env:COMPUTERNAME),
        @('Date', 'تاریخ', (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')),
        @('Mode', 'حالت اجرا', $mode),
        @('Selection', 'نوع انتخاب', $mm),
        @('Files processed', 'فایل‌های پردازش‌شده', $G.S.Files),
        @('Space (MB)', 'حجم (مگابایت)', $mb),
        @('Items NOT changed', 'مواردی که تغییری نکردند', $cnt['SKIPPED']),
        @('Scheduled for deletion at restart', 'زمان‌بندی‌شده برای حذف در ریستارت', $cnt['SCHEDULED']),
        @('Failed', 'ناموفق', $cnt['FAILED']),
        @('Free space on system drive (GB)', 'فضای خالی درایو سیستم (گیگابایت)', $fs),
        @('Restore points', 'نقاط بازیابی', $rp),
        @('Log folder', 'پوشه لاگ', $G.Base)
    )
    foreach ($r in $rows) { [void]$sb.AppendLine(('<tr><td>{0}</td><td class="fa" dir="rtl">{1}</td><td>{2}</td></tr>' -f (Enc $r[0]), (Enc $r[1]), (Enc $r[2]))) }
    [void]$sb.AppendLine('</table>')
    [void]$sb.AppendLine('<h3>Issues &nbsp;/&nbsp; <span dir="rtl">مشکلات و موارد تغییرنیافته</span></h3>')
    if ($G.Issues.Count -eq 0) { [void]$sb.AppendLine('<p>No issues. / <span dir="rtl">هیچ مشکلی ثبت نشد.</span></p>') }
    else {
        [void]$sb.AppendLine('<table><tr><th>Status</th><th>Path</th><th>English</th><th>فارسی</th></tr>')
        foreach ($i in $G.Issues) {
            [void]$sb.AppendLine(('<tr class="{0}"><td>{0}</td><td>{1}</td><td>{2}</td><td class="fa" dir="rtl">{3}</td></tr>' -f $i.Status, (Enc $i.Path), (Enc $i.En), (Enc $i.Fa)))
        }
        [void]$sb.AppendLine('</table>')
    }
    [void]$sb.AppendLine('<hr><p class="cr">Created by Aryan | Developed by Aryan</p>')
    [void]$sb.AppendLine('</body></html>')
    try { [IO.File]::WriteAllText($G.HtmlFile, $sb.ToString(), (New-Object Text.UTF8Encoding($true))) } catch {}
}

# =====================================================================
#  MAIN                                  Created by Aryan | Developed by Aryan
# =====================================================================
function Invoke-Main {
$G.Mode = Select-Mode
$G.Persian = ($G.Mode -ne 'EN')
Clear-Host
Banner 'SYSTEM CLEANUP FOR HANDOVER' 'پاکسازی سیستم برای تحویل به مشتری'
try { $osName = @(Get-WmiObject Win32_OperatingSystem)[0].Caption } catch { $osName = 'Windows' }
Log "Session started on $($env:COMPUTERNAME) ($osName, v$($G.OSVer), PowerShell $($PSVersionTable.PSVersion)) by $($env:USERNAME)" "نشست پاکسازی روی $($env:COMPUTERNAME) ($osName، v$($G.OSVer)، PowerShell $($PSVersionTable.PSVersion)) توسط $($env:USERNAME) شروع شد" 'INFO'
Log "Log folder: $($G.Base)" "پوشه لاگ: $($G.Base)" 'INFO'
if ($LogNote) { Log 'The requested log folder is not writable - logs are saved in C:\CleanupLogs instead.' 'پوشه لاگ درخواستی قابل نوشتن نبود - لاگ‌ها به‌جای آن در C:\CleanupLogs ذخیره می‌شوند.' 'WARN' }
if ($G.NoNative) { Log 'Lock-detection helper could not be loaded; lock reasons will be less detailed.' 'ابزار تشخیص قفل بارگذاری نشد؛ جزئیات دلیل قفل کمتر خواهد بود.' 'WARN' }
if ($G.NoGui) { Log 'Text-only menus are used (no graphical interface).' 'منوهای متنی استفاده می‌شوند (بدون رابط گرافیکی).' 'INFO' }

# ---- 1) is Windows busy?
if (-not (Wait-NotBusy)) { Log 'Cancelled: the system is busy. Nothing was changed.' 'لغو شد: سیستم مشغول است. هیچ تغییری ایجاد نشد.' 'INFO'; exit 2 }

# ---- 2) selection
$profiles = @(Get-Profiles)
if ($profiles.Count -eq 0) { Log 'No user profiles found.' 'هیچ پروفایل کاربری پیدا نشد.' 'WARN' }
$sel = Invoke-Selection $profiles
if (-not $sel) {
    Log 'Cancelled by the user. Nothing was changed.' 'توسط کاربر لغو شد. هیچ تغییری ایجاد نشد.' 'INFO'
    exit 0
}
$G.Sel = $sel
$G.Dry = [bool]$sel.Dry
$G.Quick = [bool]$sel.Quick
$G.Force = $G.Quick      # Quick clean = forced: kill lockers, schedule protected items for deletion at restart

# ---- 3) confirmation (+ list of sensitive options)
if (-not $G.Dry) {
    $en = $TX['confirm'][0]; $fa = $TX['confirm'][1]
    if ($G.Quick) { $en = $TX['confirm_quick'][0]; $fa = $TX['confirm_quick'][1] }
    $sensOn = @($G.SensKeys | Where-Object { $sel[$_] })
    if ($sensOn.Count -gt 0) {
        $en = $en + "`r`n`r`nSENSITIVE options enabled:"
        $fa = $fa + "`r`n`r`nگزینه‌های حساس فعال:"
        foreach ($k in $sensOn) { $en = $en + "`r`n  - " + $TX["cat_$k"][0]; $fa = $fa + "`r`n  - " + $TX["cat_$k"][1] }
    }
    $btOn = @(); foreach ($t in $G.BTypesSens) { $hit = $false; foreach ($b in $G.Browsers) { if ($sel["B_${b}_${t}"]) { $hit = $true } }; if ($hit) { $btOn += $t } }
    if ($btOn.Count -gt 0) {
        if ($sensOn.Count -eq 0) { $en = $en + "`r`n`r`nSENSITIVE options enabled:"; $fa = $fa + "`r`n`r`nگزینه‌های حساس فعال:" }
        foreach ($t in $btOn) { $en = $en + "`r`n  - Browser: " + $TX["bt_$t"][0]; $fa = $fa + "`r`n  - مرورگر: " + $TX["bt_$t"][1] }
    }
    $ans = Show-Msg $en $fa 'YesNo' 'Warning'
    if ($ans -ne 'Yes') {
        Log 'Cancelled by the user at confirmation. Nothing was changed.' 'کاربر در مرحله تأیید لغو کرد. هیچ تغییری ایجاد نشد.' 'INFO'
        exit 0
    }
    # ---- 4) restore point (mandatory reminder, Skip allowed)
    if (-not $G.Quick -and -not (Invoke-RestorePointFlow)) {
        Log 'Cancelled by the user at the restore point step. Nothing was changed.' 'کاربر در مرحله نقطه بازیابی لغو کرد. هیچ تغییری ایجاد نشد.' 'INFO'
        exit 0
    }
}

Banner 'CLEANUP STARTED' 'پاکسازی شروع شد'
if ($G.Dry) { Log 'PREVIEW MODE: nothing will be deleted (files are only probed for locks).' 'حالت پیش‌نمایش: هیچ چیزی پاک نمی‌شود (فایل‌ها فقط از نظر قفل بودن بررسی می‌شوند).' 'WARN' }
$selNames = @(); foreach ($k in $G.SysKeys) { if ($sel[$k]) { $selNames += $k } }
$sensNames = @(); foreach ($k in $G.SensKeys) { if ($sel[$k]) { $sensNames += $k } }
$usrNames = (@($sel.Profiles | ForEach-Object { $_.Name })) -join ', '
Log ('Selected: ' + ($selNames -join ', ') + ' | Sensitive: ' + ($sensNames -join ', ') + ' | Users: ' + $usrNames) ('انتخاب‌شده: ' + ($selNames -join ', ') + ' | حساس: ' + ($sensNames -join ', ') + ' | کاربران: ' + $usrNames) 'INFO'
foreach ($b in $G.Browsers) {
    $t = @($G.BTypes | Where-Object { $sel["B_${b}_$_"] })
    if ($t.Count -gt 0) { Log "Browser $b : $($t -join ', ')" "مرورگر $b : $($t -join ', ')" 'INFO' -NoScreen }
}
Log 'System Restore points / shadow copies are NEVER touched by this script. Permissions (ACL/owner) are never changed.' 'نقاط بازیابی / Shadow Copyها هرگز توسط این اسکریپت دست‌نخورده می‌مانند. پرمیشن‌ها (ACL / Owner) هرگز تغییر نمی‌کنند.' 'INFO'

if (Get-Command Set-PSReadLineOption -ErrorAction SilentlyContinue) { try { Set-PSReadLineOption -HistorySaveStyle SaveNothing } catch {} }

# ---- 5) + 6) force-stop apps/services (system is NOT busy - verified above), then clean, re-sweeping between stages
$G.FreeBefore = Get-FreeGB
$G.Started = $true
Invoke-AppSweep 'start'
if ($G.Quick) {
    # Quick clean: up to two passes; the 2nd pass retries leftovers after another sweep
    for ($pass = 1; $pass -le 2; $pass++) {
        if ($pass -eq 2) {
            if ($G.Dry -or $G.Issues.Count -eq 0) { break }
            Log 'Second pass: retrying the leftovers with force...' 'پاس دوم: تلاش مجدد با زور برای موارد باقی‌مانده...' 'STEP'
            Invoke-AppSweep 'pass 2' -Quiet
            $G.Issues.Clear()
        }
        Stage-System
        foreach ($pf in $sel.Profiles) { Process-Profile $pf }
    }
} else {
    Stage-System
    Invoke-AppSweep 'before user profiles' -Quiet
    foreach ($pf in $sel.Profiles) { Process-Profile $pf }
    Invoke-AppSweep 'before extras' -Quiet
    Stage-Extras
    Invoke-AppSweep 'before cleanmgr' -Quiet
    Stage-Cleanmgr
    Stage-Net
}

# ---- 7) finalize / verify
Finalize-Pending
Verify-Attributes
if ($G.Quick -and -not $G.Dry) { Verify-Quick }
if (-not $G.Dry -and -not $G.IsServer) {
    $G.RPAfter = @(Get-RPList).Count
    if ($G.RPAfter -ge 0) { Log "Restore points present after cleanup: $($G.RPAfter)" "نقاط بازیابی موجود بعد از پاکسازی: $($G.RPAfter)" 'INFO' }
    if ($G.RPBefore -ge 0 -and $G.RPAfter -lt $G.RPBefore) { Add-Issue 'SystemRestore' 'FAILED' "Restore point count decreased ($($G.RPBefore) -> $($G.RPAfter)). Check System Protection." "تعداد نقاط بازیابی کم شده است ($($G.RPBefore) -> $($G.RPAfter)). System Protection را بررسی کنید." }
}
$hiveStuck = $false
if (-not $G.Dry) {
    if (Test-Path -LiteralPath "Registry::HKEY_USERS\$($G.HiveName)") {
        if (-not (Unload-Hive)) { $hiveStuck = $true }
    }
}
if ($hiveStuck) { Log 'A temporary registry hive is still loaded. RESTART IS MANDATORY and must happen before any user logs on.' 'یک هایو موقت رجیستری هنوز لود است. ریستارت اجباری است و باید قبل از ورود هر کاربری انجام شود.' 'ERROR' }
$G.FreeAfter = Get-FreeGB
Write-HtmlReport

# ---- 8) summary
$nSkip  = @($G.Issues | Where-Object { $_.Status -eq 'SKIPPED' }).Count
$nSched = @($G.Issues | Where-Object { $_.Status -eq 'SCHEDULED' }).Count
$nFail  = @($G.Issues | Where-Object { $_.Status -eq 'FAILED' }).Count
$mb = [Math]::Round($G.S.Bytes / 1MB, 1)
Write-Host ''
Banner 'FINISHED' 'پایان کار'
if ($G.Dry) {
    Log "PREVIEW finished. Files found: $($G.S.Files), reclaimable: $mb MB. Nothing was deleted." "پیش‌نمایش پایان یافت. فایل‌های پیدا شده: $($G.S.Files)، حجم قابل آزادسازی: $mb مگابایت. چیزی پاک نشد." 'OK'
} else {
    Log "Finished. Files deleted: $($G.S.Files), space freed: $mb MB." "پایان یافت. فایل‌های پاک‌شده: $($G.S.Files)، حجم آزادشده: $mb مگابایت." 'OK'
}
if ($G.Issues.Count -gt 0) {
    Log "NOT changed: $nSkip | Scheduled for restart: $nSched | Failed: $nFail" "تغییر نکرده: $nSkip | زمان‌بندی برای ریستارت: $nSched | ناموفق: $nFail" 'WARN'
} else {
    Log 'No problems were found.' 'هیچ مشکلی پیدا نشد.' 'OK'
}
if ($G.FreeBefore -ge 0 -and $G.FreeAfter -ge 0) { Log "Free space on $($G.Drive): $($G.FreeBefore) GB -> $($G.FreeAfter) GB (items scheduled for restart will free more)" "فضای خالی $($G.Drive): $($G.FreeBefore) گیگابایت -> $($G.FreeAfter) گیگابایت (موارد زمان‌بندی‌شده برای ریستارت فضای بیشتری آزاد می‌کنند)" 'OK' }
Log "Detailed report: $($G.HtmlFile)" "گزارش کامل: $($G.HtmlFile)" 'INFO'
Log "Log (EN+FA): $($G.LogFile)" "لاگ (فارسی و انگلیسی): $($G.LogFile)" 'INFO'
Show-Credit

# ---- 9) restart
if ($G.Dry) {
    Write-Host ''
    [void](Read-Host 'Press Enter to exit / برای خروج Enter بزنید')
} elseif ($G.Quick) {
    # Quick clean loads no registry hive, so a restart is not mandatory - but it is recommended when items wait for it
    Restore-Services
    if ($nSched -gt 0) {
        $ans = Show-Msg "Quick clean finished. $nSched item(s) are scheduled to be deleted by Windows at the next restart (they are locked now). Restart now?" "پاکسازی سریع پایان یافت. $nSched مورد قفل است و در ریستارت بعدی توسط ویندوز پاک می‌شود. همین حالا ریستارت شود؟" 'YesNo' 'Question'
        if ($ans -eq 'Yes') { & shutdown.exe /r /f /t 20 /c 'System cleanup finished - restarting (Created by Aryan)' 2>&1 | Out-Null }
    } else {
        Log 'No restart is needed. Stopped services were started again.' 'ریستارت لازم نیست. سرویس‌های متوقف‌شده دوباره راه‌اندازی شدند.' 'OK'
        [void](Read-Host 'Press Enter to exit / برای خروج Enter بزنید')
    }
} else {
    # ---- MANDATORY restart (protects user profiles)
    $delay = 30
    if ($G.Issues.Count -gt 0) { $delay = 60 }
    Log "RESTART IS MANDATORY. Restarting in $delay seconds. Do NOT log on again before the restart. (Emergency abort: shutdown /a)" "ریستارت اجباری است. ریستارت تا $delay ثانیه دیگر. قبل از ریستارت وارد سیستم نشوید. (لغو اضطراری: shutdown /a)" 'WARN'
    & shutdown.exe /r /f /t $delay /c 'System cleanup finished - restarting (Created by Aryan)' 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Restore-Services
        Log 'The automatic restart FAILED. Stopped services were started again. RESTART THE COMPUTER MANUALLY NOW.' 'ریستارت خودکار ناموفق بود. سرویس‌های متوقف‌شده دوباره راه‌اندازی شدند. همین حالا سیستم را دستی ریستارت کنید.' 'ERROR'
        [void](Read-Host 'Press Enter / Enter بزنید')
    } else {
        Start-Sleep -Seconds ($delay + 60)
    }
}
}

# ---- run, with a safety net: any unexpected error is reported; exit codes tell the launcher what happened
try { Invoke-Main }
catch {
    $m = $_.Exception.Message
    try { Log "Unexpected error: $m" "خطای غیرمنتظره: $m" 'ERROR' } catch {}
    try { Restore-Services } catch {}
    if ($G.Started) {
        Write-Host ''
        Write-Host '  An unexpected error stopped the cleanup. Check the log: ' $G.LogFile -ForegroundColor Red
        [void](Read-Host '  Press Enter / Enter بزنید')
        exit 4
    }
    exit 1      # nothing was changed yet -> the launcher switches to the basic Command Prompt mode
}
exit 0

# ---- Persian texts for the Command Prompt mode (comment lines; read by findstr) ----
#FA|B01|حالت پایه (Command Prompt) - امکان استفاده از PowerShell نبود. در اینجا فقط پاکسازی سریع در دسترس است.
#FA|B02|در حال بررسی اینکه ویندوز مشغول نصب یا به‌روزرسانی نباشد...
#FA|B03|سیستم مشغول است - پاکسازی قابل شروع نیست: نصب یا به‌روزرسانی در حال انجام است یا ریستارت معلق است.
#FA|B04|ابتدا نصب یا به‌روزرسانی را کامل کنید، سیستم را ریستارت کنید و سپس اسکریپت را دوباره اجرا کنید.
#FA|B05|پاکسازی سریع مرورگرها، آپدیترها و Store را به‌اجبار متوقف می‌کند، سپس فایل‌های موقت، کش‌ها و لاگ‌های قدیمی را پاک می‌کند. اکانت‌های آنلاین دست‌نخورده می‌مانند.
#FA|B06|لغو شد. هیچ تغییری ایجاد نشد.
#FA|B07|در حال توقف اجباری برنامه‌ها و سرویس‌ها...
#FA|B08|در حال پاکسازی پوشه‌های سیستم...
#FA|B09|در حال پاکسازی پروفایل‌های کاربران...
#FA|B10|پایان کار. موارد قفل‌شده توسط ویندوز تا ریستارت بعدی ممکن است باقی بمانند.
#FA|B11|ریستارت توصیه می‌شود تا سرویس‌های متوقف‌شده دوباره راه‌اندازی شوند و موارد قفل‌شده پاک شوند.
#FA|B99|ساخته‌شده توسط آرین  /  توسعه‌یافته توسط آرین
