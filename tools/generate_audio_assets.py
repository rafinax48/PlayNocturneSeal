#!/usr/bin/env python3
"""Synthesize 11 distinct looping dark-anime/occult BGM tracks and 6 SFX WAVs."""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BGM_DIR = ROOT / "assets" / "audio" / "bgm"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
SR = 22050


def midi_to_hz(m: int) -> float:
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def write_wav(path: Path, samples: list[float], peak: float = 0.72) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    max_val = max((abs(s) for s in samples), default=1.0)
    scale = (peak / max_val) if max_val > 1e-6 else 1.0
    data = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * scale))
        data.extend(struct.pack("<h", int(v * 32767.0)))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(bytes(data))


def synth_tone(freq: float, t: float, timbre: str) -> float:
    p = freq * t * 2.0 * math.pi
    if timbre == "bell":
        return 0.65 * math.sin(p) + 0.25 * math.sin(p * 2.0) + 0.14 * math.sin(p * 3.01)
    if timbre == "koto":
        return 0.6 * math.sin(p) + 0.28 * math.sin(p * 2.0) + 0.15 * math.sin(p * 4.0)
    if timbre == "organ":
        return 0.55 * math.sin(p) + 0.3 * math.sin(p * 2.0) + 0.2 * math.sin(p * 3.0) + 0.1 * math.sin(p * 4.0)
    if timbre == "saw":
        phase = (freq * t) % 1.0
        return 2.0 * phase - 1.0
    if timbre == "square":
        return 1.0 if ((freq * t) % 1.0) < 0.48 else -1.0
    if timbre == "bass":
        return 0.78 * math.sin(p) + 0.22 * math.sin(p * 2.0)
    return math.sin(p)


def add_note(buf: list[float], start_s: float, dur_s: float, midi: int, amp: float, timbre: str, decay: float = 5.0) -> None:
    if midi <= 0:
        return
    freq = midi_to_hz(midi)
    i0 = int(start_s * SR)
    n = int(dur_s * SR)
    total = len(buf)
    for k in range(n):
        t = k / SR
        env = min(1.0, t / 0.008) * math.exp(-decay * t)
        val = synth_tone(freq, t, timbre) * env * amp
        idx = (i0 + k) % total  # Wrap around for seamless loop tail
        buf[idx] += val


def add_kick(buf: list[float], start_s: float, amp: float = 0.55) -> None:
    i0 = int(start_s * SR)
    n = int(0.18 * SR)
    total = len(buf)
    phase = 0.0
    for k in range(n):
        t = k / SR
        freq = 125.0 * math.exp(-16.0 * t) + 42.0
        phase += 2.0 * math.pi * freq / SR
        env = math.exp(-14.0 * t)
        buf[(i0 + k) % total] += math.sin(phase) * env * amp


def add_hat(buf: list[float], start_s: float, amp: float = 0.16) -> None:
    i0 = int(start_s * SR)
    n = int(0.05 * SR)
    total = len(buf)
    seed = 1234567 + i0
    for k in range(n):
        t = k / SR
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (seed / 0x3FFFFFFF) - 1.0
        env = math.exp(-65.0 * t)
        buf[(i0 + k) % total] += noise * env * amp


def build_track(spec: dict) -> list[float]:
    bpm = spec["bpm"]
    steps = 32  # 16th-note loop (2 bars of 4/4, or 8 beats)
    step_s = 60.0 / bpm / 2.0  # 8th-note steps -> 32 steps = 4 bars (16 beats)
    total_samples = int(round(steps * step_s * SR))
    buf = [0.0] * total_samples

    melody = spec["melody"]
    bass = spec["bass"]
    arp = spec["arp"]
    lead_timbre = spec["lead"]
    arp_timbre = spec.get("arp_timbre", "koto")
    kick_steps = set(spec.get("kicks", [0, 4, 8, 12, 16, 20, 24, 28]))
    hat_steps = set(spec.get("hats", [2, 6, 10, 14, 18, 22, 26, 30]))

    for s in range(steps):
        t0 = s * step_s
        m_note = melody[s % len(melody)]
        if m_note > 0:
            add_note(buf, t0, step_s * 1.75, m_note, 0.36, lead_timbre, decay=spec.get("lead_decay", 4.2))
        b_note = bass[s % len(bass)]
        if b_note > 0:
            add_note(buf, t0, step_s * 1.9, b_note, 0.42, "bass", decay=3.5)
        a_note = arp[s % len(arp)]
        if a_note > 0:
            add_note(buf, t0, step_s * 0.9, a_note, 0.22, arp_timbre, decay=6.5)
        if s in kick_steps:
            add_kick(buf, t0, spec.get("kick_amp", 0.46))
        if s in hat_steps:
            add_hat(buf, t0, spec.get("hat_amp", 0.14))

    return buf


def generate_all_bgm() -> None:
    tracks = {
        "menu.wav": {
            "bpm": 96,
            "lead": "bell",
            "arp_timbre": "bell",
            "lead_decay": 2.8,
            "kick_amp": 0.25,
            "hat_amp": 0.06,
            "kicks": [0, 8, 16, 24],
            "hats": [4, 12, 20, 28],
            "melody": [69, 0, 72, 0, 76, 0, 74, 0, 72, 0, 69, 0, 64, 0, 0, 0, 69, 0, 76, 0, 77, 0, 76, 0, 72, 0, 71, 0, 69, 0, 0, 0],
            "bass": [45, 0, 0, 0, 45, 0, 0, 0, 41, 0, 0, 0, 40, 0, 0, 0],
            "arp": [57, 64, 65, 64, 57, 64, 69, 64],
        },
        "stage_01.wav": {
            "bpm": 108,
            "lead": "bell",
            "arp_timbre": "koto",
            "kicks": [0, 6, 8, 16, 22, 24],
            "melody": [69, 71, 72, 0, 76, 0, 72, 71, 69, 0, 64, 0, 69, 71, 72, 0, 76, 77, 76, 0, 72, 71, 69, 0, 64, 69, 71, 0, 69, 0, 0, 0],
            "bass": [45, 0, 45, 0, 41, 0, 40, 0, 45, 0, 45, 0, 43, 0, 40, 0],
            "arp": [57, 60, 64, 60, 57, 64, 65, 64],
        },
        "stage_02.wav": {
            "bpm": 116,
            "lead": "koto",
            "arp_timbre": "bell",
            "kicks": [0, 4, 10, 16, 20, 26],
            "melody": [74, 0, 76, 79, 81, 0, 79, 76, 74, 72, 69, 0, 72, 74, 0, 0, 76, 79, 81, 0, 84, 81, 79, 76, 74, 0, 72, 69, 72, 0, 0, 0],
            "bass": [50, 0, 50, 0, 45, 0, 45, 0, 48, 0, 48, 0, 45, 0, 43, 0],
            "arp": [62, 67, 69, 67, 62, 69, 72, 69],
        },
        "stage_03.wav": {
            "bpm": 100,
            "lead": "organ",
            "arp_timbre": "bell",
            "lead_decay": 3.4,
            "kicks": [0, 6, 12, 16, 22, 28],
            "melody": [64, 0, 67, 71, 72, 0, 71, 67, 66, 0, 67, 64, 63, 0, 0, 0, 64, 67, 71, 75, 76, 0, 72, 71, 67, 0, 66, 63, 64, 0, 0, 0],
            "bass": [40, 0, 40, 0, 43, 0, 43, 0, 47, 0, 47, 0, 39, 0, 40, 0],
            "arp": [52, 55, 59, 63, 52, 55, 59, 55],
        },
        "stage_04.wav": {
            "bpm": 122,
            "lead": "square",
            "arp_timbre": "koto",
            "kicks": [0, 4, 8, 12, 14, 16, 20, 24, 28, 30],
            "melody": [64, 65, 68, 69, 71, 0, 69, 68, 65, 64, 0, 65, 68, 65, 64, 0, 76, 77, 76, 72, 71, 0, 69, 68, 65, 68, 69, 71, 68, 65, 64, 0],
            "bass": [40, 40, 41, 40, 40, 40, 44, 41],
            "arp": [52, 56, 59, 56, 53, 56, 60, 56],
        },
        "stage_05.wav": {
            "bpm": 130,
            "lead": "saw",
            "arp_timbre": "koto",
            "kick_amp": 0.55,
            "kicks": [0, 3, 4, 8, 11, 12, 16, 19, 20, 24, 27, 28, 30],
            "melody": [69, 0, 72, 74, 76, 0, 76, 79, 81, 0, 79, 76, 74, 72, 74, 0, 76, 0, 79, 81, 83, 0, 81, 79, 76, 74, 72, 71, 69, 0, 72, 0],
            "bass": [45, 45, 45, 45, 41, 41, 43, 43],
            "arp": [57, 64, 69, 64, 53, 60, 65, 60],
        },
        "stage_06.wav": {
            "bpm": 124,
            "lead": "bell",
            "arp_timbre": "organ",
            "lead_decay": 2.4,
            "kicks": [0, 4, 8, 12, 16, 20, 24, 28],
            "melody": [74, 0, 77, 0, 81, 0, 80, 0, 77, 0, 76, 0, 74, 0, 73, 0, 74, 77, 81, 0, 86, 0, 85, 0, 81, 77, 76, 74, 73, 0, 74, 0],
            "bass": [38, 0, 38, 50, 38, 0, 45, 0, 41, 0, 41, 53, 45, 0, 38, 0],
            "arp": [50, 57, 62, 57, 53, 60, 65, 60],
        },
        "stage_07.wav": {
            "bpm": 136,
            "lead": "square",
            "arp_timbre": "bell",
            "kicks": [0, 4, 8, 10, 12, 16, 20, 24, 26, 28, 30],
            "melody": [66, 67, 70, 73, 74, 73, 70, 67, 66, 69, 73, 78, 76, 74, 73, 70, 78, 79, 82, 79, 78, 74, 73, 70, 69, 70, 73, 74, 73, 70, 67, 66],
            "bass": [42, 42, 42, 43, 42, 42, 46, 45],
            "arp": [54, 58, 61, 58, 55, 58, 62, 58],
        },
        "stage_08.wav": {
            "bpm": 140,
            "lead": "saw",
            "arp_timbre": "square",
            "kicks": [0, 2, 4, 8, 12, 14, 16, 18, 20, 24, 28, 30],
            "melody": [71, 72, 74, 77, 76, 74, 72, 71, 69, 71, 72, 76, 74, 72, 71, 69, 83, 81, 79, 77, 76, 77, 79, 81, 77, 76, 74, 72, 71, 72, 74, 71],
            "bass": [47, 47, 48, 47, 45, 45, 47, 43],
            "arp": [59, 65, 69, 65, 59, 64, 68, 64],
        },
        "stage_09.wav": {
            "bpm": 148,
            "lead": "saw",
            "arp_timbre": "bell",
            "kick_amp": 0.56,
            "kicks": [0, 4, 6, 8, 12, 14, 16, 20, 22, 24, 28, 30],
            "melody": [69, 72, 76, 77, 81, 0, 80, 77, 76, 74, 72, 71, 69, 72, 76, 0, 81, 84, 88, 84, 83, 81, 80, 77, 76, 77, 80, 81, 84, 83, 81, 76],
            "bass": [45, 45, 57, 45, 41, 41, 53, 41, 43, 43, 55, 43, 40, 40, 52, 40],
            "arp": [57, 64, 69, 72, 53, 60, 65, 69],
        },
        "stage_10.wav": {
            "bpm": 156,
            "lead": "saw",
            "arp_timbre": "square",
            "kick_amp": 0.62,
            "hat_amp": 0.18,
            "kicks": [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 30],
            "hats": [1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31],
            "melody": [76, 77, 80, 81, 83, 81, 80, 77, 76, 77, 80, 84, 83, 81, 80, 76, 88, 86, 84, 83, 81, 83, 84, 86, 84, 83, 81, 80, 77, 80, 83, 88],
            "bass": [40, 52, 40, 52, 41, 53, 41, 53, 44, 56, 44, 56, 45, 57, 44, 52],
            "arp": [64, 68, 71, 76, 65, 69, 72, 77],
        },
        "kingdom_lobby.wav": {
            "bpm": 88,
            "lead": "bell",
            "arp_timbre": "koto",
            "lead_decay": 2.4,
            "kick_amp": 0.14,
            "hat_amp": 0.04,
            "kicks": [0, 16],
            "hats": [8, 24],
            # D Dorian classical medieval night melody (lute + flute feel)
            "melody": [74, 0, 77, 0, 79, 81, 79, 0, 77, 0, 74, 0, 72, 0, 74, 0, 76, 0, 79, 0, 81, 84, 81, 0, 79, 0, 77, 76, 74, 0, 0, 0],
            "bass": [50, 0, 0, 0, 48, 0, 0, 0, 45, 0, 0, 0, 48, 0, 50, 0],
            "arp": [62, 69, 72, 69, 60, 67, 72, 67, 57, 64, 69, 64, 60, 67, 69, 62],
        },
    }

    for fname, spec in tracks.items():
        write_wav(BGM_DIR / fname, build_track(spec), peak=0.68)


def generate_sfx() -> None:
    # 1. hit.wav - crisp short thud
    n = int(0.08 * SR)
    buf = [0.0] * n
    phase = 0.0
    for k in range(n):
        t = k / SR
        freq = 240.0 * math.exp(-24.0 * t) + 70.0
        phase += 2.0 * math.pi * freq / SR
        buf[k] = math.sin(phase) * math.exp(-32.0 * t)
    write_wav(SFX_DIR / "hit.wav", buf, peak=0.55)

    # 2. crit.wav - sharp metallic slash chime
    n = int(0.14 * SR)
    buf = [0.0] * n
    for k in range(n):
        t = k / SR
        buf[k] = (math.sin(2.0 * math.pi * 1080.0 * t) + 0.6 * math.sin(2.0 * math.pi * 1620.0 * t)) * math.exp(-20.0 * t)
    write_wav(SFX_DIR / "crit.wav", buf, peak=0.65)

    # 3. xp.wav - glassy soul shard chime
    n = int(0.11 * SR)
    buf = [0.0] * n
    for k in range(n):
        t = k / SR
        freq = 880.0 + 440.0 * min(1.0, t / 0.05)
        buf[k] = math.sin(2.0 * math.pi * freq * t) * math.exp(-22.0 * t)
    write_wav(SFX_DIR / "xp.wav", buf, peak=0.45)

    # 4. dash.wav - swift shadow whoosh
    n = int(0.18 * SR)
    buf = [0.0] * n
    seed = 98765
    for k in range(n):
        t = k / SR
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (seed / 0x3FFFFFFF) - 1.0
        swoosh = math.sin(2.0 * math.pi * (420.0 * math.exp(-9.0 * t) + 120.0) * t)
        buf[k] = (noise * 0.45 + swoosh * 0.55) * math.exp(-14.0 * t)
    write_wav(SFX_DIR / "dash.wav", buf, peak=0.55)

    # 5. level_up.wav - rising occult arpeggio
    n = int(0.45 * SR)
    buf = [0.0] * n
    for idx, midi in enumerate([69, 72, 76, 81]):
        add_note(buf, idx * 0.075, 0.24, midi, 0.5, "bell", decay=6.0)
    write_wav(SFX_DIR / "level_up.wav", buf, peak=0.72)

    # 6. stage_clear.wav - triumphant dark-anime fanfare
    n = int(0.85 * SR)
    buf = [0.0] * n
    for idx, midi in enumerate([69, 72, 76, 79, 81]):
        add_note(buf, idx * 0.11, 0.38, midi, 0.52, "bell", decay=4.5)
    write_wav(SFX_DIR / "stage_clear.wav", buf, peak=0.78)

    # 7. coin.wav - crisp gold coin clink
    n = int(0.22 * SR)
    buf = [0.0] * n
    add_note(buf, 0.0, 0.10, 88, 0.45, "bell", decay=18.0)
    add_note(buf, 0.06, 0.14, 93, 0.52, "bell", decay=14.0)
    write_wav(SFX_DIR / "coin.wav", buf, peak=0.68)

    # 8. potion.wav - sparkling alchemical drink chime
    n = int(0.32 * SR)
    buf = [0.0] * n
    for idx, midi in enumerate([74, 79, 83, 86]):
        add_note(buf, idx * 0.055, 0.16, midi, 0.44, "bell", decay=10.0)
    write_wav(SFX_DIR / "potion.wav", buf, peak=0.65)


def main() -> None:
    generate_all_bgm()
    generate_sfx()
    print("Generated 11 BGM tracks and 6 SFX WAV files.")


if __name__ == "__main__":
    main()
