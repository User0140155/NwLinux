#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build}"
VERSION="${VERSION:-0.0.1}"
LBDIR="${LBDIR:-$ROOT/tools/live-build}"

if [[ ! -x $LBDIR/frontend/lb ]]; then
  echo "ОШИБКА: нет $LBDIR. Запусти ./scripts/00-setup-host.sh (он скачает live-build)."; exit 1
fi
lb() {
  sudo env LIVE_BUILD="$LBDIR" \
    PATH="$LBDIR/frontend:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0="$LBDIR" \
    "$LBDIR/frontend/lb" "$@"
}

ver="$(lb --version 2>&1 | grep -oE '[0-9]{8}' | head -n1 || true)"
echo ">> live-build: ${ver:-неизвестная версия} ($LBDIR)"
if [[ -n $ver && $ver -lt 20230101 ]]; then
  echo "ОШИБКА: live-build слишком старый ($ver). Нужен 2023+."; exit 1
fi

mkdir -p "$BUILD"
cd "$BUILD"

LBHELP="$(lb config --help 2>&1 || true)"
OPTS=()
if grep -q -- '--bootloaders' <<<"$LBHELP"; then
  OPTS+=(--bootloaders "grub-efi,syslinux")
else
  OPTS+=(--bootloader syslinux)
fi
grep -q -- '--linux-flavours' <<<"$LBHELP" && OPTS+=(--linux-flavours amd64)
if grep -q -- '--chroot-squashfs-compression-type' <<<"$LBHELP"; then
  OPTS+=(--chroot-squashfs-compression-type "${COMPRESS:-zstd}")
fi

lb config \
  --distribution trixie \
  --architectures amd64 \
  --archive-areas "main contrib non-free non-free-firmware" \
  --debian-installer none \
  --binary-images iso-hybrid \
  --iso-application "NwLinux" \
  --iso-publisher "NwLinux Project" \
  --iso-volume "NwLinux-$VERSION" \
  --bootappend-live "boot=live components quiet locales=ru_RU.UTF-8 keyboard-layouts=us,ru modprobe.blacklist=vmwgfx" \
  --apt-recommends true \
  --memtest none \
  --mirror-bootstrap http://deb.debian.org/debian/ \
  --mirror-binary http://deb.debian.org/debian/ \
  --mirror-chroot http://deb.debian.org/debian/ \
  --mirror-chroot-security http://deb.debian.org/debian-security/ \
  --mirror-binary-security http://deb.debian.org/debian-security/ \
  "${OPTS[@]}"

if sudo grep -rlE 'ubuntu\.com' config 2>/dev/null | grep -q .; then
  echo ">> Заменяю зеркала Ubuntu на Debian в config/"
  sudo grep -rlE 'ubuntu\.com' config | sudo xargs sed -i \
    -e 's#http://security\.ubuntu\.com/ubuntu#http://deb.debian.org/debian-security#g' \
    -e 's#http://archive\.ubuntu\.com/ubuntu#http://deb.debian.org/debian#g' \
    -e 's#http://ports\.ubuntu\.com/ubuntu-ports#http://deb.debian.org/debian#g'
fi
if sudo grep -rnE 'ubuntu\.com' config 2>/dev/null; then
  echo "ОШИБКА: в config/ остались зеркала Ubuntu (см. выше)."; exit 1
fi
echo "lb config: ок"
