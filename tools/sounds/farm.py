"""The sounds of the farm terraces: python3 tools/sounds/farm.py
A cow who's just been tipped over in her sleep, and somebody snoring in a haystack. All made here from a buzz and noise through a throat's worth of
filters; nothing's sampled from anywhere."""
import os, subprocess, numpy as np
from scipy.signal import lfilter
RATE = 44100
HERE = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "farm"); os.makedirs(HERE, exist_ok=True)
rng = np.random.default_rng(11)

def save(name, s, peak):
    s = s * peak / np.abs(s).max(); raw = (s * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(HERE, name + ".ogg")], input=raw, check=True)
    print(name, "%.2f s" % (s.size / RATE), "rms %.1f dB" % (20 * np.log10(np.sqrt(np.mean(s ** 2)))))

def curve(points, n): x, y = zip(*points); return np.interp(np.arange(n) / RATE, x, y)

def throat(s, forms):
    """[forms]: [(where it rings over time (an array), how wide, how loud)]; worked out again every 5 ms."""
    out = np.zeros_like(s); step = 220
    for f, wide, loud in forms:
        zi = np.zeros(2)
        for i in range(0, s.size, step):
            r = np.exp(-np.pi * wide / RATE); a = [1, -2 * r * np.cos(2 * np.pi * f[min(i, f.size - 1)] / RATE), r * r]; g = (1 - r) * np.sqrt(1 - 2 * r * np.cos(4 * np.pi * f[min(i, f.size - 1)] / RATE) + r * r)
            out[i:i + step], zi = (lambda q: (q[0] * loud, q[1]))(lfilter([g], a, s[i:i + step], zi=zi))
    return out

def buzz(f, rough=.02):
    p = np.cumsum(f * (1 + rough * np.convolve(rng.normal(size=f.size), np.ones(900) / 30, "same"))) / RATE; q = p % 1.0
    return np.where(q < .62, np.sin(np.pi * q / .62) ** 2, 0) - .31 + .25 * np.where(q < .08, 1 - q / .08, 0)

def moo():
    """Asleep: 'mmm'. Going over: 'mmOOOo?!' and the wind knocked out of her."""
    n = int(RATE * 1.25); f = curve([(0, 118), (.25, 126), (.45, 205), (.70, 236), (.95, 150), (1.25, 96)], n); loud = curve([(0, 0), (.06, .35), (.28, .45), (.45, 1), (.85, .95), (.98, .25), (1.0, .9), (1.06, .3), (1.25, 0)], n)
    s = buzz(f, .012) + .05 * rng.normal(size=n)
    s = throat(s, [(curve([(0, 230), (.3, 250), (.5, 520), (.85, 470), (1.25, 300)], n), 70, 1.0), (curve([(0, 700), (.3, 760), (.5, 940), (.85, 840), (1.25, 700)], n), 110, .62), (curve([(0, 2100), (1.25, 2300)], n), 220, .16), (curve([(0, 3100), (1.25, 3000)], n), 300, .07)])
    return np.tanh(s * loud * 9)

def snore():
    """In through the nose, a flutter in it; a stop; out through the lips, with a whistle on the end."""
    n = int(RATE * 3.3); t = np.arange(n) / RATE; air = rng.normal(size=n); flap = .5 + .5 * np.sign(np.sin(2 * np.pi * np.cumsum(curve([(0, 24), (.8, 31), (1.5, 38), (3.3, 38)], n)) / RATE)) * np.minimum(1, t * 3)
    flap = np.convolve(flap, np.ones(260) / 260, "same"); inn = curve([(0, 0), (.25, .35), (1.2, 1), (1.5, .9), (1.58, 0), (3.3, 0)], n); out = curve([(0, 0), (1.85, 0), (1.95, .55), (2.4, .34), (3.0, .08), (3.3, 0)], n)
    a = throat((buzz(curve([(0, 62), (1.5, 88), (3.3, 80)], n), .06) * .9 + air * .35) * flap * inn, [(curve([(0, 320), (1.5, 420)], n), 130, 1.0), (curve([(0, 1150), (1.5, 1380)], n), 260, .5), (curve([(0, 2500), (3.3, 2500)], n), 500, .18)])
    b = throat(air * out, [(curve([(0, 480), (3.3, 380)], n), 300, .8), (curve([(0, 1300), (3.3, 1100)], n), 500, .4)])
    w = np.sin(2 * np.pi * np.cumsum(curve([(0, 1500), (2.2, 1500), (2.55, 1720), (3.1, 1180), (3.3, 1100)], n)) / RATE + .8 * np.sin(2 * np.pi * 6 * t)) * curve([(0, 0), (2.15, 0), (2.4, .05), (2.9, .035), (3.15, 0), (3.3, 0)], n)
    return np.tanh((a / np.abs(a).max() + b / np.abs(b).max() * .42 + w) * 1.5)

if __name__ == "__main__": save("moo_tip", moo(), .82); save("snore", snore(), .62)
