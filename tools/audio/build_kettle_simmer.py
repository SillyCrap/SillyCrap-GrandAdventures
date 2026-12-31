#!/usr/bin/env python3
"""Reproduce the quiet kettle loop from the exact previously credited CC0 recording.
Input: Joseph SARDIN, "Small Broth in a Pot" (48 kHz mono original).
Never adds synthesized noise/music; only filters, controls excess transients,
crossfades natural recorded liquid and sets consistent playback headroom.
"""
import argparse, hashlib, pathlib, subprocess
import numpy as np
from scipy.signal import butter, sosfiltfilt
SR=48000
SOURCE_SHA='0b99b692741ace853e5fb20304d1b4928d024bf9cfb6edf1139e6d72731ed680'
def decode(path):
    return np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-ac','1','-ar',str(SR),'-f','f32le','-']),'<f4').astype(np.float64)
def db(v):
    return float(20*np.log10(max(float(v),1e-12)))
def main():
    p=argparse.ArgumentParser()
    p.add_argument('source',type=pathlib.Path)
    p.add_argument('out',type=pathlib.Path)
    a=p.parse_args()
    if hashlib.sha256(a.source.read_bytes()).hexdigest()!=SOURCE_SHA:
        raise SystemExit("Original recording hash does not match credited project source")
    x=decode(a.source)
    # Retain naturally irregular small water bubbles. Remove burner rumble
    # and sharp upper hiss; no fire crackle, whistle, metal or other layers.
    x=sosfiltfilt(butter(3,[105,2100],fs=SR,btype='bandpass',output='sos'),x)
    # Use natural quiet continuous middle/tail; avoid handling at boundaries.
    x=x[int(.7*SR):int(12.5*SR)]
    duration=10.5; overlap=1.3
    l=round(duration*SR); n=round(overlap*SR)
    assert len(x)>=l+n
    t=np.linspace(0,np.pi/2,n,endpoint=False)
    y=np.r_[x[n:l], x[l:l+n]*np.cos(t)**2+x[:n]*np.sin(t)**2]
    # Rounded real broth peaks, not clipping; then match average energy.
    knee=10**(-17/20)
    y=knee*np.tanh(y/knee)
    y*=10**(-26/20)/np.sqrt(np.mean(y*y))
    y*=min(1.,10**(-12/20)/np.max(np.abs(y)))
    a.out.parent.mkdir(parents=True,exist_ok=True)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',str(a.out)],input=y.astype('<f4').tobytes(),check=True)
    decoded=decode(a.out)
    assert np.isfinite(decoded).all() and db(np.max(abs(decoded)))<-10
    print(f"duration={len(decoded)/SR:.3f}s rate={SR} mono RMS={db(np.sqrt(np.mean(decoded*decoded))):.2f}dBFS peak={db(np.max(abs(decoded))):.2f}dBFS seam_step={decoded[-1]-decoded[0]:.6f}")
if __name__=='__main__':main()
