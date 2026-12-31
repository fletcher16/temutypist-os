TEMU TYPIST OS - STARTUP MUSIC
==============================

Every audio file in this folder is played (in filename order) on an endless
loop as soon as the desktop session starts.

  Supported:  .mp3  .ogg  .opus  .flac  .wav  .m4a  .aac  .webm

HOW TO USE YOUR OWN SONG
------------------------
1. Delete the placeholder file:
       rm 00-PLACEHOLDER-replace-me.wav
2. Copy your song(s) into this folder (in the ISO profile:
   profile/airootfs/usr/share/temutypist-music/).
3. Rebuild the ISO:  sudo ./build.sh

The files are sorted by name, so you can prefix them with numbers
(01-intro.mp3, 02-loop.mp3, ...) to control the order. The playlist loops
forever, so a single track simply repeats until you shut the machine down.

NOTE: this is a live ISO - the music is baked into the image. To change the
song you rebuild (or boot the ISO and drop files in, which lasts until
reboot).
