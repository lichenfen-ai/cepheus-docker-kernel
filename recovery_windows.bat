@echo off
chcp 65001 >nul
title Xiaomi 9 Kernel Recovery

echo ============================================
echo   小米9 内核恢复工具
echo   Xiaomi Mi 9 Kernel Recovery
echo ============================================
echo.

if not exist "%~dp0boot_backup.img" (
    echo [ERROR] boot_backup.img not found!
    echo.
    echo If you don't have a backup, you need to:
    echo 1. Download the official LineageOS 22.2 boot.img
    echo 2. Or re-flash LineageOS recovery and reinstall
    pause
    exit /b 1
)

echo This will restore your original kernel.
echo.

:: Try ADB first
adb devices 2>nul | findstr "device$" >nul 2>&1
if %errorlevel% equ 0 (
    echo Device found via ADB. Rebooting to fastboot...
    adb reboot bootloader
    timeout /t 10 /nobreak >nul
    goto :flash
)

:: Check fastboot
fastboot devices 2>nul | findstr "fastboot" >nul 2>&1
if %errorlevel% equ 0 (
    goto :flash
)

echo No device found!
echo.
echo Please either:
echo   1. Connect phone with USB debugging, OR
echo   2. Hold Power+VolumeDown 10s to enter fastboot mode
echo.
echo Then run this script again.
pause
exit /b 1

:flash
echo Flashing original kernel...
fastboot flash boot "%~dp0boot_backup.img"
if %errorlevel% neq 0 (
    echo [ERROR] Flash failed!
    pause
    exit /b 1
)

echo Rebooting...
fastboot reboot

echo.
echo ============================================
echo   Recovery complete! Original kernel restored.
echo ============================================
pause
