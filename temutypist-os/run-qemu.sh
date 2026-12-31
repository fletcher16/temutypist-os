#!/usr/bin/env bash
# Boot the built Temu Typist OS ISO in QEMU for a quick test.
#
#   ./run-qemu.sh             # newest ISO in out/, BIOS/SeaBIOS boot
#   ./run-qemu.sh --uefi      # boot through UEFI (needs edk2-ovmf)
#   ./run-qemu.sh path/to.iso # pick a specific ISO
#
# Needs: qemu-desktop (qemu-system-x86_64), optionally edk2-ovmf for UEFI.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

USE_UEFI=0
ISO=""
for arg in "$@"; do
    case "$arg" in
        --uefi) USE_UEFI=1 ;;
        *) ISO="$arg" ;;
    esac
done

if [ -z "$ISO" ]; then
    ISO=$(ls -t out/*.iso 2>/dev/null | head -n 1 || true)
fi
if [ -z "$ISO" ] || [ ! -f "$ISO" ]; then
    echo "usage: $0 [--uefi] [path/to/iso]" >&2
    echo "       (no ISO found in out/ - run ./build.sh first)" >&2
    exit 1
fi

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "!! qemu-system-x86_64 not found. Install it with:" >&2
    echo "   sudo pacman -S qemu-desktop edk2-ovmf" >&2
    exit 1
fi

# --- pick an audio backend that actually exists on this host ---------------
# 'pa' works with both PulseAudio and pipewire-pulse (it exposes the same
# socket); otherwise fall back to raw ALSA.
AUDIODEV="alsa"
if [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -S "${XDG_RUNTIME_DIR}/pulse/native" ]; then
    AUDIODEV="pa"
fi
echo "==> QEMU audio backend: $AUDIODEV"

# --- KVM if available, otherwise TCG (slow but works) ------------------------
ACCEL=(-cpu max)
if [ -r /dev/kvm ] && [ -w /dev/kvm ]; then
    ACCEL=(-enable-kvm -cpu host)
fi

COMMON=(
    -smp 2 -m 4096
    -machine q35
    -vga virtio
    -device qemu-xhci -device usb-tablet
    -device ich9-intel-hda -device hda-duplex,audiodev=snd0
    -audiodev "${AUDIODEV},id=snd0"
    -netdev user,id=n0 -device virtio-net-pci,netdev=n0
    "${ACCEL[@]}"
)

if [ "$USE_UEFI" -eq 1 ]; then
    OVMF_CODE=""
    OVMF_VARS=""
    for d in /usr/share/edk2/x64 /usr/share/edk2-ovmf/x64 /usr/share/ovmf/x64; do
        if [ -f "$d/OVMF_CODE.4m.fd" ]; then
            OVMF_CODE="$d/OVMF_CODE.4m.fd"; OVMF_VARS="$d/OVMF_VARS.4m.fd"; break
        elif [ -f "$d/OVMF_CODE.fd" ]; then
            OVMF_CODE="$d/OVMF_CODE.fd"; OVMF_VARS="$d/OVMF_VARS.fd"; break
        fi
    done
    if [ -z "$OVMF_CODE" ] || [ ! -f "$OVMF_CODE" ]; then
        echo "!! OVMF firmware not found. Install: sudo pacman -S edk2-ovmf" >&2
        exit 1
    fi
    VARS_COPY=$(mktemp /tmp/temutypist-ovmf-vars.XXXXXX.fd)
    cp "$OVMF_VARS" "$VARS_COPY"
    echo "==> Booting (UEFI): $ISO"
    exec qemu-system-x86_64 "${COMMON[@]}" \
        -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
        -drive if=pflash,format=raw,file="$VARS_COPY" \
        -drive file="$ISO",media=cdrom,readonly=on
fi

echo "==> Booting (BIOS): $ISO"
exec qemu-system-x86_64 "${COMMON[@]}" \
    -boot order=d \
    -drive file="$ISO",media=cdrom,readonly=on
