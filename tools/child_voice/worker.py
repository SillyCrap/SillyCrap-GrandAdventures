"""Private local Kokoro speech worker. No network, no transcript/audio files."""
import base64, io, json, logging, pathlib, re, shutil, subprocess, sys, wave
import os
os.environ.setdefault("OMP_NUM_THREADS", "2")
MAX_TEXT = 280
MAX_SEC = 25
RATE = 24000

def send(payload):
    print(json.dumps(payload, separators=(",", ":")), flush=True)

def init():
    global engine, np, phonemizer, ffmpeg
    from local_voice_guard import enforce
    enforce()
    import numpy as np
    import phonemizer
    import onnxruntime as ort
    ort.disable_telemetry_events()
    from kokoro_onnx import Kokoro
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 2
    opts.inter_op_num_threads = 1
    engine = Kokoro.from_session(ort.InferenceSession(sys.argv[1], sess_options=opts, providers=["CPUExecutionProvider"]), sys.argv[2])
    bundled = pathlib.Path(__file__).parent / ("ffmpeg.exe" if sys.platform=="win32" else "ffmpeg")
    ffmpeg = str(bundled) if bundled.is_file() else shutil.which("ffmpeg")
    if not ffmpeg or not {"af_bella", "am_michael"} <= set(engine.get_voices()):
        raise RuntimeError("Approved local voices or pitch processor unavailable")

def phonemes(text):
    # Check lexical tokens individually so a malformed or unsupported word cannot silently disappear.
    words = re.findall(r"\b[\w]+(?:['’][\w]+)*\b", text, flags=re.UNICODE)
    if not words:
        raise ValueError("No speakable words")
    for word in words:
        if not any(c.isalpha() for c in engine.tokenizer.phonemize(word)):
            raise ValueError("Unsupported spoken token")
    ipa = phonemizer.phonemize(text, "en-us", preserve_punctuation=True, with_stress=True)
    unknown = set(ipa) - set(engine.tokenizer.vocab)
    # eSpeak's combining tie marks and typographic punctuation may be discarded.
    if unknown - set("“”‘’—–…\n\r\t\u0361\u035c"):
        raise ValueError("Unsupported pronunciation")
    return "".join(c for c in ipa if c in engine.tokenizer.vocab).strip()

def synth(text, form):
    from local_voice_guard import enforce
    enforce()
    if not isinstance(text,str) or len(text)>MAX_TEXT or not text.strip():
        raise ValueError("Invalid reply length")
    if form not in ("daughter","son"):
        raise ValueError("Invalid child form")
    ipa = phonemes(text)
    if len(ipa)>510:
        raise ValueError("Reply too long to speak")
    voice, speed = ("af_bella",1.03) if form=="daughter" else ("am_michael",1.0)
    audio, rate = engine.create(ipa, voice=voice, speed=speed, is_phonemes=True)
    if rate!=RATE or len(audio)>RATE*MAX_SEC or not np.all(np.isfinite(audio)):
        raise ValueError("Invalid speech audio")
    if form=="daughter":
        # Same pitch and tempo processing as the approved demo; game handles volume.
        p=subprocess.run([ffmpeg,"-hide_banner","-loglevel","error","-f","f32le","-ar",str(RATE),"-ac","1","-i","pipe:0","-af","asetrate=25200,aresample=24000,atempo=0.98","-f","f32le","pipe:1"],input=audio.astype("<f4").tobytes(),stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,timeout=12,check=True)
        audio=np.frombuffer(p.stdout,dtype="<f4")
    if not 100 < len(audio) <= RATE*MAX_SEC:
        raise ValueError("Invalid speech length")
    buf=io.BytesIO()
    with wave.open(buf,"wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((np.clip(audio,-0.98,0.98)*32767).astype("<i2").tobytes())
    return base64.b64encode(buf.getvalue()).decode("ascii")

def main():
    logging.disable(logging.CRITICAL)
    try:
        init()
    except Exception:
        send({"status":"unavailable","problem":"Voice runtime, model or pitch processor unavailable."})
        return 2
    send({"status":"ready","offline_guard":True})
    for line in sys.stdin:
        serial=-1
        try:
            if len(line)>4096: raise ValueError("Invalid request size")
            msg=json.loads(line)
            serial=msg["serial"]
            if not isinstance(serial,int) or isinstance(serial,bool): raise ValueError("Invalid serial")
            wav=synth(msg["text"],msg["form"])
            send({"serial":serial,"wav":wav,"problem":""})
        except Exception:
            send({"serial": serial,"wav":"","problem":"Unable to synthesize this reply locally."})
    return 0

if __name__=="__main__":
    sys.exit(main())
