#!/usr/bin/env bash
# Build the Temu Typist OS ISO.
#
# Run this on an Arch Linux host (physical, VM, or arch-chroot). It needs
# root (mkarchiso mounts things), ~10 GB free disk space and network access
# to download packages. Usage:
#
#     sudo ./build.sh
#
# Result: out/temutypist-os-<date>-x86_64.iso
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

if [ "${EUID}" -ne 0 ]; then
    echo "==> This script needs root (mkarchiso mounts loops/chroots). Re-running with sudo..."
    exec sudo -- "$(readlink -f "$0")" "$@"
fi

if ! command -v pacman >/dev/null 2>&1; then
    echo "!! This must run on Arch Linux (pacman not found)." >&2
    exit 1
fi

# --- build dependencies -----------------------------------------------------
# The archiso package pulls in mkarchiso and everything it needs on the host
# (xorriso, squashfs-tools, mtools, dosfstools, ...). The syslinux modules
# used for BIOS boot come from the syslinux package *inside* the image, so
# nothing else is required on the host.
if ! command -v mkarchiso >/dev/null 2>&1; then
    echo "==> Installing build tools: archiso"
    pacman -S --needed --noconfirm archiso
fi

# --- make sure the symlinks are real symlinks ---------------------------------
# Zip files / Windows extraction / GitHub web uploads flatten symlinks into
# regular text files. Recreate the four symlinks the profile relies on, so the
# build is correct no matter how the project files travelled:
#   localtime (timezone), display-manager.service (starts LightDM),
#   NetworkManager.service, systemd-timesyncd.service.
ln -sfn /usr/share/zoneinfo/Asia/Shanghai \
    profile/airootfs/etc/localtime
ln -sfn /usr/lib/systemd/system/lightdm.service \
    profile/airootfs/etc/systemd/system/display-manager.service
ln -sfn /usr/lib/systemd/system/NetworkManager.service \
    profile/airootfs/etc/systemd/system/multi-user.target.wants/NetworkManager.service
ln -sfn /usr/lib/systemd/system/systemd-timesyncd.service \
    profile/airootfs/etc/systemd/system/sysinit.target.wants/systemd-timesyncd.service

# --- sanity check the music folder -------------------------------------------
tracks=$(find profile/airootfs/usr/share/temutypist-music -maxdepth 1 -type f \
    \( -iname '*.mp3' -o -iname '*.ogg' -o -iname '*.opus' -o -iname '*.flac' \
       -o -iname '*.wav' -o -iname '*.m4a' -o -iname '*.aac' -o -iname '*.webm' \) | wc -l)
if [ "$tracks" -eq 0 ]; then
    echo "!! No audio files found in profile/airootfs/usr/share/temutypist-music"
    echo "!! -> the ISO will boot without music. Add your track(s) first."
    sleep 2
else
    echo "==> Startup music: $tracks track(s) in the image"
fi

# --- build -------------------------------------------------------------------
rm -rf work
echo "==> Running mkarchiso (this downloads packages and takes a while)..."
mkarchiso -v -w work -o out "$PWD/profile"

iso=$(ls -t out/*.iso | head -n 1)
echo
echo "================================================================"
echo " Build finished: $iso"
echo " Size: $(du -h "$iso" | cut -f1)"
echo
echo " Test in QEMU:  ./run-qemu.sh"
echo " Write to USB:  sudo dd if=\"$iso\" of=/dev/sdX bs=4M status=progress oflag=sync"
echo "================================================================"
