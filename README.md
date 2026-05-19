# 小米9 Docker 内核 / Xiaomi Mi 9 (Cepheus) Docker Kernel

> 让你的小米9变成一台口袋服务器 🚀
> Turn your Xiaomi Mi 9 into a pocket server 🚀

## 这是什么？/ What is this?

这是为**小米9 (cepheus)**定制编译的 LineageOS 22.2 内核，启用了完整的 Docker/容器化支持。刷入后，你的小米9可以直接运行 Docker 容器，变成一台真正的 Linux 服务器。

This is a custom-compiled LineageOS 22.2 kernel for **Xiaomi Mi 9 (cepheus)** with full Docker/container support enabled. After flashing, your Mi 9 can run Docker containers natively, turning it into a real Linux server.

## 启用的内核功能 / Enabled Kernel Features

| 配置项 | 说明 |
|--------|------|
| `CONFIG_NAMESPACES=y` | 命名空间支持 |
| `CONFIG_PID_NS=y` | PID 命名空间 |
| `CONFIG_USER_NS=y` | 用户命名空间 |
| `CONFIG_NET_NS=y` | 网络命名空间 |
| `CONFIG_IPC_NS=y` | IPC 命名空间 |
| `CONFIG_UTS_NS=y` | UTS 命名空间 |
| `CONFIG_CGROUPS=y` | 控制组 |
| `CONFIG_CGROUP_DEVICE=y` | 设备控制组 |
| `CONFIG_CGROUP_PIDS=y` | PID 控制组 |
| `CONFIG_MEMCG=y` | 内存控制组 |
| `CONFIG_VETH=y` | 虚拟以太网设备 |
| `CONFIG_BRIDGE=y` | 网桥 |
| `CONFIG_BRIDGE_NETFILTER=y` | 网桥防火墙 |
| `CONFIG_OVERLAY_FS=y` | OverlayFS |
| `CONFIG_NETFILTER_XT_MATCH_IPVS=y` | IPVS 匹配 |

## 从零开始的完整教程 / Complete Guide from Stock MIUI

如果你的小米9还是原装 MIUI 系统，需要按以下步骤操作。  
**整个过程大约需要 1-2 小时，请确保手机电量 > 50%。**

---

### 第一步：准备工作

#### 需要的工具（电脑端）

| 工具 | 用途 | 位置 |
|------|------|------|
| ADB & Fastboot | 刷机工具 | [下载](https://developer.android.com/tools/releases/platform-tools) |
| 小米解锁工具 | 解锁 Bootloader | [下载](https://www.miui.com/unlock/index.html) |

#### 本仓库已包含的文件（rom/ 目录）

| 文件 | 大小 | 说明 |
|------|------|------|
| `rom/lineage-22.2-20251201-UNOFFICIAL-cepheus.zip` | 1.26 GB | LineageOS 22.2 完整 ROM |
| `rom/lineage-22.2-...-recovery.img` | 64 MB | LineageOS Recovery |
| `rom/Magisk.apk` | 11 MB | Root 工具 |
| `rom/Termux.apk` | 30 MB | Linux 终端环境 |
| `rom/Termux-Boot.apk` | 0.7 MB | 开机自启服务 |
| `boot_docker.img` | 18 MB | Docker 内核（本项目核心） |

> 所有刷机需要的文件本仓库已全部提供，只需额外下载 ADB 工具和小米解锁工具。

---

### 第二步：解锁 Bootloader

> ⚠️ 解锁会清除所有数据，请先备份！

1. 手机进入 **设置 → 我的设备 → 全部参数 → 连点MIUI版本 7次** 开启开发者选项
2. **设置 → 更多设置 → 开发者选项 → 设备解锁状态** → 绑定账号
3. 电脑安装 **小米解锁工具**，登录同一小米账号
4. 手机关机，**长按 电源键+音量减键** 进入 fastboot 模式
5. USB 连接电脑，在解锁工具中点击"解锁"
6. 等待解锁完成（可能需要等待 7 天后才能解锁）

---

### 第三步：刷入 LineageOS 22.2

1. 下载 LineageOS Recovery 和 ROM：
   - Recovery: `lineage-22.2-*-recovery-cepheus.img`
   - ROM: `lineage-22.2-*-nightly-cepheus-signed.zip`

2. 刷入 Recovery：
   ```bash
   # 手机进入 fastboot 模式（关机后长按 电源+音量减）
   fastboot flash recovery lineage-22.2-*-recovery-cepheus.img
   ```

3. 进入 Recovery：
   - 关机，**长按 电源键+音量加键**
   - 选择 **Factory Reset → Format data/factory reset**
   - 选择 **Apply Update → Apply from ADB**

4. 推送 ROM：
   ```bash
   adb sideload lineage-22.2-*-nightly-cepheus-signed.zip
   ```

5. 完成后选择 **Reboot system now**

---

### 第四步：Root (安装 Magisk)

1. 提取当前 boot.img：
   ```bash
   adb shell "dd if=/dev/block/by-name/boot of=/sdcard/boot.img"
   adb pull /sdcard/boot.img
   ```

2. 将 `boot.img` 和 `Magisk.apk` 推送到手机：
   ```bash
   adb install Magisk.apk
   adb push boot.img /sdcard/boot.img
   ```

3. 在手机上打开 Magisk → **安装 → 选择并修补一个文件** → 选择 `/sdcard/boot.img`

4. 修补完成后拉回电脑并刷入：
   ```bash
   adb pull /sdcard/Download/magisk_patched-*.img
   adb reboot bootloader
   fastboot flash boot magisk_patched-*.img
   fastboot reboot
   ```

5. 打开 Magisk 确认已 Root，进入 **设置**：
   - 超级用户 → 默认响应 → **允许**
   - 超级用户通知 → **无**

---

### 第五步：刷入 Docker 内核（本仓库）

> ⚠️ 先备份！Magisk 修补的 boot.img 就是你的备份。

#### 方法一：一键脚本

```bash
# Windows：双击运行
flash_windows.bat

# Linux/Mac
chmod +x flash_linux.sh && ./flash_linux.sh
```

#### 方法二：手动

```bash
# 备份当前 boot
adb shell "su -c 'dd if=/dev/block/by-name/boot of=/sdcard/boot_backup.img'"
adb pull /sdcard/boot_backup.img

# 进入 fastboot
adb reboot bootloader

# 刷入 Docker 内核
fastboot flash boot boot_docker.img
fastboot reboot
```

---

### 第六步：搭建服务器环境

刷入后手机就是一台支持 Docker 的 Linux 服务器了。推荐安装：

```bash
# 1. 安装 Termux（从 GitHub 下载 APK，不要用 Play 商店版）
# 2. 打开 Termux，执行：

# 基础包
pkg update && pkg install -y openssh proot-distro tmux

# 启动 SSH（电脑可远程连接）
sshd

# 安装 Ubuntu
proot-distro install ubuntu
proot-distro login ubuntu

# 在 Ubuntu 中安装工具
apt update && apt install -y python3 python3-pip nodejs npm git \
  curl wget htop tmux build-essential

# 安装 Docker（需要 root）
# 下载 Docker 静态二进制
curl -fsSL https://download.docker.com/linux/static/stable/aarch64/docker-28.1.1.tgz -o docker.tgz
tar xzf docker.tgz
cp docker/* /usr/local/bin/

# 启动 Docker daemon（需要 su）
su -c 'dockerd &'
su -c 'docker run hello-world'
```

---

### 第七步：验证 Docker 支持

```bash
# 推送验证脚本到手机
adb push verify_docker.sh /data/local/tmp/
adb shell "su -c 'sh /data/local/tmp/verify_docker.sh'"

# 或手动检查
adb shell "su -c 'zcat /proc/config.gz | grep CONFIG_PID_NS'"
# 应输出: CONFIG_PID_NS=y
```

---

## 恢复 / Recovery

如果刷入 Docker 内核后出现问题（如重启循环）：

### 方法一：自动恢复脚本

```bash
# Windows
recovery_windows.bat

# Linux/Mac
./recovery_linux.sh
```

### 方法二：手动恢复

```bash
# 长按 电源键+音量减键 10秒 进入 fastboot
fastboot flash boot boot_backup.img
fastboot reboot
```

### 方法三：没有备份

如果没有备份，重新进 Recovery 刷一遍 LineageOS 即可恢复。

## 内核信息 / Kernel Info

- **版本**: `4.14.356-openela-rc1-perf`
- **基于**: LineageOS 22.2 内核源码 (lineage-22.2 branch)
- **Defconfig**: `vendor/sm8150-perf_defconfig` + xiaomi cepheus configs
- **编译器**: Clang r536225 (Android prebuilt)
- **DTB**: 保留原始 LineageOS DTB（硬件完全兼容）

## 自行编译 / Build from Source

如果你想自己编译，参考 [build/BUILD.md](build/BUILD.md)。

## 用途场景 / Use Cases

刷入此内核后，你的小米9可以：

- 📦 **运行 Docker 容器** — 部署 Web 服务、数据库、Bot 等
- 🌐 **当作轻量服务器** — 8核 CPU + 8GB RAM + 230GB 存储
- 🤖 **跑 AI Bot** — Telegram Bot、微信自动回复等
- 🖥️ **Linux 桌面** — 通过 VNC 访问完整 XFCE 桌面
- 🔧 **开发环境** — Python、Node.js、Go 等全套工具链

## 已知问题 / Known Issues

- `wsa881x` 扬声器驱动日志有 `-22` 错误，但不影响正常使用
- 刷入后首次启动可能需要 1-2 分钟

## 免责声明 / Disclaimer

- ⚠️ **刷机有风险，请确保你了解相关操作**
- ⚠️ **请务必在刷入前备份你的 boot 分区**
- ⚠️ **本项目仅供学习交流，作者不对任何损失负责**
- 本内核仅适用于小米9 (cepheus) + LineageOS 22.2

## License

GPL v2 (与 Linux 内核许可证一致)

## 致谢 / Credits

- [LineageOS](https://lineageos.org/) — 基础 ROM 和内核源码
- [Google Android Prebuilt Clang](https://android.googlesource.com/) — 编译工具链
