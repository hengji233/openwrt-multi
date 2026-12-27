# 项目交接：Wyse 5070 固件

更新于 2026-12-27。项目代码和文档在 [hengji233/openwrt-multi](https://github.com/hengji233/openwrt-multi) 的 `main` 分支。换电脑后克隆仓库，或在已有副本拉取 `main`，把本页作为新会话的入口。源码编译走 GitHub Actions，本地不需要复制 ImmortalWrt 源码树或编译缓存。

## 已完成

Wyse 5070 使用 ImmortalWrt `v25.12.2`、`x86/64` 的 `generic` 目标和 UEFI ext4 整盘镜像。构建固定上游和 feeds；软件包格式为 `apk`。工作流为 [`.github/workflows/build-x86.yml`](../.github/workflows/build-x86.yml)，手动选择 `base` 或 `full`。

| 版本 | 已验证的构建 | 内容 |
|---|---|---|
| 基础版 `base` | [#3](https://github.com/hengji233/openwrt-multi/actions/runs/52070063267) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52070063267/artifacts/17963056545) | 约 19 MiB；含 LuCI、`uhttpd` 和常见板载网卡驱动 `kmod-r8168`。 |
| 主路由完整版 `full` | [#4](https://github.com/hengji233/openwrt-multi/actions/runs/52097348008) · [Artifact](https://github.com/hengji233/openwrt-multi/actions/runs/52097348008/artifacts/17976230532) | 约 42 MiB；增加 PassWall2 `26.12.1`、XTLS 官方 x86_64 Xray `26.12.22`、SmartDNS `48.4` 及 LuCI 页面、`tcpdump`。不含独立 `smartdns-ui`。 |

两份镜像都已下载并通过 SHA-256 和压缩完整性检查，软件包已核对 manifest，**尚未在实机启动验证**。两个版本的 `.img.gz` 文件同名，下载时按 Artifact 名称区分。Actions Artifacts 有保留期限；要长期留存，把镜像与 `sha256sums` 一并下载备份。

## 实机和组网待办

1. 先从 U 盘启动：解压 `.img.gz`，将 `.img` 写入 U 盘，5070 开机按 **F12** 选 UEFI USB。验证板载网口、LuCI、内置盘识别和断电后的自动启动。内置盘是否有 eMMC 尚未确认，可在 BIOS 或从 U 盘启动后用 `cat /proc/partitions` 查看是否有 `mmcblk*`。
2. 5070 接管主路由，旧设备转纯 AP。规划由 5070 提供 VLAN 网关、DHCP/DNS 和防火墙，AP 负责 SSID 到 VLAN 的桥接，并通过独立管理 VLAN 管理。尚未确定实际 VLAN ID、网口映射和 WAN 是否与 LAN 复用；配置前留一条可直连的管理路径。
3. 后续机型已确认有 ImmortalWrt 25.12.2 上游支持：[树莓派 4B](https://downloads.immortalwrt.org/releases/25.12.2/targets/bcm27xx/bcm2711/profiles.json) 用 `bcm27xx/bcm2711`、`rpi-4`；[小米 CR6608](https://downloads.immortalwrt.org/releases/25.12.2/targets/ramips/mt7621/profiles.json) 用 `ramips/mt7621`、`xiaomi_mi-router-cr6608`。两者尚未加入本仓库的 Actions。

## 缓存验证进度

- **工具链**按 Runner 环境、源码提交和最终配置隔离。基础版和完整版均已保存各自约 188 MiB 的缓存。#4 相对 #3 换了配置，因此工具链未命中；同配置热构建的恢复及耗时尚未验证。
- **`ccache`** 当前由工作流的 `CCACHE_MAXSIZE: 768MiB` 限制。这是 Runner 工作目录上限，不是 GitHub 缓存配额。#4 恢复了 #3 的 C/C++ 缓存，并保存了自己的缓存。#4 日志的 12.31% 包含继承统计；扣除 #3 后，#4 本轮命中 **3,585 / 28,327（12.66%）**，其中也可能包含本轮内的重复调用。缓存接近上限，#4 本轮增加 **1,523 次清理**。
- **下一次性能验证**：用相同源码和 `full` 配置热跑，恢复后、编译前清零统计，再对比工具链阶段耗时和实际命中率。若仍频繁清理，再试 2 GiB。本次只记录结果，尚未调大上限。`clean_cache` 仅跳过本次恢复和保存，不删除已有缓存。

仓库公开；路由器登录信息、私钥、Wi-Fi 凭据、代理订阅和节点配置通过私密渠道迁移。
