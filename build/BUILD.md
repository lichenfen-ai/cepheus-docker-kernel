# 自行编译教程 / Build from Source

## 环境要求

- **WSL2 Ubuntu** (22.04+) 或 Linux x86_64
- **8GB+ RAM**，推荐 16GB+
- **10GB+ 磁盘空间**
- 安装依赖：
  ```bash
  sudo apt install -y build-essential bc bison flex libssl-dev \
    libelf-dev git curl gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu
  ```

## 编译步骤

### 1. 下载内核源码

```bash
mkdir -p ~/kernel-build && cd ~/kernel-build
git clone --depth=1 -b lineage-22.2 \
  https://github.com/nicknisi/android_kernel_xiaomi_sm8150.git kernel
```

> 注：请使用 LineageOS 官方源码仓库，上面只是示例 URL。
> 实际仓库：`https://github.com/nicknisi/android_kernel_xiaomi_sm8150`

### 2. 下载 Clang 编译器

```bash
cd ~/kernel-build
mkdir -p clang && cd /tmp
curl -sL "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/main/clang-r536225.tar.gz" -o clang.tar.gz
tar -xzf clang.tar.gz -C ~/kernel-build/clang
rm clang.tar.gz
```

### 3. 编译

```bash
# 使用提供的编译脚本
bash wsl_build.sh

# 或手动编译
cd ~/kernel-build/kernel

# 配置
make vendor/sm8150-perf_defconfig ARCH=arm64 \
  CC=~/kernel-build/clang/bin/clang \
  CROSS_COMPILE=aarch64-linux-gnu- \
  LD=~/kernel-build/clang/bin/ld.lld \
  AR=~/kernel-build/clang/bin/llvm-ar \
  NM=~/kernel-build/clang/bin/llvm-nm

# 合并小米配置
cat arch/arm64/configs/vendor/xiaomi/sm8150-common.config >> .config
cat arch/arm64/configs/vendor/xiaomi/cepheus.config >> .config

# 添加 Docker 选项
scripts/config --enable CONFIG_NAMESPACES
scripts/config --enable CONFIG_PID_NS
scripts/config --enable CONFIG_USER_NS
scripts/config --enable CONFIG_NET_NS
scripts/config --enable CONFIG_IPC_NS
scripts/config --enable CONFIG_UTS_NS
scripts/config --enable CONFIG_CGROUPS
scripts/config --enable CONFIG_CGROUP_DEVICE
scripts/config --enable CONFIG_CGROUP_PIDS
scripts/config --enable CONFIG_MEMCG
scripts/config --enable CONFIG_VETH
scripts/config --enable CONFIG_BRIDGE
scripts/config --enable CONFIG_BRIDGE_NETFILTER
scripts/config --enable CONFIG_OVERLAY_FS
scripts/config --enable CONFIG_NETFILTER_XT_MATCH_IPVS
scripts/config --disable CONFIG_IKHEADERS

make olddefconfig ARCH=arm64 CC=~/kernel-build/clang/bin/clang ...

# 修复已知 include 问题
echo 'CFLAGS_hid-trace.o += -I$(src)' >> drivers/hid/Makefile
echo 'CFLAGS_cam_trace.o += -I$(src)' >> drivers/media/platform/msm/camera/cam_utils/Makefile
sed -i 's/#include <idtp9220.h>/#include "idtp9220.h"/' drivers/power/supply/renesas/idtp9220.c
sed -i 's|#include <ipa_i.h>|#include "../ipa_i.h"|' drivers/platform/msm/ipa/ipa_v3/dump/ipa_reg_dump.h

# 编译（只编译 Image.gz，不编译 dtbs）
make -j$(nproc) ARCH=arm64 \
  CC=~/kernel-build/clang/bin/clang \
  CROSS_COMPILE=aarch64-linux-gnu- \
  LD=~/kernel-build/clang/bin/ld.lld \
  AR=~/kernel-build/clang/bin/llvm-ar \
  NM=~/kernel-build/clang/bin/llvm-nm \
  OBJCOPY=~/kernel-build/clang/bin/llvm-objcopy \
  Image.gz
```

### 4. 打包 boot.img

```bash
# 需要你设备的原始 boot.img
# 通过 adb 提取：
adb shell "su -c 'dd if=/dev/block/by-name/boot of=/sdcard/boot_original.img'"
adb pull /sdcard/boot_original.img

# 用 repack 脚本替换内核（保留原始 DTB）
python3 repack_boot.py
```

## 关键注意事项

1. **必须用 `vendor/sm8150-perf_defconfig`**，不是 `sm8150_defconfig`（用错会导致 boot loop）
2. **只编译 `Image.gz`**，不要编译 `dtbs`（DTB overlay 有兼容性问题，使用原始 DTB 即可）
3. 原始 DTB 保留在 boot.img 中，确保硬件兼容性
