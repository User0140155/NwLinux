#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
case "$ROOT" in /mnt/*) echo "Перенеси проект с диска Windows в ~/nwlinux"; exit 1;; esac
exec make -C "$ROOT" iso
