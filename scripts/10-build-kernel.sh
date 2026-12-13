#!/usr/bin/env bash
set -euo pipefail

KERNEL_VERSION="${KERNEL_VERSION:-7.3.8}"
MAJOR="${KERNEL_VERSION%%.*}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/kernel/src"
OUT="$ROOT/live-build/config/packages.chroot"
TARBALL="linux-$KERNEL_VERSION.tar.xz"
BASE_URL="https://cdn.kernel.org/pub/linux/kernel/v${MAJOR}.x"

wget -q -O sha256sums.asc "$BASE_URL/sha256sums.asc"
grep " $TARBALL\$" sha256sums.asc | sha256sum -c - \
  || { echo "ОШИБКА: контрольная сумма не совпала"; exit 1; }

if [[ ! -d linux-$KERNEL_VERSION ]]; then
  echo ">> Распаковываю"
  tar xf "$TARBALL"
fi
cd "linux-$KERNEL_VERSION"

echo ">> Конфигурация"
make defconfig
./scripts/config \
  -e SQUASHFS -e SQUASHFS_XZ -e SQUASHFS_ZSTD -e OVERLAY_FS -e ISO9660_FS -e UDF_FS \
  -e BLK_DEV_LOOP -e EXT4_FS -e BTRFS_FS -e XFS_FS -e VFAT_FS -e NTFS3_FS -e EXFAT_FS \
  -e FUSE_FS -e CGROUPS -e NAMESPACES -e USER_NS -e PID_NS -e NET_NS \
  -e DRM -m DRM_AMDGPU -m DRM_I915 -m DRM_NOUVEAU -m DRM_RADEON -m DRM_VIRTIO_GPU -m DRM_QXL -m DRM_VMWGFX -m DRM_BOCHS \
  -m VIRTIO_PCI -m VIRTIO_BLK -m VIRTIO_NET -m VIRTIO_SCSI -m VIRTIO_BALLOON \
  -m BLK_DEV_NVME -m ATA_PIIX -m SATA_AHCI -m USB_STORAGE -m USB_XHCI_HCD -m USB_EHCI_HCD \
  -m E1000 -m E1000E -m R8169 -m IGB -m IWLWIFI -m IWLMVM -m ATH9K -m RTW88 -m BT -m BT_HCIBTUSB \
  -m SND_HDA_INTEL -m SND_HDA_CODEC_HDMI -m SND_HDA_CODEC_REALTEK -m SND_USB_AUDIO \
  -m HYPERV -m FB_EFI -e EFI -e EFI_STUB -e EFI_VARS \
  -e SECURITY -e SECCOMP -e BPF_SYSCALL \
  --set-str LOCALVERSION "-nw" \
  -d DEBUG_INFO -d DEBUG_INFO_BTF -d MODULE_SIG_ALL -e MODULES
./scripts/config --set-str SYSTEM_TRUSTED_KEYS "" --set-str SYSTEM_REVOCATION_KEYS ""
make olddefconfig

echo ">> Компиляция ($(nproc) потоков) - это 30–90 минут"
rm -f ../linux-*"${KERNEL_VERSION}"*.deb
make -j"$(nproc)" bindeb-pkg \
  KDEB_PKGVERSION="${KERNEL_VERSION}-1nw1" \
  KBUILD_BUILD_USER=nwos KBUILD_BUILD_HOST=nwbuild

echo ">> Копирую .deb в live-build"
rm -f "$OUT"/linux-image-*.deb "$OUT"/linux-headers-*.deb
cp ../linux-image-"${KERNEL_VERSION}"*-nw_*.deb "$OUT"/
cp ../linux-headers-"${KERNEL_VERSION}"*-nw_*.deb "$OUT"/ 2>/dev/null || true
ls -lh "$OUT"
echo "Готово. Дальше: scripts/20-build-iso.sh"
