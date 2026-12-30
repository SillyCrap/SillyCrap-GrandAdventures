#!/usr/bin/env python3
"""Focused Godot QA of actual pause projection + actual carrier selection.
Compile-only UI/Story stubs and small seat/Pet fixtures; no assembled world,
economy mutation or network gameplay. Optional source path selects preimage.
"""
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

repo = pathlib.Path(__file__).resolve().parents[2]
root = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else repo
carrier_root = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else root

def write(base, name, content):
    p = base / name
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(content, encoding="utf-8")

with tempfile.TemporaryDirectory(prefix="rocco-journal-scope-") as d:
    b = pathlib.Path(d)
    for name, source in (("scripts/pause_adventure.gd", root), ("scripts/quest_carrier_seats.gd", carrier_root)):
        p = b / name
        p.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source / name, p)
    write(b, "project.godot", '''config_version=5
[application]
config/name="Rocco Journal Scope"
run/main_scene="res://test.tscn"
[autoload]
Game="*res://game_stub.gd"
[rendering]
renderer/rendering_method="gl_compatibility"
''')
    write(b, "game_stub.gd", '''extends Node
var opening_chapter
var tarot_progression
func gold_for(_slot:int)->int:return 0
func honey_for(_slot:int)->int:return 0
func tarot_for(_slot:int)->Array:return []
func wallet_owner(p)->int:return p.owner_slot
''')
    write(b, "story_stub.gd", '''extends RefCounted
class_name Story
const PIECES:=3
const BEAR_HUNGER:=3
''')
    write(b, "pet_stub.gd", '''extends Node
class_name Pet
var controlled:=true
var puppet:=false
var fainted:=false
var death_active:=false
var roster_dormant:=false
var bubble_visit=null
var menu_input_blocked:=false
var owner_slot:=1
''')
    write(b, "scripts/pause_fieldbook.gd", '''extends RefCounted
static func book()->StyleBoxTexture:return StyleBoxTexture.new()
static func plaque(_c:Color,_s:String,_pad:=11.,_radius:=9)->StyleBoxTexture:return StyleBoxTexture.new()
static func heading(_l:Label,_s:int)->void:pass
''')
    write(b, "scripts/opening_chapter_state.gd", '''extends RefCounted
const AMBUSH:="ambush"
const QUEEN:="queen"
const MAYOR:="mayor"
const JOURNEY:="journey"
const REVEAL:="reveal"
''')
    write(b, "test.tscn", '''[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://test.gd" id="1"]
[node name="Test" type="Node"]
script = ExtResource("1")
''')
    write(b, "test.gd", '''extends Node
const ADVENTURE=preload("res://scripts/pause_adventure.gd")
class Bell extends Node:
	var stage:=0
	var carrier_seat:=2
	var remote_claim:=false
class QuestsStub extends Node:
	var state:Dictionary={}
	var JOBS:Dictionary={}
	var rocco_job:Bell
class NetStub extends Node:
	func quest_remote_owner(slot:int,p:Pet)->bool:return slot==p.owner_slot
class MainStub extends Node:
	var guest:=false
	var players:Array=[]
	var quests:QuestsStub
	var net:NetStub
	func player(slot:int):
		for row in players:
			if row.slot==slot:return row
		return null
var main:=MainStub.new()
var checks:=0
var failed:=0
func _ready()->void:call_deferred("_run")
func _check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failed+=1;push_error("FAIL "+label)
func _pet(slot:int,remote:=false):
	var p:=Pet.new()
	p.owner_slot=slot
	main.add_child(p)
	return {"slot":slot,"pet":p,"leaving":false,"remote":remote}
func _view(slot:int)->Dictionary:return ADVENTURE.ordinary_jobs_projection(main,slot)
func _row(slot:int)->Dictionary:
	var rows:Array=_view(slot).jobs.filter(func(j):return j.id=="rocco")
	return rows[0] if not rows.is_empty() else {}
func _run()->void:
	get_tree().root.add_child(main)
	main.quests=QuestsStub.new();main.add_child(main.quests)
	var bell:=Bell.new();main.quests.rocco_job=bell;main.quests.add_child(bell)
	main.net=NetStub.new();main.add_child(main.net)
	var p1=_pet(1);var p2=_pet(2);var p3=_pet(3)
	main.players=[p1,p2,p3]
	_check(_row(1).is_empty() and _row(2).is_empty() and _row(3).is_empty(),"unaccepted Rocco hidden")
	bell.stage=1
	_check(_row(2).get("status")=="Active" and _row(2).detail.contains("Find"),"owner sees actual accepted objective")
	_check(_row(1).is_empty() and _row(3).is_empty(),"accepted quest hidden from unrelated seats")
	_check(_view(2).cargo.is_empty(),"FIND stage has no clapper cargo")
	bell.stage=2
	_check(_row(2).detail.contains("Return") and "Rocco's bell clapper" in _view(2).cargo,"owner gets return objective and its cargo")
	_check(_row(1).is_empty() and _row(3).is_empty() and _view(1).cargo.is_empty(),"unrelated seats have no return journal or cargo")
	bell.stage=3
	_check(_row(2).get("status")=="Completed" and _view(2).cargo.is_empty(),"only actual paid owner sees completion with no cargo")
	_check(_row(1).is_empty() and _row(3).is_empty(),"completion does not leak to other seats")
	# Existing local fallback: actual carrier helper chooses first remaining local Pet.
	bell.stage=2;main.players=[p1,p3]
	_check(_row(1).detail.contains("covering Player 2") and "Rocco's bell clapper" in _view(1).cargo,"absent local owner preserves actual fallback carrier")
	_check(_row(2).get("status")=="Active" and _view(2).cargo.is_empty(),"reserved local owner keeps row but not fallback cargo")
	_check(_row(3).is_empty(),"unrelated local seat not actual fallback gets no quest")
	bell.stage=3
	_check(_row(1).is_empty() and _row(2).get("status")=="Completed","completed row does not fall back to another local seat")
	bell.stage=1;bell.remote_claim=true
	_check(_row(1).is_empty() and _row(3).is_empty() and _row(2).get("status")=="Active","absent authenticated remote owner cannot leak to local fallback")
	p2.remote=true;main.players=[p1,p2,p3]
	_check(_row(2).get("status")=="Active" and _row(1).is_empty(),"authenticated remote projection remains owner-only")
	print("ROCCO JOURNAL SUMMARY ",checks-failed,"/",checks)
	main.queue_free()
	get_tree().quit(1 if failed else 0)
''')
    env = os.environ.copy()
    for variable in ("XDG_CACHE_HOME", "XDG_DATA_HOME", "XDG_CONFIG_HOME"):
        directory = b / variable.lower()
        directory.mkdir()
        env[variable] = str(directory)
    command = shutil.which("godot") or shutil.which("godot4")
    if not command:
        sys.exit("Godot not found")
    subprocess.run([command, "--headless", "--path", str(b), "--editor", "--import", "--quit"], env=env, check=True, stdout=subprocess.DEVNULL, timeout=30)
    sys.exit(subprocess.run([command, "--headless", "--path", str(b), "res://test.tscn"], env=env, timeout=15).returncode)
