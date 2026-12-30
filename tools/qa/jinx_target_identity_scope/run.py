#!/usr/bin/env python3
"""Run actual Jinx scripts and props in a detached native physics scope.
Real player/Npc/Main are explicit fixtures; actual Npc receipt methods and
protected roles are extracted verbatim from the current production sources.
The owner's creature asset is deliberately NOT copied into this scope.
"""
import os, re, shutil, subprocess, sys, tempfile
from pathlib import Path
here=Path(__file__).resolve().parent
repo=here.parents[2]
godot=sys.argv[1] if len(sys.argv)>1 else "godot"
with tempfile.TemporaryDirectory(prefix="jinx-identity-") as td:
    scene=Path(td)
    shutil.copytree(here/"fixture",scene,dirs_exist_ok=True)
    files=[
        "scripts/dock_harbor_art.gd","scripts/world/dock_rat_crew.gd",
        "scripts/opening_chapter_route.gd","scripts/opening_chapter_state.gd",
        "scripts/story/voice_scene_gate.gd","scripts/lowland_snow_road.gd",
        "assets/models/folk/rat.glb","assets/building_parts/yard/g3d_coiled_rope.glb",
        "assets/models/props/jinx_anchor.glb","assets/models/props/jinx_upright_piano.glb",
        "tests/jinx_bad_luck_director_qa.gd","tests/jinx_bad_luck_state_qa.gd",
        "tests/jinx_pose_clock_qa.gd","tests/jinx_path_plan_qa.gd",
    ]
    files.extend(str(p.relative_to(repo)) for p in (repo/"scripts/world").glob("jinx_*.gd"))
    for f in files:
        target=scene/f
        target.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(repo/f,target)
    source=(repo/"scripts/npc.gd").read_text()
    start=source.index("## Only the actual moving, actively powered townsperson")
    end=source.index("## Short natural rests",start)
    (scene/"scripts/npc.gd").write_text((scene/"npc_prefix.txt").read_text()+source[start:end]+(scene/"npc_suffix.txt").read_text())
    combat=(repo/"scripts/townfolk_combat.gd").read_text()
    protected=re.search(r"^const PROTECTED := \[.*\]$",combat,re.M)
    if protected is None:raise RuntimeError("protected roles source changed")
    (scene/"town.gd").write_text("extends RefCounted\n"+protected.group(0)+"\n")
    env=os.environ.copy();env["XDG_DATA_HOME"]=str(scene/"userdata")
    for args in [["--editor","--import","--quit"],*[
        ["--fixed-fps","60","-s","tests/"+test] for test in [
            "jinx_path_plan_qa.gd","jinx_pose_clock_qa.gd",
            "jinx_bad_luck_state_qa.gd","jinx_bad_luck_director_qa.gd","jinx_target_identity_qa.gd"
        ]]]:
        subprocess.run([godot,"--headless","--path",str(scene),*args],env=env,check=True,timeout=180)
