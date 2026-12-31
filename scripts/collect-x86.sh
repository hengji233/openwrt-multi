#!/usr/bin/env bash
set -euo pipefail

output=${1:?pass an output directory}
target=bin/targets/x86/64
shopt -s nullglob
images=("$target"/*-x86-64-generic-ext4-combined-efi.img.gz)
manifests=("$target"/*-x86-64.manifest "$target"/*-x86-64-generic.manifest)

if (( ${#images[@]} != 1 || ${#manifests[@]} != 1 )); then
  echo "Expected one x86/64 ext4 UEFI image and its package manifest" >&2
  exit 1
fi

required_packages=(apk-openssl kmod-r8168 luci-base luci-mod-admin-full uhttpd uhttpd-mod-ubus)
if [[ "$BUILD_PROFILE" == full || "$BUILD_PROFILE" == full-docker ]]; then
  required_packages+=(luci-app-passwall2 xray-core v2ray-geoip v2ray-geosite
    kmod-nft-tproxy luci-app-smartdns smartdns tcpdump)
fi
if [[ "$BUILD_PROFILE" == full-docker ]]; then
  theme_packages=(luci-theme-argon luci-theme-material luci-theme-vantage
    luci-app-vantage luci-app-vantage-traffic)
  required_packages+=(block-mount dockerd docker docker-compose luci-app-dockerman
    luci-app-homeassistant luci-compat luci-lib-taskd luci-lib-xterm taskd
    luci-theme-bootstrap "${theme_packages[@]}")
fi

for package in "${required_packages[@]}"; do
  if ! grep -q "^${package} - " "${manifests[0]}"; then
    echo "Missing required package in the image: ${package}" >&2
    exit 1
  fi
done

# These paths must be usable by unprivileged services in the packaged root.
roots=(build_dir/target-*/root-x86)
if (( ${#roots[@]} != 1 )); then
  echo "Expected one x86 root filesystem staging directory" >&2
  exit 1
fi
for entry in lib/libc.so:5 lib/libgcc_s.so.1:4 usr/lib:1 www/cgi-bin/luci:5; do
  path="${roots[0]}/${entry%:*}"
  mode=$(stat -Lc '%a' "$path")
  required=${entry##*:}
  if (( (8#$mode & required) != required )); then
    echo "Missing required access for other users: $path (mode $mode)" >&2
    exit 1
  fi
done

gzip -t "${images[0]}"
image_name=${images[0]##*/}
(
  cd "$target"
  awk -v file="$image_name" '$2 == file || $2 == "*" file { print }' sha256sums \
    | sha256sum --check --strict -
)

mkdir -p "$output"
cp "${images[0]}" "${manifests[0]}" \
  "$target"/{config,feeds,version}.buildinfo "$output/"
cp .config "$output/build.config"

{
  printf 'ImmortalWrt %s\n' "$IMMORTALWRT_TAG"
  printf 'Firmware profile: %s\n' "$BUILD_PROFILE"
  awk -F= '/^CONFIG_TARGET_ROOTFS_PARTSIZE=/ {print "Root partition: " $2 " MiB"}' .config
  printf 'Source commit: %s\n' "$(git rev-parse HEAD)"
  printf 'Build configuration commit: %s\n' "$GITHUB_SHA"
} > "$output/build-source.txt"

if [[ "$BUILD_PROFILE" == full-docker ]]; then
  mkdir -p "$output/theme-packages"
  # The previous full-docker image does not have these dashboard dependencies.
  for package in "${theme_packages[@]}" ucode-mod-nl80211 ucode-mod-rtnl; do
    apks=(bin/packages/*/*/"$package"-[0-9]*.apk)
    if (( ${#apks[@]} != 1 )); then
      echo "Expected one APK for $package" >&2
      exit 1
    fi
    cp "${apks[0]}" "$output/theme-packages/"
  done
  (cd "$output/theme-packages" && sha256sum -- *.apk > sha256sums)
fi

(
  cd "$output"
  sha256sum "$image_name" > sha256sums
)
