#!/usr/bin/env python3
"""What Wonderland sounds like (docs/wonderland.md; scripts/world/wonder_dread.gd plays it): assets/audio/wonderland/*.ogg

    python3 tools/audio/build_wonderland_audio.py [name ...]      (all of them, or just these)

Everything's worked out here from nothing but numbers, tune included: nobody's recording and nobody's song. Only the whispers start out as words: the narrator's voice maker
(tools/voices/record.py: Kokoro-82M, free, runs on this computer) says them, and then the voice is taken out and only the breath is left. Needs numpy, scipy, ffmpeg."""
import json, os, subprocess, sys, tempfile
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt, resample_poly
from scipy.linalg import solve_toeplitz

ROOT = Path(__file__).resolve().parents[2]; OUT = ROOT / "assets" / "audio" / "wonderland"; R = 44100; rng = np.random.default_rng(1865)
WHISPERS = {"late": "You're late.", "up": "Don't look up.", "who": "Who let you in?", "chair": "That was always your chair.", "shh": "Shhh. They're listening.", "down": "Down, down, down.", "cup": "We kept your cup warm.", "stay": "Sit down. Stay.", "knock": "It knocks back."}


def noise(n): return rng.standard_normal(n)
def band(x, lo, hi, order=2): return sosfilt(butter(order, [lo, hi], "band", fs=R, output="sos"), x)
def low(x, f, order=2): return sosfilt(butter(order, f, "low", fs=R, output="sos"), x)
def high(x, f, order=2): return sosfilt(butter(order, f, "high", fs=R, output="sos"), x)
def fade(x, a, b): n, m = int(a * R), int(b * R); x[:n] *= np.linspace(0, 1, n) ** 2; x[len(x) - m:] *= np.linspace(1, 0, m) ** 2; return x
def put(out, at, x, much=1.0): a = int(at * R); n = min(len(x), len(out) - a); out[a:a + n] += x[:n] * much


def room(x, long=2.6, dark=2600, wet=0.5, gap=0.02):
    """a big wet hole in the rock"""
    n = int(long * 1.4 * R); t = np.arange(n) / R; ir = low(noise(n), dark) * 10 ** (-3 * t / long); ir[:int(gap * R)] = 0; ir /= np.sqrt((ir ** 2).sum()); y = np.concatenate([x, np.zeros(n)]); return y * (1 - wet) + fftconvolve(y, ir)[:len(y)] * wet * 1.4


def round_and_round(x, over):
    """its end laid over its beginning, so it can go on for ever"""
    n = int(over * R); k = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k); return y


def hum():
    """The rock itself: low, never quite one note, and now and then something a long way down turns over."""
    long = 34; n = long * R; t = np.arange(n) / R; y = np.zeros(n)
    for f, a, w in ((41.2, 1.0, .031), (43.65, .55, .047), (61.9, .40, .023), (82.1, .24, .061), (87.6, .16, .037), (123.9, .07, .053)): y += a * np.sin(2 * np.pi * f * t + 1.6 * np.sin(2 * np.pi * w * t + f)) * (0.72 + 0.28 * np.sin(2 * np.pi * w * 1.7 * t + 2 * f))
    y += 1.3 * band(noise(n), 90, 420) * (0.35 + 0.65 * np.sin(np.pi * t / 17) ** 2) + 0.35 * band(noise(n), 700, 1900) * np.clip(np.sin(2 * np.pi * t / 17 + 1.0), 0, 1) ** 3
    for at in (6.0, 19.5, 27.0):                                    # a bell that starts at its end
        f = rng.choice([329.6, 311.1, 466.2]); m = int(4.2 * R); s = np.arange(m) / R; b = sum(a * np.sin(2 * np.pi * f * q * s) * np.exp(-s * d) for q, a, d in ((1, 1, .9), (2.02, .5, 1.4), (2.76, .35, 1.9), (5.4, .12, 3.0))); put(y, at, b[::-1] * 0.16)
    return round_and_round(room(y, 3.2, 1500, .35)[:n], 5.0), 0.30


TINES = {"C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23, "G4": 392.0, "G#4": 415.3, "A4": 440.0, "Bb4": 466.16, "C#5": 554.37, "D5": 587.33, "E5": 659.26, "F5": 698.46, "G5": 783.99, "A5": 880.0, "C#4": 277.18}
def tine(note, wrong=0.0):
    f = (TINES[note] if isinstance(note, str) else note) * 2 * 2 ** (wrong / 1200); m = int(2.6 * R); t = np.arange(m) / R; y = sum(a * np.sin(2 * np.pi * f * q * t + q) * np.exp(-t * d) for q, a, d in ((1, 1, 2.6), (1.004, .5, 2.2), (2.0, .16, 5), (3.01, .10, 8), (5.42, .22, 22)))
    y[:int(.006 * R)] += band(noise(int(.006 * R)), 2000, 9000) * .25; return y * np.minimum(t / .0012, 1)


def music_box():
    """A waltz nobody's ever heard the end of. It's going round too slowly, two of its teeth are bent, and it stops one note short. Then somebody winds it."""
    tune = [("D5", 1), ("F5", 1), ("A5", 1), ("G5", 1.5), ("F5", .5), ("E5", 1), ("F5", 1), ("D5", 1), ("Bb4", 1), ("A4", 3), ("A4", 1), ("C#5", 1), ("E5", 1), ("G5", 1.5), ("E5", .5), ("C#5", 1), ("D5", 2), ("A4", 1), ("D5", 3), ("D5", 1), ("F5", 1), ("A5", 1), ("G5", 1.5), ("F5", .5), ("E5", 1), ("F5", 1), ("D5", 1), ("Bb4", 1), ("G#4", 2), ("A4", 1), ("C#5", 2)]
    under = ["D4", "D4", "G4", "F4", "A4", "A4", "D4", "D4", "D4", "D4", "G4", "E4"]; out = np.zeros(34 * R); at = 0.4; beat = 0.0; when = []
    for note, long in tune:
        slow = 0.44 * (1 + 1.5 * max(0.0, beat - 27) ** 2 / 170); when.append(at); put(out, at, tine(note, {"Bb4": -38, "E5": 27}.get(note, rng.uniform(-6, 6))), .55 * rng.uniform(.8, 1.0))
        if beat % 3 == 0 and beat < 36: b = under[int(beat // 3) % len(under)]; put(out, at, tine(b), .30)
        elif beat % 1 == 0 and beat < 36: put(out, at, tine({"D4": "A4", "G4": "D5", "F4": "D5", "A4": "E4", "E4": "C#5"}[under[int(beat // 3) % len(under)]], -9), .13)
        at += long * slow; beat += long
    stop = at + 2.4
    for k in range(17):                                               # the key
        m = int(.05 * R); t = np.arange(m) / R; c = band(noise(m), 1400, 5200) * np.exp(-t * 130) + .5 * np.sin(2 * np.pi * 940 * t) * np.exp(-t * 90); put(out, stop + k * .105 + (.32 if k > 8 else 0), c, .30 * (.6 + .4 * (k % 2)))
    return fade(room(out[:int((stop + 3.0) * R)], 1.5, 5200, .24), .01, 1.2), 0.55


TIGERS = [[(0, 1), (1, 1), (2, 1), (0, 1)] * 2, [(2, 1), (3, 1), (4, 2)] * 2, [(4, .75), (5, .25), (4, .75), (3, .25), (2, 1), (0, 1)] * 2, [(0, 1), (-3, 1), (0, 2)] * 2]          # (steps from the note it's in; how long)
BEAT = 0.56; PHRASE = 8 * BEAT
def tigers(which):
    """Two tigers, two tigers, running fast, running fast; one has got no ears, one has got no tail; how strange, how strange. Everybody's sung it at school (the tune's Frere Jacques: nobody's).
    1..4: a line of it by itself, in the minor, on a box with a bent tooth; 0: how it sounds going round with that line gone; 5: all of it, and all of a sudden it's in the major."""
    minor, major = (0, 2, 3, 5, 7, 8, 10), (0, 2, 4, 5, 7, 9, 11); scale = major if which == 5 else minor; at_ = lambda k, down=0: 293.66 * 2 ** ((scale[k % 7] + 12 * (k // 7) - 12 * down) / 12)
    lines = TIGERS if which == 5 else [TIGERS[which - 1]] if which else []; long = PHRASE * max(len(lines), 1); out = np.zeros(int((long + 2.8) * R)); beat = BEAT
    for n, line in enumerate(lines):
        t = n * PHRASE + .02
        for k, (step, held) in enumerate(line):
            bent = 31 if step == 2 and which != 5 else rng.uniform(-5, 5); put(out, t + rng.uniform(0, .018), tine(at_(step), bent), .55 * rng.uniform(.82, 1)); t += held * beat
            if which == 5: put(out, t - held * beat + .01, tine(at_(step + 2), rng.uniform(-4, 4)), .20)
        for b in range(0, 8, 2): put(out, n * PHRASE + .02 + b * beat, tine(at_(0 if b % 4 == 0 else 4, 1)), .30 if which == 5 else .20)
    for k in range(int(long / beat * 4)):                              # the works, going round
        m = int(.03 * R); s = np.arange(m) / R; put(out, k * beat / 4, band(noise(m), 1700, 5200) * np.exp(-s * 190), .035 * (.6 + .8 * (k % 4 == 0)) * (1.8 if which == 0 else 1))
    if which == 0:
        for b in (1.5, 4, 6.5): m = int(.12 * R); s = np.arange(m) / R; put(out, b * beat, np.sin(2 * np.pi * 190 * s) * np.exp(-s * 60) + .3 * band(noise(m), 500, 1500) * np.exp(-s * 80), .16)     # (where the teeth were)
    return fade(room(out, 1.7, 5200, .26), .004, .9), 0.55 if which else 0.16


def breath():
    """In through the teeth, and after far too long, out."""
    long = 9.0; n = int(long * R); t = np.arange(n) / R; y = np.zeros(n)
    for at, dur, lo, hi, much in ((.3, 3.0, 260, 1500, .75), (4.6, 3.9, 110, 720, 1.0)):
        m = int(dur * R); s = np.arange(m) / m; e = np.sin(np.pi * s ** .8) ** 1.6; x = band(noise(m), lo, hi) * e; rattle = 1 + .5 * np.sin(2 * np.pi * np.cumsum(17 + 9 * s) / R) * (at > 4) ; put(y, at, x * rattle, much)
        put(y, at, low(noise(m), 90, 3) * e * 2.2, much * (.8 if at > 4 else .3))
    return room(y, 1.8, 1300, .35)[:n], 0.6


def knock(times, last):
    """From the inside. Heavy, no hurry."""
    out = np.zeros(int((sum(times) + 2.6) * R)); at = .02
    for k, gap in enumerate(times + [0]):
        m = int(.5 * R); t = np.arange(m) / R; hard = last if k == len(times) else rng.uniform(.8, 1.0); w = np.sin(2 * np.pi * 74 * t * (1 - .15 * t)) * np.exp(-t * 17) + .6 * np.sin(2 * np.pi * 131 * t) * np.exp(-t * 26) + .4 * np.sin(2 * np.pi * 212 * t) * np.exp(-t * 40) + low(band(noise(m), 200, 2200) * np.exp(-t * 90), 1500) * .8; put(out, at, w * np.minimum(t / .0015, 1), hard); at += gap
    return fade(room(out, 1.6, 900, .33), .001, .8), 0.8


def scratch():
    """Something with nails, going over the wood to find out where the lock is."""
    out = np.zeros(int(3.6 * R)); at = .1
    for k in range(5): m = int(rng.uniform(.28, .5) * R); s = np.arange(m) / m; x = band(noise(m), 900, 4200) * (np.abs(low(noise(m), 60)) * 9) * np.sin(np.pi * s) ** .7; put(out, at, x, .5); at += m / R + rng.uniform(.04, .5)
    return fade(room(out, 1.2, 1800, .30), .01, .5), 0.5


def drag():
    """Half a ton of stone with felt under it that wore through long ago, going over a board. (The chess hall's.)"""
    n = int(2.4 * R); t = np.arange(n) / R; push = .55 + .45 * np.clip(low(noise(n), 5) * 60, -1, 1); grit = band(noise(n), 260, 1900) * (np.abs(low(noise(n), 90)) * 8) ** 1.5; bed = low(noise(n), 95) * 5.5
    skip = np.zeros(n); at = .1
    while at < 2.2: m = int(rng.uniform(.02, .06) * R); put(skip, at, band(noise(m), 90, 520) * np.hanning(m), 1.6); at += rng.uniform(.06, .2)
    x = (grit * .8 + bed + skip) * push + .10 * np.sin(2 * np.pi * np.cumsum(168 + 22 * low(noise(n), 4) * 50) / R) * push ** 3; return fade(room(x, 1.6, 1500, .34), .05, .7), 0.55


def creak():
    """A chair on a rope, with somebody's weight on it. (There's nobody on it.)"""
    out = np.zeros(int(4.4 * R))
    for at, dur, a, b in ((.1, 1.5, 148, 196), (2.2, 1.7, 204, 139)):
        m = int(dur * R); s = np.arange(m) / m; f = a + (b - a) * s + 9 * low(noise(m), 6) * 40; saw = (np.cumsum(f) / R) % 1.0; x = band((saw < .12).astype(float) - .12, 240, 2600) * np.sin(np.pi * s) ** .8 * (.7 + .3 * low(noise(m), 14) * 30); put(out, at, x, .8)
    return fade(room(out, 1.4, 2400, .30), .01, .6), 0.45


def clock():
    """Tick, tock, tick, and then it thinks about it. Now and then it goes back one."""
    beats = [0, 1, 2, 3, 4.7, 5.7, 5.95, 7.7, 8.7, 10.4, 11.4]; long = 12.4; out = np.zeros(int(long * R))
    for k, at in enumerate(beats):
        m = int(.12 * R); t = np.arange(m) / R; f = 1480 if k % 2 else 1910; c = (np.sin(2 * np.pi * f * t) * np.exp(-t * 110) + .5 * np.sin(2 * np.pi * f * 2.3 * t) * np.exp(-t * 160) + .7 * np.sin(2 * np.pi * 310 * t) * np.exp(-t * 60)); put(out, at + .05, c[::-1] if k == 6 else c, .7)
    y = room(out, 1.1, 3500, .22); n = int(long * R); y[:len(y) - n] += y[n:]; return y[:n], 0.4


def snore():
    """Somebody large, asleep where they oughtn't to be. In through a wig, out through the same."""
    long = 6.4; n = int(long * R); out = np.zeros(n + R)
    for at, off in ((0.1, 1.0), (3.3, .94)):
        m = int(1.55 * R); t = np.arange(m) / R; rate = 21 * off + 7 * t; flap = np.maximum(np.sin(2 * np.pi * np.cumsum(rate) / R), 0) ** 2.2; e = np.sin(np.pi * np.clip(t / 1.55, 0, 1)) ** .7
        x = band(noise(m), 90, 420) * flap * 2.2 + band(noise(m), 500, 1300) * flap * .5 + np.sin(2 * np.pi * 62 * off * t) * flap * .35; put(out, at, x * e, .8)
        m = int(1.35 * R); t = np.arange(m) / R; f = 640 * off - 170 * t / 1.35 + 9 * np.sin(2 * np.pi * 5.5 * t); e = np.sin(np.pi * np.clip(t / 1.35, 0, 1)) ** 1.2; put(out, at + 1.75, (np.sin(2 * np.pi * np.cumsum(f) / R) * .16 + band(noise(m), 350, 1500) * .55) * e, .42)
    y = room(out, 1.4, 1500, .22); y[:len(y) - n] += y[n:]; return y[:n], 0.55


def gavel():
    """Order."""
    m = int(.7 * R); t = np.arange(m) / R; w = np.sin(2 * np.pi * 96 * t * (1 - .2 * t)) * np.exp(-t * 13) + .8 * np.sin(2 * np.pi * 247 * t) * np.exp(-t * 30) + .7 * np.sin(2 * np.pi * 610 * t) * np.exp(-t * 55) + band(noise(m), 700, 4200) * np.exp(-t * 130) * 1.4
    return fade(room(w * np.minimum(t / .0008, 1), 2.4, 2400, .42), .0005, .8), 0.9


def six():
    """It's been going to do this for a very long time: a wind-up, and six."""
    out = np.zeros(int(12.5 * R)); m = int(1.1 * R); t = np.arange(m) / R; put(out, 0, band(noise(m), 900, 5200) * (.5 + .5 * np.sign(np.sin(2 * np.pi * 34 * t))) * np.linspace(.1, 1, m) * .16)
    for k in range(6):
        m = int(5.5 * R); t = np.arange(m) / R; f = 146.8; b = sum(a * np.sin(2 * np.pi * f * h * t + h) * np.exp(-t * d) for h, a, d in ((.5, .5, .5), (1, .9, .8), (1.19, .6, 1.1), (1.5, .35, 1.4), (2.0, .7, 1.7), (2.74, .35, 2.6), (3.76, .2, 4.0), (5.4, .12, 7.0))); put(out, 1.1 + k * .95, b * np.minimum(t / .002, 1) + band(noise(m), 600, 3000) * np.exp(-t * 90) * .7, .5)
    return fade(room(out, 3.2, 3000, .36), .001, 2.5), 0.85


def squeak():
    """In, and out again. It isn't sorry."""
    out = np.zeros(int(.62 * R))
    for at, long, a, b, much in ((0.0, .13, 900, 1650, 1.0), (.20, .24, 1500, 720, .7)):
        m = int(long * R); t = np.arange(m) / R; f = a + (b - a) * (t / long) ** .7 + 40 * np.sin(2 * np.pi * 47 * t); x = np.sin(2 * np.pi * np.cumsum(f) / R); x = np.tanh(3.0 * x + .8 * np.sin(4 * np.pi * np.cumsum(f) / R)) + .3 * band(noise(m), 1500, 6000); put(out, at, x * np.sin(np.pi * t / long) ** .4, much)
    return fade(room(low(out, 5200), .8, 4000, .16), .002, .3), 0.6


def breathed(x, rate):
    """Takes the voice out of a voice: what the mouth does is kept, what the throat does isn't."""
    x = resample_poly(x, 16000, rate); f = 16000; x = np.append(x[0], x[1:] - .95 * x[:-1]); n, hop = 480, 120; win = np.hanning(n); out = np.zeros(len(x) + n)
    for a in range(0, len(x) - n, hop):
        s = x[a:a + n] * win; r = np.correlate(s, s, "full")[n - 1:n + 18]
        if r[0] < 1e-7: continue
        r = r.copy(); r[0] *= 1.0008; c = solve_toeplitz(r[:18], r[1:19]); left = max(r[0] - c @ r[1:19], 1e-12); e = np.sqrt(left / n); y = lfilter([1.0], np.append(1.0, -c), rng.standard_normal(n) * e); out[a:a + n] += y * win
    out = lfilter([1.0], [1.0, -.55], out); return high(resample_poly(out, 441, 160), 320)


def whispers(names):
    cache = Path(os.environ.get("VOICE_CACHE", Path.home() / ".cache" / "grand-adventures-voices")); py = cache / "venv" / "bin" / "python"; assert py.exists(), "record something of the narrator's first (tools/voices/record.py): that fetches the voice"
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp); (tmp / "say.py").write_text("import json, sys\nimport numpy as np\nfrom kokoro_onnx import Kokoro\nj = json.load(open(sys.argv[1])); k = Kokoro(*j['files'])\nfor at, words, voice in j['say']:\n    s, r = k.create(words, voice=voice, speed=0.78, lang='en-gb'); np.save(at, s); print(r)\n")
        (tmp / "job.json").write_text(json.dumps({"files": [str(cache / "kokoro-v1.0.onnx"), str(cache / "voices-v1.0.bin")], "say": [[str(tmp / (n + ".npy")), WHISPERS[n], ["bf_emma", "bm_george", "bf_isabella"][i % 3]] for i, n in enumerate(names)]})); rate = int(subprocess.run([py, tmp / "say.py", tmp / "job.json"], capture_output=True, text=True, check=True).stdout.split()[0])
        for n in names:
            y = breathed(np.load(tmp / (n + ".npy")).astype(float), rate); y /= np.abs(y).max(); late = np.concatenate([np.zeros(int(.11 * R)), y]); two = np.zeros(len(late) + R // 5); two[:len(y)] += y; two[:len(late)] += .45 * low(late, 2600)          # (there's a second one, just behind)
            before = room(y[:int(.6 * R)][::-1].copy(), .8, 3000, .8)[::-1][-int(.9 * R):]; keep("whisper_" + n, fade(room(np.concatenate([.35 * before, two]), 1.6, 3400, .34), .02, .7), .5)


def keep(name, y, loud):
    y = high(y, 28); y = y / np.abs(y).max() * loud; OUT.mkdir(parents=True, exist_ok=True); p = subprocess.Popen(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", str(OUT / (name + ".ogg"))], stdin=subprocess.PIPE); p.communicate(y.astype("<f4").tobytes()); print(f"{name:16s} {len(y) / R:5.1f} s  {(OUT / (name + '.ogg')).stat().st_size // 1024:4d} kB  rms {np.sqrt((y ** 2).mean()):.3f}")


ALL = {"hum_loop": hum, "music_box": music_box, "breath": breath, "knock_three": lambda: knock([.62, .66], 1.0), "knock_back": lambda: knock([.6, .62, 1.9], 1.35), "scratch": scratch, "snore_loop": snore, "gavel": gavel, "six": six, "squeak": squeak, "drag": drag, "creak": creak, "clock_loop": clock, **{"tigers_%d" % k: (lambda k=k: tigers(k)) for k in range(6)}}
if __name__ == "__main__":
    want = sys.argv[1:] or list(ALL) + list(WHISPERS)
    for w in want:
        if w in ALL: keep(w, *ALL[w]())
    if any(w in WHISPERS for w in want): whispers([w for w in want if w in WHISPERS])
