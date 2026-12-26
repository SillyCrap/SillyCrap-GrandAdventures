"""Rebuild the recorded animal dialogue derivatives; no external fetch.
Requires FFmpeg, NumPy, SciPy. Originals and per-file licenses in MANIFEST.json.
Call: python derive_bank.py <output-directory>
"""
from pathlib import Path
import hashlib,json,math,subprocess,sys,wave
import numpy as np
from scipy.signal import butter,sosfilt
root=Path(__file__).resolve().parent
manifest=json.loads((root/"MANIFEST.json").read_text())
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
cache={}
for target,m in manifest["clips"].items():
    src=m["source"];sr=m["sample_rate"];p=root/src
    assert hashlib.sha256(p.read_bytes()).hexdigest()==manifest["sources"][src]["sha256"],src
    if src not in cache:
        cache[src]=np.frombuffer(subprocess.check_output(["ffmpeg","-v","error","-i",str(p),"-map","0:a:0","-ac","1","-f","f32le","-"]),dtype="float32")
    a=cache[src]
    x=a[round(m["start"]*sr):min(round(m["end"]*sr),len(a))].astype("float64")
    if m["highpass_hz"]:
        x=sosfilt(butter(2,m["highpass_hz"],fs=sr,btype="highpass",output="sos"),x)
    gain=min(-3.-20*np.log10(max(np.abs(x).max(),1e-8)),-18.-20*np.log10(max(np.sqrt(np.mean(x*x)),1e-8)),18.)
    x*=10**(gain/20.)
    f=min(round(.018*sr),len(x)//8);x[:f]*=np.linspace(0,1,f);x[-f:]*=np.linspace(1,0,f)
    y=np.asarray(np.clip(x,-.999,.999)*32767,dtype="<i2")
    dest=out/target
    with wave.open(str(dest),"wb") as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes(y.tobytes())
    assert hashlib.sha256(dest.read_bytes()).hexdigest()==m["sha256"],target
print("Rebuilt",len(manifest["clips"]),"exact derivative hashes")
