$ErrorActionPreference = 'SilentlyContinue'
$Host.UI.RawUI.WindowTitle = 'AR Makyaj Sistemi - Hızlı Başlatıcı'

$emu = 'C:\Users\nazli melike\AppData\Local\Android\sdk\emulator\emulator.exe'
$adb = 'C:\Users\nazli melike\AppData\Local\Android\sdk\platform-tools\adb.exe'
$releaseApk = 'C:\Users\nazli melike\Desktop\ar_makyaj_sistemi\build\app\outputs\flutter-apk\app-release.apk'
$debugApk = 'C:\Users\nazli melike\Desktop\ar_makyaj_sistemi\build\app\outputs\flutter-apk\app-debug.apk'
$apk = if (Test-Path $releaseApk) { $releaseApk } else { $debugApk }
$pkg = 'com.bitirme.armakyaj.ar_makyaj_sistemi'

Write-Host '==================================================' -ForegroundColor Magenta
Write-Host '   AR MAKYAJ SISTEMI - PIXEL 6 DEMO BASLATICI' -ForegroundColor White
Write-Host '==================================================' -ForegroundColor Magenta
Write-Host ''

$devices = (& $adb devices | Select-String 'device$')
if (-not $devices) {
    Write-Host '[1/3] Pixel 6 emulatoru baslatiliyor (kamera bagli)...' -ForegroundColor Cyan
    Start-Process -FilePath $emu -ArgumentList '-avd','Pixel_6','-gpu','angle_indirect','-camera-front','webcam0'
    & $adb wait-for-device | Out-Null
    for ($i = 0; $i -lt 60; $i++) {
        $boot = (& $adb shell getprop sys.boot_completed 2>$null)
        if ($boot -and $boot.Trim() -eq '1') { break }
        Start-Sleep -Seconds 2
    }
    Start-Sleep -Seconds 3
} else {
    Write-Host '[1/3] Pixel 6 emulatoru zaten acik.' -ForegroundColor Green
}

if (Test-Path $apk) {
    Write-Host '[2/3] Guncel AR Makyaj Sistemi uygulamasi kontrol ediliyor...' -ForegroundColor Cyan
    & $adb install -r $apk | Out-Null
}

& $adb shell pm grant $pkg android.permission.CAMERA | Out-Null

Write-Host '[3/3] Uygulama telefon ekraninda aciliyor...' -ForegroundColor Green
& $adb shell input keyevent KEYCODE_WAKEUP | Out-Null
& $adb shell wm dismiss-keyguard | Out-Null
& $adb shell input keyevent KEYCODE_HOME | Out-Null
Start-Sleep -Milliseconds 600
& $adb shell monkey -p $pkg -c android.intent.category.LAUNCHER 1 | Out-Null

# Pixel 6 penceresini one getir
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class WinFocus {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@
Start-Sleep -Seconds 1
$emuProc = Get-Process | Where-Object { $_.MainWindowTitle -like '*Android Emulator*' -or $_.MainWindowTitle -like '*Pixel 6*' } | Select-Object -First 1
if ($emuProc -and $emuProc.MainWindowHandle -ne 0) {
    [WinFocus]::ShowWindow($emuProc.MainWindowHandle, 9) | Out-Null
    [WinFocus]::SetForegroundWindow($emuProc.MainWindowHandle) | Out-Null
}

Write-Host ''
Write-Host 'Hazir! Pixel 6 ekranindan uygulamani gosterebilirsin.' -ForegroundColor Green
Start-Sleep -Seconds 2
