#!/usr/bin/env python3
"""Records the narrator. Reads scripts/narrator_lines.gd, records whatever's new or changed, leaves the rest alone.

    python3 tools/voices/record.py             record what's missing or out of date
    python3 tools/voices/record.py --check     only say what's missing or out of date (exit 1 if anything is)
    python3 tools/voices/record.py --all       record everything again (say, after changing his voice)
    python3 tools/voices/record.py fall win    record just these

The voice is Kokoro-82M: free, Apache 2.0, runs on this computer, nothing's sent anywhere. The first run fetches it
(about 350 MB, kept in ~/.cache/grand-adventures-voices, or $VOICE_CACHE). Needs ffmpeg and Python 3.10 or newer.
His voice, and how to say odd names, are in voices.json beside this file."""
import hashlib, json, os, re, subprocess, sys, tempfile, urllib.request, venv
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parent.parent
LINES = GAME / "scripts" / "narrator_lines.gd"
OUT = GAME / "assets" / "narrator"
BOOK = OUT / "recorded.json"                       # what each recording says, so a changed line's noticed
CACHE = Path(os.environ.get("VOICE_CACHE", Path.home() / ".cache" / "grand-adventures-voices"))
MODEL = "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/"
FILES = {"kokoro-v1.0.onnx": "kokoro-v1.0.onnx", "voices-v1.0.bin": "voices-v1.0.bin"}


def read_lines():
    """name of the recording -> the words"""
    text = LINES.read_text(encoding="utf-8")
    table = text[text.index("const LINES := {"):]
    table = table[:table.index("\n}")]
    names = json.loads(re.search(r"const NAMES := (\[.*\])", text).group(1))
    out = {}
    for n, row in enumerate(table.splitlines()[1:], text[:text.index("const LINES")].count("\n") + 2):
        row = row.strip()
        if not row or row.startswith("#"):
            continue
        m = re.match(r'"(\w+)":\s*(\[.*\]),?\s*(#.*)?$', row)
        try:
            words = json.loads(m.group(2))
            assert len(words) == 3 and all(isinstance(w, str) for w in words)
        except Exception:
            sys.exit(f"{LINES.name}:{n}: can't read this line. It should look like\n"
                     f'    "my_beat": ["What he says.", "Larry", "What Larry says back."],\n(all on one line)')
        if m.group(1) in out:
            sys.exit(f"{LINES.name}:{n}: there's already a line called {m.group(1)}")
        if "%s" in words[0]:
            for who in names:
                out[f"{m.group(1)}_{who}"] = words[0].replace("%s", who)
        else:
            out[m.group(1)] = words[0]
    return out


def spoken(words, voices):
    for name, sound in voices["say_it_like"].items():
        words = re.sub(re.escape(name), sound, words, flags=re.I)
    return words


def mark(words, voices):
    """changes when the words, how they're said, or his voice do"""
    return hashlib.sha256(json.dumps([spoken(words, voices), voices["narrator"]], sort_keys=True).encode()).hexdigest()[:16]


def fetch_voice():
    """Kokoro, in a corner of its own. Gives back that corner's Python."""
    CACHE.mkdir(parents=True, exist_ok=True)
    py = CACHE / "venv" / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
    if not py.exists():
        print("Setting up the voice (once)...", flush=True)
        venv.create(CACHE / "venv", with_pip=True)
        subprocess.run([py, "-m", "pip", "install", "-q", "kokoro-onnx==0.6.1", "soundfile"], check=True)
    for name in FILES.values():
        if not (CACHE / name).exists():
            print("Fetching", name, flush=True)
            part = CACHE / (name + ".part")
            urllib.request.urlretrieve(MODEL + name, part)
            part.rename(CACHE / name)
    return py


SPEAK = """
import json, sys, soundfile
from kokoro_onnx import Kokoro
job = json.load(open(sys.argv[1], encoding="utf-8"))
k = Kokoro(job["model"], job["voices"])
for wav, words in job["say"]:
    sound, rate = k.create(words, voice=job["how"]["voice"], speed=job["how"]["speed"], lang=job["how"]["lang"])
    soundfile.write(wav, sound, rate)
    print(wav, rate, flush=True)
"""


def record(todo, voices):
    how = voices["narrator"]
    OUT.mkdir(parents=True, exist_ok=True)
    book = json.loads(BOOK.read_text()) if BOOK.exists() else {}
    py = fetch_voice()
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        (tmp / "speak.py").write_text(SPEAK)
        keys = list(todo)
        job = {"model": str(CACHE / FILES["kokoro-v1.0.onnx"]), "voices": str(CACHE / FILES["voices-v1.0.bin"]), "how": how,
               "say": [[str(tmp / f"{i}.wav"), spoken(todo[k], voices)] for i, k in enumerate(keys)]}
        (tmp / "job.json").write_text(json.dumps(job), encoding="utf-8")
        talk = subprocess.Popen([py, tmp / "speak.py", tmp / "job.json"], stdout=subprocess.PIPE, text=True)
        for said in talk.stdout:
            wav, rate = said.rsplit(" ", 1)
            key = keys[int(Path(wav).stem)]
            sound = (f"asetrate={int(int(rate) * how['pitch'])},aresample=44100,atempo={how['tempo']},"
                     f"aecho={how['echo']},loudnorm=I=-16:TP=-1.5")
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-af", sound, "-ar", "44100", "-ac", "1",
                            "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", OUT / f"{key}.ogg"], check=True)
            book[key] = mark(todo[key], voices)
            BOOK.write_text(json.dumps(book, indent=0, sort_keys=True) + "\n")
            print("recorded", key, flush=True)
        if talk.wait():
            sys.exit("The voice stopped early.")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    voices = json.loads((HERE / "voices.json").read_text(encoding="utf-8"))
    lines = read_lines()
    book = json.loads(BOOK.read_text()) if BOOK.exists() else {}
    unknown = [a for a in args if a not in lines]
    if unknown:
        sys.exit("No such line: " + ", ".join(unknown))
    todo = {k: w for k, w in lines.items() if (k in args if args else "--all" in sys.argv
            or book.get(k) != mark(w, voices) or not (OUT / f"{k}.ogg").exists())}
    spare = sorted(p.stem for p in OUT.glob("*.ogg") if p.stem not in lines)
    if spare:
        print("Recordings nothing uses any more:", ", ".join(spare))
    if "--check" in sys.argv:
        print(f"{len(lines)} lines, {len(todo)} to record" + (": " + ", ".join(todo) if todo else ""))
        sys.exit(1 if todo else 0)
    if not todo:
        print(f"All {len(lines)} lines are recorded.")
        return
    record(todo, voices)
    print(f"Done: {len(todo)} recorded. Open the project (or run Godot with --import) so it picks them up, then commit assets/narrator.")


if __name__ == "__main__":
    main()
