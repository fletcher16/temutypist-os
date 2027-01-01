#!/usr/bin/env bash
# shellcheck disable=SC2034
# Profile definition for Temu Typist OS - an Arch Linux based live image that
# auto-logs into a desktop, opens temutypist.com and plays your music.

iso_name="temutypist-os"
iso_label="TEMUTYPIST"
iso_publisher="Temu Typist OS <https://temutypist.com>"
iso_application="Temu Typist OS - Arch Linux live desktop"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="temutypist"
buildmodes=('iso')
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M' '-Xdict-size' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/etc/sudoers.d/10-player"]="0:0:440"
  ["/usr/local/bin/temutypist-browser"]="0:0:755"
  ["/usr/local/bin/temutypist-music"]="0:0:755"
  ["/usr/local/bin/temutypist-wallpaper"]="0:0:755"
  # /home/player is created/chowned/chmodded by mkarchiso automatically
  # (it processes every UID 1000-59999 user found in airootfs/etc/passwd).
)
