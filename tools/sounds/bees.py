"""The sounds of Bee-lantis: python3 tools/sounds/bees.py
The great bells (bronze, cast the Chinese way: a deep hum, a clear strike note and slow beats between the two halves), and the small bees' hum, which goes round without a join.
All made here from sine waves; nothing's sampled from anywhere."""
import os, subprocess, numpy as np
RATE = 44100
HERE = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "bees"); os.makedirs(HERE, exist_ok=True)
rng = np.random.default_rng(8)

def save(name, s, peak):
    s = s * peak / np.abs(s).max(); raw = (s * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(HERE, name + ".ogg")], input=raw, check=True)
    print(name, "%.2f s" % (s.size / RATE), "rms %.1f dB" % (20 * np.log10(np.sqrt(np.mean(s ** 2)))))

def great_bell(f, long=6.0):
    t = np.arange(int(RATE * long)) / RATE; s = np.zeros_like(t)
    #  ratio, how loud, how fast it dies away, how slow its beat is
    for ratio, loud, fade, beat in ((0.5, .62, .55, .7), (1.0, 1.0, .85, 1.1), (1.19, .34, 1.3, 1.7), (1.5, .30, 1.7, 0), (2.0, .52, 1.5, 2.3), (2.52, .20, 2.6, 0), (3.01, .24, 2.9, 3.1), (4.17, .15, 4.4, 0), (5.43, .10, 6.5, 0), (6.79, .07, 9.0, 0), (8.2, .05, 14.0, 0)):
        s += loud * np.exp(-t * fade) * (np.sin(2 * np.pi * f * ratio * t + ratio) + (np.sin(2 * np.pi * (f * ratio + beat) * t) if beat else 0) * .6)
    knock = np.convolve(rng.normal(size=t.size), np.ones(6) / 6, "same") * np.exp(-t * 160) * .5          # the clapper itself
    s = (s + knock) * np.minimum(1, t / .0012); n = int(RATE * .8); s[-n:] *= np.linspace(1, 0, n) ** 2
    out = s.copy()
    for ms, g in ((43, .16), (89, .13), (149, .10), (233, .08), (371, .06)): d = int(RATE * ms / 1000); out[d:] += g * np.convolve(s[:-d], np.ones(12) / 12, "same")
    return np.tanh(out * .7)

def hum(secs=6.0):
    n = int(RATE * secs); t = np.arange(n) / RATE; s = np.zeros(n)
    for f, loud, slow in ((196, .5, 3), (207.5, .38, 5), (246.5, .24, 2), (293.5, .14, 4), (185, .3, 1)):
        p = 2 * np.pi * f * t + 1.8 * np.sin(2 * np.pi * slow / secs * t + f) + .5 * np.sin(2 * np.pi * (slow * 4 + 1) / secs * t)       # (whole turns of everything in the time it takes: that's why it joins up)
        v = np.sin(p) + .42 * np.sin(2 * p) + .30 * np.sin(3 * p) + .13 * np.sin(5 * p) + .07 * np.sin(7 * p); s += v * loud * (.68 + .32 * np.sin(2 * np.pi * (slow + 1) / secs * t + f))
    return s

save("great_bell", great_bell(196.0), .85); save("bee_hum_loop", hum(), .5)
