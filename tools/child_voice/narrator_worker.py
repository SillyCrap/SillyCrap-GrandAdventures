"""Private optional narrator speech worker using the original record.py preset.
No network, prompt logs, audio files or modification of the daughter/son worker.
"""
import base64, io, json, logging, os, pathlib, re, shutil, subprocess, sys, wave
os.environ.setdefault("OMP_NUM_THREADS", "2")
MAX_TEXT=280
RATE=44100
MAX_SECONDS=24
SAY_IT_LIKE={"Jui Jui":"Jew Jew","Ja-Wu":"Jaw-Woo","Bee-lantis":"Bee-lantiss","Rider and Waite":"Rider and Wait","Gomez's":"Go-mez's","Hmph":"Humph"}
PRESET={"voice":"am_fenrir","lang":"en-us","speed":0.88,"pitch":0.90,"tempo":1.08,"echo":"0.8:0.5:40:0.12"}

def send(row):
    print(json.dumps(row,separators=(",",":")),flush=True)

def init():
    global np,engine,ffmpeg
    from local_voice_guard import enforce
    enforce()
    import numpy as np
    import onnxruntime as ort
    ort.disable_telemetry_events()
    from kokoro_onnx import Kokoro
    opts=ort.SessionOptions();opts.intra_op_num_threads=2;opts.inter_op_num_threads=1
    engine=Kokoro.from_session(ort.InferenceSession(sys.argv[1],sess_options=opts,providers=["CPUExecutionProvider"]),sys.argv[2])
    bundled=pathlib.Path(__file__).parent/("ffmpeg.exe" if sys.platform=="win32" else "ffmpeg")
    ffmpeg=str(bundled) if bundled.is_file() else shutil.which("ffmpeg")
    if not ffmpeg or PRESET["voice"] not in engine.get_voices():raise RuntimeError("Original narrator voice unavailable")

def synth(text,form):
    from local_voice_guard import enforce
    enforce()
    if form!="narrator" or not isinstance(text,str) or not text.strip() or len(text)>MAX_TEXT:raise ValueError("Invalid narrator request")
    words=text
    for name,pronunciation in SAY_IT_LIKE.items():words=re.sub(re.escape(name),pronunciation,words,flags=re.I)
    # Match the project's original recording call and FFmpeg chain, not
    # the distinct live Bella pitch processor. PCM is the transport; OGG
    # compression is the only omitted offline recording step.
    audio,rate=engine.create(words,voice=PRESET["voice"],speed=PRESET["speed"],lang=PRESET["lang"])
    if not len(audio) or rate!=24000 or not np.all(np.isfinite(audio)) or len(audio)>rate*MAX_SECONDS:raise ValueError("Invalid speech")
    chain=f"asetrate={int(rate*PRESET['pitch'])},aresample=44100,atempo={PRESET['tempo']},aecho={PRESET['echo']},loudnorm=I=-16:TP=-1.5"
    proc=subprocess.run([ffmpeg,"-hide_banner","-loglevel","error","-f","f32le","-ar",str(rate),"-ac","1","-i","pipe:0","-af",chain,"-ar",str(RATE),"-ac","1","-f","s16le","pipe:1"],input=audio.astype("<f4").tobytes(),stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,timeout=18,check=True)
    pcm=proc.stdout
    if not 200<len(pcm)<=RATE*2*MAX_SECONDS or len(pcm)%2:raise ValueError("Invalid processed speech")
    buf=io.BytesIO()
    with wave.open(buf,"wb") as out:
        out.setnchannels(1);out.setsampwidth(2);out.setframerate(RATE);out.writeframes(pcm)
    return base64.b64encode(buf.getvalue()).decode("ascii")

def main():
    logging.disable(logging.CRITICAL)
    try:init()
    except Exception:
        send({"status":"unavailable","problem":"Original narrator voice or processor unavailable."});return 2
    send({"status":"ready","offline_guard":True})
    for line in sys.stdin:
        serial=-1
        try:
            if len(line)>4096:raise ValueError("Invalid request")
            msg=json.loads(line);serial=msg["serial"]
            if not isinstance(serial,int) or isinstance(serial,bool):raise ValueError("Invalid serial")
            send({"serial":serial,"wav":synth(msg["text"],msg["form"]),"problem":""})
        except Exception:send({"serial":serial,"wav":"","problem":"Narrator voice unavailable for this reply."})
    return 0

if __name__=="__main__":sys.exit(main())
