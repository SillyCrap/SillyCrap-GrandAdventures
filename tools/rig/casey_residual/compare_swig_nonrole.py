"""Compare real native Casey non-swig source transforms/hit-probe traces exactly."""
import json,sys
a=json.load(open(sys.argv[1]));b=json.load(open(sys.argv[2]));assert len(a)==len(b)==360
assert a==b, "Actual non-swig proxy, native bottle transform, probe, tie, visibility, frame or role differs"
print("360 true native source/proxy/strike/tie/visibility records bit-identical")
