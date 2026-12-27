"""Export exact sparse8 trained weights and coherent periodic noise to raw
arrays, for the Godot export-safe Image resource packer."""
from pathlib import Path
import sys,numpy as np
import study
base=Path(__file__).parent
dst=Path(sys.argv[1]);dst.mkdir(parents=True,exist_ok=True)
z=np.load(base/'weights.npz')
assert z['p0'].shape==(23,48)
p0=z['p0']/z['std'][:,None]
b0=z['p1']-(z['mu']@p0)
arr=np.concatenate([p0.T.ravel(),b0,z['p2'].T.ravel(),z['p3'],z['p4'].T.ravel(),z['p5']]).astype('<f4')
assert len(arr)==2786
np.pad(arr,(0,22*128-arr.size)).astype('<f4').tofile(dst/'weights.bin')
study.noise_grid.astype('<f4').tofile(dst/'noise.bin')
print('Exact authoring weights/seed exported')
