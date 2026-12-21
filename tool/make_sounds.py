"""Synthesizes the game's sound effects into assets/audio/.

Every sound is made here from sine waves and noise, so it is original and
free to ship. Run again after changing a sound:

    python tool/make_sounds.py

Mono, 22050 Hz, 16-bit WAV: short sounds stay small (a few KB each).
Replace a file with a better one at the same name at any time.
"""

import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def env(seconds, attack=0.005, decay=None):
    """Fast attack, exponential fall to silence at the end."""
    x = t(seconds)
    decay = decay or seconds / 4
    e = np.exp(-x / decay)
    a = np.clip(x / attack, 0, 1)
    tail = np.clip((seconds - x) / 0.01, 0, 1)  # no click at the end
    return a * e * tail


def tone(freq, seconds, shape="sine"):
    """[freq] may be a number or an array (a sweep)."""
    f = np.broadcast_to(np.asarray(freq, dtype=float), t(seconds).shape)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    if shape == "sine":
        return np.sin(phase)
    if shape == "soft_square":  # rounder than a square, still bright
        return np.tanh(3 * np.sin(phase))
    if shape == "tri":
        return 2 / np.pi * np.arcsin(np.sin(phase))
    raise ValueError(shape)


def noise(seconds):
    return rng.uniform(-1, 1, len(t(seconds)))


def lowpass(x, cutoff):
    """One-pole low-pass; [cutoff] may be an array (a sweep)."""
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    a = 1 - np.exp(-2 * np.pi * c / RATE)
    y = np.empty_like(x)
    s = 0.0
    for i in range(len(x)):
        s += a[i] * (x[i] - s)
        y[i] = s
    return y


def bandpass(x, low, high):
    return lowpass(x, high) - lowpass(x, low)


def sweep(a, b, seconds):
    return np.geomspace(a, b, len(t(seconds)))


def at(total, *parts):
    """Mixes (start_seconds, samples) parts into one sound [total] long."""
    out = np.zeros(int(RATE * total))
    for start, sig in parts:
        i = int(RATE * start)
        n = min(len(sig), len(out) - i)
        out[i : i + n] += sig[:n]
    return out


def bell(freq, seconds, decay):
    """A note with a little shimmer from a detuned partial."""
    return env(seconds, 0.002, decay) * (
        tone(freq, seconds)
        + 0.35 * tone(freq * 2.01, seconds)
        + 0.15 * tone(freq * 3.0, seconds)
    )


def note(freq, seconds, shape="soft_square", decay=None):
    return env(seconds, 0.004, decay or seconds / 2.5) * tone(freq, seconds, shape)


# ------------------------------------------------------------------ sounds


def launch():
    d = 0.55
    twang = env(0.25, 0.002, 0.07) * tone(sweep(320, 120, 0.25), 0.25, "tri")
    whoosh = bandpass(noise(d), sweep(300, 1500, d), sweep(900, 4000, d))
    whoosh *= np.sin(np.pi * t(d) / d) ** 2
    return at(d, (0, 0.6 * twang), (0.02, 2.2 * whoosh))


def hit():
    d = 0.35
    thud = env(d, 0.002, 0.08) * tone(sweep(110, 40, d), d)
    crack = env(0.12, 0.001, 0.025) * lowpass(noise(0.12), 2500)
    return at(d, (0, thud), (0, 0.9 * crack))


def bump():
    d = 0.22
    thud = env(d, 0.002, 0.05) * tone(sweep(90, 50, d), d)
    puff = env(0.15, 0.003, 0.04) * lowpass(noise(0.15), 1200)
    return at(d, (0, 0.7 * thud), (0, 0.6 * puff))


def crunch():
    d = 0.32
    parts = []
    for i in range(5):
        start = i * 0.045 + rng.uniform(0, 0.015)
        g = env(0.06, 0.001, 0.015) * bandpass(noise(0.06), 600, 4500)
        parts.append((start, (1 - i * 0.15) * g))
    body = env(0.2, 0.002, 0.05) * tone(sweep(180, 70, 0.2), 0.2)
    return at(d, (0, 0.5 * body), *[(s, 1.6 * p) for s, p in parts])


def land():
    d = 0.25
    puff = env(d, 0.004, 0.05) * lowpass(noise(d), sweep(1800, 300, d))
    thump = env(0.15, 0.002, 0.04) * tone(70, 0.15)
    return at(d, (0, 1.3 * puff), (0, 0.6 * thump))


def crystal():
    d = 0.6
    return at(
        d,
        (0, 0.5 * bell(1318.5, 0.5, 0.12)),  # E6
        (0.06, 0.45 * bell(1975.5, 0.5, 0.14)),  # B6
        (0.12, 0.3 * bell(2637.0, 0.45, 0.12)),  # E7
    )


def coin():
    d = 0.3
    return at(
        d,
        (0, 0.35 * note(987.8, 0.08, "soft_square", 0.05)),  # B5
        (0.07, 0.35 * note(1318.5, 0.23, "soft_square", 0.08)),  # E6
    )


def ramp():
    d = 0.5
    whoosh = bandpass(noise(d), sweep(400, 2500, d), sweep(1200, 6000, d))
    whoosh *= np.sin(np.pi * t(d) / d) ** 1.5
    rise = env(d, 0.01, 0.2) * tone(sweep(300, 900, d), d, "tri")
    return at(d, (0, 2.0 * whoosh), (0, 0.25 * rise))


def beep():
    return 0.4 * note(660, 0.16, "soft_square", 0.08)


def go():
    d = 0.45
    return 0.4 * (note(990, d, "soft_square", 0.18) + 0.5 * note(1485, d, "sine", 0.15))


def win():
    d = 1.3
    c5, e5, g5, c6 = 523.3, 659.3, 784.0, 1046.5
    parts = [
        (0.00, 0.30 * note(c5, 0.14)),
        (0.11, 0.30 * note(e5, 0.14)),
        (0.22, 0.30 * note(g5, 0.14)),
    ]
    chord = sum(note(f, 0.95, "soft_square", 0.4) for f in (c5 * 2, e5 * 2, g5 * 2))
    parts += [(0.33, 0.35 * note(c6, 0.95, "soft_square", 0.4)), (0.33, 0.12 * chord)]
    parts += [(0.33, 0.25 * bell(c6 * 2, 0.8, 0.2))]
    return at(d, *parts)


def lose():
    d = 1.2
    parts = []
    for i, f in enumerate((392.0, 370.0, 349.2)):  # G4 F#4 F4
        parts.append((i * 0.22, 0.3 * note(f, 0.2, "tri", 0.15)))
    last = t(0.6)
    vibrato = 329.6 * (1 + 0.012 * np.sin(2 * np.pi * 6 * last))  # E4
    parts.append((0.66, 0.3 * env(0.6, 0.01, 0.3) * tone(vibrato, 0.6, "tri")))
    return at(d, *parts)


def tap():
    return 0.35 * env(0.06, 0.001, 0.012) * tone(sweep(1400, 900, 0.06), 0.06)


def buy():
    d = 0.6
    parts = [
        (i * 0.06, 0.28 * note(f, 0.12, "soft_square", 0.06))
        for i, f in enumerate((784.0, 987.8, 1174.7, 1568.0))  # G5 B5 D6 G6
    ]
    parts.append((0.24, 0.3 * bell(2349.3, 0.35, 0.1)))
    return at(d, *parts)


def rumble():
    """The giant snowball of stage 4 rolling: low and wobbly, 1.6 s, so that
    the game can start it again while the ball is near."""
    d = 1.6
    x = t(d)
    wobble = 1 + 0.35 * np.sin(2 * np.pi * 5.5 * x) + 0.2 * np.sin(2 * np.pi * 2.3 * x)
    body = lowpass(noise(d), 160) * wobble
    hum = tone(sweep(48, 42, d), d) * (0.6 + 0.4 * np.sin(2 * np.pi * 3.1 * x))
    fade = np.clip(x / 0.25, 0, 1) * np.clip((d - x) / 0.35, 0, 1)
    return (3.5 * body + 0.5 * hum) * fade


SOUNDS = {
    "launch": launch,
    "hit": hit,
    "bump": bump,
    "crunch": crunch,
    "land": land,
    "crystal": crystal,
    "coin": coin,
    "ramp": ramp,
    "beep": beep,
    "go": go,
    "win": win,
    "lose": lose,
    "tap": tap,
    "buy": buy,
    "rumble": rumble,
}


def save(name, samples):
    peak = np.max(np.abs(samples)) or 1
    samples = samples / peak * 0.89  # same loudness ceiling for all
    data = (samples * 32767).astype("<i2").tobytes()
    path = os.path.join(OUT, f"{name}.wav")
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)
    return path, len(data)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, make in SOUNDS.items():
        path, size = save(name, make())
        print(f"{name:8s} {size / 1024:5.1f} KB")
