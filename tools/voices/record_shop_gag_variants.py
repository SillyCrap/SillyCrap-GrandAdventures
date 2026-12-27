#!/usr/bin/env python3
"""Original frustrated and desperate retail one-liners, for the shared Kokoro local cache."""
from pathlib import Path
import os, sys, subprocess, tempfile
import soundfile
from kokoro_onnx import Kokoro
cache=Path(os.environ.get("VOICE_CACHE",Path.home()/".cache/grand-adventures-voices"))
out=Path(sys.argv[1]); out.mkdir(parents=True,exist_ok=True)
engine=Kokoro(str(cache/"kokoro-v1.0.onnx"),str(cache/"voices-v1.0.bin"))
takes=[("shop_who_took_honey","Who took the damn honey?!","am_onyx",1.0,.94,1.01),("shop_catch_that_cat","Will someone catch that cat?!","am_puck",1.10,1.08,1.04)]
with tempfile.TemporaryDirectory() as d:
 for name,words,voice,speed,pitch,tempo in takes:
  audio,rate=engine.create(words,voice=voice,speed=speed,lang="en-us")
  raw=Path(d)/f"{name}.wav"
  soundfile.write(raw,audio,rate,subtype="PCM_16")
  subprocess.run(["ffmpeg","-loglevel","error","-y","-i",str(raw),"-af",f"highpass=f=90,asetrate={round(rate*pitch)},aresample=24000,atempo={tempo},loudnorm=I=-17:TP=-1.5","-ac","1","-ar","24000","-c:a","pcm_s16le","-map_metadata","-1",str(out/f"{name}.wav")],check=True)
