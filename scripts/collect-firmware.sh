#!/usr/bin/env bash
set -euo pipefail

output=${1:?pass an output directory}
shopt -s nullglob

required_packages=(apk-openssl luci-base luci-mod-admin-full uhttpd uhttpd-mod-ubus)
if [[ "$BUILD_DEVICE" == rpi4b ]]; then
  target=bin/targets/bcm27xx/bcm2711
  root_name=root-bcm27xx
  factory=("$target"/*-rpi-4-ext4-factory.img.gz)
  sysupgrade=("$target"/*-rpi-4-ext4-sysupgrade.img.gz)
  if (( ${#factory[@]} != 1 || ${#sysupgrade[@]} != 1 )); then
    echo "Expected one Raspberry Pi 4B ext4 factory image and one sysupgrade image" >&2
    exit 1
  fi
  images=("${factory[0]}" "${sysupgrade[0]}")
  manifests=("$target"/*-bcm27xx-bcm2711.manifest "$target"/*-bcm27xx-bcm2711-rpi-4.manifest)
else
  target=bin/targets/x86/64
  root_name=root-x86
  images=("$target"/*-x86-64-generic-ext4-combined-efi.img.gz)
  manifests=("$target"/*-x86-64.manifest "$target"/*-x86-64-generic.manifest)
  required_packages+=(kmod-r8168)
fi

if (( ${#images[@]} == 0 || ${#manifests[@]} != 1 )); then
  echo "Missing or ambiguous firmware output for $BUILD_DEVICE" >&2
  exit 1
fi

if [[ "$BUILD_PROFILE" == full || "$BUILD_PROFILE" == full-docker ]]; then
  required_packages+=(luci-app-passwall2 xray-core v2ray-geoip v2ray-geosite
    kmod-nft-tproxy luci-app-smartdns smartdns tcpdump)
fi
if [[ "$BUILD_PROFILE" == full-docker ]]; then
  required_packages+=(block-mount dockerd docker docker-compose luci-app-dockerman
    luci-app-homeassistant luci-compat luci-lib-taskd luci-lib-xterm taskd)
fi

for package in "${required_packages[@]}"; do
  if ! grep -q "^${package} - " "${manifests[0]}"; then
    echo "Missing required package in the image: ${package}" >&2
    exit 1
  fi
done

# These paths must be usable by unprivileged services in the packaged root.
roots=(build_dir/target-*/"$root_name")
if (( ${#roots[@]} != 1 )); then
  echo "Expected one $root_name filesystem staging directory" >&2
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

image_names=()
for image in "${images[@]}"; do
  image_name=${image##*/}
  image_names+=("$image_name")
  (
    cd "$target"
    awk -v file="$image_name" '$2 == file || $2 == "*" file { print }' sha256sums \
      | sha256sum --check --strict -
  )
done

gzip -t "${images[0]}"
if [[ "$BUILD_DEVICE" == rpi4b ]]; then
  metadata=$(mktemp)
  trap 'rm -f -- "$metadata"' EXIT
  # OpenWrt appends the upgrade metadata after the gzip stream.
  staging_dir/host/bin/fwtool -i "$metadata" -T "${sysupgrade[0]}" | gzip -t
  root_mib=$(sed -n 's/^CONFIG_TARGET_ROOTFS_PARTSIZE=//p' .config)
  python3 - "$metadata" "$root_mib" "${images[@]}" <<'PY'
import gzip
import json
import struct
import sys

metadata, root_mib, *images = sys.argv[1:]
with open(metadata, encoding="utf-8") as file:
    if "raspberrypi,4-model-b" not in json.load(file)["supported_devices"]:
        sys.exit("Upgrade image does not declare Raspberry Pi 4B support")

expected_sizes = [64 * 2048, int(root_mib) * 2048]
layouts = []
for image in images:
    with gzip.open(image, "rb") as file:
        mbr = file.read(512)
        if mbr[510:] != b"\x55\xaa":
            sys.exit(f"{image}: missing MBR signature")
        entries = [struct.unpack_from("<4xB3xII", mbr, 446 + 16 * index) for index in range(4)]
        if [entry[0] for entry in entries] != [0x0C, 0x83, 0, 0]:
            sys.exit(f"{image}: unexpected MBR partition types: {entries}")
        if [entry[2] for entry in entries[:2]] != expected_sizes:
            sys.exit(f"{image}: unexpected MBR partition sizes: {entries}")
        layouts.append(entries)
        file.seek(entries[1][1] * 512 + 1024 + 56)
        if file.read(2) != b"\x53\xef":
            sys.exit(f"{image}: missing ext4 superblock")

if layouts[0] != layouts[1]:
    sys.exit("Factory and sysupgrade partition layouts differ")
print(f"Verified Raspberry Pi 4B images: FAT boot 64 MiB, ext4 root {root_mib} MiB")
PY
fi

mkdir -p "$output"
cp "${images[@]}" "${manifests[0]}" \
  "$target"/{config,feeds,version}.buildinfo "$output/"
cp .config "$output/build.config"

{
  printf 'ImmortalWrt %s\n' "$IMMORTALWRT_TAG"
  printf 'Firmware profile: %s\n' "$BUILD_PROFILE"
  printf 'Source commit: %s\n' "$(git rev-parse HEAD)"
  printf 'Build configuration commit: %s\n' "$GITHUB_SHA"
} > "$output/build-source.txt"

(
  cd "$output"
  sha256sum "${image_names[@]}" > sha256sums
)
