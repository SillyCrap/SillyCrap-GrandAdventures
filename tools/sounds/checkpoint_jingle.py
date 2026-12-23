"""The little tune a checkpoint plays: python3 tools/sounds/checkpoint_jingle.py
Bouncy and clean, with a bit of magic on top: a soft whoomp as it catches, marimba running up a Chinese (five-note) scale,
a glass bell on the last one, sparkle after. All made here from sine waves; nothing's sampled from anywhere."""
import os, subprocess, numpy as np
RATE = 48000
HERE = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sfx")
rng = np.random.default_rng(4)

def note(n): return 440.0 * 2 ** ((n - 69) / 12)

def marimba(f, long=0.55, hard=1.0):
    t = np.arange(int(RATE * long)) / RATE; bend = 1 + 0.012 * np.exp(-t * 60)      # (a hair sharp as it's struck: that's the bounce)
    p = 2 * np.pi * np.cumsum(f * bend) / RATE
    s = np.sin(p) * np.exp(-t * 7.5) + 0.34 * hard * np.sin(3.93 * p) * np.exp(-t * 24) + 0.12 * hard * np.sin(9.2 * p) * np.exp(-t * 60)
    knock = rng.normal(size=t.size) * np.exp(-t * 420) * 0.10 * hard
    return (s + knock) * np.minimum(1, t / 0.0015)

def bell(f, long=1.6):
    t = np.arange(int(RATE * long)) / RATE; s = np.zeros_like(t)
    for ratio, loud, fade in ((1, 1, 3.0), (2.0, .55, 3.8), (2.99, .30, 5.2), (4.21, .20, 7.5), (5.43, .10, 10)):
        s += loud * np.sin(2 * np.pi * f * ratio * t + ratio) * np.exp(-t * fade) * (1 + 0.10 * np.sin(2 * np.pi * 5.5 * t))
    return s * np.minimum(1, t / 0.003)

def boing(f, long=0.42):
    t = np.arange(int(RATE * long)) / RATE; p = 2 * np.pi * np.cumsum(f * (1 + 0.55 * np.exp(-t * 16) * np.cos(2 * np.pi * 11 * t))) / RATE
    return (np.sin(p) + 0.25 * np.sin(2 * p)) * np.exp(-t * 8) * np.minimum(1, t / 0.004)

def whoomp(long=0.5):
    t = np.arange(int(RATE * long)) / RATE; p = 2 * np.pi * np.cumsum(58 + 70 * np.exp(-t * 18)) / RATE
    air = np.convolve(rng.normal(size=t.size), np.ones(90) / 90, "same") * 5 * np.exp(-((t - 0.05) / 0.07) ** 2)
    return np.sin(p) * np.exp(-t * 9) * np.minimum(1, t / 0.012) + 0.45 * air

def put(mix, at, s, loud):
    i = int(at * RATE); n = min(s.size, mix.size - i); mix[i:i + n] += s[:n] * loud

def room(s):                                                                          # a bit of cave behind it
    out = s.copy()
    for ms, g in ((31, .20), (47, .16), (71, .13), (103, .10), (149, .075), (211, .05), (293, .032)):
        d = int(RATE * ms / 1000); w = np.concatenate([np.zeros(d), s[:-d]]); w = np.convolve(w, np.ones(9) / 9, "same"); out += g * w
    return out

def save(name, s, peak):
    s = room(s); s = np.tanh(s * 1.1); s *= peak / np.abs(s).max(); n = int(RATE * 0.06); s[-n:] *= np.linspace(1, 0, n)
    raw = (s * 32767).astype("<i2").tobytes(); out = os.path.join(HERE, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", out], input=raw, check=True)
    print(name, "%.2f s" % (s.size / RATE), "peak %.2f" % np.abs(s).max(), "rms %.1f dB" % (20 * np.log10(np.sqrt(np.mean(s ** 2)))))

lit = np.zeros(int(RATE * 2.1)); put(lit, 0.0, whoomp(), 0.9)
for k, (at, n) in enumerate(((.10, 62), (.19, 66), (.28, 69), (.37, 71), (.50, 74))): put(lit, at, marimba(note(n), hard=.8 + .1 * k), .50 + .05 * k); put(lit, at, marimba(note(n - 12), .4, .3), .22)
put(lit, .50, bell(note(86)), .24); put(lit, .50, boing(note(50)), .30); put(lit, .64, bell(note(90), 1.4), .13)
for k in range(9): put(lit, .72 + k * .058 + rng.uniform(0, .02), bell(note([98, 95, 102, 93, 105, 98, 107, 102, 110][k]), .5), .035 * (1 - k / 12))
save("checkpoint_lit", lit, .80)

again = np.zeros(int(RATE * 0.95)); put(again, 0, marimba(note(69), .5), .5); put(again, .085, marimba(note(74), .5), .55); put(again, .085, boing(note(50), .3), .18); put(again, .17, bell(note(86), .75), .12)
save("checkpoint_again", again, .55)
