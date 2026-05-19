#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "============================================"
echo "  Xiaomi Mi 9 Kernel Recovery"
echo "============================================"

if [ ! -f "$SCRIPT_DIR/boot_backup.img" ]; then
    echo "[ERROR] boot_backup.img not found!"
    echo "You need to manually re-flash LineageOS boot.img."
    exit 1
fi

if adb devices 2>/dev/null | grep -q "device$"; then
    echo "Rebooting to fastboot..."
    adb reboot bootloader
    sleep 10
elif ! fastboot devices 2>/dev/null | grep -q "fastboot"; then
    echo "No device found. Hold Power+VolumeDown 10s for fastboot."
    exit 1
fi

echo "Restoring original kernel..."
fastboot flash boot "$SCRIPT_DIR/boot_backup.img"
fastboot reboot
echo "Recovery complete!"
