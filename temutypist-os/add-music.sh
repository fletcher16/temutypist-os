#!/usr/bin/env bash
# Add your song(s) to Temu Typist OS.
#
#   ./add-music.sh /path/to/yoursong.mp3
#   ./add-music.sh ~/Downloads/*.mp3
#
# Copies the files into the folder that gets baked into the ISO and removes
# the placeholder tune. Then rebuild with:  sudo ./build.sh
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

MUSIC_DIR="profile/airootfs/usr/share/temutypist-music"

if [ "$#" -eq 0 ]; then
    echo "Usage: $0 <audio-file> [more files...]"
    echo
    echo "Example:  $0 ~/Music/mysong.mp3"
    echo "Tip: type './add-music.sh ' (with a space), then drag the audio file"
    echo "     from your file manager into the terminal window - the path is"
    echo "     filled in for you - and press Enter."
    exit 1
fi

added=0
for f in "$@"; do
    if [ ! -f "$f" ]; then
        echo "skip (not a file): $f"
        continue
    fi
    ext="${f##*.}"
    ext="${ext,,}"
    case "$ext" in
        mp3|ogg|opus|flac|wav|m4a|aac|webm)
            cp -- "$f" "$MUSIC_DIR/"
            echo "added: $(basename "$f")"
            added=$((added+1))
            ;;
        *)
            echo "skip (unsupported file type .$ext - use mp3, wav, ogg, flac, opus, m4a, aac or webm): $f"
            ;;
    esac
done

if [ "$added" -gt 0 ]; then
    rm -f "$MUSIC_DIR/00-PLACEHOLDER-replace-me.wav"
    echo
    echo "Done - $added track(s) ready. Now build the ISO:  sudo ./build.sh"
fi
