# 项目交接：Wyse 5070 固件

更新于 2026-12-31。仓库是 [hengji233/openwrt-multi](https://github.com/hengji233/openwrt-multi)。**树莓派 4B `full-docker` 权限修复版已构建并通过镜像校验，取代旧版 #12；尚未在树莓派实机启动验证。**

新会话先运行 `git status --short --branch`，然后读本页。Wyse 的测试分支是 [`build/wyse-5070-homeassistant`](https://github.com/hengji233/openwrt-multi/tree/build/wyse-5070-homeassistant)，树莓派 4B 的测试分支是 [`build/rpi4b-homeassistant`](https://github.com/hengji233/openwrt-multi/tree/build/rpi4b-homeassistant)。两个测试分支均未合入 `main`。

## 已完成

Wyse 5070 使用 ImmortalWrt `v25.12.2`、`x86/64` 的 `generic` 目标和 UEFI ext4 整盘镜像。构建固定上游和 feeds；软件包格式为 `apk`。工作流为 [`.github/workflows/build-x86.yml`](../.github/workflows/build-x86.yml)，手动选择 `base`、`full` 或测试分支的 `full-docker`。

| 版本 | 已验证的构建 | 内容 |
|---|---|---|
| 基础版 `base` | [#3](https://github.com/hengji233/openwrt-multi/actions/runs/52070063267) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52070063267/artifacts/17963056545) | 约 19 MiB；含 LuCI、`uhttpd` 和常见板载网卡驱动 `kmod-r8168`。 |
| 主路由完整版 `full` | [#4](https://github.com/hengji233/openwrt-multi/actions/runs/52097348008) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52097348008/artifacts/17976230532) | 约 42 MiB；增加 PassWall2 `26.12.1`、XTLS 官方 x86_64 Xray `26.12.22`、SmartDNS `48.4` 及 LuCI 页面、`tcpdump`。不含独立 `smartdns-ui`。 |
| 主路由完整版 `full`（本地 Runner） | [#5](https://github.com/hengji233/openwrt-multi/actions/runs/52120430462) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52120430462/artifacts/17982354979)；[#6](https://github.com/hengji233/openwrt-multi/actions/runs/52128186242) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52128186242/artifacts/17985235653) | 两轮均约 42 MiB，软件包清单一致。 |
| Wyse 主路由加 Docker 和 Home Assistant 管理页 `full-docker` | [权限修复预发行版](https://github.com/hengji233/openwrt-multi/releases/tag/wyse-5070-v25.12.2-full-docker-4g-fix1) | 约 134 MiB，EFI 32 MiB、根分区 4 GiB。已通过虚拟机启动和 LuCI 登录页验证；替代启动有问题的 #11。 |

表中的镜像都已下载并通过 SHA-256 和压缩完整性检查，软件包已核对 manifest，**尚未在实机启动验证**。镜像 `.img.gz` 文件同名，下载时按 Artifact 名称区分。Actions Artifacts 有保留期限；要长期留存，把镜像与 `sha256sums` 一并下载备份。

#11 的镜像、`sha256sums`、软件包清单和构建信息已另存到这台 WSL 的 `~/.local/share/wyse-5070/firmware/full-docker-4g-11/`，从该目录复验了校验和及 gzip 完整性。此目录在 Git 工作区外；若换电脑，请从上表的 Artifact 下载或复制这个目录。

## 树莓派 4B 首版

- [`full-docker` #12](https://github.com/hengji233/openwrt-multi/actions/runs/52385987587) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52385987587/artifacts/18091237136)。使用构建配置提交 `3e3190c`，本地 x64 Runner 首次交叉编译，ARM64 工具链未命中缓存，耗时 56 分 17 秒。期间只保留 Hyper-V 同步，WSL 日志未记录跳变，结束后已恢复 `systemd-timesyncd`。
- `factory.img.gz` 和 `sysupgrade.img.gz` 各约 126 MiB，已验证 SHA-256、gzip、升级元数据和相同的 MBR 布局：64 MiB FAT 启动分区和 4 GiB ext4 根分区。软件包清单确认包含 ARM64 目标的 Xray、PassWall2、SmartDNS、Docker、Compose、Dockerman 和专用 Home Assistant 页面。
- 两份旧镜像仅留档于 `~/.local/share/wyse-5070/firmware/rpi4b-full-docker-4g-12/`。实际检查确认两份镜像的根分区内容一致，其中 `/usr/lib` 和 `/www/cgi-bin/luci` 均为 `0700`。ARM64 首编没有解包缓存引起的系统库权限错误，但源码拉取继承了 Runner 的 `UMask=0077`。
- 修复在拉取源码和 feeds 前设置 `umask 022`，解包本地归档时保留原权限，更新工具链缓存键并加入权限检查。新镜像通过校验后，用测试盘刷入 `factory` 验证 LuCI，单独挂载 `/opt` 后再测 HA 容器及同布局升级。刷写说明见 [README](../README.md#树莓派-4b-测试版)。
- 权限修复版使用构建配置提交 `f5f7c53`，WSL 直接构建耗时 **54 分 39 秒**，结束后 Ubuntu NTP 已恢复。两份新镜像各约 126 MiB，已验证 SHA-256、gzip、升级元数据和相同的 MBR 布局。已直接检查镜像中的根分区：两份根分区内容相同，`libc.so` 为 `0755`、`libgcc_s.so.1` 为 `0644`、`/usr/lib` 和 `/www/cgi-bin/luci` 均为 `0755`。镜像、校验和、构建信息及权限检查结果保存在 `~/.local/share/wyse-5070/firmware/rpi4b-full-docker-4g-fixed-f5f7c53/`。

## 启动、升级和组网待办

1. 在已通过虚拟机启动的 Wyse 权限修复版上，验证 **服务 → Home Assistant** 页面、Docker 启动和单独挂载 `/opt`，再演练同布局升级和数据保留。
2. 再从 U 盘启动：解压 `.img.gz`，将 `.img` 写入 U 盘，5070 开机按 **F12** 选 UEFI USB。验证板载网口、LuCI、内置盘识别和断电后的自动启动。内置盘是否有 eMMC 尚未确认，可在 BIOS 或从 U 盘启动后用 `cat /proc/partitions` 查看是否有 `mmcblk*`。
3. 5070 接管主路由，旧设备转纯 AP。规划由 5070 提供 VLAN 网关、DHCP/DNS 和防火墙，AP 负责 SSID 到 VLAN 的桥接，并通过独立管理 VLAN 管理。尚未确定实际 VLAN ID、网口映射和 WAN 是否与 LAN 复用；配置前留一条可直连的管理路径。
4. [树莓派 4B](https://downloads.immortalwrt.org/releases/25.12.2/targets/bcm27xx/bcm2711/profiles.json) 首版在 `build/rpi4b-homeassistant` 分支测试，配置与刷写说明见 [README](../README.md#树莓派-4b-测试版)。[小米 CR6608](https://downloads.immortalwrt.org/releases/25.12.2/targets/ramips/mt7621/profiles.json) 用 `ramips/mt7621`、`xiaomi_mi-router-cr6608`，尚未加入本仓库的 Actions。

## 后续规划：Home Assistant

- `full-docker` 叠加 `full`、Docker、`block-mount`、Dockerman 和 iStoreOS/LinkEase 的专用 `luci-app-homeassistant`。应用和任务服务源码固定到提交。在 LuCI 的 **服务 → Home Assistant** 首次部署时拉取[官方 Home Assistant Container](https://www.home-assistant.io/installation/linux/#install-home-assistant-container)，让容器和固件分别升级。HACS 仅手动启用。需要 Supervisor 和应用（Add-ons）时，考虑单独设备或虚拟机运行 Home Assistant OS。
- [首次构建 #7](https://github.com/hengji233/openwrt-multi/actions/runs/52186758576) 的软件包编译成功，但约 364 MiB 的根文件系统装不进原先的 300 MiB 分区。[#8](https://github.com/hengji233/openwrt-multi/actions/runs/52193584696) 是已校验的 2 GiB 测试版。#11 已校验为 4 GiB 根分区，首次启动前约 3.51 GiB 可用，没有自动创建独立 `/opt` 分区。`base` 和 `full` 仍用 300 MiB，跨布局刷写前备份配置和盘上数据。
- 正式部署时，在独立 ext4 数据分区上挂载 `/opt`：Docker 默认使用 `/opt/docker`，Home Assistant 的 `/config` 可绑定到 `/opt/homeassistant/config`。验证数据盘先于 Docker 挂载，另做离盘备份，并在虚拟机演练固件升级后数据仍可用。

## 本地 Runner 交接

- **环境**：Ubuntu 22.04 WSL2，仓库级 Runner 名称 `wyse-5070-wsl`，标签 `wyse-5070`；由 `wyse-github-runner.service` 以 `github-runner` 用户运行。GitHub 已确认在线、等待任务。已安装编译依赖，使用 Runner 用户验证了 64 位 C、32 位 C++、`fakeroot` 和 Python 依赖。
- **磁盘**：Runner 工作目录 `/var/lib/wyse-github-runner/` 在 Linux ext4 上，底层虚拟盘是 `F:\WSL\Ubuntu-22.04\ext4.vhdx`。本地缓存写到 `/var/lib/wyse-github-runner/.cache/wyse-5070/` 后会占用 F 盘空间，和能否直接访问 `/mnt/f` 无关。核查时 Windows F 盘约有 721 GiB 可用。
- **隔离和 DNS**：服务最初屏蔽整个 `/mnt`，导致无法读取 `/etc/resolv.conf` 指向的 `/mnt/wsl/resolv.conf`。现有 `/etc/systemd/system/wyse-github-runner.service.d/10-wsl.conf` 保留对 Windows 盘和 WSL 互操作的隔离，同时允许读取 DNS。若再次离线，先用 `systemctl status wyse-github-runner.service`、`journalctl -u wyse-github-runner.service -n 40` 和 GitHub 仓库的 Runner 列表核对。
- **时钟回拨**：#9 的 `mklibs` 和 #10 的 `f2fs-tools` 均因 `newly created file is older than distributed files` 中止。当时 WSL 约每 31 秒回拨 1.4–1.5 秒。#11 用相同提交、暂时停用 `systemd-timesyncd` 并保留 Hyper-V 同步，37 分 31 秒完成，期间日志未记录时钟跳变。构建结束后 `systemd-timesyncd` 已恢复，未永久修改设置。若需长期配置，可参照 [Ubuntu on WSL 的时间同步说明](https://ubuntu.com/wsl/docs/stable/explanation/time-sync/)避免两套机制同时校时。
- **工作流**：默认 `runner=github-hosted`；手动选 `runner=local` 才走本机。本地模式保留干净 checkout，将 ccache、源码下载包和工具链放到工作区外，构建使用 4 个并行任务。ccache 默认 16 GiB，可用仓库变量 `WYSE_CCACHE_MAXSIZE` 调整；它不限制源码包、工具链或构建目录。`clean_cache` 使用临时目录或跳过 GitHub 缓存，不删除既有缓存。配置和依赖安装见 [README](../README.md#本地-runner-和缓存)。
- **已验证**：`actionlint`、Bash 语法、checkout 后缓存保留、工具链归档恢复及临时缓存隔离均已验证。这些检查不代替实际固件构建。

## 缓存验证进度

- **GitHub 托管基线**：基础版和完整版各保存了约 188 MiB 的工具链缓存。#4 更换了配置，因此工具链未命中。#4 的下载与工具链阶段耗时 **1:09:51**，固件编译耗时 **27:12**。768 MiB 是托管构建的 ccache 本地上限；扣除继承统计，#4 本轮命中 **3,585 / 28,327（12.66%）**，新增 **1,523 次清理**。
- **本地冷热对照**：两轮均用工作流提交 `178f214`，`runner=local`、`profile=full`、`clean_cache=false`。总耗时从 **1:02:51** 降到 **29:49**，减少 **33:02（约 53%）**。#4 用的是另一套机器和环境，只作背景参考。

| 指标 | #5 冷构建 | #6 热构建 |
|---|---:|---:|
| 工具链归档精确命中 | 否 | 是 |
| 下载与工具链阶段 | 46:46 | 13:47 |
| `make prepare` | 42:25 | 13:20 |
| 固件编译阶段 | 13:58 | 13:45 |
| ccache 命中率（可缓存调用） | 2,262 / 14,975（15.11%） | 3,146 / 14,972（21.01%） |
| ccache 日志容量 | 0.9 / 16 GiB | 1.6 / 16 GiB |

节省的时间主要来自下载和工具链阶段；热跑的 `make prepare` 仍花约 13 分钟编译内核（日志 `target/linux/compile` 约 777 秒）。两轮均未在日志中报告 ccache 清理；命中率包含每轮内的重复调用。热跑后用 `du -sh` 看，持久目录中 ccache 约 1.7 GiB、下载包约 1.3 GiB、工具链归档约 596 MiB。目前没有必要上调 16 GiB；若以后继续优化耗时，先看如何安全复用内核构建产物。

仓库公开；路由器登录信息、私钥、Wi-Fi 凭据、代理订阅和节点配置通过私密渠道迁移。
