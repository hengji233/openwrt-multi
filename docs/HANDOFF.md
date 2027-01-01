# 项目交接：Wyse 5070 固件

更新于 2027-01-01。仓库是 [hengji233/openwrt-multi](https://github.com/hengji233/openwrt-multi)。**Wyse 实机从 USB 启动，`/opt` 尚未独立挂载；4 GiB 和 12 GiB 主题更新版均已通过 QEMU 验证。**

新会话先运行 `git status --short --branch`，然后读本页。Home Assistant 的代码和最新记录在 [`build/wyse-5070-homeassistant`](https://github.com/hengji233/openwrt-multi/tree/build/wyse-5070-homeassistant) 分支，尚未合入 `main`，从远端恢复时应使用该分支。

## 已完成

Wyse 5070 使用 ImmortalWrt `v25.12.2`、`x86/64` 的 `generic` 目标和 UEFI ext4 整盘镜像。构建固定上游和 feeds；软件包格式为 `apk`。工作流为 [`.github/workflows/build-x86.yml`](../.github/workflows/build-x86.yml)，手动选择 `base`、`full` 或测试分支的 `full-docker`。

| 版本 | 已验证的构建 | 内容 |
|---|---|---|
| 基础版 `base` | [#3](https://github.com/hengji233/openwrt-multi/actions/runs/52070063267) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52070063267/artifacts/17963056545) | 约 19 MiB；含 LuCI、`uhttpd` 和常见板载网卡驱动 `kmod-r8168`。 |
| 主路由完整版 `full` | [#4](https://github.com/hengji233/openwrt-multi/actions/runs/52097348008) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52097348008/artifacts/17976230532) | 约 42 MiB；增加 PassWall2 `26.12.1`、XTLS 官方 x86_64 Xray `26.12.22`、SmartDNS `48.4` 及 LuCI 页面、`tcpdump`。不含独立 `smartdns-ui`。 |
| 主路由完整版 `full`（本地 Runner） | [#5](https://github.com/hengji233/openwrt-multi/actions/runs/52120430462) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52120430462/artifacts/17982354979)；[#6](https://github.com/hengji233/openwrt-multi/actions/runs/52128186242) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52128186242/artifacts/17985235653) | 两轮均约 42 MiB，软件包清单一致。 |
| 主路由加 Docker 和 Home Assistant 管理页 `full-docker` | [#11](https://github.com/hengji233/openwrt-multi/actions/runs/52346025491)（启动失败，留档复现） | 测试分支，压缩镜像约 134 MiB；包含 `luci-app-homeassistant`、Dockerman、Docker 和 Compose。EFI 32 MiB，根分区 4 GiB。 |
| 权限修复版 `full-docker` | [GitHub 预发行版](https://github.com/hengji233/openwrt-multi/releases/tag/wyse-5070-v25.12.2-full-docker-4g-fix1)，配置提交 `00f9b57` | 约 134 MiB，EFI 32 MiB、ext4 根分区 4 GiB。通过文件权限检查、SHA-256、gzip 和 QEMU UEFI 启动检查。 |

表中的镜像均已保存并通过 SHA-256 和压缩完整性检查，软件包已核对 manifest。不同构建的 `.img.gz` 文件同名，下载时按 Artifact 或 Release 名称区分。Actions Artifacts 有保留期限；要长期留存，把镜像与 `sha256sums` 一并下载备份。

#11 的镜像、`sha256sums`、软件包清单和构建信息已另存到这台 WSL 的 `~/.local/share/wyse-5070/firmware/full-docker-4g-11/`，从该目录复验了校验和及 gzip 完整性。此目录在 Git 工作区外，远端留档见 [#11 Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52346025491/artifacts/18074941214)。

## #11 启动故障

- 实机在挂载日志后回车无响应；QEMU 以 UEFI 从虚拟 U 盘启动原版 #11，同样能挂载 4 GiB ext4 根分区，但停在 `procd: - ubus -`，本地控制台和 LuCI 都没起来。镜像只有启动分区、根分区和一个很小的 GPT 第 128 项（GRUB 保留区），没有 `/opt` 或第 3 分区。仅停用自动挂载脚本不会解除卡顿。
- 本地 Runner 服务设有 `UMask=0077`。原工作流在拉取源码和 feeds、解包工具链时继承了它，之后 `make` 前设置的 `umask 022` 不会修正已生成文件的权限。#11 工具链归档里的 `libc.so` 与 `libgcc_s.so.1` 分别是 `0755` 和 `0644`，解包到镜像后却变成了 `0700` 和 `0600`，非 root 的 `ubusd` 无法读取所需库。LuCI 入口在 Git 里为 `0755`，拉取后也成了 `0700`。保持分区不变，在临时镜像副本中修正系统库、相关目录和 LuCI 入口权限后，回车能进入控制台，LuCI 返回登录页。
- 工作流在拉取源码和 feeds 前设置 `umask 022`，本地工具链恢复保留归档权限，并更换缓存键以重新生成工具链归档。已有源码下载目录和本地 ccache 可继续复用。收集镜像前会检查系统库、目录和 LuCI 入口的访问权限。树莓派 4B 分支已同步修复并通过镜像校验，见[树莓派交接文档](https://github.com/hengji233/openwrt-multi/blob/build/rpi4b-homeassistant/docs/HANDOFF.md)。
- [首次调度 #13](https://github.com/hengji233/openwrt-multi/actions/runs/52807716269) 排队约两小时；重启空闲 Runner 后，[#14](https://github.com/hengji233/openwrt-multi/actions/runs/52829000848) 仍未分配，两次均取消。已绕过队列，用 `00f9b57` 的同一套工作流步骤直接构建，使用原 Runner 用户、本地缓存和相同的 Windows 盘隔离。工作目录为 `/var/lib/wyse-github-runner/manual-wyse-00f9b57.3j18ry/`，服务名 `wyse-manual-build-00f9b57.service`，构建日志 `/tmp/opencode/wyse-direct-build.cwHGyG/build.log`。
- 直接构建耗时 **1 小时 1 分 39 秒**，结束后 Ubuntu NTP 已恢复。修复镜像 `immortalwrt-x86-64-generic-ext4-combined-efi.img.gz`、校验和和构建信息已保存至 `~/.local/share/wyse-5070/firmware/full-docker-4g-fixed-00f9b57/`，并上传至上表的 GitHub 预发行版，远端 SHA-256 与本地一致。该原始镜像在 QEMU 从虚拟 U 盘正常启动，本地回车进入 shell，`192.168.1.1` 返回 LuCI 登录页。虚拟机首次配置没有生成 `wan`，但实机已确认存在 `wan`。

## Wyse 5070 主题更新版

- 4 GiB 主题版（构建配置 `849e676`）于 WSL 构建，耗时 **1 小时 1 分 35 秒**。归档：`~/.local/share/wyse-5070/firmware/full-docker-4g-themes-849e676/`。通过镜像 SHA-256 和 QEMU UEFI USB 检查，分区布局与 `00f9b57` 一致。已验证 Bootstrap、Argon、Material、Vantage 登录页切换，以及 Vantage 仪表盘和流量统计的 RPC 对象注册。
- `theme-packages/` 含五个新增软件包（Argon、Material、Vantage 主题、Vantage 仪表盘与流量统计）、旧版缺少的 `ucode-mod-nl80211` 和 `ucode-mod-rtnl`，以及 SHA-256 校验文件。QEMU 使用旧 `00f9b57` 镜像，校验后用 `apk --no-network --allow-untrusted add /mnt/*.apk` 成功从本地安装以上七包；单独导出的 `.apk` 无签名，校验只对本归档使用。装完保持原主题，可从 LuCI 手动切换。
- 12 GiB 发布页最初只上传了镜像及构建相关文件，现已补传 [独立主题包](https://github.com/hengji233/openwrt-multi/releases/download/wyse-5070-v25.12.2-full-docker-12g-themes/theme-packages.zip) 和 [ZIP 校验文件](https://github.com/hengji233/openwrt-multi/releases/download/wyse-5070-v25.12.2-full-docker-12g-themes/theme-packages.zip.sha256)，同样归档于本地 12 GiB 目录。12 GiB 镜像本身已经内置主题，无需另装，前往 LuCI **系统 → 系统 → 语言和界面 → 主题** 即可切换。若实机菜单只有 Bootstrap，先用 `apk info | grep '^luci-theme-'` 和 `uci -q show luci.themes` 区分包是否安装、主题是否注册。
- 4 GiB 旧修复版和主题版清单均使用 `firewall4`、`iptables-nft`、`ip6tables-nft`。主题版 QEMU 验证两个 `iptables` 命令均返回 `(nf_tables)`，且 `inet fw4` 表存在。Docker 配置里提及 legacy 的内容是注释；Home Assistant LuCI 的启动脚本使用 Docker 的 host 网络，不替换防火墙后端。
- 12 GiB 主题版（构建配置 `2cf4f13`）复用 4 GiB 版的软件包重新生成镜像。独立 rootfs 镜像的填充改用 `truncate`，避免构建时分配整个分区大小的缓冲区。成品归档：`~/.local/share/wyse-5070/firmware/full-docker-12g-themes-2cf4f13/`，下载见 [GitHub 预发行版](https://github.com/hengji233/openwrt-multi/releases/tag/wyse-5070-v25.12.2-full-docker-12g-themes)，远端 SHA-256 与本地一致。压缩包约 142 MiB，展开为 12,918,750,720 字节，已验证 32 MiB EFI 与 12 GiB ext4 分区和文件系统。与旧修复版一样，主 GPT 和分区表校验有效，镜像没有可用的备份 GPT。
- 12 GiB 版通过 QEMU UEFI USB、控制台、四种 LuCI 主题及回切测试；Vantage 的两个 RPC 对象已注册，IPv4/IPv6 的 `iptables` 均使用 `(nf_tables)`，`inet fw4` 表已加载。用户回传的旧版实机检查也确认两个命令均走 `(nf_tables)`，并加载了 `inet fw4`、`inet passwall2`。12 GiB 版尚无实机验证回传。
- LuCI 的 iptables 兼容视图显示 `DOCKER-*` 链不等于系统在用 legacy 后端。固定版本的 LuCI 在找不到 `iptables-legacy-save` 时会回退到普通 `iptables-save`，可能将 nft 后端的兼容规则误报为 legacy。[LuCI PR #9738](https://github.com/openwrt/luci/pull/9738) 针对这一点，记录时尚未合并；本固件未回移植该修复。
- `docker_root=12` 面向标称 16 GB 的 USB 盘。全新刷写的默认 LAN 地址为 `192.168.1.1`。4 GiB 和 12 GiB 属于不同分区布局；扩容版应先在备用 U 盘试启动，刷写前离盘备份并核对配置和数据，尤其是迁入的 PassWall2 地理规则文件和 SmartDNS 上游文件。

## Wyse 5070 实机验证

- 用户回传的 SSH 只读检查确认：实机运行 ImmortalWrt `25.12.2`（`r38135-0c4cd0f9920a`），识别到两个不同的 PCI 物理网口。LAN 为 `br-lan`，桥接 `eth0`；WAN 绑定 `eth1`。两个接口均为 `up=1`，尚未验证 WAN 上游地址和联网能力。
- `/dev/root` 为 USB 上的 `/dev/sda2`，是总容量 `3.9G` 的可读写 ext4；`/etc` 直接在根分区，`/opt` 尚未独立挂载。内核识别了 Intel SDHCI 控制器但初始化不可移除卡失败，未出现可用的 `mmcblk*`；下次维护可在 BIOS 检查 `EMMC Device`。数据盘尚未确认。
- 局域网管理地址、PCI 对应关系和容量细节在这台 WSL 的 `~/.local/share/wyse-5070/deployment-notes.md`。

## 启动、升级和组网待办

1. 确认 WAN 取得预期地址并能上网；核对内置盘识别和断电后的自动启动。若需要从备用测试 U 盘启动，可将镜像写入 U 盘，开机按 **F12** 选 UEFI USB。
2. 选定独立数据盘并挂载 `/opt`，验证 Docker 和 **服务 → Home Assistant**，再演练同为 4 GiB 布局的升级并核对配置、数据。
3. 5070 接管主路由，旧设备转纯 AP。规划由 5070 提供 VLAN 网关、DHCP/DNS 和防火墙，AP 负责 SSID 到 VLAN 的桥接，并通过独立管理 VLAN 管理。尚未确定实际 VLAN ID；配置前留一条可直连的管理路径。
4. [树莓派 4B](https://github.com/hengji233/openwrt-multi/blob/build/rpi4b-homeassistant/docs/HANDOFF.md) 权限修复版已保存到 WSL，尚未实机验证。后续机型 [小米 CR6608](https://downloads.immortalwrt.org/releases/25.12.2/targets/ramips/mt7621/profiles.json) 上游目标为 `ramips/mt7621`、`xiaomi_mi-router-cr6608`，尚未加入本仓库的 Actions。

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
