@echo off
chcp 65001 >nul
title Xiaomi 9 Docker Kernel Flasher

echo ============================================
echo   小米9 Docker 内核刷机工具
echo   Xiaomi Mi 9 (Cepheus) Docker Kernel Flash
echo ============================================
echo.

:: Check boot_docker.img exists
if not exist "%~dp0boot_docker.img" (
    echo [ERROR] boot_docker.img not found!
    echo Please make sure boot_docker.img is in the same folder as this script.
    pause
    exit /b 1
)

:: Check fastboot
where fastboot >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] fastboot not found in PATH!
    echo Please install Android Platform Tools first.
    echo Download: https://developer.android.com/tools/releases/platform-tools
    pause
    exit /b 1
)

echo [Step 1/4] Checking device connection...
adb devices | findstr "device$" >nul 2>&1
if %errorlevel% neq 0 (
    echo No device found via ADB.
    echo Please connect your Xiaomi 9 with USB debugging enabled.
    echo.
    echo Or if your phone is already in fastboot mode, press any key to continue.
    pause
    goto :flash
)

echo Device found!
echo.

echo [Step 2/4] Backing up current boot partition...
echo This will save your current boot.img for recovery.
adb shell "su -c 'dd if=/dev/block/by-name/boot of=/sdcard/boot_backup.img'" 2>nul
adb pull /sdcard/boot_backup.img "%~dp0boot_backup.img" 2>nul
if exist "%~dp0boot_backup.img" (
    echo Backup saved to: boot_backup.img
) else (
    echo [WARNING] Could not backup. Make sure you have a backup before continuing!
    echo.
    set /p confirm="Continue without backup? (y/N): "
    if /i not "%confirm%"=="y" exit /b 1
)
echo.

echo [Step 3/4] Rebooting to fastboot mode...
adb reboot bootloader
echo Waiting for fastboot...
timeout /t 10 /nobreak >nul

:flash
echo.
echo [Step 4/4] Flashing Docker kernel...
fastboot flash boot "%~dp0boot_docker.img"
if %errorlevel% neq 0 (
    echo.
    echo [ERROR] Flash failed! Your phone is NOT bricked.
    echo Your phone is still in fastboot mode with the original kernel.
    echo.
    echo To recover: fastboot flash boot boot_backup.img
    pause
    exit /b 1
)

echo.
echo Rebooting...
fastboot reboot

echo.
echo ============================================
echo   Done! Your Xiaomi 9 now has Docker support!
echo   
echo   To verify, run in Termux:
echo   su -c 'zcat /proc/config.gz | grep PID_NS'
echo ============================================
echo.
echo If anything goes wrong, run: recovery_windows.bat
pause
