#!/usr/bin/env python3
"""Repack boot.img with new kernel"""
import struct
import sys
import os

boot_img_path = '/mnt/d/01software/017windsurf/boot_original.img'
new_kernel_path = '/mnt/d/01software/017windsurf/Image_v2.gz'
output_path = '/mnt/d/01software/017windsurf/boot_new.img'

print("=== Android Boot Image Repacker ===")

# Read boot.img
with open(boot_img_path, 'rb') as f:
    data = f.read()

# Verify magic
if data[:8] != b'ANDROID!':
    print("ERROR: Not a valid Android boot image!")
    sys.exit(1)

# Parse header
kernel_size = struct.unpack('<I', data[8:12])[0]
kernel_addr = struct.unpack('<I', data[12:16])[0]
ramdisk_size = struct.unpack('<I', data[16:20])[0]
ramdisk_addr = struct.unpack('<I', data[20:24])[0]
second_size = struct.unpack('<I', data[24:28])[0]
second_addr = struct.unpack('<I', data[28:32])[0]
tags_addr = struct.unpack('<I', data[32:36])[0]
page_size = struct.unpack('<I', data[36:40])[0]
header_version = struct.unpack('<I', data[40:44])[0]
os_version = struct.unpack('<I', data[44:48])[0]

print(f"Header version: {header_version}")
print(f"Page size: {page_size}")
print(f"Original kernel size: {kernel_size} ({kernel_size/1024/1024:.1f} MB)")
print(f"Ramdisk size: {ramdisk_size} ({ramdisk_size/1024/1024:.1f} MB)")
print(f"Kernel addr: 0x{kernel_addr:08x}")
print(f"Ramdisk addr: 0x{ramdisk_addr:08x}")

def align_page(size, ps):
    return ((size + ps - 1) // ps) * ps

# Calculate offsets
kernel_offset = page_size
ramdisk_offset = kernel_offset + align_page(kernel_size, page_size)

# Handle header v1/v2 extra fields
dtb_size = 0
recovery_dtbo_size = 0
if header_version >= 1:
    recovery_dtbo_size = struct.unpack('<I', data[1632:1636])[0] if len(data) > 1636 else 0
if header_version >= 2:
    dtb_size = struct.unpack('<I', data[1648:1652])[0] if len(data) > 1652 else 0
    dtb_addr = struct.unpack('<Q', data[1652:1660])[0] if len(data) > 1660 else 0

# Extract components
ramdisk = data[ramdisk_offset:ramdisk_offset + ramdisk_size]

# Handle DTB if present
second_offset = ramdisk_offset + align_page(ramdisk_size, page_size)
second_data = b''
if second_size > 0:
    second_data = data[second_offset:second_offset + second_size]

dtb_data = b''
if header_version >= 2 and dtb_size > 0:
    # DTB follows after second and recovery_dtbo
    dtb_offset_calc = second_offset + align_page(second_size, page_size)
    if recovery_dtbo_size > 0:
        dtb_offset_calc += align_page(recovery_dtbo_size, page_size)
    dtb_data = data[dtb_offset_calc:dtb_offset_calc + dtb_size]
    print(f"DTB size: {dtb_size} ({dtb_size/1024:.1f} KB)")

recovery_dtbo_data = b''
if header_version >= 1 and recovery_dtbo_size > 0:
    recovery_dtbo_offset = second_offset + align_page(second_size, page_size)
    recovery_dtbo_data = data[recovery_dtbo_offset:recovery_dtbo_offset + recovery_dtbo_size]

# Read new kernel
with open(new_kernel_path, 'rb') as f:
    new_kernel = f.read()

print(f"\nNew kernel size: {len(new_kernel)} ({len(new_kernel)/1024/1024:.1f} MB)")

# Extract cmdline from original header
cmdline_raw = data[64:64+512+1024]
cmdline = cmdline_raw.split(b'\x00')[0]
print(f"Cmdline: {cmdline[:100].decode('ascii', errors='ignore')}...")

# Rebuild boot.img
print("\n=== Rebuilding boot.img ===")

# Build header (copy original and update kernel size)
new_header = bytearray(data[:page_size])
struct.pack_into('<I', new_header, 8, len(new_kernel))

# Build image
output = bytearray(new_header)

# Kernel (padded)
output += new_kernel
padding = align_page(len(new_kernel), page_size) - len(new_kernel)
output += b'\x00' * padding

# Ramdisk (padded)
output += ramdisk
padding = align_page(len(ramdisk), page_size) - len(ramdisk)
output += b'\x00' * padding

# Second (padded)
if second_size > 0:
    output += second_data
    padding = align_page(second_size, page_size) - second_size
    output += b'\x00' * padding

# Recovery DTBO (header v1+)
if recovery_dtbo_size > 0:
    output += recovery_dtbo_data
    padding = align_page(recovery_dtbo_size, page_size) - recovery_dtbo_size
    output += b'\x00' * padding

# DTB (header v2)
if header_version >= 2 and dtb_size > 0:
    output += dtb_data
    padding = align_page(dtb_size, page_size) - dtb_size
    output += b'\x00' * padding

# Write output
with open(output_path, 'wb') as f:
    f.write(output)

print(f"Output: {output_path}")
print(f"Size: {len(output)} bytes ({len(output)/1024/1024:.1f} MB)")
print("\n===== boot_new.img 生成成功! =====")
