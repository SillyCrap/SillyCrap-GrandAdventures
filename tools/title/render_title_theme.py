#!/usr/bin/env python3
"""Render original title music, Two Friends, One Bad Idea.

Usage: python3 tools/title/render_title_theme.py output.wav
Requires NumPy and SciPy. No stems, SoundFonts, or web assets.
Encode as Ogg Vorbis for Godot, preserving the complete loop length.
"""
from pathlib import Path
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

SR = 44100
BARS = 16
PULSE = 60 / 112 / 3  # written eighth in 6/8; two lilting beats / bar
N = round(BARS * 6 * PULSE * SR)
TAU = 2 * np.pi
RNG = np.random.default_rng(404781)
MIX = np.zeros((N, 2), dtype=np.float64)

# (eighth offset, MIDI pitch, duration in eighths); one entry per bar.
LEAD = [
    [(0,74,.9),(1,78,.9),(2,81,1.85),(4,83,.9),(5,81,.9)],
    [(0,79,1.85),(2,78,.9),(3,76,.88),(4,74,1.7)],
    [(0,78,.9),(1,81,.9),(2,83,.9),(3,86,1.8),(5,83,.9)],
    [(0,85,1.85),(2,81,.84),(3,79,.85),(4,76,.88),(5,69,.9)],
    [(0,74,.9),(1,78,.9),(2,81,1.85),(4,86,.9),(5,83,.88)],
    [(0,79,.85),(1,81,.90),(2,83,.9),(3,81,.92),(4,78,1.8)],
    [(0,76,.9),(1,79,.9),(2,83,1.82),(4,81,.9),(5,79,.88)],
    [(0,76,1.85),(2,73,.84),(3,76,1.42),(5,78,.82)],
    [(0,83,1.75),(2,81,.85),(3,78,1.65),(5,74,.85)],
    [(0,79,1.75),(2,83,.85),(3,86,1.8),(5,83,.86)],
    [(0,81,.88),(1,78,.87),(2,74,1.8),(4,76,.85),(5,78,.92)],
    [(0,81,1.5),(2,85,.9),(3,88,1.7),(5,85,.85)],
    [(0,86,.88),(1,83,.89),(2,79,1.7),(4,81,.92),(5,83,.89)],
    [(0,85,.92),(1,81,.88),(2,78,1.62),(4,76,.88),(5,78,.87)],
    [(0,79,.88),(1,83,.88),(2,81,.91),(3,76,.88),(4,79,.9),(5,73,.88)],
    [(0,74,1.73),(2,81,.82),(3,78,1.30),(5,69,.80)],
]
# Chord spread for the nylon ostinato and pizzicato bass.
CHORDS = [
    (50,57,62,66),(43,55,59,62),(47,54,59,62),(45,55,57,61),
    (50,57,62,66),(43,55,59,62),(40,55,59,64),(45,55,57,61),
    (47,54,59,62),(43,55,59,62),(42,57,62,66),(45,57,61,64),
    (43,55,59,62),(42,54,57,61),(40,55,57,61),(50,57,62,66),
]

def hz(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12)

def env(t, attack, tail, stop):
    return (1 - np.exp(-t / attack)) * np.exp(-t / tail) * np.clip((stop - t) / .085, 0, 1)

def voice(patch, f, seconds):
    releases = {"mallet": .19, "pluck": .26, "bass": .14, "reed": .13, "bell": .52, "tap": .11, "brush": .17}
    stop = seconds + releases[patch]
    t = np.arange(round(stop * SR)) / SR
    if patch == "mallet":
        x = np.sin(TAU*f*t)*.76*np.exp(-t/.24)
        x += np.sin(TAU*f*3.995*t)*.16*np.exp(-t/.072)
        x += np.sin(TAU*f*9.17*t)*.044*np.exp(-t/.031)
        x += np.sin(TAU*f*2*t)*.09*np.exp(-t/.16)
        x *= env(t,.003,1.1,stop)
    elif patch in ("pluck", "bass"):
        # Damped partials and a soft body resonance for a plucked string.
        x = np.zeros(t.size)
        beam = .19 if patch=="pluck" else .33
        for j in range(1, 9):
            x += np.sin(TAU*f*j*(1+.0001*j*j)*t) * (np.sin(j*.54)/j) * np.exp(-t*(1+j*.29)/beam)
        x += .085*np.sin(TAU*(144 if patch=="pluck" else 82)*t)*np.exp(-t/.057)
        x *= env(t,.004,1.1,stop) * (1.4 if patch=="bass" else 1.3)
    elif patch == "reed":
        vibrato = .085*np.sin(TAU*5.35*t)*np.clip((t-.035)/.14,0,1)
        phase = TAU*f*t+vibrato
        lip = (1 - np.exp(-t/.021)) * np.clip((stop-t)/.12,0,1)
        x=(.76*np.sin(phase)+.105*np.sin(2*phase+.18)+.063*np.sin(3*phase)+.026*np.sin(5*phase))*lip
        x *= 1.0-.13*np.sin(TAU*2.8*t)
    elif patch == "bell":
        x=(np.sin(TAU*f*t)*.68+.18*np.sin(TAU*f*2.74*t)+.09*np.sin(TAU*f*5.41*t))*env(t,.004,.23,stop)
    else:
        white = RNG.normal(size=t.size)
        freq = (850, 3400) if patch == "tap" else (4100, 10400)
        x = sosfilt(butter(2,freq,btype="bandpass",fs=SR,output="sos"),white)
        if patch == "tap":
            x=x*.37+.56*np.sin(TAU*174*t)*np.exp(-t/.03)
        x *= env(t,.0015,.026 if patch=="tap" else .061,stop)
    return x

def note(bar, step, midi, length, patch, level, pan, human=True):
    offset = float(RNG.uniform(-.005,.008)) if human and (bar != 0 or step != 0) else 0
    start = round(((bar*6+step)*PULSE+offset)*SR)
    a = voice(patch, hz(midi), length*PULSE)
    index = (np.arange(a.size) + start) % N
    # constant power panning; a short wrapped room tail keeps the loop seamless.
    gains=np.sqrt(np.array([1-pan, 1+pan])*.5)*level
    MIX[index] += a[:,None]*gains
    for delay, amount in ((.038,.092),(.067,.066),(.114,.038),(.178,.023)):
        MIX[(index+int(delay*SR))%N] += a[:,None]*(gains[::-1]*amount)

for bar, melody in enumerate(LEAD):
    bass, fifth, home, top = CHORDS[bar]
    for j,(step,pitch,duration) in enumerate(melody):
        responder = bar in [8,9,10,11]
        note(bar,step,pitch,duration,"reed" if responder else "mallet",(.22 if responder else .36) * (1.0 if j==0 else .85),
             .20 if responder else -.12)
        if responder:
            note(bar,step,pitch-12,.92,"mallet",.14,-.23)
        if j==0 and bar in [0,4,9,12,15]:
            note(bar,step,pitch+12,.7,"bell",.077,.45)
    for step,midi in enumerate((home,fifth,top,home+12,fifth,top)):
        note(bar,step,midi,.78,"pluck",[.17,.095,.115,.14,.089,.115][step],-.36)
        if step in [1,4]:
            note(bar,step+.018,top+12,.63,"pluck",.055,.46)
    note(bar,0,bass-12,1.67,"bass",.35,-.06)
    note(bar,3,fifth-12,1.46,"bass",.26,-.06)
    if bar in [3,7,11,14,15]:
        note(bar,5,CHORDS[(bar+1)%16][0]-12,.66,"bass",.17,-.06)
    note(bar,0,42,.36,"tap",.12,.13)
    note(bar,3,39,.31,"tap",.09,.16)
    note(bar,1.5,56,.40,"brush",.10,-.31)
    note(bar,4.5,56,.46,"brush",.11,.29)
    if bar in [3,7,11,15]:
        note(bar,5.3,55,.35,"brush",.09,-.19)
        note(bar,5.68,54,.25,"brush",.065,.28)

MIX = np.tanh(MIX*1.03)
MIX *= .83 / np.max(np.abs(MIX))
wavfile.write(Path(sys.argv[1]),SR,np.round(MIX*32767).astype(np.int16))
