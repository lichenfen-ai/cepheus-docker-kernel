#!/system/bin/sh
echo "===== Docker Kernel Verification ====="
echo ""
echo "--- Kernel Version ---"
uname -a
echo ""

echo "--- Docker Config Check ---"
PASS=0
FAIL=0

check_config() {
    val=$(zcat /proc/config.gz | grep "^$1=" 2>/dev/null)
    if [ -n "$val" ]; then
        echo "[PASS] $val"
        PASS=$((PASS+1))
    else
        echo "[FAIL] $1 not found or not enabled"
        FAIL=$((FAIL+1))
    fi
}

check_config CONFIG_NAMESPACES
check_config CONFIG_PID_NS
check_config CONFIG_USER_NS
check_config CONFIG_NET_NS
check_config CONFIG_IPC_NS
check_config CONFIG_UTS_NS
check_config CONFIG_CGROUPS
check_config CONFIG_CGROUP_DEVICE
check_config CONFIG_CGROUP_PIDS
check_config CONFIG_MEMCG
check_config CONFIG_VETH
check_config CONFIG_BRIDGE
check_config CONFIG_BRIDGE_NETFILTER
check_config CONFIG_OVERLAY_FS
check_config CONFIG_NETFILTER_XT_MATCH_IPVS

echo ""
echo "--- Result ---"
echo "Passed: $PASS / $((PASS+FAIL))"
if [ $FAIL -eq 0 ]; then
    echo "ALL CHECKS PASSED! Docker support is ready."
else
    echo "WARNING: $FAIL checks failed."
fi

echo ""
echo "--- System Info ---"
echo "Uptime: $(uptime)"
echo "Memory: $(cat /proc/meminfo | grep MemTotal)"
echo "CPU cores: $(cat /proc/cpuinfo | grep processor | wc -l)"
echo ""
echo "===== Verification Complete ====="
