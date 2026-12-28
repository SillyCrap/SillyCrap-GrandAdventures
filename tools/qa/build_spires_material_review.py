"""Build the compact native Spires material A/B from a full Git checkout.

Usage:
    python tools/qa/build_spires_material_review.py --project . --output /tmp/spires-review
    godot --headless --path /tmp/spires-review --editor --import
    godot --path /tmp/spires-review --rendering-method gl_compatibility --audio-driver Dummy --resolution 1280x720 -- /tmp/spires-review

No production project edits, no new assets. The baseline ref intentionally
pins the prior geometry and material. The review runs exact local builder
and actual Strata.ledge geometry, with unrelated gameplay services omitted.
"""
import argparse
from pathlib import Path
import shutil
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--project", type=Path, default=Path("."))
parser.add_argument("--output", type=Path, required=True)
parser.add_argument("--before-ref", default="586d47d4f7a781db4fc2d135e86c4144eac1adbb")
args = parser.parse_args()
source = args.project.resolve()
output = args.output.resolve()
if output.exists():
    raise SystemExit("Choose a new isolated output directory.")
if source in output.parents:
    raise SystemExit("Use an output directory outside the production checkout.")
output.mkdir(parents=True)

def write(relative, content):
    path = output / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")

def copy(relative):
    path = output / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source / relative, path)

scripts = [
    "scripts/mats.gd", "scripts/surface_optics.gd",
    "scripts/penguin_town_first_pass.gd",
    "scripts/visual/spires_gorge.gd", "scripts/visual/spires_covered_east_bridge.gd",
    "scripts/visual/spires_penguin_residents.gd", "scripts/visual/spires_wind_launch.gd",
    "scripts/visual/painted_mesh.gd", "scripts/visual/timber_batch.gd",
    "scripts/visual/weathered_rock.gdshaderinc", "scripts/visual/how_fine.gd",
    "shaders/pirate_dock_timber.gdshader",
]
for rel in scripts:
    copy(rel)
for rel in ["scripts/penguin_town_first_pass.gd",
            "scripts/visual/spires_gorge.gd",
            "scripts/visual/spires_covered_east_bridge.gd"]:
    old = subprocess.check_output(["git", "-C", str(source), "show", args.before_ref + ":" + rel], text=True)
    old = old.replace("res://scripts/visual/spires_gorge.gd", "res://scripts/visual/spires_gorge_before.gd")
    old = old.replace("res://scripts/visual/spires_covered_east_bridge.gd", "res://scripts/visual/spires_covered_east_bridge_before.gd")
    p = Path(rel)
    write(p.with_stem(p.stem + "_before"), old)

# Exact source method, isolated from unused unrelated campaign route classes.
strata = (source / "scripts/visual/strata.gd").read_text()
start = strata.index("static func ledge(")
end = strata.index("\n\n## The stone follows", start)
write("scripts/visual/strata.gd", "extends RefCounted\n" + strata[start:end] + "\n")
for relative in ["assets/textures/painted", "assets/textures/cloud_dock_stone", "assets/shared/world_detail"]:
    for p in (source / relative).iterdir():
        if p.suffix in {".webp", ".png"}:
            copy(p.relative_to(source))
write("project.godot", """[application]
config/name="Spires Native Material Review"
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
write("pet_stub.gd", """class_name Pet
extends CharacterBody3D
var controlled:=false
var menu_input_blocked:=false
func can_return_to_checkpoint()->bool:return false
func start_spire_wind_glide(_heading:Vector3,_speed:float,_time:float)->void:pass
""")
write("graphics_stub.gd", 'class_name GameGraphics\nextends RefCounted\nconst HOST_GROUP:=&"stiffles_graphics_host"\n')
write("review.tscn", """[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://review.gd" id="1"]
[node name="MaterialReview" type="Node3D"]
script = ExtResource("1")
""")
write("review.gd", (Path(__file__).parent / "spires_material_review.gd.txt").read_text())
print("Native fixture ready:", output)
