#!/usr/bin/env bash
HERE="$(cd "$(dirname "$0")/.." && pwd)"
ISO="${1:-$(ls -1 "$HERE"/nwlinux-*.iso 2>/dev/null | head -n1)}"
MODE="${2:-bios}"
DISK="${NW_DISK:-$HERE/nwlinux-test.qcow2}"
VGA="${NW_VGA:-std}"
[[ -f $DISK ]] || qemu-img create -f qcow2 "$DISK" 40G >/dev/null

if [[ -z ${NW_BOOT_DISK:-} && ! -f ${ISO:-} ]]; then
  echo "ISO не найден. Сначала: make iso"; exit 1
fi

ARGS=(-m "${NW_RAM:-4G}" -smp "${NW_CPUS:-4}"
      -drive file="$DISK",if=virtio,format=qcow2
      -device "VGA" -display gtk
      -device qemu-xhci -device usb-tablet
      -device intel-hda -device hda-duplex)
case $VGA in
  virtio) ARGS=("${ARGS[@]/VGA/virtio-vga}");;
  qxl)    ARGS=("${ARGS[@]/VGA/qxl-vga}");;
  *)      ARGS=("${ARGS[@]/VGA/VGA}");;
esac

if [[ -r /dev/kvm && -w /dev/kvm ]]; then ARGS+=(-enable-kvm -cpu host)
else
  echo "KVM недоступен - будет медленно. Доступ: sudo usermod -aG kvm \$USER и wsl --shutdown (sudo не нужен)."
  ARGS+=(-cpu max)
fi

[[ -z ${NW_BOOT_DISK:-} ]] && ARGS+=(-cdrom "$ISO" -boot d)

if [[ $MODE == uefi ]]; then
  CODE=""; VARS_SRC=""
  for d in /usr/share/OVMF /usr/share/edk2/ovmf /usr/share/qemu; do
    for c in OVMF_CODE_4M.fd OVMF_CODE.fd; do [[ -f $d/$c ]] && CODE="$d/$c" && break 2; done
  done
  for v in OVMF_VARS_4M.fd OVMF_VARS.fd; do [[ -f /usr/share/OVMF/$v ]] && VARS_SRC="/usr/share/OVMF/$v" && break; done
  if [[ -z $CODE || -z $VARS_SRC ]]; then
    echo "OVMF не найден. Установи: sudo apt install ovmf   (или запусти в режиме bios)"; exit 1
  fi
  VARS="$HERE/nwlinux-OVMF_VARS.fd"
  [[ -f $VARS ]] || cp "$VARS_SRC" "$VARS"
  ARGS+=(-drive if=pflash,format=raw,readonly=on,file="$CODE"
         -drive if=pflash,format=raw,file="$VARS")
fi
exec qemu-system-x86_64 "${ARGS[@]}"
