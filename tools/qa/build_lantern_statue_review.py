"""Build isolated native statue A/B from an actual project checkout.

python tools/qa/build_lantern_statue_review.py --project . --output /tmp/statue-review
godot --headless --path /tmp/statue-review --editor --import
godot --path /tmp/statue-review --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 -- /tmp/statue-review

Uses exact model attachment/material/animation stop statements from old and new
LanternPlace and the actual current authorized production GLBs/texture resources.
Not a full map, live actor, plinth, terrain, or device performance test.
"""
import argparse
from pathlib import Path
import shutil
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--project", type=Path, default=Path("."))
parser.add_argument("--output", type=Path, required=True)
parser.add_argument("--before-ref", default="7a4d7827972bc2e8fc3f99fab6b5505e3441fbc6")
args = parser.parse_args()
source, output = args.project.resolve(), args.output.resolve()
if output.exists() or source in output.parents:
    raise SystemExit("Choose a new isolated directory outside the game checkout.")
output.mkdir(parents=True)

def write(relative, content):
    path = output / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")

def copy(relative):
    path = output / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source / relative, path)

rel = "scripts/world/lantern_place.gd"
before = subprocess.check_output(
    ["git", "-C", str(source), "show", args.before_ref + ":" + rel], text=True)
after = (source / rel).read_text()
for tag, code in [("before", before), ("after", after)]:
    start = code.index('\tvar m := (load("res://assets/models/folk/%s.glb" % who)')
    end = code.index('\n\tif plaque != "":', start)
    extra = ""
    if tag == "after":
        a = code.index("## The two Gomez")
        b = code.index("\n\nstatic func _plinth(", a)
        extra = "\n" + code[a:b]
    write("statue_" + tag + ".gd",
          "extends RefCounted\nstatic func _statue_model(b:Node3D,who:String,tall:float)->Node3D:\n"
          + code[start:end] + "\n\treturn m\n" + extra + "\n")
for path in ["scripts/mats.gd", "scripts/surface_optics.gd",
             "scripts/visual/how_fine.gd", "scripts/visual/weathered_rock.gdshaderinc",
             "assets/models/folk/gomez.glb", "assets/models/folk/belton.glb"]:
    copy(path)
for path in ["assets/textures/painted", "assets/textures/cloud_dock_stone", "assets/shared/world_detail"]:
    for p in (source / path).iterdir():
        if p.suffix in {".png", ".webp"}:
            copy(p.relative_to(source))
write("project.godot", """[application]
config/name="Lantern Statue Native Material Review"
run/main_scene="res://review.tscn"
[autoload]
SaveGame="*res://save_stub.gd"
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
""")
write("save_stub.gd", 'extends Node\nfunc get_setting(_key:String)->int:return 0\n')
write("review.tscn", """[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://review.gd" id="1"]
[node name="MaterialReview" type="Node3D"]
script = ExtResource("1")
""")
write("review.gd", (Path(__file__).parent / "lantern_statue_material_review.gd.txt").read_text())
print("Native fixture ready:", output)
