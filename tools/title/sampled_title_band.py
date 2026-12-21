"""Offline SoundFont playback for the title cue. No synth bank ships in the game."""
import ctypes as C
from ctypes.util import find_library
from functools import lru_cache
from pathlib import Path
import struct

import numpy as np
from scipy.signal import butter, sosfilt


class SessionBand:
    def __init__(self, directory, rate, instruments=("guitar", "bass", "drums")):
        self.rate = rate
        dll = C.CDLL(find_library("fluidsynth") or "libfluidsynth.so.3")

        def wrap(name, result, *args):
            f = getattr(dll, name)
            f.restype, f.argtypes = result, args
            return f

        handle, integer, string = C.c_void_p, C.c_int, C.c_char_p
        settings = wrap("new_fluid_settings", handle)()
        config = wrap("fluid_settings_setnum", integer, handle, string, C.c_double)
        config(settings, b"synth.sample-rate", float(rate))
        config(settings, b"synth.gain", .75)
        config_int = wrap("fluid_settings_setint", integer, handle, string, integer)
        config_int(settings, b"synth.reverb.active", 0)
        config_int(settings, b"synth.chorus.active", 0)
        self.synth = wrap("new_fluid_synth", handle, handle)(settings)
        load = wrap("fluid_synth_sfload", integer, handle, string, integer)
        self.select = wrap("fluid_synth_program_select", integer, handle, integer, integer, integer, integer)
        self.noteon = wrap("fluid_synth_noteon", integer, handle, integer, integer, integer)
        self.noteoff = wrap("fluid_synth_noteoff", integer, handle, integer, integer)
        self.stop = wrap("fluid_synth_all_sounds_off", integer, handle, integer)
        self.render = wrap("fluid_synth_write_float", integer, handle, integer,
                           handle, integer, integer, handle, integer, integer)
        self.banks = {}
        for key in instruments:
            path = Path(directory, key + ".sf2")
            data = path.read_bytes()
            p = data.index(b"phdr")
            n = struct.unpack_from("<I", data, p+4)[0]
            presets = []
            for offset in range(p+8, p+8+n-38, 38):
                name, midi, bank = struct.unpack_from("<20sHH", data, offset)
                presets.append((bank, midi, name.rstrip(b"\x00").decode("ascii", "replace")))
            drum_presets = [p for p in presets if p[0] == 128]
            bank, midi, name = (drum_presets or presets)[0] if key == "drums" else presets[0]
            channel = 9 if key == "drums" else (0 if key == "guitar" else 1)
            sfid = load(self.synth, bytes(path), 0)
            if sfid < 0 or self.select(self.synth, channel, sfid, bank, midi) != 0:
                raise RuntimeError(f"Couldn't select {key} patch from {path}")
            self.banks[key] = channel
            print(f"{key}: {name} (bank {bank}, program {midi})")

    def _read(self, frames):
        out = np.zeros((frames, 2), dtype=np.float32)
        ptr = C.c_void_p(out.ctypes.data)
        rc = self.render(self.synth, frames, ptr, 0, 2, ptr, 1, 2)
        if rc != 0:
            raise RuntimeError("Instrument sample did not render")
        return out.mean(axis=1).astype(np.float64)

    @lru_cache(maxsize=512)
    def note(self, patch, midi, sustain, velocity):
        kind = "drums" if patch in {"drum", "tom", "snare", "hat", "crash", "ghost"} else ("bass" if patch == "pick" else "guitar")
        drum_note = {"drum":48 if midi==38 else 49,"snare":50 if midi==48 else 51,
                     "hat":52 if midi==48 else 53,"crash":58,"ghost":65,
                     "tom":{62:61,58:62,55:63,50:64}.get(midi,63)}
        pitch = drum_note[patch] if kind == "drums" else midi
        if kind == "bass" and pitch > 46:
            pitch -= 12
        ch = self.banks[kind]
        self.stop(self.synth, ch)
        self._read(128)
        if self.noteon(self.synth, ch, pitch, velocity) != 0:
            raise RuntimeError(f"Couldn't trigger {patch} at {pitch}")
        if kind == "drums":
            held = round(self.rate * {"drum":.42,"tom":.47,"snare":.45,"hat":.26,"crash":.98,"ghost":.35}[patch])
        else:
            held = max(1, sustain)
        a = self._read(held)
        self.noteoff(self.synth, ch, pitch)
        x = np.concatenate((a, self._read(round(self.rate*.17))))
        self.stop(self.synth,ch)
        peak = float(np.max(np.abs(x)))
        if peak < .000002:
            raise RuntimeError(f"Empty {patch} sample {pitch}")
        if patch == "electric":
            x = np.tanh(x / peak * 2.20)
            cabinet = butter(2, (125,4600), btype="bandpass", fs=self.rate, output="sos")
            x = sosfilt(cabinet,x)
        elif patch in {"hat", "crash"}:
            x = sosfilt(butter(2, 7900 if patch=="crash" else 6900, fs=self.rate, output="sos"),x)
            x /= max(peak, np.abs(x).max())
        else:
            x /= peak
        fade = min(1100,len(x)//4)
        x[-fade:] *= np.linspace(1,0,fade)
        return x
