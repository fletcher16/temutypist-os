#!/usr/bin/env python3
"""Generate a gentle placeholder loop for the Temu Typist OS startup music.

Pure stdlib (no numpy) so it runs anywhere. The output is a seamless-ish
20 second ambient arpeggio, written as 16-bit mono WAV. Replace it with any
real audio file you like - the playback script accepts mp3/ogg/opus/flac/wav.
"""

import math
import struct
import sys
import wave

SR = 44100          # sample rate
DURATION = 20.0     # seconds
CHORD_LEN = 2.5     # seconds per chord
PEAK = 0.30         # final peak level (headroom)


def midi(note: float) -> float:
    """MIDI note number -> frequency in Hz."""
    return 440.0 * (2.0 ** ((note - 69) / 12.0))


def add_tone(buf, start_s, freq, length_s, amp, decay=3.0, harmonics=(1.0, 0.18, 0.06)):
    """Add a plucky tone (sine + a couple of harmonics) with a soft envelope."""
    start = int(start_s * SR)
    n = int(length_s * SR)
    end = min(len(buf), start + n)
    if end <= start:
        return
    for i in range(end - start):
        t = i / SR
        attack = min(1.0, t / 0.015)
        env = attack * math.exp(-decay * t)
        phase = 2.0 * math.pi * freq * t
        s = sum(a * math.sin(phase * h) for h, a in enumerate(harmonics, start=1))
        buf[start + i] += amp * env * s


def add_pad(buf, start_s, length_s, freqs, amp):
    """Add a quiet sustained chord with slow tremolo."""
    start = int(start_s * SR)
    n = int(length_s * SR)
    end = min(len(buf), start + n)
    if end <= start:
        return
    for i in range(end - start):
        t = i / SR
        # 0.6 s fade in / 0.9 s fade out
        fade = min(1.0, t / 0.6) * min(1.0, (length_s - t) / 0.9)
        trem = 0.82 + 0.18 * math.sin(2.0 * math.pi * 0.35 * t)
        s = sum(math.sin(2.0 * math.pi * f * t) for f in freqs) / len(freqs)
        buf[start + i] += amp * fade * trem * s


def main(out_path: str) -> None:
    n_samples = int(SR * DURATION)
    dry = [0.0] * n_samples

    # Cmaj - Am7 - Fmaj7 - G6, each played as a broken chord. MIDI note numbers:
    c_major = [60, 64, 67, 72]      # C4  E4  G4  C5
    a_minor = [57, 60, 64, 67]      # A3  C4  E4  G4
    f_major = [53, 57, 60, 64]      # F3  A3  C4  E4
    g_major = [55, 59, 62, 67]      # G3  B3  D4  G4

    progression = [c_major, a_minor, f_major, g_major]

    for bar in range(int(DURATION / CHORD_LEN)):
        chord = progression[bar % len(progression)]
        base = bar * CHORD_LEN

        # sustained pad under the arpeggio
        add_pad(dry, base, CHORD_LEN + 0.4,
                [midi(n - 12) for n in chord[:3]], 0.055)
        # broken chord (arpeggio)
        for step, note in enumerate(chord):
            add_tone(dry, base + step * 0.30, midi(note), 1.9, 0.16, decay=2.6)
        # sparkle on top, an octave up, every other bar
        if bar % 2 == 0:
            add_tone(dry, base + 1.5, midi(chord[-1] + 12), 0.9, 0.07, decay=5.0)

    # simple feedback delay for a bit of space (delay 0.33 s, feedback 0.32)
    wet = dry[:]
    delay = int(0.33 * SR)
    for i in range(delay, n_samples):
        wet[i] += 0.32 * wet[i - delay]

    # normalise to PEAK so the loop has consistent volume
    peak = max(abs(x) for x in wet) or 1.0
    scale = PEAK / peak
    frames = bytearray()
    for x in wet:
        v = int(max(-1.0, min(1.0, x * scale)) * 32767)
        frames += struct.pack("<h", v)

    with wave.open(out_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(frames))

    print(f"wrote {out_path} ({n_samples / SR:.1f}s, {len(frames)} bytes)")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "placeholder.wav")
