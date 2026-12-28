"""Build isolated native Jadeite Mine lode material A/B.

python tools/qa/build_jade_lode_material_review.py --project . --output /tmp/jade-lode-review
godot --headless --path /tmp/jade-lode-review --editor --import
godot --path /tmp/jade-lode-review --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 -- /tmp/jade-lode-review

Exact source lode/crystal/floor/collision implementations and current
Mats, original hall lamp positions and native runtime shader. No full Main,
mine travel, other scene assets or device performance claims.
"""
import argparse
from pathlib import Path
import shutil
import subprocess
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--project", type=Path, default=Path("."))
parser.add_argument("--output", type=Path, required=True)
parser.add_argument("--before-ref", default="3956d0bd1bb643872f349320e0f34c4d1bc0683c")
args = parser.parse_args()
source, output = args.project.resolve(), args.output.resolve()
if output.exists() or source in output.parents:
    raise SystemExit("Choose a new isolated output directory outside the project.")
output.mkdir(parents=True)
def write(relative, content):
    p = output / relative
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(content, encoding="utf-8")
def copy(relative):
    p = output / relative
    p.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source / relative, p)
rel = "scripts/jade_mine.gd"
before = subprocess.check_output(["git","-C",str(source),"show",args.before_ref+":"+rel],text=True)
after = (source / rel).read_text()
for label, src in [("before",before),("after",after)]:
    def fn(a,b):
        start=src.index(a)
        return src[start:src.index(b,start)]
    shader=fn("const LODE_STONE :=","\n\n\n## A great split boulder")
    aux=fn("func _crystal(","\n\n## Draw mineral veins")
    boulder=fn("func _boulder(","\n\nfunc _scaffold")
    floor=fn("func _floor(","\n\nfunc _wall")
    setup=fn("\t_jade = Mats.jadeite().duplicate()","\n\tline_hub=")
    host="\t_host = _lode_finish()" if label=="after" else "\t_host=ShaderMaterial.new(); _host.shader=Shader.new(); _host.shader.code=LODE_STONE"
    write("ore_"+label+".gd",'''extends Node3D
const ORE_ART=preload("res://scripts/jade_split_ore.gd")
const INSIDE := Vector3(-40.,-205.,-60.)
const SHAFT:=40.
const HALL:=22.
const CENTER:=INSIDE+Vector3(0,0,-SHAFT-HALL)
var _jade:StandardMaterial3D
var _dirt:StandardMaterial3D
var _host:ShaderMaterial
var _seams:Dictionary={}
var crystals:=0
func build()->Node3D:
'''+setup+'\n'+host+'''
	_floor(CENTER,Vector2(HALL*2.,HALL*2.))
	var ore_key:=0
	for b in [[Vector3(-4.0, 0, -3.0), 3.4], [Vector3(6.0, 0, 4.0), 2.6], [Vector3(-9.0, 0, 8.0), 2.0]]:
		var at:Vector3=CENTER+b[0]
		_boulder(at,b[1],ore_key)
		ore_key+=1
	_install_seams()
	return self

'''+shader+'\n\n'+aux+'\n\n'+boulder+'\n\n'+floor+'\n')
for p in ["scripts/mats.gd","scripts/jade_split_ore.gd","scripts/surface_optics.gd",
          "scripts/visual/how_fine.gd","scripts/visual/weathered_rock.gdshaderinc"]:
    copy(p)
for path in ["assets/textures/painted","assets/textures/cloud_dock_stone","assets/shared/world_detail"]:
    for p in (source/path).iterdir():
        if p.suffix in {".png",".webp"}:
            copy(p.relative_to(source))
write("project.godot",'''[application]
config/name="Jade Mine Lode Material Review"
run/main_scene="res://review.tscn"
[autoload]
SaveGame="*res://save_stub.gd"
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
''')
write("save_stub.gd",'extends Node\nfunc get_setting(_key:String)->int:return 0\n')
write("review.tscn",'''[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://review.gd" id="1"]
[node name="MaterialReview" type="Node3D"]
script = ExtResource("1")
''')
write("review.gd",(Path(__file__).parent/"jade_lode_material_review.gd.txt").read_text())
print("Native fixture ready:",output)
