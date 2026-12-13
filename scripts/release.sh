#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="${VERSION:-0.0.1}"
ISO="nwlinux-$VERSION-amd64.iso"
[[ -f $ISO ]] || { echo "Нет $ISO. Сначала: make iso"; exit 1; }
sha256sum "$ISO" > "$ISO.sha256"
echo "SHA256: $(cut -d' ' -f1 "$ISO.sha256")"
git rev-parse --git-dir >/dev/null 2>&1 || { echo "Это не git-репозиторий (git init)"; exit 1; }
git tag -a "v$VERSION" -m "NwLinux $VERSION" 2>/dev/null || echo "Тег v$VERSION уже есть"
if [[ ${1:-} == --publish ]]; then
  git push origin main "v$VERSION"
  gh release create "v$VERSION" "$ISO" "$ISO.sha256" --title "NwLinux $VERSION Alpha" --prerelease \
     --notes-file CHANGELOG.md
  echo "Релиз опубликован."
else
  echo "Дальше: git push origin main v$VERSION && gh release create v$VERSION $ISO $ISO.sha256 --prerelease --notes-file CHANGELOG.md"
fi
