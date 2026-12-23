#!/usr/bin/env python3
"""Rebuild the isolated native UI/location fixture from checked-out original scripts.
Usage: python3 make_fieldbook_location_scope.py SOURCE_ROOT SCOPE_ROOT
Scope must already contain prior graphics regression harness. World building
dependencies are intentionally omitted; the tested paint/classifier code is copied
unchanged. Never use the scope as proof of whole-world integration.
"""
from pathlib import Path
import re
import shutil
import sys

source, scope = map(Path, sys.argv[1:3])
def read(path): return (source / path).read_text()
def write(path, value):
    target = scope / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(value)
def func(src, name):
    lines = src.splitlines(keepends=True)
    start = next(i for i, l in enumerate(lines) if re.match(r"^(?:static )?func " + re.escape(name) + r"\(", l))
    end = start + 1
    while end < len(lines) and (not lines[end].strip() or lines[end][0].isspace()):
        end += 1
    return "".join(lines[start:end]).rstrip() + "\n\n"
def const(src, name):
    lines = src.splitlines(keepends=True)
    start = next(i for i, l in enumerate(lines) if l.startswith("const " + name + " "))
    end = start + 1
    while end < len(lines) and lines[end].strip() and (lines[end][0].isspace() or lines[end].startswith("]")):
        end += 1
    return "".join(lines[start:end])

for p in ("scripts/pause_fieldbook.gd", "shaders/pause_fieldbook.gdshader",
          "scripts/scary_mansion_plan.gd", "scripts/bee_latis_path.gd",
          "tests/fieldbook_location_theme_qa.gd"):
    write(p, read(p))

p = "scripts/world/bog_land.gd"
write(p, "extends RefCounted\n" + const(read(p), "HONEY"))
p = "scripts/honey_bog.gd"
write(p, 'extends Node3D\nclass_name HoneyBog\nconst LAND := preload("res://scripts/world/bog_land.gd")\n\n' + func(read(p), "vapor_zone"))
p = "scripts/bee_cave_passage.gd"
src = read(p)
write(p, "extends Node3D\nclass_name BeeCavePassage\n" + const(src, "CHAMBER") + const(src, "ROUTE") + "\n" + func(src, "protects_fall"))
p = "scripts/jade_mine.gd"
src = read(p)
write(p, "extends Node3D\nclass_name JadeMine\n" + "".join(const(src, k) for k in ("MOUTH","INSIDE","SHAFT","HALL")))
src = read("scripts/exploration_map.gd")
write("scripts/exploration_map.gd", "extends RefCounted\nclass_name ExplorationMap\nvar _seen: Dictionary = {\"lantern_town\": true}\nvar _built: Dictionary = {}\nvar _markers: Dictionary = {}\nvar _real_anchors: Dictionary = {}\n\n" + "".join(func(src,k) for k in ("_mine_center","marker","decorative_site")))

# Patch only the existing *scope* harness. No production logic is rewritten.
p = "scripts/pause_scope.gd"
s = (scope/p).read_text()
production = read("scripts/pause_menu.gd")
s = s.replace("var main\n", "var fieldbook_projection: ColorRect\nvar fieldbook_finish: int = FIELD_BOOK.Finish.FROST\nvar fieldbook_finish_clock := 0.0\nvar fieldbook_shells: Array[PanelContainer] = []\nvar main\n", 1)
s = s.replace("\troot_box.add_child(FIELD_BOOK.backdrop())", "\tfieldbook_projection = FIELD_BOOK.backdrop()\n\troot_box.add_child(fieldbook_projection)")
s = s.replace("\tshell.add_theme_stylebox_override(\"panel\", ADVENTURE.carved_frame())", "\tshell.add_theme_stylebox_override(\"panel\", ADVENTURE.carved_frame())\n\tfieldbook_shells.append(shell)")
s += "\n\n" + func(production, "_update_location_finish") + func(production, "_apply_location_finish")
write(p,s)

p = "scripts/host_scope.gd"
s = (scope/p).read_text()
s = s.replace("class Player:", "class PetShell extends Node3D:\n\tvar bubble_visit = null\nclass Player:")
s = s.replace("\tvar slot := 1", "\tvar pet\n\tvar slot := 1",1)
s = s.replace("var players: Array[Player] = []", "var exploration_map := ExplorationMap.new()\nvar players: Array[Player] = []")
s = s.replace("\tpl.area=area", "\tpl.area=area\n\tpl.pet=PetShell.new()\n\tadd_child(pl.pet)")
write(p,s)
p = "test_final_scope.gd"
s = (scope/p).read_text()
insert = '''
	# Actual production classifier and actual local UI application, using
	# real authored position predicates with unrelated world loading omitted.
	p1.area=Rect2(0,0,640,720)
	p2.area=Rect2(640,0,640,720)
	two.show()
	one._show("settings");two._show("settings")
	one.remembered_focus=s1;two.remembered_focus=s2
	await frames()
	var chart=host.exploration_map
	chart._seen={"lantern_town":true,"honey_bog":true,"jade_mine":true,"haunted_mansion":true}
	chart._built={"haunted_mansion":{}}
	p1.pet.global_position=Vector3(-181,-31.4,-91)
	p2.pet.global_position=JadeMine.INSIDE
	one._update_location_finish();two._update_location_finish()
	var book=load("res://scripts/pause_fieldbook.gd")
	expect(one.fieldbook_finish==book.Finish.HONEY and two.fieldbook_finish==book.Finish.JADE,"two seats use independently classified physical locations")
	var one_skin=one.fieldbook_shells[0].get_theme_stylebox("panel")
	var two_skin=two.fieldbook_shells[0].get_theme_stylebox("panel")
	expect(one_skin.texture!=two_skin.texture and one.fieldbook_projection.material.get_shader_parameter("finish")==book.Finish.HONEY and two.fieldbook_projection.material.get_shader_parameter("finish")==book.Finish.JADE,"independent frame texture and shader state")
	expect(mark(one,s1) and mark(two,s2),"regional finish does not move selected controller rows")
	await frames()
	await shot("location-split-honey-jade")
	var estate=load("res://scripts/scary_mansion_plan.gd")
	p2.pet.global_position=estate.CENTER+Vector3.UP*24.
	two._update_location_finish()
	expect(two.fieldbook_finish==book.Finish.VIOLET and one.fieldbook_finish==book.Finish.HONEY and one.fieldbook_shells[0].get_theme_stylebox("panel").texture==one_skin.texture,"one seat changing region does not recolor another")
	await frames()
	await shot("location-split-honey-violet")
	one.title_settings=true
	one._update_location_finish()
	expect(one.fieldbook_finish==book.Finish.FROST and two.fieldbook_finish==book.Finish.VIOLET,"title always defaults to frost")
	one.title_settings=false
	p1.pet.global_position=Vector3.ZERO
	one._update_location_finish()
	expect(one.fieldbook_finish==book.Finish.FROST,"unclassified location defaults to frost")
	p2.pet.bubble_visit=true
	two._update_location_finish()
	expect(two.fieldbook_finish==book.Finish.FROST,"bubble visit cannot keep a stale location finish")
'''
i = s.rfind('\tprint("SCOPED FINAL GRAPHICS QA')
assert i != -1
s=s[:i]+insert+s[i:]
write(p,s)
print("Fieldbook location scope patched; run native import and both test scripts.")
