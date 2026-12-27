# ImmortalWrt 多设备固件

首个构建目标为 Dell Wyse 5070，基于 ImmortalWrt `v25.12.2` 的 `x86/64` 通用配置，产出 `ext4-combined-efi.img.gz`。保留上游网卡驱动和 LuCI；镜像内使用 `apk`。

换电脑或新开会话继续时，先读[项目交接记录](docs/HANDOFF.md)：包含已验证的固件、实机待办和缓存测试基线。

在 GitHub 仓库的 **Actions → Build ImmortalWrt x86/64 → Run workflow** 手动启动。完成后从本次运行的 **Artifacts** 下载镜像、SHA-256、软件包清单、最终配置及源码和 feeds 版本。首次建议用 U 盘从 F12 菜单启动，确认内置网口、LuCI 和内置盘识别。

`profile` 可选 `base`（基础版）或 `full`（主路由版）。完整版预装 PassWall2、XTLS 官方 Xray、SmartDNS 及其 LuCI 页面、`tcpdump`。具体 VLAN 和代理节点在实机上配置。

每次构建先校验上游源码提交，使用该版本固定的 feeds。交叉工具链和 C/C++ 编译缓存分别保存；工具链缓存按环境、上游提交和最终配置隔离，ccache 上限为 768 MiB，按周刷新。需要排查缓存问题时启用 `clean_cache`，本次运行不恢复或保存缓存。构建日志在失败运行的 Artifacts 中提供。
