#!/usr/bin/env python3
"""
Generate punchy, multi-harmonic, realistic Indian highway air-pressure horns,
classic musical brass highway horn, heavy air-brake hiss, and pneumatic bus door SFX.
Uses pure Python stdlib (math, wave, struct, random) so it runs everywhere.
"""

import math
import random
import struct
import wave
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio"
OUT_DIR.mkdir(parents=True, exist_ok=True)
SR = 44100


def write_wav(path: Path, samples: list[float]) -> None:
    peak = max(1e-5, max(abs(x) for x in samples))
    norm = 0.94 / peak
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            val = int(max(-1.0, min(1.0, s * norm)) * 32767)
            frames.extend(struct.pack("<h", val))
        wf.writeframes(bytes(frames))
    print(f"  [ok] {path.name} ({len(samples)/SR:.2f}s, {path.stat().st_size//1024} KB)")


def add_reverb(samples: list[float], delays_ms: list[tuple[int, float]]) -> list[float]:
    out = samples[:]
    n = len(samples)
    for d_ms, gain in delays_ms:
        d = int(SR * d_ms / 1000.0)
        for i in range(d, n):
            out[i] += samples[i - d] * gain
    return out


def soft_clip(x: float, drive: float = 1.65) -> float:
    return math.tanh(x * drive)


def air_horn_tone(t: float, freq: float, rng_phase: float = 0.0) -> float:
    """Brassy dual-reed compressed-air horn voice with authentic harmonic stack + flutter."""
    # Slight air pressure vibrato/flutter (classic Indian truck/bus horn feel!)
    f_mod = freq * (1.0 + 0.0045 * math.sin(2.0 * math.pi * 17.5 * t + rng_phase))
    ph = 2.0 * math.pi * f_mod * t + rng_phase
    # Rich odd+even brass horn harmonics with formant weighting (~1.1–2.4 kHz bite)
    s = (
        1.00 * math.sin(ph)
        + 0.72 * math.sin(2.0 * ph + 0.25)
        + 0.65 * math.sin(3.0 * ph - 0.12)
        + 0.50 * math.sin(4.0 * ph + 0.40)
        + 0.34 * math.sin(5.0 * ph)
        + 0.22 * math.sin(6.0 * ph)
        + 0.14 * math.sin(7.0 * ph)
    )
    return soft_clip(s * 0.48, 1.55)


def env_ad_sr(t: float, dur: float, atk: float = 0.022, rel: float = 0.065) -> float:
    if t < 0.0 or t > dur:
        return 0.0
    if t < atk:
        return (t / atk) ** 0.7
    if t > dur - rel:
        return max(0.0, ((dur - t) / rel) ** 1.3)
    return 1.0


def build_horn_indian() -> list[float]:
    """Authentic double-blast Indian highway bus air horn (PAAM! PAAM!)."""
    rng = random.Random(42)
    dur = 1.38
    n = int(SR * dur)
    buf = [0.0] * n
    # Classic dual-trumpet interval: F4 (349.2 Hz) + A4 (440.0 Hz) + deep sub horn (233.1 Hz)
    blasts = [(0.02, 0.36), (0.48, 0.60)]
    for i in range(n):
        t = i / SR
        v = 0.0
        for start, b_dur in blasts:
            lt = t - start
            if 0.0 <= lt <= b_dur:
                e = env_ad_sr(lt, b_dur, atk=0.018, rel=0.07)
                # Tiny air pressure swell on attack
                scoop = 1.0 - 0.028 * math.exp(-lt * 26.0)
                tone = (
                    0.52 * air_horn_tone(lt, 349.2 * scoop, 0.0)
                    + 0.48 * air_horn_tone(lt, 440.0 * scoop, 0.8)
                    + 0.24 * air_horn_tone(lt, 220.0 * scoop, 1.4)
                )
                # Compressed air hiss on attack/body
                air = (rng.random() * 2.0 - 1.0) * (0.04 + 0.14 * math.exp(-lt * 18.0))
                v += (tone + air) * e
        buf[i] = soft_clip(v * 0.95, 1.35)
    # Subtle open-highway slapback echo
    return add_reverb(buf, [(48, 0.16), (115, 0.10), (220, 0.05)])


def build_horn_musical() -> list[float]:
    """Classic Indian highway multi-trumpet musical pressure horn fanfare."""
    rng = random.Random(99)
    # Cheerful iconic 7-note Indian road-king brass melody (Sa-Ga-Pa-Ga-Pa-Sa'-Pa!)
    notes = [
        (0.00, 0.16, 392.0),   # G4
        (0.18, 0.14, 493.9),   # B4
        (0.34, 0.18, 587.3),   # D5
        (0.55, 0.14, 493.9),   # B4
        (0.71, 0.16, 587.3),   # D5
        (0.90, 0.28, 784.0),   # G5 (heroic peak!)
        (1.21, 0.36, 587.3),   # D5 (classic hold)
    ]
    dur = 1.88
    n = int(SR * dur)
    buf = [0.0] * n
    for i in range(n):
        t = i / SR
        v = 0.0
        for st, nd, freq in notes:
            lt = t - st
            if 0.0 <= lt <= nd:
                e = env_ad_sr(lt, nd, atk=0.015, rel=0.045)
                scoop = 1.0 - 0.02 * math.exp(-lt * 32.0)
                tone = (
                    0.64 * air_horn_tone(lt, freq * scoop, 0.1)
                    + 0.36 * air_horn_tone(lt, freq * 0.5 * scoop, 0.6)
                )
                air = (rng.random() * 2.0 - 1.0) * (0.03 + 0.11 * math.exp(-lt * 24.0))
                v += (tone + air) * e
        buf[i] = soft_clip(v * 0.9, 1.3)
    return add_reverb(buf, [(42, 0.15), (96, 0.09), (185, 0.05)])


def build_horn_traffic() -> list[float]:
    """Short insistent truck/car dual-tone horn for AI traffic."""
    rng = random.Random(7)
    dur = 0.56
    n = int(SR * dur)
    buf = [0.0] * n
    for i in range(n):
        t = i / SR
        e = env_ad_sr(t, 0.34, atk=0.014, rel=0.055)
        tone = 0.55 * air_horn_tone(t, 293.7, 0.0) + 0.45 * air_horn_tone(t, 370.0, 0.5)
        air = (rng.random() * 2.0 - 1.0) * 0.035
        buf[i] = soft_clip((tone + air) * e * 0.85, 1.35)
    return add_reverb(buf, [(55, 0.14), (130, 0.06)])


def build_air_brake() -> list[float]:
    """Heavy bus air-brake valve release (TSSSSSSH!)."""
    rng = random.Random(21)
    dur = 0.68
    n = int(SR * dur)
    buf = [0.0] * n
    lp = 0.0
    hp_prev = 0.0
    for i in range(n):
        t = i / SR
        env = min(1.0, t / 0.018) * math.exp(-t * 4.8)
        raw = rng.random() * 2.0 - 1.0
        # Band-pass air hiss (~2–5 kHz valve spray)
        lp += 0.42 * (raw - lp)
        bp = lp - hp_prev * 0.72
        hp_prev = lp
        buf[i] = soft_clip(bp * env * 1.4, 1.2)
    return buf


def build_door_pneumatic() -> list[float]:
    """Pneumatic folding bus door hiss + mechanical latch clunk."""
    rng = random.Random(55)
    dur = 0.92
    n = int(SR * dur)
    buf = [0.0] * n
    lp = 0.0
    for i in range(n):
        t = i / SR
        raw = rng.random() * 2.0 - 1.0
        lp += 0.34 * (raw - lp)
        # Initial air valve burst
        hiss = lp * min(1.0, t / 0.025) * math.exp(-t * 3.8) * 0.9
        # Pneumatic slide whoosh
        slide = lp * env_ad_sr(t - 0.10, 0.56, 0.08, 0.18) * 0.35
        # Mechanical latch thud at t=0.68s
        ct = t - 0.68
        clunk = 0.0
        if 0.0 <= ct <= 0.16:
            clunk = (math.sin(2.0 * math.pi * 115.0 * ct) + 0.5 * math.sin(2.0 * math.pi * 240.0 * ct)) * math.exp(-ct * 28.0) * 0.95
        buf[i] = soft_clip(hiss + slide + clunk, 1.25)
    return buf


if __name__ == "__main__":
    print("=== Synthesizing authentic Indian highway horn & pneumatic SFX ===")
    write_wav(OUT_DIR / "horn_indian.wav", build_horn_indian())
    write_wav(OUT_DIR / "horn_musical.wav", build_horn_musical())
    write_wav(OUT_DIR / "horn_traffic.wav", build_horn_traffic())
    write_wav(OUT_DIR / "air_brake.wav", build_air_brake())
    write_wav(OUT_DIR / "door_pneumatic.wav", build_door_pneumatic())
    print("=== Done ===")
