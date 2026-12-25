#!/usr/bin/env python3
"""Procedural retro 16-bit Kunio-kun / 1956 Bangkok audio generator.

Synthesizes 14 SFX (< 30 KB each) and 3 seamless looping BGM tracks (< 250 KB each)
using pure Python stdlib (math/wave/struct/random) and encodes them to lightweight
mono Ogg Vorbis files via ffmpeg.
"""

from __future__ import annotations

import math
import random
import shutil
import struct
import subprocess
import tempfile
import wave
from pathlib import Path
from typing import Callable, List

SR = 22050
TWO_PI = 2.0 * math.pi


def clamp(v: float) -> float:
    return -1.0 if v < -1.0 else (1.0 if v > 1.0 else v)


def osc_square(phase: float, duty: float = 0.5) -> float:
    return 1.0 if (phase % 1.0) < duty else -1.0


def osc_triangle(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * p - 1.0 if p < 0.5 else 3.0 - 4.0 * p


def osc_saw(phase: float) -> float:
    return 2.0 * (phase % 1.0) - 1.0


def osc_sine(phase: float) -> float:
    return math.sin(TWO_PI * phase)


def midi_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


def write_wav(path: Path, samples: List[float], sr: int = SR) -> None:
    peak = max((abs(s) for s in samples), default=1.0)
    norm = 0.92 / peak if peak > 0.92 else 1.0
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray()
        for s in samples:
            val = int(round(clamp(s * norm) * 32767.0))
            frames += struct.pack("<h", val)
        wf.writeframes(frames)


def encode_ogg(wav_path: Path, ogg_path: Path, quality: str = "1", sr: int = SR) -> int:
    ogg_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-i", str(wav_path),
        "-ac", "1", "-ar", str(sr),
        "-c:a", "libvorbis", "-q:a", quality,
        str(ogg_path),
    ]
    subprocess.run(cmd, check=True)
    return ogg_path.stat().st_size


# ---------------------------------------------------------------------------
# SFX generators (14 retro arcade sounds)
# ---------------------------------------------------------------------------

def gen_punch() -> List[float]:
    n = int(SR * 0.14)
    rng = random.Random(101)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        freq = 210.0 * math.exp(-t * 22.0) + 52.0
        ph += freq / SR
        body = osc_triangle(ph) * math.exp(-t * 20.0)
        noise = (rng.random() * 2.0 - 1.0) * math.exp(-t * 36.0)
        out.append(0.75 * body + 0.55 * noise)
    return out


def gen_crit_hit() -> List[float]:
    n = int(SR * 0.28)
    rng = random.Random(102)
    out = []
    ph1 = ph2 = 0.0
    for i in range(n):
        t = i / SR
        f1 = 290.0 * math.exp(-t * 16.0) + 46.0
        ph1 += f1 / SR
        ph2 += 880.0 / SR
        slam = (osc_saw(ph1) * 0.5 + osc_triangle(ph1) * 0.5) * math.exp(-t * 13.0)
        ring = osc_sine(ph2) * math.exp(-t * 14.0) * 0.35
        noise = (rng.random() * 2.0 - 1.0) * math.exp(-t * 24.0) * 0.6
        out.append(clamp(slam + ring + noise))
    return out


def gen_block_invuln() -> List[float]:
    """Metallic clang for 'เหนียว!' / 'ไม่เข้า!'"""
    n = int(SR * 0.42)
    rng = random.Random(103)
    out = []
    ratios = [1.0, 2.71, 4.13, 5.42]
    phases = [0.0] * len(ratios)
    base_f = 520.0
    for i in range(n):
        t = i / SR
        sig = 0.0
        for idx, r in enumerate(ratios):
            phases[idx] += (base_f * r) / SR
            sig += osc_sine(phases[idx]) * math.exp(-t * (6.5 + idx * 3.0)) * (0.45 / (idx + 1) ** 0.55)
        tick = (rng.random() * 2.0 - 1.0) * math.exp(-t * 60.0) * 0.4
        out.append(sig + tick)
    return out


def gen_cheat_death_gong() -> List[float]:
    """Deep mystical Thai temple bronze gong for 'แคล้วคลาด!'"""
    n = int(SR * 1.25)
    out = []
    partials = [(110.0, 1.0, 2.1), (165.0, 0.55, 2.6), (222.5, 0.45, 3.0), (308.0, 0.35, 3.8), (441.0, 0.25, 4.5), (612.0, 0.14, 5.5)]
    phases = [0.0] * len(partials)
    for i in range(n):
        t = i / SR
        attack = min(1.0, t / 0.015)
        sig = 0.0
        for idx, (f, amp, dec) in enumerate(partials):
            shimmer = 1.0 + 0.004 * math.sin(TWO_PI * (4.0 + idx) * t)
            phases[idx] += (f * shimmer) / SR
            sig += osc_sine(phases[idx]) * amp * math.exp(-t * dec)
        out.append(sig * attack * 0.65)
    return out


def gen_throw_sandal() -> List[float]:
    n = int(SR * 0.24)
    rng = random.Random(105)
    out = []
    lp = 0.0
    ph = 0.0
    for i in range(n):
        t = i / SR
        env = math.sin(math.pi * min(1.0, t / 0.24))
        wob = 0.5 + 0.5 * math.sin(TWO_PI * 16.0 * t)
        ph += (340.0 + 260.0 * wob) / SR
        raw = rng.random() * 2.0 - 1.0
        lp += 0.25 * (raw - lp)
        out.append((lp * 0.65 + osc_sine(ph) * 0.25) * env)
    return out


def gen_guitar_chord() -> List[float]:
    """Retro crunchy power chord E5 strum."""
    n = int(SR * 0.48)
    freqs = [164.81, 246.94, 329.63, 493.88]  # E3 B3 E4 B4
    phases = [0.0] * len(freqs)
    out = []
    for i in range(n):
        t = i / SR
        sig = 0.0
        for idx, f in enumerate(freqs):
            delay = idx * 0.018
            if t < delay:
                continue
            lt = t - delay
            phases[idx] += f / SR
            raw = osc_saw(phases[idx]) * 0.7 + osc_square(phases[idx], 0.35) * 0.3
            sig += math.tanh(raw * 2.1) * math.exp(-lt * 4.8) * 0.3
        out.append(sig)
    return out


def gen_whistle() -> List[float]:
    """Brass gangster/police pea whistle trill."""
    n = int(SR * 0.38)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.02) * min(1.0, (0.38 - t) / 0.05)
        trill = math.sin(TWO_PI * 30.0 * t)
        freq = 2150.0 + 210.0 * trill
        ph += freq / SR
        sig = osc_sine(ph) * 0.72 + osc_triangle(ph) * 0.25
        out.append(sig * env * (0.78 + 0.22 * trill))
    return out


def gen_coin() -> List[float]:
    """Classic two-note arcade coin ping (B5 -> E6)."""
    n = int(SR * 0.24)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        freq = midi_hz(83) if t < 0.065 else midi_hz(88)
        ph += freq / SR
        env = math.exp(-(t if t < 0.065 else t - 0.065) * 14.0)
        out.append((osc_square(ph, 0.5) * 0.45 + osc_sine(ph) * 0.55) * env * 0.7)
    return out


def gen_gacha_tick() -> List[float]:
    n = int(SR * 0.055)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += (950.0 * math.exp(-t * 24.0) + 280.0) / SR
        out.append(osc_triangle(ph) * math.exp(-t * 60.0) * 0.8)
    return out


def gen_gacha_ssr() -> List[float]:
    """Celebratory SSR fanfare arpeggio + sparkle chimes."""
    n = int(SR * 0.88)
    notes = [(0.00, 60), (0.08, 64), (0.16, 67), (0.24, 72), (0.34, 76), (0.44, 79), (0.54, 84)]
    phases = [0.0] * len(notes)
    out = []
    for i in range(n):
        t = i / SR
        sig = 0.0
        for idx, (st, midi) in enumerate(notes):
            if t < st:
                continue
            lt = t - st
            f = midi_hz(midi)
            phases[idx] += f / SR
            amp = 0.34 if idx < len(notes) - 1 else 0.46
            dec = 5.5 if idx < len(notes) - 1 else 2.8
            sig += (osc_square(phases[idx], 0.25) * 0.45 + osc_sine(phases[idx]) * 0.55) * amp * math.exp(-lt * dec)
        out.append(sig)
    return out


def gen_loupe_shimmer() -> List[float]:
    """Magical shimmering glass-and-gold chime for 10x amulet reveal."""
    n = int(SR * 0.72)
    chimes = [(0.00, 84), (0.07, 88), (0.14, 91), (0.21, 96), (0.28, 95), (0.35, 100)]
    phases = [0.0] * len(chimes)
    out = []
    for i in range(n):
        t = i / SR
        sig = 0.0
        for idx, (st, midi) in enumerate(chimes):
            if t < st:
                continue
            lt = t - st
            f = midi_hz(midi) * (1.0 + 0.003 * math.sin(TWO_PI * 10.0 * t))
            phases[idx] += f / SR
            sig += (osc_sine(phases[idx]) * 0.75 + osc_sine(phases[idx] * 2.0) * 0.25) * math.exp(-lt * 6.0) * 0.32
        out.append(sig)
    return out


def gen_bell() -> List[float]:
    """Boxing ring double-ding brass bell."""
    n = int(SR * 0.76)
    hits = [0.0, 0.22]
    partials = [(1.0, 0.55, 5.2), (2.42, 0.35, 6.8), (3.85, 0.22, 8.2)]
    base = 780.0
    out = []
    phases = [[0.0] * len(partials) for _ in hits]
    for i in range(n):
        t = i / SR
        sig = 0.0
        for h_idx, st in enumerate(hits):
            if t < st:
                continue
            lt = t - st
            for p_idx, (r, a, d) in enumerate(partials):
                phases[h_idx][p_idx] += (base * r) / SR
                sig += osc_sine(phases[h_idx][p_idx]) * a * math.exp(-lt * d)
        out.append(sig * 0.65)
    return out


def gen_dog_bark() -> List[float]:
    """Retro pitch-modulated street dog bark ('โฮ่ง!')."""
    n = int(SR * 0.25)
    rng = random.Random(113)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        if t < 0.14:
            lt = t
            f = 340.0 + 180.0 * math.sin(math.pi * lt / 0.14) - 90.0 * (lt / 0.14)
            env = math.sin(math.pi * lt / 0.14) ** 0.7
        else:
            lt = t - 0.14
            f = 240.0 * math.exp(-lt * 8.0)
            env = math.exp(-lt * 18.0) * 0.5
        ph += f / SR
        noise = (rng.random() * 2.0 - 1.0) * 0.32
        out.append((osc_saw(ph) * 0.62 + noise) * env)
    return out


def gen_ui_click() -> List[float]:
    n = int(SR * 0.048)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += (1100.0 * math.exp(-t * 45.0) + 420.0) / SR
        out.append(osc_sine(ph) * math.exp(-t * 72.0) * 0.75)
    return out


# ---------------------------------------------------------------------------
# Seamless looping BGM generators (3 retro arcade loops)
# ---------------------------------------------------------------------------

def _render_music_loop(
    bpm: float,
    bars: int,
    lead_seq: List[int | None],
    bass_seq: List[int | None],
    kick_steps: set[int],
    snare_steps: set[int],
    hat_steps: set[int],
    lead_wave: str = "square",
    lead_vol: float = 0.22,
    bass_vol: float = 0.26,
    drum_vol: float = 0.24,
    seed: int = 2499,
) -> List[float]:
    """Render an exact integer-step seamless loop (8 eighth-notes per bar)."""
    steps_per_bar = 8
    total_steps = bars * steps_per_bar
    step_dur = 60.0 / bpm / 2.0  # eighth note
    total_dur = total_steps * step_dur
    total_samples = int(round(total_dur * SR))
    rng = random.Random(seed)
    out = [0.0] * total_samples

    lead_ph = 0.0
    bass_ph = 0.0
    kick_ph = 0.0
    last_step = -1

    for i in range(total_samples):
        t = i / SR
        step_f = t / step_dur
        step_idx = int(step_f) % total_steps
        lt = (step_f - int(step_f)) * step_dur
        if step_idx != last_step:
            last_step = step_idx
            kick_ph = 0.0

        # Lead
        ln = lead_seq[step_idx % len(lead_seq)]
        lead_s = 0.0
        if ln is not None:
            lf = midi_hz(ln)
            lead_ph += lf / SR
            env_l = min(1.0, lt / 0.012) * math.exp(-lt * 5.2)
            if lead_wave == "square":
                lead_s = osc_square(lead_ph, 0.25) * env_l * lead_vol
            elif lead_wave == "saw":
                lead_s = osc_saw(lead_ph) * env_l * lead_vol
            else:
                lead_s = (osc_triangle(lead_ph) * 0.7 + osc_sine(lead_ph * 2.0) * 0.3) * env_l * lead_vol

        # Bass
        bn = bass_seq[step_idx % len(bass_seq)]
        bass_s = 0.0
        if bn is not None:
            bf = midi_hz(bn)
            bass_ph += bf / SR
            env_b = min(1.0, lt / 0.01) * math.exp(-lt * 4.5)
            bass_s = osc_triangle(bass_ph) * env_b * bass_vol

        # Drums
        drum_s = 0.0
        if step_idx % 8 in kick_steps:
            kf = 155.0 * math.exp(-lt * 26.0) + 46.0
            kick_ph += kf / SR
            drum_s += osc_sine(kick_ph) * math.exp(-lt * 16.0) * drum_vol * 1.15
        if step_idx % 8 in snare_steps:
            drum_s += (rng.random() * 2.0 - 1.0) * math.exp(-lt * 28.0) * drum_vol * 0.55
        if step_idx % 8 in hat_steps:
            drum_s += (rng.random() * 2.0 - 1.0) * math.exp(-lt * 58.0) * drum_vol * 0.25

        out[i] = clamp(lead_s + bass_s + drum_s)

    # Gentle 4ms fade at loop seam to eliminate any zero-crossing click
    fade_n = min(int(SR * 0.004), total_samples // 4)
    for k in range(fade_n):
        w = k / fade_n
        out[k] *= w
        out[total_samples - 1 - k] *= w
    return out


def gen_bgm_soi() -> List[float]:
    """Upbeat bouncy 1956 retro Thai-arcade street groove (C major pentatonic, 16 bars)."""
    # 8 eighth-notes per bar * 8 bars repeated twice with variation = 16 bars
    lead_a = [
        72, None, 74, 76, 79, None, 76, 74,
        72, None, 69, 72, 74, None, None, None,
        76, None, 79, 81, 79, None, 76, 74,
        72, None, 74, 72, 69, None, 67, None,
        72, None, 74, 76, 79, 81, 79, None,
        84, None, 81, 79, 76, None, 74, None,
        69, None, 72, 74, 76, None, 74, 72,
        67, None, 69, 72, 72, None, None, None,
    ]
    lead_b = [
        79, None, 81, 84, 81, None, 79, 76,
        74, None, 76, 79, 76, None, None, None,
        81, None, 79, 76, 74, None, 72, 69,
        72, None, 74, 76, 79, None, 76, None,
        72, 74, 76, None, 79, None, 81, 84,
        81, None, 79, 76, 74, None, 72, None,
        69, None, 72, 74, 76, None, 74, 72,
        67, 69, 72, None, 72, None, None, None,
    ]
    bass = [
        48, None, 52, None, 55, None, 52, None,
        45, None, 48, None, 52, None, 48, None,
        41, None, 45, None, 48, None, 45, None,
        43, None, 47, None, 50, None, 47, None,
    ]
    return _render_music_loop(
        bpm=128.0,
        bars=16,
        lead_seq=lead_a + lead_b,
        bass_seq=bass * 4,
        kick_steps={0, 4, 6},
        snare_steps={2, 6},
        hat_steps={0, 1, 2, 3, 4, 5, 6, 7},
        lead_wave="square",
        lead_vol=0.20,
        bass_vol=0.28,
        drum_vol=0.22,
        seed=249901,
    )


def gen_bgm_boss() -> List[float]:
    """Fast tense arcade boss battle loop (A minor pentatonic, 16 bars)."""
    lead = [
        69, 69, 72, 69, 76, None, 75, 72,
        69, 69, 72, 74, 76, None, None, None,
        77, 77, 76, 74, 72, None, 69, 72,
        76, None, 74, 72, 69, None, 64, None,
        69, 72, 74, 76, 79, None, 76, 74,
        81, None, 79, 76, 74, 72, 69, None,
        77, None, 76, 74, 72, 69, 67, None,
        64, 67, 69, 72, 69, None, None, None,
    ]
    bass = [
        45, 45, 45, 45, 48, 48, 45, 45,
        45, 45, 45, 45, 52, 52, 48, 48,
        41, 41, 41, 41, 43, 43, 43, 43,
        40, 40, 40, 40, 45, 45, 40, 40,
    ]
    return _render_music_loop(
        bpm=148.0,
        bars=16,
        lead_seq=lead * 2,
        bass_seq=bass * 4,
        kick_steps={0, 2, 4, 6},
        snare_steps={2, 6},
        hat_steps={0, 1, 2, 3, 4, 5, 6, 7},
        lead_wave="saw",
        lead_vol=0.17,
        bass_vol=0.28,
        drum_vol=0.27,
        seed=249902,
    )


def gen_bgm_gacha() -> List[float]:
    """Playful suspenseful temple-fair carnival gacha loop (8 bars)."""
    lead = [
        72, None, 76, None, 79, None, 76, None,
        74, None, 77, None, 81, None, 77, None,
        72, None, 76, None, 79, None, 84, None,
        83, None, 79, None, 74, None, None, None,
        76, 79, 81, None, 79, 76, 74, None,
        72, 74, 76, None, 79, None, 76, None,
        77, None, 76, None, 74, None, 72, None,
        67, None, 71, None, 72, None, None, None,
    ]
    bass = [
        48, None, 55, None, 48, None, 55, None,
        50, None, 57, None, 50, None, 57, None,
        48, None, 55, None, 48, None, 52, None,
        43, None, 50, None, 43, None, 47, None,
    ]
    return _render_music_loop(
        bpm=116.0,
        bars=8,
        lead_seq=lead,
        bass_seq=bass * 2,
        kick_steps={0, 4},
        snare_steps={2, 6},
        hat_steps={1, 3, 5, 7},
        lead_wave="triangle",
        lead_vol=0.30,
        bass_vol=0.26,
        drum_vol=0.16,
        seed=249903,
    )


def main() -> int:
    if not shutil.which("ffmpeg"):
        raise RuntimeError("ffmpeg is required to encode .ogg files.")

    repo_root = Path(__file__).resolve().parent.parent
    sfx_dir = repo_root / "assets" / "audio" / "sfx"
    bgm_dir = repo_root / "assets" / "audio" / "bgm"

    sfx_jobs: dict[str, Callable[[], List[float]]] = {
        "punch": gen_punch,
        "crit_hit": gen_crit_hit,
        "block_invuln": gen_block_invuln,
        "cheat_death_gong": gen_cheat_death_gong,
        "throw_sandal": gen_throw_sandal,
        "guitar_chord": gen_guitar_chord,
        "whistle": gen_whistle,
        "coin": gen_coin,
        "gacha_tick": gen_gacha_tick,
        "gacha_ssr": gen_gacha_ssr,
        "loupe_shimmer": gen_loupe_shimmer,
        "bell": gen_bell,
        "dog_bark": gen_dog_bark,
        "ui_click": gen_ui_click,
    }
    bgm_jobs: dict[str, Callable[[], List[float]]] = {
        "bgm_soi": gen_bgm_soi,
        "bgm_boss": gen_bgm_boss,
        "bgm_gacha": gen_bgm_gacha,
    }

    with tempfile.TemporaryDirectory() as tmp:
        tmp_dir = Path(tmp)
        print("=== Generating 14 SFX (< 30 KB each) ===")
        for name, fn in sfx_jobs.items():
            wav_p = tmp_dir / f"{name}.wav"
            ogg_p = sfx_dir / f"{name}.ogg"
            write_wav(wav_p, fn())
            sz = encode_ogg(wav_p, ogg_p, quality="1")
            kb = sz / 1024.0
            flag = "OK" if kb < 30.0 else "OVER_BUDGET"
            print(f"  [SFX] {name}.ogg: {kb:.1f} KB ({flag})")

        print("\n=== Generating 3 Looping BGM (< 250 KB each) ===")
        for name, fn in bgm_jobs.items():
            wav_p = tmp_dir / f"{name}.wav"
            ogg_p = bgm_dir / f"{name}.ogg"
            write_wav(wav_p, fn())
            sz = encode_ogg(wav_p, ogg_p, quality="0")
            kb = sz / 1024.0
            flag = "OK" if kb < 250.0 else "OVER_BUDGET"
            print(f"  [BGM] {name}.ogg: {kb:.1f} KB ({flag})")

    print("\nDone generating all 17 OGG audio assets.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
