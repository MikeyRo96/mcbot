@echo off
setlocal EnableExtensions
title Oprire PC
cd /d "%~dp0"
set "BATSELF=%~f0"

rem ==================================================================
rem  VERIFICARE DREPTURI DE ADMINISTRATOR
rem  "fltmc" nu depinde de serviciul Server. "net session" da, iar pe
rem  unele calculatoare esueaza CHIAR si cand esti administrator, iar
rem  atunci vechiul script se relansa la nesfarsit cu fereastra UAC.
rem ==================================================================
fltmc >nul 2>&1
if not errorlevel 1 goto ADMIN_OK
if "%~1"=="ELEV" goto FARA_ADMIN
powershell -NoProfile -Command "try { Start-Process -FilePath $env:BATSELF -ArgumentList 'ELEV' -Verb RunAs -ErrorAction Stop } catch { exit 1 }" >nul 2>&1
if errorlevel 1 goto FARA_ADMIN
exit /b 0

:FARA_ADMIN
echo.
echo   NU am putut obtine drepturi de administrator.
echo   Fa click dreapta pe fisier si alege "Run as administrator".
echo.
pause
exit /b 1

:ADMIN_OK
set "DIRT=%LOCALAPPDATA%\OprireNou"
set "SCRIPT=%DIRT%\oprire.ps1"
set "LOGF=%DIRT%\oprire.log"
set "SCRIPT_OUT=%SCRIPT%"
if not exist "%DIRT%" mkdir "%DIRT%" >nul 2>&1
rem  Daca task-ul NU exista, la prima deschidere instalam singur (fara taste).
set "PRIMA_DATA=0"
schtasks /query /tn "OprirePC-Nou" >nul 2>&1
if errorlevel 1 set "PRIMA_DATA=1"

:MENIU
cls
call :SCRIE
set "SCR_OK=%ERRORLEVEL%"
echo.
echo  ================================================================
echo    OPRIRE PC  -  la 02:00 noaptea, la 2 ore sau la 30 min
echo  ================================================================
echo.
if "%SCR_OK%"=="0" goto MENIU_STARE
echo     STARE: nu am putut pregati scriptul (vezi mai jos)
echo.
goto MENIU_OPT

:MENIU_STARE
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t = Get-ScheduledTask -TaskName 'OprirePC-Nou' -TaskPath '\' -ErrorAction SilentlyContinue; if ($t) { if ($t.State -eq 'Running') { Write-Host '     STARE: INSTALAT (acum verifica)' -ForegroundColor Green } else { Write-Host '     STARE: INSTALAT SI PORNIT' -ForegroundColor Green } } else { Write-Host '     STARE: NU este instalat' -ForegroundColor Yellow }" 2>nul
echo.
if not "%PRIMA_DATA%"=="1" goto MENIU_OPT
if "%AUTO_INCERCAT%"=="1" goto MENIU_OPT
set "AUTO_INCERCAT=1"
goto PRIMA_DATA

:MENIU_OPT
echo    1 . INSTALEAZA          (o data, apoi uita de el)
echo    2 . TESTEAZA            (ce ar face ACUM, fara sa opreasca)
echo    3 . VEZI STAREA         (detaliat, 20-30 secunde)
echo    4 . OPRESTE ACUM        (manuale, cu buton de anulare)
echo    5 . ANULEAZA            (opreste orice numaratoare pornita)
echo    6 . DEZINSTALEAZA       (nu mai opreste nimic)
echo    7 . AJUTOR              (explica exact ce face)
echo    8 . IES
echo.
echo  ================================================================
echo    Calculatorul se OPRESTE in 3 situatii:
echo      1. la ora 02:00 noaptea - daca nu esti la el si nu ruleaza un film
echo      2. dupa 2 ore fara sa atingi nimic - sau 3 ore daca ruleaza un film
echo      3. dupa 30 min fara sa atingi nimic - daca nu ruleaza nimic
echo    Nu te intrerupe din film si nici din treaba. Inainte sa opreasca
echo    apare o fereastra de 45 secunde, cu sunet si buton ANULEAZA.
echo    Somnul Windows il OPRESC: calculatorul se opreste DE TOT, nu adoarme.
echo    Daca monitoarele nu se sting niciodata, le sting dupa 10 min fara tine.
echo  ================================================================
echo.
choice /c 12345678 /n /m "   Alege [1-8]: "
set "ALEGERE=%ERRORLEVEL%"
if "%ALEGERE%"=="8" exit /b 0

if "%ALEGERE%"=="1" goto INSTALARE
if "%ALEGERE%"=="2" goto TEST
if "%ALEGERE%"=="3" goto STARE
if "%ALEGERE%"=="4" goto OPRESTE
if "%ALEGERE%"=="5" goto ANULEAZA
if "%ALEGERE%"=="6" goto DEZINSTALARE
if "%ALEGERE%"=="7" goto AJUTOR
goto MENIU

rem ==================================================================
rem  SCRIE - scoate partea de PowerShell din acest fisier si o pune in
rem  oprire.ps1. Se face inainte de FIECARE comanda, ca scriptul sa
rem  fie mereu cel mai nou (cel vechi era scris o singura data si apoi
rem  era STERS de catre instalare - de asta nu se oprea niciodata).
rem ==================================================================
:SCRIE
if not exist "%SCRIPT%" goto SCRIE_FA
findstr /c:"cfgVersiune = 'v27'" "%SCRIPT%" >nul 2>&1
if not errorlevel 1 exit /b 0
:SCRIE_FA
if exist "%SCRIPT%" del /f /q "%SCRIPT%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p = $env:BATSELF; $s = Get-Content -Raw -LiteralPath $p; $m = ('#' + 'PS1' + '#'); $i = $s.IndexOf($m); if ($i -lt 0) { exit 1 }; Set-Content -LiteralPath $env:SCRIPT_OUT -Value $s.Substring($i + $m.Length) -Encoding ASCII -NoNewline; exit 0" >nul 2>&1
if errorlevel 1 exit /b 1
if not exist "%SCRIPT%" exit /b 1
findstr /b /c:"param(" "%SCRIPT%" >nul 2>&1
if errorlevel 1 exit /b 1
exit /b 0

:PRIMA_DATA
echo    Prima data cand il deschizi: il INSTALEZ singur (dureaza aprox. 1 minut).
echo    Calculatorul se opreste singur la 02:00 noaptea, dupa 2 ore fara tine
echo    (3 ore daca ruleaza un film) sau dupa 30 min fara tine daca nu ruleaza nimic.
echo    Inainte sa opreasca apare o fereastra de 45 secunde cu buton ANULEAZA.
echo.
choice /c AI /n /t 8 /d I /m "    Instalez automat peste 8 secunde.   [I] instaleaza acum   [A] anuleaza si deschide meniul:  "
if errorlevel 2 goto MENIU
goto INSTALARE

:INSTALARE
cls
if not "%SCR_OK%"=="0" goto ESEC
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Install
set "RC=%ERRORLEVEL%"
echo.
if not "%RC%"=="0" echo    Instalarea NU s-a terminat. Motivul e in jurnal:
if not "%RC%"=="0" echo      %LOGF%
if not "%RC%"=="0" echo.
pause
goto MENIU

:TEST
cls
if not "%SCR_OK%"=="0" goto ESEC
echo    Verific acum, dureaza 20-30 secunde...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Test
echo.
pause
goto MENIU

:STARE
cls
if not "%SCR_OK%"=="0" goto ESEC
echo    Verific acum, dureaza 20-30 secunde...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Status
echo.
pause
goto MENIU

:OPRESTE
cls
if not "%SCR_OK%"=="0" goto ESEC
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -OpresteAcum
echo.
pause
goto MENIU

:ANULEAZA
cls
if not "%SCR_OK%"=="0" goto ESEC
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Anuleaza
echo.
pause
goto MENIU

:DEZINSTALARE
cls
if not "%SCR_OK%"=="0" goto ESEC
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Uninstall
echo.
pause
goto MENIU

:AJUTOR
cls
if not "%SCR_OK%"=="0" goto ESEC
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Ajutor
echo.
pause
goto MENIU

:ESEC
echo.
echo   NU am putut pregati scriptul in %DIRT%
echo  incearca sa rulezi fisierul de pe desktop, nu dintr-o arhiva zip.
echo.
pause
goto MENIU

exit /b 0
#PS1#
param(
    [switch]$Install,
    [switch]$Uninstall,
    [switch]$Status,
    [switch]$Ajutor,
    [switch]$OpresteAcum,
    [switch]$Anuleaza,
    [switch]$Run,
    [switch]$Test
)

$cfgVersiune = 'v27'

# ================= setari - le poti schimba aici =================
$cfgTask       = 'OprirePC-Nou'
$cfgIdleMin    = 30      # dupa cate minute fara tine incepe sa verifice
$cfgMaxOre     = 2       # regula dura: dupa atatea ore opreste orice ar rula
$cfgAvertizare = 45      # secunde de fereastra cu buton ANULEAZA inainte de oprire
$cfgSunetPrag  = 0.008   # pragul de sunet (0..1)
$cfgNetMinMB   = 2.5     # MB primiti in 5 secunde = "descarca"
$cfgCpuPrag    = 35      # procent din TOATE nucleele
$cfgOraOprire  = '02:00' # ora fixa: la ora asta se opreste, indiferent ce ruleaza
$cfgFereastra  = 60      # minute de ragaz, daca PC-ul era stins/adormit exact la ora aia
$cfgMaxOreFilm = 3       # regula 2 cand ruleaza un FILM. 3 ore = orice film, chiar si cele lungi
$cfgOraIdleMin = 10      # regula 1: daca ai atins calculatorul in ultimele atatea minute, esti acolo
$cfgAtingeSomn = $true   # OPRESC somnul Windows pe alimentare (AC), ca sa opresc PC-ul DE TOT, nu sa adoarma
                         # (daca Windows adoarme la 30 min, adoarme inainte sa apuc eu sa opresc)
                         # pune $false daca NU vrei sa ating setarea de somn
$cfgMonitorMin = 10      # dupa atatea minute fara tine se sting monitoarele
$cfgAtingeMonitor = $true # pune $false daca NU vrei sa modific setarea monitoarelor

$cfgDir    = Join-Path $env:LOCALAPPDATA 'OprireNou'
$cfgPs1    = Join-Path $cfgDir 'oprire.ps1'
$cfgVbs    = Join-Path $cfgDir 'ruleaza-tacut.vbs'
$cfgLog    = Join-Path $cfgDir 'oprire.log'
$cfgMarcaj = Join-Path $cfgDir '.numaratoare'
$cfgMarcajOra = Join-Path $cfgDir '.ora-fixa'
$cfgSomnBak  = Join-Path $cfgDir 'somn-anterior.txt'   # cat era somnul inainte de mine; il pun la loc la dezinstalare

New-Item -ItemType Directory -Force -Path $cfgDir | Out-Null

function ScrieLog([string]$txtMesaj) {
    try {
        Add-Content -LiteralPath $cfgLog -Encoding UTF8 -Value (
            "{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $txtMesaj)
        $f = Get-Item -LiteralPath $cfgLog -ErrorAction SilentlyContinue
        if ($f -and $f.Length -gt 262144) {
            $keep = @(Get-Content -LiteralPath $cfgLog -Tail 1500 -ErrorAction SilentlyContinue)
            Set-Content -LiteralPath $cfgLog -Value $keep -Encoding UTF8
        }
    } catch { }
}

function Zice([string]$m)  { Write-Host $m }
function Bine([string]$m)  { Write-Host $m -ForegroundColor Green }
function Pas([string]$m)   { Write-Host ('        ' + $m) }
function Rauf([string]$m)  { Write-Host ('        ' + $m) -ForegroundColor Red }

# ============================================================ sesiune interactiva
# GetLastInputInfo functioneaza CORECT doar in sesiunea in care esti tu.
# In sesiunea 0 (servicii) intoarce 0 => "ai atins acum", sau timpul de la
# pornire => "esti plecat de cand s-a aprins PC-ul" = OPRIRE LA 2 MINUTE DUPA
# BOOT. De asta verific sesiunea inainte sa cred ceva.
$script:sesiuneOk = $false
try {
    $script:sid = [System.Diagnostics.Process]::GetCurrentProcess().SessionId
    $script:sesiuneOk = ($script:sid -gt 0)
    $exp = @(Get-Process -Name explorer -ErrorAction SilentlyContinue)
    if ($exp.Count -gt 0 -and $exp[0].SessionId -ne $script:sid) { $script:sesiuneOk = $false }
} catch { $script:sesiuneOk = $false }

# ============================================================ senzor 1: mouse/tastatura
$script:senzorOk = $false
try {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class IdleProbe {
    [StructLayout(LayoutKind.Sequential)]
    private struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
    [DllImport("user32.dll")]
    private static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);
    public static double Seconds() {
        LASTINPUTINFO li = new LASTINPUTINFO();
        li.cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO));
        if (!GetLastInputInfo(ref li)) return -1;
        uint now = unchecked((uint)Environment.TickCount);
        return ((uint)(now - li.dwTime)) / 1000.0;
    }
}
"@ -ErrorAction Stop
    $script:senzorOk = $true
} catch {
    $script:senzorOk = $false
}

function TestIdlePlauzibil([double]$sec) {
    # Inactivitatea nu poate fi mai mare decat timpul de la pornire.
    # Daca e, valoarea e gunoi (sesiune gresita) => nu opri.
    try {
        $boot = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime
        if (-not $boot) { return $true }
        $up = ((Get-Date) - $boot).TotalSeconds
        return ($sec -le ($up + 300))
    } catch { return $true }
}

function CalcInactivSec {
    # -1 = nu stiu => nu opri niciodata (siguranta)
    if (-not $script:senzorOk) { return -1 }
    if (-not $script:sesiuneOk) { return -1 }
    try {
        $s = [double][IdleProbe]::Seconds()
        if ($s -lt 0) { return -1 }
        return $s
    } catch { return -1 }
}

# ============================================================ senzor 2: se aude ceva
$script:audioOk = $false
try {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

public static class AudioProbe {
    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")]
    private class MMDeviceEnumeratorComObject { }

    [Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IMMDeviceEnumerator {
        [PreserveSig] int EnumAudioEndpoints(int dataFlow, int dwStateMask, out IntPtr ppDevices);
        [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice ppEndpoint);
        [PreserveSig] int GetDevice([MarshalAs(UnmanagedType.LPWStr)] string pwstrId, out IMMDevice ppDevice);
        [PreserveSig] int RegisterEndpointNotificationCallback(IntPtr pClient);
        [PreserveSig] int UnregisterEndpointNotificationCallback(IntPtr pClient);
    }

    [Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IMMDevice {
        [PreserveSig] int Activate(ref Guid iid, int dwClsCtx, IntPtr pActivationParams,
                                   [MarshalAs(UnmanagedType.IUnknown)] out object ppInterface);
        [PreserveSig] int OpenPropertyStore(int stgmAccess, out IntPtr ppProperties);
        [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string ppstrId);
        [PreserveSig] int GetState(out int pdwState);
    }

    [Guid("C02216F6-8C67-4B5B-9D00-D008E73E0064"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    private interface IAudioMeterInformation {
        [PreserveSig] int GetPeakValue(out float pfPeak);
        [PreserveSig] int GetMeteringChannelCount(out int pnChannelCount);
        [PreserveSig] int GetChannelsPeakValues(int u32ChannelCount, [Out] float[] afPeakValues);
        [PreserveSig] int QueryHardwareSupport(out int pdwHardwareSupportMask);
    }

    public static float Peak() {
        try {
            IMMDeviceEnumerator en = (IMMDeviceEnumerator)(new MMDeviceEnumeratorComObject());
            IMMDevice dev;
            if (en.GetDefaultAudioEndpoint(0, 1, out dev) != 0) return -1f;
            Guid iid = typeof(IAudioMeterInformation).GUID;
            object obj;
            if (dev.Activate(ref iid, 0x17, IntPtr.Zero, out obj) != 0) return -1f;
            IAudioMeterInformation meter = (IAudioMeterInformation)obj;
            float peak;
            if (meter.GetPeakValue(out peak) != 0) return -1f;
            return peak;
        } catch { return -1f; }
    }
}
"@ -ErrorAction Stop
    $script:audioOk = $script:sesiuneOk -and (([float][AudioProbe]::Peak()) -ge 0)
} catch {
    $script:audioOk = $false
}

function CalcSunet {
    if (-not $script:audioOk) { return $null }
    try {
        for ($k = 1; $k -le 2; $k++) {
            $peak = [float][AudioProbe]::Peak()
            if ($peak -ge $cfgSunetPrag) { return ('se aude sunet ({0:N3})' -f $peak) }
            if ($k -lt 2) { Start-Sleep -Seconds 2 }
        }
    } catch { }
    return $null
}

# ============================================================ ce se reda
$procReda = @('vlc','mpv','potplayer','potplayermini64','mpc-hc','mpc-hc64','mpc-be','mpc-be64',
              'wmplayer','kmplayer','gom','gom64','spotify','tidal','musicbee','foobar2000',
              'aimp','winamp','netease','qiyi')

function GetSesiuniMedia {
    # Ce aplicatii spun Windows-ului ca redau acum (WinRT / GSMTC).
    # Stare: 4 = reda, 5 = pe pauza.  Tip: 1 = muzica, 2 = video/film.
    # Pozitia e in secunde si ne spune daca filmul chiar avanseaza.
    $rez = @()
    try {
        $tip = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
        Add-Type -AssemblyName System.Runtime.WindowsRuntime -ErrorAction SilentlyContinue
        $metoda = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
            $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
            $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
        if (-not $metoda) { return @() }
        $t = $metoda.MakeGenericMethod($tip).Invoke($null, @($tip::RequestAsync()))
        if (-not $t.Wait(4000)) { return @() }
        $mgr = $t.Result
        if ($null -eq $mgr) { return @() }
        foreach ($ses in $mgr.GetSessions()) {
            $app = ''
            try { $app = [string]$ses.SourceAppUserModelId } catch { }
            $stare = -1
            $tipM = 0
            $poz = -1.0
            try {
                $pi = $ses.GetPlaybackInfo()
                $stare = [int]$pi.PlaybackStatus
                $tipM = [int]$pi.PlaybackType
            } catch { }
            try { $poz = [double]$ses.GetTimelineProperties().Position.TotalSeconds } catch { }
            $rez += [pscustomobject]@{ App = $app; Stare = $stare; Tip = $tipM; Poz = $poz }
        }
    } catch { }
    return $rez
}

function CalcSeReda {
    try {
        foreach ($n in $procReda) {
            if (@(Get-Process -Name $n -ErrorAction SilentlyContinue).Count -gt 0) { return ('program: ' + $n) }
        }
    } catch { }
    try {
        foreach ($sm in @(GetSesiuniMedia)) {
            if ($sm.Stare -eq 4) { return ('se reda: ' + $sm.App) }
        }
    } catch { }
    return $null
}

function Test-EsteBrowser([string]$app) {
    # YouTube, Netflix, Prime Video etc. ruleaza in browser.
    # Recunosc browserul dupa numele cu care se anunta la Windows.
    foreach ($b in @('chrome','edge','firefox','brave','opera','vivaldi','chromium','yandex')) {
        if ($app -like ('*' + $b + '*')) { return $true }
    }
    return $false
}

function CalcVideoActiv {
    # Intoarce un text DOAR daca un FILM ruleaza chiar acum:
    # YouTube / Netflix / Prime Video (in browser), VLC, mpv, PotPlayer etc.
    # Muzica dintr-o aplicatie dedicata (Spotify, Winamp, foobar) NU intra aici.
    #
    # Cum il gasesc: Windows primeste de la fiecare aplicatie ce reda trei
    # lucruri - CA reda, CE FEL de media e (muzica / video) si LA CE MINUT e.
    # E film daca: tipul e "video", SAU e in browser si nu e declarat "muzica".
    # In browser nu pot sa stiu ce e pe ecran, asa ca sunt prevazator: orice
    # reda in browser si nu spune clar ca e muzica, il tratez ca film.
    $cand = @()
    try {
        $cand = @(GetSesiuniMedia | Where-Object {
            $_.Stare -eq 4 -and ($_.Tip -eq 2 -or ($_.Tip -ne 1 -and (Test-EsteBrowser $_.App)))
        })
    } catch { }

    if ($cand.Count -gt 0) {
        # Incerc sa confirm ca pozitia chiar avanseaza (adica nu e pe pauza).
        # Daca aplicatia nu raporteaza pozitia, ii cred pe cuvant ca reda -
        # e mai bine sa nu-ti tai filmul decat sa economisesc 2 ore de curent.
        $probe = @($cand | Where-Object { $_.Poz -ge 0 })
        if ($probe.Count -gt 0) {
            Start-Sleep -Seconds 2
            try {
                $dupa = @(GetSesiuniMedia)
                foreach ($v in $probe) {
                    foreach ($w in @($dupa | Where-Object { $_.App -eq $v.App -and $_.Stare -eq 4 })) {
                        if ($w.Poz -gt $v.Poz) { return ('film: ' + $v.App) }
                    }
                }
            } catch { }
        }
        return ('film: ' + $cand[0].App)
    }

    # Playere video clasice (VLC, mpv, PotPlayer): daca sunt deschise si se aude
    # ceva, e film. Si aici sunt prevazator - nu opresc in mijlocul unui film.
    try {
        foreach ($n in $procVideoPlayer) {
            if (@(Get-Process -Name $n -ErrorAction SilentlyContinue).Count -gt 0) {
                if (-not $script:audioOk) { return ('film: ' + $n) }
                if ([float][AudioProbe]::Peak() -ge $cfgSunetPrag) { return ('film: ' + $n) }
            }
        }
    } catch { }
    return $null
}

# ============================================================ ce munceste
function CalcProcentProces([string[]]$listaNume) {
    # procent din TOATE nucleele. Varianta veche inmultia cu 100 direct,
    # deci arata de 8 ori mai mult pe un procesor cu 8 nuclee.
    try {
        $nuclee = [Environment]::ProcessorCount
        if ($nuclee -lt 1) { $nuclee = 1 }
        $p1 = 0.0
        $gasit = $false
        foreach ($n in $listaNume) {
            foreach ($x in @(Get-Process -Name $n -ErrorAction SilentlyContinue)) {
                $gasit = $true
                try { $p1 += $x.TotalProcessorTime.TotalSeconds } catch { }
            }
        }
        if (-not $gasit) { return 0 }
        Start-Sleep -Seconds 1
        $p2 = 0.0
        foreach ($n in $listaNume) {
            foreach ($x in @(Get-Process -Name $n -ErrorAction SilentlyContinue)) {
                try { $p2 += $x.TotalProcessorTime.TotalSeconds } catch { }
            }
        }
        $d = $p2 - $p1
        if ($d -lt 0) { return 0 }
        return [math]::Round(($d * 100) / $nuclee, 1)
    } catch { return 0 }
}

$procGreu = @('ffmpeg','ffprobe','handbrake','handbrakecli','makemkv','obs64','obs32',
              'blender','davinci resolve','adobe premiere pro','afterfx','photoshop',
              'illustrator','mediaencoder','audacity','reaper','studio one','cubase',
              'ableton live','unrealeditor','unity','x264','x265','7z','7za','winrar')

function CalcOcupat {
    try {
        foreach ($n in $procGreu) {
            if (@(Get-Process -Name $n -ErrorAction SilentlyContinue).Count -gt 0) { return ('program: ' + $n) }
        }
    } catch { }
    $p = CalcProcentProces @('python','pythonw','py','python3')
    if ($p -ge 15) { return ('python ruleaza (' + $p + ' la suta)') }
    $p = CalcProcentProces @('msbuild','dotnet','cargo','rustc','javac','gradle','mvn','node','cl','gcc','clang','make','ninja','go')
    if ($p -ge 20) { return ('build ruleaza (' + $p + ' la suta)') }
    try {
        $c1 = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction SilentlyContinue).PercentProcessorTime
        if ($null -ne $c1 -and $c1 -ge $cfgCpuPrag) {
            Start-Sleep -Seconds 4
            $c2 = (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -ErrorAction SilentlyContinue).PercentProcessorTime
            if ($null -ne $c2 -and $c2 -ge $cfgCpuPrag) { return ('procesorul e ocupat (' + $c2 + ' la suta)') }
        }
    } catch { }
    return $null
}

# ============================================================ descarca ceva
$procVideoPlayer = @('vlc','mpv','potplayer','potplayermini64','mpc-hc','mpc-hc64',
                     'mpc-be','mpc-be64','wmplayer','kmplayer','gom','gom64')

$procDown = @('qbittorrent','utorrent','bittorrent','transmission','jdownloader',
              'aria2c','idman','fdm','megalib','steam')

function CalcDescarca {
    try {
        $n1 = (Get-NetAdapterStatistics -ErrorAction SilentlyContinue | Measure-Object -Property ReceivedBytes -Sum).Sum
        Start-Sleep -Seconds 5
        $n2 = (Get-NetAdapterStatistics -ErrorAction SilentlyContinue | Measure-Object -Property ReceivedBytes -Sum).Sum
        if ($null -ne $n1 -and $null -ne $n2 -and $n2 -gt $n1) {
            $mb = ($n2 - $n1) / 1048576
            if ($mb -ge $cfgNetMinMB) { return ('descarca (' + [math]::Round($mb / 5, 1) + ' MB/s)') }
            foreach ($n in $procDown) {
                if (@(Get-Process -Name $n -ErrorAction SilentlyContinue).Count -gt 0) {
                    if ($mb -ge 0.3) { return ('descarca: ' + $n) }
                }
            }
        }
    } catch { }
    return $null
}

# ============================================================ fereastra de avertizare
# Inainte sa opreasca, arata o fereastra cu numaratoare si buton ANULEAZA.
# Daca nu se poate afisa (sesiune blocata), asteapta la fel si opreste.
function Show-Avertisment {
    param([string]$mesaj, [int]$secunde)
    $script:avAnulat = $false
    $script:avRamas = [double]$secunde
    $script:avMesaj = [string]$mesaj
    $script:avTotal = [int]$secunde
    $arata = $true
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
    } catch { $arata = $false }
    $script:avTick = 0
    # sunet, ca sa auzi fereastra si daca te uiti in alt monitor
    try { [System.Media.SystemSounds]::Exclamation.Play() } catch { }

    if (-not $arata) {
        # fara fereastra: asteapta si anuleaza daca ai atins ceva
        $t0 = Get-Date
        while (((Get-Date) - $t0).TotalSeconds -lt $secunde) {
            Start-Sleep -Milliseconds 500
            $script:avTick = $script:avTick + 1
            if ($script:avTick % 10 -eq 0) { try { [System.Media.SystemSounds]::Exclamation.Play() } catch { } }
            $a = CalcInactivSec
            if ($a -ge 0 -and $a -lt 1.0) { return $true }
        }
        return $false
    }

    try {
        $script:frm = New-Object System.Windows.Forms.Form
        $script:frm.Text = 'Oprire PC'
        $script:frm.Size = New-Object System.Drawing.Size -ArgumentList 460, 210
        $script:frm.StartPosition = 'CenterScreen'
        $script:frm.TopMost = $true
        $script:frm.FormBorderStyle = 'FixedDialog'
        $script:frm.MaximizeBox = $false
        $script:frm.MinimizeBox = $false
        $script:frm.ShowInTaskbar = $true

        $script:lbl = New-Object System.Windows.Forms.Label
        $script:lbl.Text = ('Calculatorul se va OPRI in ' + $secunde + ' secunde.') + "`r`n`r`n" + $script:avMesaj + "`r`n`r`nMuta mouse-ul sau apasa ANULEAZA ca sa renunt."
        $script:lbl.Size = New-Object System.Drawing.Size -ArgumentList 420, 100
        $script:lbl.Location = New-Object System.Drawing.Point -ArgumentList 15, 15

        $script:btn = New-Object System.Windows.Forms.Button
        $script:btn.Text = 'ANULEAZA'
        $script:btn.Size = New-Object System.Drawing.Size -ArgumentList 140, 34
        $script:btn.Location = New-Object System.Drawing.Point -ArgumentList 155, 120

        $script:tmr = New-Object System.Windows.Forms.Timer
        $script:tmr.Interval = 500
        $script:avExpirat = $false
        $script:tmr.Add_Tick({
            try {
                $script:avRamas = $script:avRamas - 0.5
                $script:avTick = $script:avTick + 1
                if ($script:avTick % 10 -eq 0) { try { [System.Media.SystemSounds]::Exclamation.Play() } catch { } }
                if ($script:avRamas -le 0) { $script:avExpirat = $true; $script:tmr.Stop(); $script:frm.Close(); return }
                $a = CalcInactivSec
                if ($a -ge 0 -and $a -lt 1.0) { $script:avAnulat = $true; $script:tmr.Stop(); $script:frm.Close(); return }
                $script:lbl.Text = ('Calculatorul se va OPRI in ' + [int][math]::Ceiling($script:avRamas) + ' secunde.') + "`r`n`r`n" + $script:avMesaj + "`r`n`r`nMuta mouse-ul sau apasa ANULEAZA ca sa renunt."
            } catch { }
        })
        $script:btn.Add_Click({ $script:avAnulat = $true; $script:tmr.Stop(); $script:frm.Close() })
        # daca inchizi fereastra cu X, inseamna ca esti acolo => anulez
        $script:frm.Add_FormClosing({ if (-not $script:avExpirat) { $script:avAnulat = $true } })

        $script:frm.Controls.Add($script:lbl)
        $script:frm.Controls.Add($script:btn)
        $script:frm.Add_Shown({ $script:frm.Activate(); $script:tmr.Start() })
        [void]$script:frm.ShowDialog()
        try { $script:tmr.Stop() } catch { }
    } catch {
        # fereastra nu a mers: nu blochez oprirea, dar las ragazul sa treaca
        Start-Sleep -Seconds 2
        return $false
    }
    return $script:avAnulat
}

function OpresteAcum([string]$motiv, [int]$secundeAvertisment) {
    ScrieLog ('OPRIRE: ' + $motiv)
    New-Item -ItemType File -Path $cfgMarcaj -Force | Out-Null
    if ($secundeAvertisment -gt 0) {
        $anulat = Show-Avertisment -mesaj $motiv -secunde $secundeAvertisment
        if ($anulat) {
            & shutdown.exe /a 2>&1 | Out-Null
            Remove-Item -LiteralPath $cfgMarcaj -Force -ErrorAction SilentlyContinue
            ScrieLog 'anulat: ai atins calculatorul sau ai apasat ANULEAZA'
            return $false
        }
    }
    # intai bland (aplicatiile isi pot salva), apoi fortat
    & shutdown.exe /s /t 0 2>&1 | Out-Null
    Start-Sleep -Seconds 45
    if (Test-Path -LiteralPath $cfgMarcaj) {
        ScrieLog 'aplicatiile au blocat inchiderea -> fortez'
        & shutdown.exe /s /f /t 0 2>&1 | Out-Null
    }
    return $true
}

$guidSomn    = '29f6c1db-86da-48c5-9fdb-f2b67b1f44da'   # "Sleep after"
$guidMonitor = '3c0bc021-c8a8-4e07-a973-6b14cbcb2b7e'   # "Turn off display after"

function GetSetarePutere([string]$guid) {
    # Citesc o setare de alimentare direct din WMI, in secunde (-1 = nu stiu).
    # Independent de limba Windowsului: vechiul regex cautat "AC", iar pe
    # Windows in romana scrie "CA", deci nu gasea nimic.
    try {
        $cs = @(Get-CimInstance -Namespace 'root/cimv2/power' -ClassName Win32_PowerSettingDataIndex -ErrorAction Stop |
                Where-Object { $_.InstanceID -like ('*\AC\' + $guid + '*') })
        if ($cs.Count -gt 0) { return [int][double]$cs[0].SettingIndexValue }
    } catch { }
    return -1
}

function GetSomnMin {
    # La cate minute adoarme Windows-ul singur (0 = niciodata = PC treaz 24/7).
    $v = GetSetarePutere $guidSomn
    if ($v -ge 0) { return [int]($v / 60) }
    try {
        $raw = (& powercfg.exe /query SCHEME_CURRENT SUB_SLEEP STANDBYIDLE 2>$null) -join ' '
        $vals = [regex]::Matches($raw, '0x([0-9a-fA-F]{8})')
        if ($vals.Count -ge 4) { return [int]([Convert]::ToInt32($vals[3].Groups[1].Value, 16) / 60) }
    } catch { }
    return -1
}

function GetMonitorMin {
    # La cate minute se sting monitoarele singure (0 = niciodata).
    $v = GetSetarePutere $guidMonitor
    if ($v -lt 0) { return -1 }
    return [int]($v / 60)
}

# ============================================================ mod de test
if ($Test) {
    Zice ''
    Zice '   TEST - ce citesc senzorii ACUM (nu opreste nimic)'
    Zice '   Dureaza 20-30 secunde, am rabdare.'
    Zice ''
    if (-not $script:sesiuneOk) {
        Zice '   NU as opri: rulez intr-o sesiune fara utilizator (siguranta)'
        Zice '   Ruleaza testul din fereastra in care esti tu.'
        exit 0
    }
    $inactiv = CalcInactivSec
    if ($inactiv -lt 0) { Zice '   senzorul de mouse NU merge -> nu as opri (siguranta)'; exit 0 }
    $minutT = [math]::Round($inactiv / 60, 1)

    $oraT = [datetime]::ParseExact($cfgOraOprire, 'HH:mm', $null)
    $acumT = Get-Date
    $tintaT = $acumT.Date.AddHours($oraT.Hour).AddMinutes($oraT.Minute)
    $panaLaOra = $tintaT - $acumT
    if ($panaLaOra.TotalMinutes -le 0) { $panaLaOra = $panaLaOra.Add([TimeSpan]::FromHours(24)) }
    Zice ('   regula 1 (ora)   : {0}  (peste {1} h si {2} min)' -f $cfgOraOprire, [int][math]::Floor($panaLaOra.TotalHours), $panaLaOra.Minutes)
    $inFereastra = ($acumT -ge $tintaT -and $acumT -lt $tintaT.AddMinutes($cfgFereastra))
    if ($inFereastra) { Zice '                     SUNTEM IN FEREASTRA OREI FIXE' }

    Zice ('   fara atingere    : {0} min' -f $minutT)
    $somnT = GetSomnMin
    if ($somnT -lt 0) { Zice '   somn Windows     : nu pot citi' }
    elseif ($somnT -eq 0) { Zice '   somn Windows     : OPRIT  (bine: opresc calculatorul de tot, nu-l las sa adoarma)' }
    else { Zice ('   somn Windows     : {0} min  <-- ATIPE: poate adormi inainte sa-l opresc. Apasa 1 (INSTALEAZA).' -f $somnT) }
    $monT = GetMonitorMin
    if ($monT -lt 0) { Zice '   monitoare        : nu pot citi' }
    elseif ($monT -eq 0) { Zice '   monitoare        : NU se sting niciodata  <-- curent irosit' }
    else { Zice ('   monitoare        : se sting dupa {0} min' -f $monT) }
    $filmT = CalcVideoActiv
    Zice ('   ruleaza FILM     : {0}' -f $(if ($filmT) { $filmT } else { 'nu' }))
    $sunT = CalcSunet
    Zice ('   se aude sunet    : {0}' -f $(if ($sunT) { $sunT } elseif ($script:audioOk) { 'nu' } else { 'nu pot citi' }))
    $redT = CalcSeReda
    Zice ('   se reda ceva     : {0}' -f $(if ($redT) { $redT } else { 'nu' }))
    $ocpT = CalcOcupat
    Zice ('   munceste ceva    : {0}' -f $(if ($ocpT) { $ocpT } else { 'nu' }))
    $desT = CalcDescarca
    Zice ('   descarca ceva    : {0}' -f $(if ($desT) { $desT } else { 'nu' }))

    $pragT = $cfgMaxOre
    if ($filmT) { $pragT = $cfgMaxOreFilm }

    Zice ''
    Zice '   ----------------------------------------------------------'
    if ($inactiv -lt ($cfgIdleMin * 60)) {
        Zice ('   REZULTAT: NU as opri inca (te-ai atins acum {0} min, pragul e {1})' -f $minutT, $cfgIdleMin)
    } elseif ($inFereastra -and $inactiv -ge ($cfgOraIdleMin * 60) -and -not $filmT) {
        Zice ('   REZULTAT: AS OPRI (regula 1 - e ora {0} si nu esti la calculator)' -f $cfgOraOprire)
    } elseif ($inFereastra -and $inactiv -ge ($cfgOraIdleMin * 60) -and $filmT) {
        Zice ('   REZULTAT: NU as opri inca (e ora {0}, dar ruleaza film -> il las sa se termine)' -f $cfgOraOprire)
    } elseif ($inactiv -ge ($pragT * 3600)) {
        Zice ('   REZULTAT: AS OPRI (regula 2 - {0} ore fara sa atingi nimic)' -f $pragT)
    } elseif ($sunT) {
        Zice ('   REZULTAT: NU as opri ({0})' -f $sunT)
    } elseif ($redT) {
        Zice ('   REZULTAT: NU as opri ({0})' -f $redT)
    } elseif ($ocpT) {
        Zice ('   REZULTAT: NU as opri ({0})' -f $ocpT)
    } elseif ($desT) {
        Zice ('   REZULTAT: NU as opri ({0})' -f $desT)
    } else {
        Zice ('   REZULTAT: AS OPRI (regula 3 - {0} min fara sa atingi nimic si nu ruleaza nimic)' -f $cfgIdleMin)
        Zice ('            intai apare o fereastra de {0} secunde cu buton ANULEAZA' -f $cfgAvertizare)
    }
    Zice '   ----------------------------------------------------------'
    Zice ''
    exit 0
}

# ============================================================ instalare
if ($Install) {
    $reusit = $true
    Zice ''
    Zice '   INSTALARE'

    Zice '   1/6  curat versiunile vechi'
    Unregister-ScheduledTask -TaskName $cfgTask -TaskPath '\' -Confirm:$false -ErrorAction SilentlyContinue
    $sters = 0
    try {
        # ATENTIE: doar task-urile din radacina, cu nume in familia noastra sau
        # care chiar ruleaza shutdown. Varianta veche stergea ORICE task care
        # continea cuvantul "shutdown" in actiune, inclusiv task-uri de-ale altora.
        $deSters = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
            $t = $_
            if ($t.TaskPath -ne '\') { return $false }
            if (('' + $t.TaskName) -match 'oprire') { return $true }
            $act = ''
            try { $act = (($t.Actions | ForEach-Object { '' + $_.Execute + ' ' + $_.Arguments }) -join ' ') } catch { }
            return ($act -match 'shutdown\.exe|Stop-Computer')
        })
        foreach ($t in $deSters) {
            Unregister-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -Confirm:$false -ErrorAction SilentlyContinue
            $sters = $sters + 1
            ScrieLog ('curatenie: am sters task-ul ' + $t.TaskName)
        }
        & shutdown.exe /a 2>$null
    } catch { ScrieLog ('curatenie: ' + $_.Exception.Message) }

    # sterg scripturile vechi, DAR NU pe cel care ruleaza acum.
    # (vechiul script il stergea pe al sau propriu in pasul asta, iar task-ul
    #  ramanea sa arate catre un fisier care nu mai exista = nu se oprea niciodata)
    $mine = ''
    try { if ($PSCommandPath) { $mine = [IO.Path]::GetFullPath($PSCommandPath) } } catch { }
    foreach ($d in @($cfgDir, (Join-Path $env:LOCALAPPDATA 'OprireEnergie'), (Join-Path $env:APPDATA 'OprireEnergie'))) {
        if (Test-Path -LiteralPath $d) {
            foreach ($f in @(Get-ChildItem -Path (Join-Path $d '*') -Include '*.ps1','*.vbs' -File -ErrorAction SilentlyContinue)) {
                $full = ''
                try { $full = [IO.Path]::GetFullPath($f.FullName) } catch { $full = $f.FullName }
                $propriu = ($mine -ne '' -and $full -eq $mine)
                try { if ($full -eq [IO.Path]::GetFullPath($cfgPs1)) { $propriu = $true } } catch { }
                if (-not $propriu) {
                    Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue
                }
            }
        }
    }
    Pas ('ok  (' + $sters + ' task-uri vechi sterse)')

    Zice '   2/6  scriu lansatorul ascuns'
    try {
        $txtVbs = @()
        $txtVbs += 'Set sh = CreateObject("WScript.Shell")'
        # ghilimelele: in VBS "" = un singur ". La coada trebuie O singura.
        $txtVbs += ('sh.Run "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File ""{0}"" -Run", 0, False' -f $cfgPs1)
        Set-Content -LiteralPath $cfgVbs -Value $txtVbs -Encoding ASCII -ErrorAction Stop
        if (-not (Test-Path -LiteralPath $cfgVbs)) { throw 'fisierul nu s-a scris' }
        if (-not (Test-Path -LiteralPath $cfgPs1)) { throw ('lipseste ' + $cfgPs1) }
        Pas 'ok  (fara fereastra)'
    } catch {
        Rauf ('A ESUAT: ' + $_.Exception.Message)
        ScrieLog ('vbs: ' + $_.Exception.Message)
        $reusit = $false
    }

    Zice '   3/6  creez task-ul Windows'
    try {
        $actiune = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ('"{0}"' -f $cfgVbs) -ErrorAction Stop
        $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(2) `
                    -RepetitionInterval (New-TimeSpan -Minutes 5) `
                    -RepetitionDuration (New-TimeSpan -Days 3650) -ErrorAction Stop
        $setari = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
                    -ExecutionTimeLimit (New-TimeSpan -Minutes 10) `
                    -MultipleInstances IgnoreNew -Hidden -WakeToRun -ErrorAction Stop
        # Principal INTERACTIV: task-ul ruleaza in sesiunea ta, altfel
        # GetLastInputInfo nu are ce sa citeasca si nu se opreste niciodata.
        $user = $env:USERDOMAIN + '\' + $env:USERNAME
        $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest -ErrorAction Stop
        Register-ScheduledTask -TaskName $cfgTask -TaskPath '\' -Action $actiune -Trigger $trigger `
                        -Settings $setari -Principal $principal -Force -ErrorAction Stop | Out-Null
        Pas 'ok'
    } catch {
        Rauf ('A ESUAT: ' + $_.Exception.Message)
        ScrieLog ('task: ' + $_.Exception.Message)
        $reusit = $false
    }

    Zice '   4/6  opresc somnul Windows (sa nu adoarma PC-ul inainte sa-l opresc de tot)'
    $somnMin = GetSomnMin
    if ($somnMin -lt 0) {
        Pas 'nu am putut citi setarea de somn (incec oricum sa o opresc)'
    }
    if ($cfgAtingeSomn) {
        # Somnul Windows e dusmanul opirii de tot: daca Windows adoarme la 30 min
        # si eu opresc la 30 min, el castiga cursa -> PC-ul doarme, nu se opreste.
        # De asta opresc somnul pe alimentare (AC). Pe baterie (laptop) nu umblu.
        # Valoarea veche o salvez, ca s-o pun la loc la dezinstalare.
        if (($somnMin -ge 0) -and -not (Test-Path -LiteralPath $cfgSomnBak)) {
            try { Set-Content -LiteralPath $cfgSomnBak -Value ('' + $somnMin) -ErrorAction Stop } catch { }
        }
        & powercfg.exe /change standby-timeout-ac 0 2>$null
        $somnDupa = GetSomnMin
        if ($somnDupa -eq 0) {
            if ($somnMin -eq 0) { Pas 'somnul Windows: OPRIT pe alimentare (era deja asa) - bine' }
            else { Pas ('somnul Windows: era la ' + $somnMin + ' min -> l-am OPRIT pe alimentare. Calculatorul va fi oprit DE TOT de mine, nu adormit.') }
        } else {
            Pas ('nu am putut opri somnul (e la ' + $somnDupa + ' min). Daca PC-ul adoarme inainte sa se opreasca, pune manual Sleep = Never.')
        }
    } elseif ($somnMin -gt 0) {
        Pas ('ATENTIE: somnul Windows e la ' + $somnMin + ' min si nu l-am atins ($cfgAtingeSomn = $false). PC-ul poate adormi inainte sa apuc sa-l opresc.')
    } else {
        Pas 'somnul Windows: OPRIT - bine'
    }
    $monMin = GetMonitorMin
    if ($monMin -lt 0) {
        Pas 'nu am putut citi setarea pentru monitoare'
    } elseif ($monMin -eq 0) {
        # Monitoarele stateau aprinse MEREU. Patru monitoare aprinse non-stop
        # inseamna ~60-100 W aruncati, adica ~2 kWh pe zi.
        if ($cfgAtingeMonitor) {
            & powercfg.exe /change monitor-timeout-ac $cfgMonitorMin 2>$null
            & powercfg.exe /change monitor-timeout-dc $cfgMonitorMin 2>$null
            Pas ('monitoarele stateau aprinse MEREU -> le sting dupa ' + $cfgMonitorMin + ' min fara tine')
        } else {
            Pas 'monitoarele stateau aprinse mereu (inseamna mult curent irosit)'
        }
    } else {
        Pas ('monitoarele se sting dupa ' + $monMin + ' min fara tine - e bine')
    }
    try {
        & powercfg.exe /setacvalueindex SCHEME_CURRENT SUB_SLEEP RTCWAKE 1 2>$null
        & powercfg.exe /setdcvalueindex SCHEME_CURRENT SUB_SLEEP RTCWAKE 1 2>$null
        & powercfg.exe /setactive SCHEME_CURRENT 2>$null
        Pas 'ok  (ceasul de trezire e activ - conteaza doar pe laptop)'
    } catch {
        Pas 'nu am putut activa ceasul de trezire'
    }

    Zice '   5/6  verific ca task-ul exista'
    $stare = Get-ScheduledTask -TaskName $cfgTask -TaskPath '\' -ErrorAction SilentlyContinue
    try {
        $sv = Get-Service -Name Schedule -ErrorAction SilentlyContinue
        if ($sv -and $sv.Status -ne 'Running') { Start-Service -Name Schedule -ErrorAction SilentlyContinue }
    } catch { }
    if (-not $stare) { Rauf 'A ESUAT: task-ul nu exista'; $reusit = $false }
    elseif (-not $script:senzorOk) { Rauf 'task-ul e ok, dar senzorul de mouse NU a pornit'; $reusit = $false }
    else { Pas 'ok' }

    Zice '   6/6  test real: pornesc exact lantul pe care il porneste task-ul'
    $lung0 = 0
    try { $lung0 = (Get-Item -LiteralPath $cfgLog -ErrorAction SilentlyContinue).Length } catch { }
    try {
        & wscript.exe $cfgVbs
        $t0 = Get-Date
        $crescut = $false
        while (((Get-Date) - $t0).TotalSeconds -lt 40) {
            Start-Sleep -Milliseconds 700
            $lung = 0
            try { $lung = (Get-Item -LiteralPath $cfgLog -ErrorAction SilentlyContinue).Length } catch { }
            if ($lung -gt $lung0) { $crescut = $true; break }
        }
        if ($crescut) { Pas 'ok  (lantul chiar ruleaza si scrie in jurnal)' }
        else { Rauf 'lantul nu a scris nimic in 40 de secunde'; $reusit = $false }
    } catch {
        Pas 'nu am putut testa lantul'
    }

    Zice ''
    Zice ('        sunetul se poate citi : {0}' -f $(if ($script:audioOk) { 'DA' } else { 'NU (ma bazez pe restul)' }))
    $somnArat = GetSomnMin
    Zice ('        somn Windows (AC)  : {0}' -f $(if ($somnArat -lt 0) { 'nu stiu' } elseif ($somnArat -eq 0) { 'oprit (bine)' } else { ('' + $somnArat + ' min') }))
    ScrieLog ("INSTALARE {0} | reusit={1} | inactiv {2} min | audio={3} | sesiune={4}" -f $cfgVersiune, $reusit, $cfgIdleMin, $script:audioOk, $script:sid)
    Zice ''

    if (-not $reusit) {
        Rauf 'Ceva nu a mers. Detalii in:'
        Rauf $cfgLog
        exit 1
    }
    Bine '   GATA. E instalat si functioneaza.'
    Bine ('   (' + $cfgVersiune + ')')
    exit 0
}

# ============================================================ dezinstalare
if ($Uninstall) {
    try {
        Unregister-ScheduledTask -TaskName $cfgTask -TaskPath '\' -Confirm:$false -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $cfgVbs -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $cfgMarcaj -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $cfgMarcajOra -Force -ErrorAction SilentlyContinue
        & shutdown.exe /a 2>$null
    } catch { }
    # pun somnul Windows inapoi cum era inainte de instalare (doar daca l-am schimbat eu)
    if (Test-Path -LiteralPath $cfgSomnBak) {
        try {
            $somnVechi = [int]((Get-Content -LiteralPath $cfgSomnBak -Raw).Trim())
            if ($somnVechi -gt 0) {
                & powercfg.exe /change standby-timeout-ac $somnVechi 2>$null
                Zice ('   somnul Windows a revenit la setarea de dinainte: ' + $somnVechi + ' min')
            }
        } catch { }
        Remove-Item -LiteralPath $cfgSomnBak -Force -ErrorAction SilentlyContinue
    }
    ScrieLog ("DEZINSTALARE {0}" -f $cfgVersiune)
    Bine '   GATA. Nu mai opreste nimic.'
    exit 0
}

# ============================================================ ajutor
if ($Ajutor) {
    Zice ''
    Zice '  ================================================================'
    Zice '   CE FACE, PE INTELESUL TUTUROR'
    Zice '  ================================================================'
    Zice ''
    Zice '   Sunt 3 reguli. Calculatorul se opreste la prima care se potriveste.'
    Zice ''
    Zice '   ----------------------------------------------------------------'
    Zice ('   REGULA 1:  LA ORA ' + $cfgOraOprire + ' NOAPTEA SE OPRESTE.')
    Zice '   ----------------------------------------------------------------'
    Zice '   Indiferent daca ruleaza muzica, joc sau download.'
    Zice '   DOUA exceptii, amandoua ca sa nu te intrerupem:'
    Zice ('     - ai atins calculatorul in ultimele ' + $cfgOraIdleMin + ' minute')
    Zice '       (lucrezi, citesti) -> astept pana te opresti tu'
    Zice '     - ruleaza un FILM chiar acum -> il las sa se termine'
    Zice '       (limita de 4 ore de la regula 2 il prinde oricum)'
    Zice ''
    Zice '   ----------------------------------------------------------------'
    Zice ('   REGULA 2:  DUPA ' + $cfgMaxOre + ' ORE FARA SA ATINGI NIMIC SE OPRESTE,')
    Zice ('               DAR ' + $cfgMaxOreFilm + ' ORE DACA RULEAZA UN FILM.')
    Zice '   ----------------------------------------------------------------'
    Zice ('   CU MUZICA: ' + $cfgMaxOre + ' ore si se stinge, chiar daca mai canta.')
    Zice ('   Ai lasat muzica pornita si ai plecat? La ' + $cfgMaxOre + ' ore se stinge.')
    Zice ('   CU FILM: ' + $cfgMaxOreFilm + ' ore, ca sa nu-ti taiem filmul.')
    Zice ''
    Zice '   Prin FILM inteleg: YouTube, Netflix, Prime Video (in browser),'
    Zice '   VLC, mpv, PotPlayer. Adica orice are imagine.'
    Zice '   Un film tine cam 2 ore, iar cele lungi (Inelul Bilantului,'
    Zice '   Oppenheimer) trec de 3. De asta filmul are limita mai mare:'
    Zice ('   cu 2 ore l-as fi taiat exact la final. Daca adormi cu filmul')
    Zice ('   pornit, calculatorul se opreste oricum, la ' + $cfgMaxOreFilm + ' ore.')
    Zice ''
    Zice '   IMPORTANT: cronometrul NU e de la inceputul filmului, ci de la'
    Zice '   ultima data cand ai atins mouse-ul sau tastatura. La un film'
    Zice '   normal atingi mouse-ul des (pauza, volum, subtitrare), deci'
    Zice '   cronometrul o ia de la zero de fiecare data. Limita de ore'
    Zice '   conteaza doar daca stai complet nemiscat in fata ecranului.'
    Zice ''
    Zice '   ATENTIE: daca asculti muzica TOT in browser, nu am cum sa stiu ca'
    Zice '   nu e film (nu vad ce e pe ecran), asa ca o tratez ca pe un film.'
    Zice ('   Adica muzica in browser = ' + $cfgMaxOreFilm + ' ore, nu ' + $cfgMaxOre + '. Muzica in Spotify = ' + $cfgMaxOre + ' ore.')
    Zice '   Mistingi mouse-ul o data si cronometrul o ia de la zero.'
    Zice ''
    Zice '   ----------------------------------------------------------------'
    Zice ('   REGULA 3:  DUPA ' + $cfgIdleMin + ' MINUTE FARA SA ATINGI NIMIC,')
    Zice '               DACA NU RULEAZA NIMIC, SE OPRESTE.'
    Zice '   ----------------------------------------------------------------'
    Zice '   "Nu ruleaza nimic" inseamna toate astea deodata:'
    Zice '     - nu se aude nimic in boxe sau in casti'
    Zice '     - nu reda nicio aplicatie (VLC, YouTube, Spotify, Netflix)'
    Zice '     - nu lucreaza nimic (randare, python, build, compilare)'
    Zice '     - nu descarca nimic'
    Zice '   Daca se aude ceva sau ruleaza ceva, regula 3 NU se aplica.'
    Zice '   Atunci mai ramane valabila doar regula 2 (adica 2 ore).'
    Zice ''
    Zice '   ----------------------------------------------------------------'
    Zice '   DE CE NU SE OPRESTE LA 30 DE MINUTE CAND ASCULTI MUZICA'
    Zice '   ----------------------------------------------------------------'
    Zice '   Pentru ca muzica = "ceva ruleaza". Regula 3 o vede si nu opreste.'
    Zice '   Dar regula 2 nu se uita deloc la muzica. Deci:'
    Zice '     muzica pornita si tu plecat  =  se opreste la 2 ore, nu la 30 min'
    Zice ''
    Zice '   ----------------------------------------------------------------'
    Zice '   INAINTE SA OPREASCA'
    Zice '   ----------------------------------------------------------------'
    Zice ('   Apare o fereastra: "Calculatorul se va OPRI in ' + $cfgAvertizare + ' secunde",')
    Zice '   cu un buton ANULEAZA si cu sunet, ca sa o auzi. Apesi si gata.'
    Zice '   Merge si daca doar misti mouse-ul sau apesi o tasta.'
    Zice '   Intai inceaca bland, ca aplicatiile sa salveze. Daca ceva blocheaza,'
    Zice '   abia atunci forteaza.'
    Zice ''
    Zice '   ----------------------------------------------------------------'
    Zice '   DE CE E SCUMP UN PC CARE STA 24/7'
    Zice '   ----------------------------------------------------------------'
    Zice '   Un desktop lasat aprins, chiar si cand nu faci nimic pe el,'
    Zice '   consuma in continuu cam 60-100 W (cu placa video de gaming si'
    Zice '   mai mult). In 24 de ore asta inseamna ~1,7 kWh pe zi, adica'
    Zice '   ~50 kWh pe luna pe un singur PC.'
    Zice ''
    Zice '   De asta sunt 2 straturi de protectie, nu unul singur:'
    Zice '     1. scriptul opreste calculatorul la 02:00 noaptea'
    Zice '     2. il opreste la 30 min / 2 ore / 3 ore fara tine'
    Zice '   Iar somnul Windows e OPRIS de mine (pe alimentare): calculatorul trebuie'
    Zice '   OPRIT DE TOT, nu adormit. Daca Windows ar adormi la 30 min, ar adormi'
    Zice '   inainte sa apuc eu sa opresc - si PC-ul ar sta pe somn in loc sa se stinga.'
    Zice '   La dezinstalare, somnul revine la setarea de dinainte.'
    Zice ''
    Zice '   Verifica in 2 - TESTEAZA linia "somn Windows". Trebuie sa scrie OPRIT (bine).'
    Zice '   Daca scrie un numar de minute, apasa 1 (INSTALEAZA) si il opresc eu.'
    Zice ''
    Zice '   ----------------------------------------------------------------'
    Zice '   RESTUL'
    Zice '   ----------------------------------------------------------------'
    Zice '   - se trezeste la fiecare 5 minute, fara nicio fereastra'
    Zice '   - consuma zero cat timp sta, 10-20 secunde cand verifica'
    Zice '   - nu opreste daca nu poate citi mouse-ul (siguranta)'
    Zice '   - nu opreste cand nu esti logat cu contul tau'
    Zice '   - jurnalul (ce a decis si de ce) e aici:'
    Zice ('     ' + $cfgLog)
    Zice ''
    exit 0
}

# ============================================================ opreste acum (manual)
if ($OpresteAcum) {
    Zice ''
    Zice '   OPRESC. Ai 10 secunde sa apesi ANULEAZA sau sa misti mouse-ul.'
    Zice ''
    $aMers = OpresteAcum -motiv 'Ai cerut tu oprirea din meniu.' -secundeAvertisment 10
    if ($aMers) { Zice '   Gata. Se opreste.' } else { Zice '   ANULAT. Nu se mai opreste nimic.' }
    exit 0
}

# ============================================================ anuleaza o oprire pornita
if ($Anuleaza) {
    $rez = (& shutdown.exe /a 2>&1) -join ' '
    Remove-Item -LiteralPath $cfgMarcaj -Force -ErrorAction SilentlyContinue
    Zice ''
    Zice '   ANULAT. Orice numaratoare pornita a fost oprita.'
    Zice ('   ' + $rez)
    ScrieLog ('MANUAL: anulare -> ' + $rez)
    exit 0
}

# ============================================================ stare
if ($Status) {
    Zice ''
    $inactiv = CalcInactivSec
    $sunet   = CalcSunet
    $reda    = CalcSeReda
    $ocupat  = CalcOcupat
    $descarca = CalcDescarca
    $task = Get-ScheduledTask -TaskName $cfgTask -TaskPath '\' -ErrorAction SilentlyContinue
    $info = Get-ScheduledTaskInfo -TaskName $cfgTask -TaskPath '\' -ErrorAction SilentlyContinue

    Zice '  ---------------- STARE ACUM ----------------'
    Zice ('   versiune          : {0}' -f $cfgVersiune)
    Zice ('   ora               : {0}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm'))
    Zice ('   sesiune           : {0}' -f $(if ($script:sesiuneOk) { ('ok (id ' + $script:sid + ')') } else { 'NU e sesiunea ta -> nu as opri' }))
    $oraT = [datetime]::ParseExact($cfgOraOprire, 'HH:mm', $null)
    $acumT = Get-Date
    $tintaT = $acumT.Date.AddHours($oraT.Hour).AddMinutes($oraT.Minute)
    $panaLaOra = $tintaT - $acumT
    if ($panaLaOra.TotalMinutes -le 0) { $panaLaOra = $panaLaOra.Add([TimeSpan]::FromHours(24)) }
    Zice ('   regula 1 (ora)    : {0}  (peste {1} h si {2} min)' -f $cfgOraOprire, [int][math]::Floor($panaLaOra.TotalHours), $panaLaOra.Minutes)
    if ($task) {
        Zice ('   task              : {0}' -f $task.State)
        if ($info -and $info.NextRunTime) { Zice ('   urmatoarea rulare: {0}' -f $info.NextRunTime) }
        if ($info -and $info.LastRunTime) { Zice ('   ultima rulare     : {0}  (cod {1})' -f $info.LastRunTime, $info.LastTaskResult) }
    } else {
        Zice '   task              : NU exista'
    }
    if ($inactiv -lt 0) { Zice '   fara atingere     : nu pot citi' }
    else { Zice ('   fara atingere     : {0} min din {1}' -f [math]::Round($inactiv / 60, 1), $cfgIdleMin) }
    Zice ('   se aude sunet     : {0}' -f $(if ($sunet) { $sunet } elseif ($script:audioOk) { 'nu' } else { 'nu pot citi' }))
    Zice ('   se reda           : {0}' -f $(if ($reda) { $reda } else { 'nu' }))
    Zice ('   munceste          : {0}' -f $(if ($ocupat) { $ocupat } else { 'nu' }))
    Zice ('   descarca          : {0}' -f $(if ($descarca) { $descarca } else { 'nu' }))
    if ($inactiv -ge 0) { Zice ('   regula 2 ore      : {0:N2} h din {1} h' -f ($inactiv / 3600), $cfgMaxOre) }
    $somnS = GetSomnMin
    if ($somnS -lt 0) { Zice '   somn Windows     : nu pot citi' }
    elseif ($somnS -eq 0) { Zice '   somn Windows     : OPRIT  (bine: opresc calculatorul de tot, nu-l las sa adoarma)' }
    else { Zice ('   somn Windows     : {0} min  <-- ATIPE: poate adormi inainte sa-l opresc. Apasa 1 (INSTALEAZA).' -f $somnS) }
    $monS = GetMonitorMin
    if ($monS -lt 0) { Zice '   monitoare        : nu pot citi' }
    elseif ($monS -eq 0) { Zice '   monitoare        : NU se sting niciodata  <-- curent irosit' }
    else { Zice ('   monitoare        : se sting dupa {0} min' -f $monS) }

    Zice '  -------------------------------------------'
    if (-not $task) { Zice '   REZULTAT: nu e instalat.' }
    elseif (-not $script:sesiuneOk) { Zice '   REZULTAT: nu opreste (nu sunt in sesiunea ta)' }
    elseif ($inactiv -lt 0) { Zice '   REZULTAT: nu opreste (senzorul de mouse nu merge)' }
    elseif ($inactiv -ge ($cfgMaxOre * 3600)) { Zice ('   REZULTAT: AR OPRI (regula de {0} ore)' -f $cfgMaxOre) }
    elseif ($sunet) { Zice ('   REZULTAT: nu opreste ({0})' -f $sunet) }
    elseif ($reda) { Zice ('   REZULTAT: nu opreste ({0})' -f $reda) }
    elseif ($ocupat) { Zice ('   REZULTAT: nu opreste ({0})' -f $ocupat) }
    elseif ($descarca) { Zice ('   REZULTAT: nu opreste ({0})' -f $descarca) }
    elseif ($inactiv -lt ($cfgIdleMin * 60)) { Zice '   REZULTAT: nu opreste (te-ai miscat de curand)' }
    else { Zice ('   REZULTAT: AR OPRI, dupa fereastra de {0} secunde' -f $cfgAvertizare) }

    Zice ''
    Zice '   Ultimele 12 linii din jurnal:'
    Zice '   ------------------------------------------------------------------'
    Get-Content -LiteralPath $cfgLog -Tail 12 -ErrorAction SilentlyContinue | ForEach-Object { Zice ('   ' + $_) }
    Zice '   ------------------------------------------------------------------'
    Zice ''
    exit 0
}

# ============================================================ rulare (apasata de task)
if (-not $Run) { exit 0 }

if (-not $script:sesiuneOk) {
    ScrieLog 'sar: nu sunt in sesiunea ta -> nu opresc nimic'
    exit 0
}

$acum = Get-Date
$inactiv = CalcInactivSec
$minute = [math]::Round($inactiv / 60, 1)

if ($cfgAtingeSomn) {
    # autosanare: daca cineva (sau Windows) a repus somnul pe alimentare, il opresc la loc,
    # altfel PC-ul adoarme inainte sa apuc sa-l opresc de tot.
    $somnRun = GetSomnMin
    if ($somnRun -gt 0) {
        & powercfg.exe /change standby-timeout-ac 0 2>$null
        ScrieLog ('somn Windows era la ' + $somnRun + ' min -> l-am oprit (ca sa opresc de tot)')
    }
}

# =============== REGULA 1: ORA FIXA ===============
# Fereastra de $cfgFereastra minute exista ca sa prinda si cazul in care PC-ul
# era stins sau adormit exact la ora aia si se trezeste mai tarziu.
$oraTinta = [datetime]::ParseExact($cfgOraOprire, 'HH:mm', $null)
$tinta = $acum.Date.AddHours($oraTinta.Hour).AddMinutes($oraTinta.Minute)
$sfarsit = $tinta.AddMinutes($cfgFereastra)
$dejaAzi = $false
try {
    if (Test-Path -LiteralPath $cfgMarcajOra) {
        $txt = (Get-Content -LiteralPath $cfgMarcajOra -Raw -ErrorAction Stop).Trim()
        if ($txt -eq $acum.ToString('yyyy-MM-dd')) { $dejaAzi = $true }
    }
} catch { }

if (-not $dejaAzi -and $acum -ge $tinta -and $acum -lt $sfarsit) {
    # Daca ai atins calculatorul in ultimele $cfgOraIdleMin minute, stai chiar
    # la el (lucrezi, citesti) -> nu-ti tai calculatorul sub mana, mai astept.
    $chiarAcolo = ($inactiv -ge 0 -and $inactiv -lt ($cfgOraIdleMin * 60))
    if (-not $chiarAcolo) {
        $filmLaOra = CalcVideoActiv
        if ($filmLaOra) {
            # te uiti la un film la 2 noaptea -> il las sa se termine.
            # Limita de la regula 2 oricum il prinde daca adormi cu filmul pornit.
            ScrieLog ('ora fixa: ruleaza un film (' + $filmLaOra + ') -> il las sa se termine')
        } else {
            try { Set-Content -LiteralPath $cfgMarcajOra -Value $acum.ToString('yyyy-MM-dd') } catch { }
            ScrieLog ('ORA FIXA: e ora ' + $acum.ToString('HH:mm') + ', ora de oprire -> OPRIRE')
            [void](OpresteAcum -motiv ('E ora ' + $cfgOraOprire + ', ora la care ai spus sa se opreasca calculatorul.') -secundeAvertisment $cfgAvertizare)
            exit 0
        }
    } else {
        ScrieLog ('ora fixa: esti chiar la calculator (inactiv ' + $minute + ' min), mai astept')
    }
}

if ($inactiv -lt 0) {
    ScrieLog ('sar: nu pot citi inactivitatea (senzor={0}) -> nu opresc' -f $script:senzorOk)
    exit 0
}

if ($inactiv -lt ($cfgIdleMin * 60)) {
    if (Test-Path -LiteralPath $cfgMarcaj) {
        & shutdown.exe /a 2>$null
        Remove-Item -LiteralPath $cfgMarcaj -Force -ErrorAction SilentlyContinue
        ScrieLog ('anulat: te-ai miscat ({0} min)' -f $minute)
    } else {
        # o linie la fiecare rulare, ca in jurnal sa se vada ca task-ul CHIAR
        # ruleaza (vechiul scria doar din 30 in 30 de minute, deci testul de la
        # instalare esua si credeai ca nu merge)
        ScrieLog ('activ: {0} min din {1}' -f $minute, $cfgIdleMin)
    }
    exit 0
}

# ===== REGULA 2: atatea ore fara sa atingi nimic = oprire, ORICE ar rula =====
# 2 ore de obicei, dar 4 ore daca ruleaza un FILM, ca sa nu-ti taiem filmul.
$pragOre = $cfgMaxOre
$filmAcum = $null
if ($inactiv -ge ($cfgMaxOre * 3600)) {
    $filmAcum = CalcVideoActiv
    if ($filmAcum) { $pragOre = $cfgMaxOreFilm }
}
if ($inactiv -ge ($pragOre * 3600)) {
    if (-not (TestIdlePlauzibil $inactiv)) { ScrieLog ('sar: {0} ore raportate, dar nu e plauzibil -> nu opresc' -f [math]::Round($inactiv / 3600, 1)); exit 0 }
    $detaliu = ''
    if ($filmAcum) { $detaliu = ' (a rulat: ' + $filmAcum + ', dar limita pt. film e de ' + $cfgMaxOreFilm + ' ore)' }
    ScrieLog ('REGULA 2: {0:N1} ore fara sa atingi nimic -> OPRIRE{1}' -f ($inactiv / 3600), $detaliu)
    [void](OpresteAcum -motiv ('Nu ai atins calculatorul de ' + [math]::Round($inactiv / 3600, 1) + ' ore.' + $detaliu) -secundeAvertisment $cfgAvertizare)
    exit 0
}

$sunet = CalcSunet
if ($sunet) { ScrieLog ('sar: ' + $sunet + ' (inactiv ' + $minute + ' min)'); exit 0 }

$reda = CalcSeReda
if ($reda) { ScrieLog ('sar: ' + $reda + ' (inactiv ' + $minute + ' min)'); exit 0 }

$ocupat = CalcOcupat
if ($ocupat) { ScrieLog ('sar: munceste ' + $ocupat + ' (inactiv ' + $minute + ' min)'); exit 0 }

$descarca = CalcDescarca
if ($descarca) { ScrieLog ('sar: ' + $descarca + ' (inactiv ' + $minute + ' min)'); exit 0 }

if (-not (TestIdlePlauzibil $inactiv)) { ScrieLog ('sar: inactiv {0} min, dar nu e plauzibil -> nu opresc' -f $minute); exit 0 }

OpresteAcum -motiv ('Nu ai atins calculatorul de ' + $minute + ' minute si nu ruleaza nimic.') -secundeAvertisment $cfgAvertizare
exit 0
