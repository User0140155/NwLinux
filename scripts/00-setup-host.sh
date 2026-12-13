#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

if [[ $EUID -eq 0 ]]; then
  echo "Запускай от обычного пользователя (sudo спросит сам)."; exit 1
fi
case "$ROOT" in
  /mnt/*) echo "ОШИБКА: проект лежит на диске Windows ($ROOT). Перенеси его в ~/nwlinux"; exit 1;;
esac

sudo apt update
sudo apt install -y \
  make rsync fakeroot cpio xz-utils zstd dpkg-dev gnupg curl wget git \
  debootstrap debian-archive-keyring xorriso squashfs-tools mtools dosfstools \
  grub-pc-bin grub-efi-amd64-bin syslinux syslinux-utils isolinux \
  qemu-system-x86 ovmf eatmydata

LBDIR="$ROOT/tools/live-build"
if [[ -x $LBDIR/frontend/lb ]]; then
  echo ">> live-build уже есть в tools/live-build, обновляю"
  git -C "$LBDIR" fetch --tags --quiet || true
else
  mkdir -p "$ROOT/tools"
  git clone https://salsa.debian.org/live-team/live-build.git "$LBDIR"
fi

tag="$(git -C "$LBDIR" tag -l '*20250814*' | head -n1 || true)"
if [[ -n $tag ]]; then
  git -C "$LBDIR" checkout --quiet "$tag" && echo ">> live-build: тег $tag"
else
  echo ">> тег 20250814 не найден, использую текущую ветку"
fi

sudo git config --system --add safe.directory "$LBDIR" 2>/dev/null || true

chmod +x "$LBDIR"/frontend/lb "$LBDIR"/scripts/build/* 2>/dev/null || true
echo "live-build: $(LIVE_BUILD="$LBDIR" "$LBDIR/frontend/lb" --version 2>&1 | head -n1)"
echo "Готово. Дальше: make iso"
