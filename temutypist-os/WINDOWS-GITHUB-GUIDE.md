# Building Temu Typist OS without Arch — Windows + GitHub (no installs)

You don't need Arch Linux, a VM, or any developer tools on your PC.
GitHub's servers build the ISO for you, for free, using the workflow already
included in this project (`.github/workflows/build-iso.yml`).

**You need:** a free GitHub account, this project (the `temutypist-os` folder),
a USB stick of 8 GB or more, and ~30 minutes.

---

## Step 1 — Get your song in (recommended before building)

Attach your audio file in the chat (paperclip 📎 or drag it into the message
box). I'll put it in `profile/airootfs/usr/share/temutypist-music/`, remove
the placeholder, and give you an updated zip.

*(You can also build first with the placeholder tune and add your song on
GitHub later — see the last section.)*

## Step 2 — Put the project on GitHub

1. Download `temutypist-os.zip` (from the chat) and extract it:
   right-click the zip → **Extract All…** → Extract. You now have a folder
   named `temutypist-os`.
2. Go to **github.com** → sign in (or **Sign up** — it's free).
3. Click the **+** (top right) → **New repository**.
   - Repository name: `temutypist-os`
   - Choose **Public**
   - Leave everything else unticked (no README, no .gitignore, no license)
   - Click **Create repository**.
4. On the new empty repo page, click the blue link
   **“uploading an existing file”**.
5. Open the extracted `temutypist-os` folder in File Explorer and **drag the
   whole `temutypist-os` folder** into the GitHub upload area (or select all
   the files/folders inside it and drag them in — either layout works).
   Wait until every file finishes uploading — you should see about 50 files,
   including the hidden-ish `.github` folder.
6. Scroll down, click the green **Commit changes** button
   (leave “Commit directly to the main branch” selected).

## Step 3 — Let GitHub build the ISO

1. On your repo page, click the **Actions** tab.
   - If you see “Workflows aren’t being run on this repository”: click
     **I understand my workflows, go ahead and enable them**.
   - The build may already be running (it starts automatically when you
     commit). Otherwise: click **Build Temu Typist OS ISO** in the left
     list → **Run workflow** button (right side) → green **Run workflow**.
2. Wait 15–30 minutes (refresh the page). A green check mark ✔ means done.
3. Click the finished run → scroll down to **Artifacts** →
   download **`temutypist-os-iso`** (a zip).
4. Extract that zip — inside is `temutypist-os-YYYY.MM.DD-x86_64.iso`
   (roughly 1.5–2 GB).

## Step 4 — Write the ISO to a USB stick (Windows)

> Everything on the USB stick will be erased. 8 GB minimum.

Easiest: **balenaEtcher** (free) — https://etcher.balena.io

1. Install and open Etcher.
2. **Flash from file** → pick the `.iso` you downloaded.
3. **Select target** → pick your USB stick.
4. **Flash!** Wait for “Flash completed”, then unplug.

*(Alternative: Rufus from https://rufus.ie — Device = your stick, SEL = the
ISO, START, and when asked choose “Write in DD image mode”.)*

## Step 5 — Boot it

1. Put the stick in the PC you want to run it on, restart it, and open the
   boot-menu key (usually **F12**, **F10**, **F8** or **Esc** right after
   power-on — depends on the PC brand).
2. Pick the USB entry (prefer one starting with **UEFI:**).
3. **Secure Boot must be off** — if the stick doesn't appear in the boot
   menu, enter the firmware settings (usually **F2**/**Del**) → Security →
   disable Secure Boot → save & exit.
4. The boot menu appears ~5 s, then it boots by itself:
   desktop → the Temu Typist wallpaper appears (locked in place) → your music
   starts looping → a small temutypist.com window appears in the bottom-right
   corner (a quarter of the screen, always on top, can't be closed).
5. No internet? Click the network icon in the top-right panel, pick your
   Wi-Fi, type the Wi-Fi password, then click the reload button (or press F5
   inside the small window).
6. To shut down: Start menu (top-left) → Log Out / Shut Down, or just hold
   the power button. Nothing is saved — every boot starts fresh.

---

## Changing things later (optional)

- **Swap the wallpaper:** on GitHub open
  `profile/airootfs/usr/share/backgrounds/temutypist/` → open
  `dragonfire.png` → trash-can icon (delete) → commit. Then **Add file →
  Upload files** in the same folder → drag your new picture in → make sure it
  is named **dragonfire.png** (PNG or JPEG content both fine) → commit. The
  wallpaper stays forced on every boot; if someone changes it on the
  desktop, it flips back within ~2 seconds.
- **Add / swap the song:** on GitHub open
  `profile/airootfs/usr/share/temutypist-music/` → **Add file → Upload files**
  → drag your mp3 in → commit. Delete `00-PLACEHOLDER-replace-me.wav` the same
  way (open it → trash-can icon → commit). Every commit to `main`
  automatically rebuilds the ISO (Actions tab → Artifacts).
- **If the first build fails at `pacman`:** rerun it once (Actions → the run
  → **Re-run all jobs**); transient mirror hiccups happen.
- **If the `.github` folder didn't make it into the repository** (Actions tab
  stays empty): in your repo click **Add file → Create new file**, type
  `.github/workflows/build-iso.yml` as the file name, paste the contents of
  `.github/workflows/build-iso.yml` from the zip, commit.
