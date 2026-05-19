#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BOOT_IMG="$SCRIPT_DIR/boot_docker.img"

echo "============================================"
echo "  Xiaomi Mi 9 (Cepheus) Docker Kernel Flash"
echo "============================================"
echo ""

if [ ! -f "$BOOT_IMG" ]; then
    echo "[ERROR] boot_docker.img not found!"
    exit 1
fi

if ! command -v fastboot &>/dev/null; then
    echo "[ERROR] fastboot not found. Install Android Platform Tools first."
    exit 1
fi

echo "[Step 1/4] Checking device..."
if adb devices 2>/dev/null | grep -q "device$"; then
    echo "Device found!"
    
    echo "[Step 2/4] Backing up current boot partition..."
    adb shell "su -c 'dd if=/dev/block/by-name/boot of=/sdcard/boot_backup.img'" 2>/dev/null || true
    adb pull /sdcard/boot_backup.img "$SCRIPT_DIR/boot_backup.img" 2>/dev/null || true
    if [ -f "$SCRIPT_DIR/boot_backup.img" ]; then
        echo "Backup saved to: boot_backup.img"
    else
        echo "[WARNING] Could not backup. Make sure you have a backup!"
        read -p "Continue? (y/N): " confirm
        [ "$confirm" != "y" ] && exit 1
    fi

    echo "[Step 3/4] Rebooting to fastboot..."
    adb reboot bootloader
    sleep 10
else
    echo "No ADB device. Assuming phone is already in fastboot mode."
fi

echo "[Step 4/4] Flashing Docker kernel..."
fastboot flash boot "$BOOT_IMG"
echo "Rebooting..."
fastboot reboot

echo ""
echo "============================================"
echo "  Done! Docker kernel flashed successfully!"
echo "  Verify: su -c 'zcat /proc/config.gz | grep PID_NS'"
echo "============================================"
