# Temu Typist OS

A custom **Arch Linux live ISO** (built with `archiso`) that, on every boot:

1. shows a small boot menu (5 s timeout, boots by itself),
2. auto-logs into a normal **Xfce desktop** (no password prompt),
3. sets the **Temu Typist OS wallpaper** ("Dragonfire Operative") — and
   **keeps it locked**: if someone changes it, it is restored within ~2 s,
4. **plays your music on endless loop**, and
5. **shows `https://temutypist.com` in a small permanent corner window**
   (a quarter of the screen, bottom-right, always on top, no close button —
   if it is closed anyway it re-opens within ~2 s), and has **no volume
   controls** (music plays at a fixed 70 % volume).

Everything is baked into the ISO — no installation needed, boots from USB on
BIOS or UEFI machines.

```
temutypist-os/
├── build.sh                 ← run this on Arch: builds out/temutypist-os-*.iso
├── run-qemu.sh              ← test the ISO in QEMU (BIOS or --uefi)
├── README.md
├── tools/                   ← generators for the placeholder tune + boot splash
└── profile/                 ← the archiso profile (this is the "distro")
    ├── profiledef.sh        ← ISO name/label, bootmodes, file permissions
    ├── packages.x86_64      ← every package baked into the image
    ├── pacman.conf
    ├── efiboot/             ← UEFI boot menu (systemd-boot)
    ├── syslinux/            ← BIOS boot menu + splash.png
    └── airootfs/            ← files overlaid into the live root filesystem
        ├── etc/
        │   ├── passwd · shadow · group · gshadow   ← user `player`, autologin group
        │   ├── sudoers.d/10-player                 ← passwordless sudo for player
        │   ├── lightdm/lightdm.conf.d/50-temutypist.conf  ← autologin → xfce
        │   ├── systemd/system/…                    ← enables lightdm, NetworkManager, timesyncd
        │   ├── polkit-1/rules.d/49-temutypist.rules ← Wi-Fi without admin prompt
        │   ├── xdg/autostart/temutypist-music.desktop    ← starts the music
        │   ├── xdg/autostart/temutypist-browser.desktop  ← starts the corner web widget
        │   ├── xdg/autostart/temutypist-wallpaper.desktop ← sets/locks the wallpaper
        │   ├── xdg/xfce4/…/xfce4-power-manager.xml  ← screens never blank/sleep
        │   ├── mkinitcpio.conf.d/archiso.conf       ← archiso initramfs hooks
        │   ├── pacman.d/hooks/                      ← build-time hooks (self-removing)
        │   ├── localtime → Asia/Shanghai, hostname, locale.conf, vconsole.conf
        ├── home/player/                            ← the live user's home
        ├── usr/local/bin/temutypist-music          ← mpv loop script
        ├── usr/local/bin/temutypist-browser        ← corner web-widget script (Firefox + watchdog)
        ├── usr/local/bin/temutypist-wallpaper      ← wallpaper setter + watchdog
        ├── usr/share/backgrounds/temutypist/dragonfire.png ← ★ the wallpaper
        ├── usr/lib/firefox/distribution/policies.json ← no first-run/telemetry pages
        └── usr/share/temutypist-music/             ← ★ put your song(s) HERE
```

## Requirements to build

- An **Arch Linux** host (real machine, VM, or `arch-chroot` from the Arch ISO)
- root, ~10 GB free disk space, internet access (downloads packages, ~2 GB)
- the `archiso` package (provides `mkarchiso`) — `build.sh` installs it for
  you if missing. The `syslinux` boot modules come from the `syslinux`
  package *inside* the image (already in `packages.x86_64`).

> **No Arch machine?** You can build in the cloud for free with GitHub
> Actions — see **[WINDOWS-GITHUB-GUIDE.md](WINDOWS-GITHUB-GUIDE.md)** for a
> click-by-click guide (Windows included, nothing to install). The workflow
> lives in `.github/workflows/build-iso.yml`.

## Quick start

```bash
cd temutypist-os

# 1. Pick your music (optional right now — a placeholder tune is included)
rm profile/airootfs/usr/share/temutypist-music/00-PLACEHOLDER-replace-me.wav
cp /path/to/your-song.mp3 profile/airootfs/usr/share/temutypist-music/

# 2. Build the ISO on Arch (~10–20 min first time)
sudo ./build.sh
#    → out/temutypist-os-2026.12.31-x86_64.iso

# 3. Smoke-test it in QEMU (no USB stick needed)
./run-qemu.sh                 # BIOS/SeaBIOS boot
./run-qemu.sh --uefi          # UEFI boot (needs: sudo pacman -S edk2-ovmf)

# 4. Write it to a USB stick
lsblk                         # find your stick, e.g. /dev/sdb (ALL DATA LOST!)
sudo dd if=out/temutypist-os-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

> **Firmware notes:** boot the stick in UEFI mode with **Secure Boot disabled**
> (the ISO is not signed). The same stick also boots on old BIOS machines.

## What happens on boot

| Step | What runs | Where it's configured |
|---|---|---|
| 1 | BIOS: syslinux menu / UEFI: systemd-boot menu, 5 s timeout | `profile/syslinux/`, `profile/efiboot/` |
| 2 | `systemd` → **LightDM** → auto-login as `player` → **Xfce** session | `etc/lightdm/lightdm.conf.d/50-temutypist.conf` |
| 3 | `/etc/xdg/autostart/temutypist-wallpaper.desktop` → `temutypist-wallpaper` → sets the wallpaper on every connected monitor, then re-checks every 2 s and puts it back if it was changed | `usr/local/bin/temutypist-wallpaper` |
| 4 | `/etc/xdg/autostart/temutypist-music.desktop` → `temutypist-music` → **mpv loops** everything in `/usr/share/temutypist-music` (PipeWire, unmuted, 70 % volume) | `usr/local/bin/temutypist-music` |
| 5 | `/etc/xdg/autostart/temutypist-browser.desktop` → waits up to ~45 s for the network, then opens `https://temutypist.com` in a **quarter-screen Firefox window** pinned to the **bottom-right corner**: always on top, all workspaces, no title bar, no close button. A watchdog re-pins it every 2 s and re-opens it if it was closed | `usr/local/bin/temutypist-browser` |
| 6 | Wi-Fi / wired network via **NetworkManager**; tray applet `nm-applet` connects without any admin password | `etc/polkit-1/rules.d/49-temutypist.rules` |

Firefox is pre-configured via enterprise policies: no telemetry, no
first-run/onboarding pages, no default-browser nag, homepage = the game.

## Accounts (live session)

| User | Password | Notes |
|---|---|---|
| `player` | `temutypist` | auto-logged in; `sudo` works without password |
| `root` | `temutypist` | reachable via `Ctrl+Alt+F2` (tty2) |

To change a password: generate a hash with `openssl passwd -6`, then replace
the hash in `profile/airootfs/etc/shadow`.

To make `player` a member of other groups (e.g. `wheel`), extend the last
field of `autologin:x:1001:player` and add the group to `etc/group`.

## Customizing

| I want to… | Edit this |
|---|---|
| change the wallpaper | replace `profile/airootfs/usr/share/backgrounds/temutypist/dragonfire.png` with your new image (keep the same file name — PNG or JPEG both work, e.g. save as `dragonfire.png`) |
| let people change the wallpaper themselves | delete `profile/airootfs/etc/xdg/autostart/temutypist-wallpaper.desktop` and rebuild |
| change the song / playlist | files in `profile/airootfs/usr/share/temutypist-music/` (mp3, ogg, opus, flac, wav, m4a, aac, webm; order = filename sort; loops forever) |
| change the website | `URL=` at the top of `profile/airootfs/usr/local/bin/temutypist-browser`, and `Homepage.URL` in `policies.json` |
| move the corner web widget to another corner | `CORNER=` at the top of `profile/airootfs/usr/local/bin/temutypist-browser` (`bottom-right` default; also `top-right`, `bottom-left`, `top-left`) |
| resize the corner web widget | the `WIDGET_W=$(( WA_W / 2 ))` / `WIDGET_H=$(( WA_H / 2 ))` lines in `temutypist-browser` (half width × half height = quarter screen now) |
| let the corner web widget be closed normally | delete the watchdog loop (`while true; do … done`, the block at the end of `usr/local/bin/temutypist-browser`) |
| bring the volume controls back | add `xfce4-pulseaudio-plugin` (panel icon) and `pavucontrol` (volume app) back to `profile/packages.x86_64` |
| change timezone | `profile/airootfs/etc/localtime` symlink (currently `Asia/Shanghai`) |
| change keyboard layout | `KEYMAP=…` in `profile/airootfs/etc/vconsole.conf` |
| change hostname | `profile/airootfs/etc/hostname` |
| add/remove software | `profile/packages.x86_64` |
| auto-login as a different user | `etc/lightdm/lightdm.conf.d/50-temutypist.conf` + the user in `passwd`/`shadow`/`group` |
| boot faster | shorten `timeout 5` in `efiboot/loader/loader.conf` and `TIMEOUT 50` (5 s, deciseconds) in `syslinux/syslinux.cfg` |

After any change: `sudo ./build.sh` again.

## Wallpaper — set and locked

The desktop wallpaper is **Dragonfire Operative**
(`profile/airootfs/usr/share/backgrounds/temutypist/dragonfire.png`) and it is
made *forced* in two layers:

1. **Set at every login.** `temutypist-wallpaper` (started by Xfce's autostart)
   asks `xrandr` for the connected monitors and writes the wallpaper into
   Xfce's settings for each of them with `xfconf-query`
   (`/backdrop/screen0/monitor<name>/workspace0/last-image`, style `5` =
   zoomed). This works on any monitor/TV/resolution because it uses the real
   monitor names found at boot (Xfce 4.20 only reads those per-monitor keys —
   a fixed `monitor0` default is ignored, a known 4.20 regression).
2. **A watchdog.** The same script re-checks the wallpaper every 2 seconds.
   If anything changes it (right-click → *Desktop Settings…*, a settings
   tool, another program), it is put back within ~2 s and the change is noted
   in `/tmp/temutypist-wallpaper.log`.

On top of that, the ISO is a **live image**: even if a value is changed, a
reboot restores the original state anyway.

In practice: the wallpaper cannot be changed from the desktop — the "Desktop
Settings" dialog simply won't stick.

- To un-force it: delete
  `profile/airootfs/etc/xdg/autostart/temutypist-wallpaper.desktop` (and
  optionally remove `usr/local/bin/temutypist-wallpaper`) and rebuild.
- To swap the picture: overwrite
  `profile/airootfs/usr/share/backgrounds/temutypist/dragonfire.png` with
  your image and rebuild. Any resolution works (it is scaled to fill the
  screen; 1920×1080 or larger looks best).

## Corner web widget — always there, can't be closed

`temutypist-browser` shows `https://temutypist.com` in a Firefox window that
is:

- **a quarter of the screen** — half the width × half the height of the free
  area (screen minus the Xfce panel),
- **pinned to the bottom-right corner, always on top**, visible on **every
  workspace**,
- **undecorated** — no title bar, so no close button, and
- **re-opened automatically** if it is closed anyway (Alt+F4, Ctrl+W,
  Ctrl+Shift+W, *Quit* in the Firefox menu, the task list's *Close*, …).

A watchdog runs every 2 seconds: it re-pins the window if it was
moved/resized, restores it if it was minimized, and re-opens it if it is
gone. The widget uses its own Firefox profile
(`~/.config/temutypist-widget-profile`) and window class `TemutypistWidget`,
so a normal Firefox opened from the menu is a separate window and does not
interfere.

How it works: `xdotool` finds the window and sets its size/position,
`xprop` strips the window decorations (Motif hints), `wmctrl` sets the
always-on-top + sticky window states (`xdotool`, `wmctrl` and `xorg-xprop`
are in `packages.x86_64` for this).

## Good to know

- **This is a live image.** The root filesystem is a read-only squashfs with a
  RAM overlay: nothing is ever written to the USB stick or internal disk, and
  changes you make in the running system disappear on reboot. To change
  something permanently, edit the profile and rebuild.
- **Image size** is roughly 1.5–2 GB, mostly `linux-firmware` (kept in so
  Wi-Fi works on as many laptops as possible).
- **No network at boot?** Firefox still opens (offline error page). Connect
  Wi-Fi from the tray (NetworkManager applet, top-right panel), then press
  reload — the game loads. Wired ethernet just works via DHCP.
- **No sound?** Check `/tmp/temutypist-music.log` and run
  `wpctl status` (or `alsamixer`) in a terminal (`xfce4-terminal` is on the
  panel menu). The player falls back to raw ALSA if PipeWire is unavailable,
  and to a silent null sink in VMs without an emulated sound card.
- **No volume controls** (on purpose): the panel has no volume icon and
  there is no volume app — `xfce4-pulseaudio-plugin` and `pavucontrol` were
  removed from `packages.x86_64`. The music always plays at the fixed 70 %
  volume that `temutypist-music` sets (via `wpctl`).
- **Debug logs:** `/tmp/temutypist-music.log`, `/tmp/temutypist-browser.log`,
  `/tmp/temutypist-wallpaper.log`.
- **Testing in QEMU:** needs `qemu-desktop` (`sudo pacman -S qemu-desktop
  edk2-ovmf`). `run-qemu.sh` gives the VM 4 GB RAM, user-mode networking
  (internet works) and an emulated HDA sound card wired to your host audio.
  Without KVM (inside another VM) it is slow but boots.
- **How the "distro" part works:** this profile mirrors the official
  `archiso` releng profile (archiso v92 layout): `profiledef.sh` +
  `packages.x86_64` + `airootfs/` overlay + boot configs; users are created
  the archiso way via `airootfs/etc/{passwd,shadow,group,gshadow}` (the
  overlay files win over `filesystem`'s defaults because they are listed as
  `backup` files in pacman). Arch's `/etc/pam.d/lightdm-autologin` only skips
  the password when the user is in the **`autologin` group** — that's why
  `etc/group` contains `autologin:x:1001:player`.

## What was checked, and what wasn't

Checked while writing this (in a Debian sandbox, which cannot run `mkarchiso`):

- every shell script passes `bash -n` and was dry-run with stub binaries
  (`mpv`, `wpctl`, `systemctl`, `nm-online`, `firefox`, plus `xrandr`,
  `xfconf-query`, `xfdesktop` for the wallpaper script and `xdotool`,
  `wmctrl`, `xprop` for the corner widget) — playlist building,
  waiting logic, the per-monitor property names (e.g. `monitoreDP-1`,
  `monitorHDMI-A-1`; disconnected outputs skipped) and the watchdog restore
  were all simulated and behave; the corner widget was verified the same
  way: on a 1920×1080 screen it is set to 960×523 at +960+523 (bottom-right
  quarter), gets the always-on-top + sticky states and no decorations, and
  it is re-pinned when moved/resized, restored when minimized and re-opened
  (fresh Firefox window, configured again) when closed;
- `policies.json` parses as JSON; the xfconf XML parses; `.desktop` files are
  well-formed; `passwd`/`shadow`/`group`/`gshadow` are consistent
  (`player` = uid/gid 1000, in `autologin`);
- the profile structure, file names, `profiledef.sh` syntax, template
  placeholders (`%ARCH%`, `%INSTALL_DIR%`, `%ARCHISO_UUID%`, `%KERNEL_PARAMS%`)
  and `file_permissions` entries follow archiso v92's `configs/releng`
  exactly (fetched from the archiso repo while writing).

Not checked (needs an Arch host): the actual `mkarchiso` run and a full boot.
If `build.sh` reports something, the message will point at the right file.
