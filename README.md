# ImmortalWrt 多设备固件

首个构建目标为 Dell Wyse 5070，基于 ImmortalWrt `v25.12.2` 的 `x86/64` 通用配置，产出 `ext4-combined-efi.img.gz`。保留上游网卡驱动和 LuCI；镜像内使用 `apk`。

换电脑或新开会话继续时，先读[项目交接记录](docs/HANDOFF.md)：包含已验证的固件、实机待办和缓存测试基线。

在 GitHub 仓库的 **Actions → Build ImmortalWrt x86/64 → Run workflow** 手动启动。完成后从本次运行的 **Artifacts** 下载镜像、SHA-256、软件包清单、最终配置及源码和 feeds 版本。首次建议用 U 盘从 F12 菜单启动，确认内置网口、LuCI 和内置盘识别。

`profile` 可选 `base`（基础版）、`full`（主路由版）或 `full-docker`（主路由加 Docker 和 Home Assistant 管理页）。`full` 预装 PassWall2、XTLS 官方 Xray、SmartDNS 及其 LuCI 页面、`tcpdump`。`full-docker` 另外预装 Docker Engine、CLI、Compose、Dockerman、`block-mount` 和 iStoreOS/LinkEase 的 `luci-app-homeassistant`。挂载 Docker 数据盘后，在 LuCI 的 **服务 → Home Assistant** 设置配置目录，再安装官方 Home Assistant Container。HACS 可手动安装。具体 VLAN 和代理节点在实机上配置。

`full-docker` 使用 32 MiB EFI 启动分区，根分区默认 4 GiB，可在构建时用 `docker_root=16` 生成 16 GiB 版（用标称 32 GB 或更大的启动盘）。`base`、`full` 的根分区仍为 300 MiB。镜像不会自动创建 `/opt` 数据分区。切换根分区大小前请把配置和数据备份到别处；分区大小不匹配时，x86 的 `sysupgrade` 可能改为整盘写入。

Wyse `full-docker` 内置 Bootstrap、Argon、Material 和 Vantage，并附 Vantage 仪表盘及可选的单设备流量统计。新增主题不会覆盖原主题；在 LuCI 的 **系统 → 系统 → 语言和界面 → 主题** 中切换。构建产物中的 `theme-packages/` 另含五个新增软件包、旧版缺少的仪表盘依赖和 SHA-256 校验文件。

每次构建先校验上游源码提交，使用该版本固定的 feeds。工具链缓存按环境、上游提交和最终配置隔离。选择默认的 `runner=github-hosted` 时，使用 GitHub Actions 缓存，ccache 上限为 768 MiB，缓存键按周刷新。构建日志在失败运行的 Artifacts 中提供。

### 本地 Runner 和缓存

在仓库中注册带 `wyse-5070` 标签的 Linux x64 Runner。Ubuntu 上先由管理员一次性安装编译依赖，构建任务本身不需要 `sudo`：

```bash
sudo apt-get update
sudo apt-get install -y \
  build-essential clang flex bison g++ gawk gcc-multilib g++-multilib \
  gettext git libncurses-dev libssl-dev python3-setuptools python3-pyelftools \
  rsync swig unzip zlib1g-dev file wget libelf-dev zstd
```

Runner 在线后，手动运行工作流并选择 `runner=local`。ccache、源码下载包和工具链保存在 Runner 用户的 `~/.cache/wyse-5070/`，不会被下次 checkout 清理，也不上传到 GitHub 缓存。ccache 默认上限为 **16 GiB**；可在仓库 **Settings → Secrets and variables → Actions → Variables** 设置 `WYSE_CCACHE_MAXSIZE`（例如 `8GiB` 或 `32GiB`）。该上限只限制 ccache，源码包、工具链和本轮构建目录另占磁盘。WSL 上也要核对虚拟盘所在的 Windows 分区剩余空间。

排查缓存时可启用 `clean_cache`：本地模式使用当轮临时缓存，GitHub 托管模式跳过恢复和保存；以往的缓存会保留。
