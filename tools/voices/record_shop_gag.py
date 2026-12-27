#!/usr/bin/env python3
"""Record an original short offscreen retail gag using the existing Kokoro voice cache."""
from pathlib import Path
import os, sys
import soundfile
from kokoro_onnx import Kokoro
cache=Path(os.environ.get("VOICE_CACHE",Path.home()/".cache/grand-adventures-voices"))
out=Path(sys.argv[1])
engine=Kokoro(str(cache/"kokoro-v1.0.onnx"),str(cache/"voices-v1.0.bin"))
sound,rate=engine.create("Oh! Not again!",voice="am_michael",speed=0.96,lang="en-us")
soundfile.write(out,sound,rate,subtype="PCM_16")
