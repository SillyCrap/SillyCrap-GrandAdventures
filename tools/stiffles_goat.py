import subprocess, sys
sys.path.insert(0, "")
D = "/tmp/claude-0/s/995527284341/scratchpad/dl"
O = sys.argv[1]
W = "/tmp/claude-0/s/995527284341/scratchpad/snd/work"
A = f"{D}/goat_619.wav"; B = f"{D}/goat_852.mp3"
def mk(src, dst, start, length, pitch, loud):
    fade = max(0.02, length / pitch - 0.08)
    af = (f"atrim={start}:{start + length},asetpts=PTS-STARTPTS,asetrate=44100*{pitch},aresample=32000,"
          f"afade=t=in:d=0.01,afade=t=out:st={fade}:d=0.08,loudnorm=I={loud}:TP=-2")
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", src, "-ac", "1", "-af", af,
                    "-ar", "32000", "-sample_fmt", "s16", dst], check=True)
mk(A, f"{O}/stiffles_hey.wav", 0.0, 0.9, 0.97, -17)            # a proper "MEHHH"
mk(B, f"{O}/stiffles_happy.wav", 0.0, 1.25, 1.0, -17)
mk(B, f"{O}/stiffles_hello.wav", 1.2, 1.3, 0.95, -17)
mk(A, f"{O}/stiffles_tap.wav", 0.05, 0.3, 1.05, -19)
parts = []
for i, p in enumerate([1.0, 1.08, 1.16]):                       # meh-eh-eh
    f = f"{W}/gl{i}.wav"; mk(A, f, 0.1, 0.22, p, -18); parts.append(f)
args = ["ffmpeg", "-nostdin", "-v", "error", "-y"]
for f in parts: args += ["-i", f]
args += ["-filter_complex", "[0][1][2]concat=n=3:v=0:a=1,loudnorm=I=-17:TP=-2", "-ar", "32000", "-sample_fmt", "s16", f"{O}/stiffles_laugh.wav"]
subprocess.run(args, check=True)
print("ok")
