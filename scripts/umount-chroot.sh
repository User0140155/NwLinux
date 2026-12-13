#!/usr/bin/env bash
set -u
BUILD="${1:?путь к build}"
for m in $(awk -v p="$BUILD/chroot" 'index($2,p)==1 {print $2}' /proc/mounts | sort -r); do
  sudo umount -l "$m" 2>/dev/null && echo "umount: $m"
done
exit 0
