#!/bin/bash
set -e

CLANG_DIR=/home/lili/kernel-build/clang/bin
KERNEL_DIR=/home/lili/kernel-build/kernel

echo "=== 小米9内核编译 v2 (perf defconfig + DTB) ==="

cd $KERNEL_DIR

# 还原被修改的文件
git checkout -- . 2>/dev/null || true

# 清理
make mrproper ARCH=arm64

# 使用正确的 perf defconfig（原始内核使用的就是这个）
echo "配置内核 (sm8150-perf_defconfig)..."
make vendor/sm8150-perf_defconfig ARCH=arm64 \
  CC="$CLANG_DIR/clang" \
  CROSS_COMPILE=aarch64-linux-gnu- \
  LD="$CLANG_DIR/ld.lld" \
  AR="$CLANG_DIR/llvm-ar" \
  NM="$CLANG_DIR/llvm-nm"

# 合并小米配置
cat arch/arm64/configs/vendor/xiaomi/sm8150-common.config >> .config
cat arch/arm64/configs/vendor/xiaomi/cepheus.config >> .config

# 添加 Docker 配置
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

# 禁用有问题的配置
scripts/config --disable CONFIG_IKHEADERS

# 更新配置
make olddefconfig ARCH=arm64 \
  CC="$CLANG_DIR/clang" \
  CROSS_COMPILE=aarch64-linux-gnu- \
  LD="$CLANG_DIR/ld.lld" \
  AR="$CLANG_DIR/llvm-ar" \
  NM="$CLANG_DIR/llvm-nm"

# 修复已知 include 问题
echo 'CFLAGS_hid-trace.o += -I$(src)' >> drivers/hid/Makefile
echo 'CFLAGS_cam_trace.o += -I$(src)' >> drivers/media/platform/msm/camera/cam_utils/Makefile
sed -i 's/#include <idtp9220.h>/#include "idtp9220.h"/' drivers/power/supply/renesas/idtp9220.c
sed -i 's|#include <ipa_i.h>|#include "../ipa_i.h"|' drivers/platform/msm/ipa/ipa_v3/dump/ipa_reg_dump.h

# 修复 andromeda dtsi（排除它或修复）
# andromeda 不是 cepheus，删除有问题的 overlay 引用
sed -i '/andromeda-sm8150-overlay.dtbo/d' arch/arm64/boot/dts/qcom/Makefile

echo "开始编译（内核 + cepheus DTB）..."
make -j32 ARCH=arm64 \
  CC="$CLANG_DIR/clang" \
  CROSS_COMPILE=aarch64-linux-gnu- \
  LD="$CLANG_DIR/ld.lld" \
  AR="$CLANG_DIR/llvm-ar" \
  NM="$CLANG_DIR/llvm-nm" \
  OBJCOPY="$CLANG_DIR/llvm-objcopy" \
  OBJDUMP="$CLANG_DIR/llvm-objdump" \
  STRIP="$CLANG_DIR/llvm-strip" \
  Image.gz dtbs \
  2>&1 | tee /home/lili/kernel-build/compile_v2.log

echo ""
echo "=== 编译结果 ==="
if [ -f arch/arm64/boot/Image.gz ]; then
    echo "✓ Image.gz OK"
    ls -lh arch/arm64/boot/Image.gz
    cp arch/arm64/boot/Image.gz /home/lili/kernel-build/Image.gz
else
    echo "✗ Image.gz 失败"
fi

# 检查 DTB
DTBO="arch/arm64/boot/dts/qcom/cepheus-sm8150-overlay.dtbo"
if [ -f "$DTBO" ]; then
    echo "✓ cepheus DTB OK"
    ls -lh $DTBO
    cp $DTBO /home/lili/kernel-build/
else
    echo "✗ cepheus DTB 失败"
fi

# 检查 base DTB
for dtb in arch/arm64/boot/dts/qcom/sm8150-xiaomi.dtb arch/arm64/boot/dts/qcom/sm8150-v2-xiaomi.dtb; do
    if [ -f "$dtb" ]; then
        echo "✓ $(basename $dtb) OK"
    fi
done
