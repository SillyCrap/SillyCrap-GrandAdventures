"""Prepare a disposable native survey fixture, never edit the game checkout."""
from pathlib import Path
import hashlib, shutil, argparse, sys
p=argparse.ArgumentParser()
p.add_argument('repo',type=Path)
p.add_argument('out',type=Path)
p.add_argument('gate_master',type=Path)
a=p.parse_args()
repo=a.repo.resolve();out=a.out.resolve()
if out.exists() or out==repo or repo in out.parents:sys.exit('Choose a new output directory outside the repository')
here=Path(__file__).parent
def blob(path):
    b=path.read_bytes();return hashlib.sha1(f'blob {len(b)}\0'.encode()+b).hexdigest()
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
expected={
 'assets/land/high_mountain.res':'68e6a35a2a8ced6a41df402d49d6c619b933a4f6',
 'assets/models/stiffles.glb':'ce32bff125b9b40b0ff8af0571d3b82e11116dea',
 'assets/models/larry.glb':'3dbefb8110b444f445e3a84041fe0ce721f129b8',
 'scripts/land/rocks.gd':'155c0013c445c20a4ff6c93170eabe664e78b5fc',
 'scripts/land/plants.gd':'d28e8ac6a6927e93481fbf5d9bb9a26a8e49d842',
 'scripts/land/ice.gd':'7ac8df18dbca4fccc495d57b8e97c3921dd0775c',
 'scripts/land/collision_faces.gd':'d990a7f47b5532f32abda8332a2a05d79826c97b',
 'scripts/visual/how_fine.gd':'600e743e0b568f0dbeb5466fa2804c49a1a56433',
 'scripts/step_up.gd':'84e357d62db1e1fe78cc5de0614451f29de20d4f',
}
policy={
 'scripts/dungeons/dungeon_entry_policy.gd':'c6cb3d1277b168b21c65845cbf407418cc172a521ef325686ee1b2bfafb99d9c',
 'scripts/dungeons/dungeon_catalog.gd':'3d02f63197a7c4335a115918675395ba9931be6d2e20db19a0cddbe887f07b5c',
}
for fn,digest in expected.items():
    if blob(repo/fn)!=digest:sys.exit(f'Exact source mismatch: {fn}')
for fn,digest in policy.items():
    if sha(repo/fn)!=digest:sys.exit(f'Exact source policy mismatch: {fn}')
if sha(a.gate_master)!='ad4c42477d78c6033ccb8cffbe8827db31fb8ba2ec90e00e31a691e0df75a9d7':sys.exit('Wrong gate master')
project=out/'project';project.mkdir(parents=True)
for fn in expected|policy:
    dest=project/fn;dest.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(repo/fn,dest)
shutil.copyfile(a.gate_master,project/'assets/models/hidden_paifang_stone_structure.glb')
shutil.copyfile(here/'baked_resource_reader.gd.review',project/'scripts/land/baked_land.gd')
for fn, src in [('project.godot','project.godot.fixture'),('scatter_short.gd','scatter_short.gd.review'),('route_final.gd','route_final.gd.review')]:
    shutil.copyfile(here/src,project/fn)
shutil.copyfile(here/'expected-pad.json',out/'expected-pad.json')
shutil.copyfile(here/'render_middle_map.py',out/'render_middle_map.py')
print(f'Prepared exact isolated fixture at {project}')
