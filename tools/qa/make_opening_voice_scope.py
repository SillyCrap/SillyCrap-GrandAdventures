#!/usr/bin/env python3
"""Build disposable Godot fixture for exact Narrator and opening voice lane.

Only static geography/inactive gameplay dependencies are stubs. Narrator,
source dialogue, audio lease, and every recorded stream are actual production
files. Use an empty destination. Never copy stubs into the game.
"""
import argparse
from pathlib import Path
import shutil

p=argparse.ArgumentParser()
p.add_argument("--source",type=Path,default=Path(__file__).resolve().parents[2])
p.add_argument("--out",type=Path,required=True)
args=p.parse_args()
source=args.source.resolve(); out=args.out.resolve()
if out==source or (out.exists() and any(out.iterdir())):
    raise SystemExit("Use an empty disposable destination")
def put(name,text):
    path=out/name
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(text,encoding="utf-8")
for name in ("scripts/narrator.gd","scripts/narrator_lines.gd","scripts/story/opening_voice_lines.gd","scripts/story/opening_scene_voice.gd"):
    dst=out/name
    dst.parent.mkdir(parents=True,exist_ok=True)
    shutil.copyfile(source/name,dst)
shutil.copytree(source/"assets/voices/opening",out/"assets/voices/opening",ignore=shutil.ignore_patterns("*.import"))
shutil.copyfile(source/"tools/qa/opening_voice_scope.gd.txt",out/"voice_qa.gd")
put("project.godot",'''config_version=5
[application]
config/name="Opening Voice Native QA"
[autoload]
Game="*res://scripts/fixture_game.gd"
[rendering]
renderer/rendering_method="gl_compatibility"
''')
put("voice_qa.tscn",'''[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://voice_qa.gd" id="1"]
[node name="OpeningVoiceQA" type="Node"]
script = ExtResource("1")
''')
put("scripts/fixture_game.gd","extends Node\nfunc gold_for(_slot:int)->int:return 0\n")
put("scripts/world/farm_land.gd","extends RefCounted\nconst BOX := Rect2()\n")
put("scripts/world/bog_land.gd","extends RefCounted\nstatic func covers(_x:float,_z:float)->bool:return false\n")
for name,body in {
    "UiTheme":"const PANEL := Color.BLACK\nconst GOLD := Color.GOLD",
    "MedusaHollow":"const CENTER := Vector3.ZERO",
    "Ridge":"const PEAK := [0,0,0,0,0]",
    "Valley":"const Y := 0.0",
    "HighMountain":"const PADS := {}",
    "GoatShrine":"const TOP := Vector3.ZERO\nconst R := 1.0",
    "JadeMine":"const MOUTH := Vector3.ZERO\nconst INSIDE := Vector3.ZERO",
}.items():
    put("scripts/fixture_"+name+".gd",f"extends RefCounted\nclass_name {name}\n{body}\n")
