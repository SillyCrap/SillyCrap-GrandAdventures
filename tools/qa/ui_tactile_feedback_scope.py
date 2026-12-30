#!/usr/bin/env python3
"""Real OGG decode/play, native page/title/save-picker seams and honey swap scoped fixture."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

SFX="""extends Node
var world_events=[]
func _ready():
	if AudioServer.get_bus_index("SFX")<0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,"SFX")
func play_stream(clip,at,db,pitch):
	world_events.append(clip.resource_path.get_file() if clip else "")
"""
PET="""extends Node3D
class_name Pet
var model_root=Node3D.new()
var body_h=1.
var power_scale=1.
var rig=null
var fainted=false
var roster_dormant=false
var sounds=[]
func _ready():add_child(model_root)
func play_sound(n):sounds.append(n)
"""
LIQUID="""extends RefCounted
static func blob(_radius):return MeshInstance3D.new()
static func splash(_at,_size,_kind,_quiet):pass
"""
PAGE="""extends Control
const UI_FEEDBACK=preload("res://scripts/ui_feedback.gd")
var page:="main"
var page_flipping=false
var _flip_clock:=0.
var _flip_swapped=false
var _flip_swapping=false
var _flip_source:=""
var _flip_target:=""
var _flip_return:=""
var permit=true
func begin(target):
	page_flipping=true;_flip_clock=0.;_flip_swapped=false;_flip_source=page;_flip_target=target
func _reset_flip_face(_id):pass
func _cancel_page_flip():page_flipping=false;_flip_clock=0.
func _set_flip_pose(_progress):pass
func _show(target,_from):
	if not permit:return
	var before=page;page=target
	if visible:UI_FEEDBACK.page_changed(self,before,page,true)
"""
TITLE="""extends Control
const UI_FEEDBACK=preload("res://scripts/ui_feedback.gd")
var _input_enabled=true
var _intro_done=true
var _focus_order=[]
var play_button:Button
func _ready():
	for i in 3:
		var b=Button.new();b.text=str(i);b.position=Vector2(i*80,0);add_child(b);_focus_order.append(b)
	play_button=_focus_order[0];play_button.grab_focus()
"""
PICKER="""extends Control
const UI_FEEDBACK=preload("res://scripts/ui_feedback.gd")
signal chosen(id,fresh)
signal dismissed
var _deleting_id=""
func open_load():show()
"""
DRIVER="""extends Node
const UI=preload("res://scripts/ui_feedback.gd")
const Swap=preload("res://scripts/props/honey_swap.gd")
const Page=preload("res://page_fixture.gd")
const Title=preload("res://title_fixture.gd")
const Picker=preload("res://picker_fixture.gd")
var total=0
var bad=0
func check(ok:bool,label:String):
	total+=1;bad+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func count(kind:String)->int:
	var v=Sfx.get_node_or_null("UIFeedback_"+kind)
	return int(v.get_meta("ui_feedback_count",0)) if is_instance_valid(v) else 0
func wait_click():
	var until:=Time.get_ticks_msec()+70
	while Time.get_ticks_msec()<until:await get_tree().process_frame
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	var bus=AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_volume_db(bus,-12.)
	AudioServer.set_bus_mute(bus,true)
	for kind in UI.PATHS:
		var clip=load(UI.PATHS[kind])
		check(clip is AudioStreamOggVorbis and clip.get_length()>.05 and clip.get_length()<1.1 and not clip.loop,"actual short imported OGG "+kind)
	check(not UI.play(self,"missing") and Sfx.get_child_count()==0,"unknown event silent, no player")
	check(not UI.character_changed(self,"Larry","Larry") and not UI.character_changed(self,"Larry","Stiffles",false),"same/denied character change silent")
	check(UI.character_changed(self,"Larry","Stiffles") and count("character")==1,"actual changed character confirmation starts one plop")
	var plop=Sfx.get_node("UIFeedback_character") as AudioStreamPlayer
	check(plop.playing and plop.bus=="SFX" and plop.volume_db==-7. and plop.process_mode==Node.PROCESS_MODE_ALWAYS,"real local plop player quiet effects bus; pause safe")
	check(AudioServer.is_bus_mute(bus) and is_equal_approx(AudioServer.get_bus_volume_db(bus),-12.),"existing mute and volume not overwritten")
	check(not UI.character_changed(self,"Stiffles","Stiffles") and count("character")==1,"repeated acknowledgement no plop")
	get_tree().paused=true
	check(UI.play(self,"page") and Sfx.get_node("UIFeedback_page").playing,"actual play while SceneTree paused")
	await get_tree().create_timer(.08,true).timeout
	get_tree().paused=false
	var page=Page.new();add_child(page)
	var initial=count("page")
	page.begin("inventory");page._advance_page_flip(.04);page._cancel_page_flip()
	check(page.page=="main" and count("page")==initial,"actual production flip canceled before midpoint silent")
	page.begin("map");page.permit=false;page._advance_page_flip(.1)
	check(page.page=="main" and count("page")==initial,"failed actual midpoint silent")
	page.permit=true;page.begin("journal");page._advance_page_flip(.1)
	check(page.page=="journal" and count("page")==initial+1,"actual midpoint commits one paper turn")
	page._advance_page_flip(.1)
	check(count("page")==initial+1 and not page.page_flipping,"actual page turn completion no duplicate")
	check(not UI.page_changed(self,"journal","journal") and not UI.page_changed(self,"","main"),"same page or initial display silent")
	var before=count("click")
	check(not UI.preview_changed(self,2,2,true) and not UI.preview_changed(self,2,3,false),"same or automatically loaded roster preview silent")
	check(UI.preview_changed(self,2,3,true) and count("click")==before+1,"real user preview selection one click")
	await wait_click()
	var title=Title.new();add_child(title);await get_tree().process_frame
	before=count("click")
	title.navigate(1)
	check(count("click")==before+1 and get_viewport().gui_get_focus_owner()==title._focus_order[1],"actual title changed focus from discrete input")
	await wait_click()
	title.navigate(0)
	check(count("click")==before+1,"same actual title focus silent")
	title._input_enabled=false;title.navigate(1)
	check(count("click")==before+1,"inactive title navigation silent")
	var picker=Picker.new();add_child(picker);picker.hide()
	before=count("click");picker._choose("slot",true)
	check(count("click")==before,"hidden picker cannot play selected click")
	picker.show();picker._choose("slot",true)
	check(count("click")==before+1 and not picker.visible,"actual visible save pick emits one click")
	picker._choose("slot",true)
	check(count("click")==before+1,"repeated save pick silent")
	await wait_click()
	picker.show();picker.dismiss()
	check(count("click")==before+2 and not picker.visible,"actual visible picker dismissal click")
	# Exact HoneySwap actual phase code with tiny Pet/visual stand-ins.
	var world=Node3D.new();add_child(world)
	var p=Pet.new();world.add_child(p)
	var original=Sfx.world_events.size()
	var local=Swap.swap(null,p,0.,true);local.set_process(false)
	local._process(.05)
	check(Sfx.world_events.size()==original and local._did==1,"actual local swap suppresses only duplicate opening world plop")
	local._process(.51)
	check(Sfx.world_events.size()==original+1 and Sfx.world_events[-1]=="honey_bubble_pop.ogg" and p.sounds==["hello"] and p.model_root.visible,"actual later honey reveal and hello preserved")
	local.free()
	var other=Pet.new();world.add_child(other)
	var spatial=Swap.swap(null,other);spatial.set_process(false)
	spatial._process(.05)
	check(Sfx.world_events.size()==original+2 and Sfx.world_events[-1]=="honey_ploop.ogg","ordinary/remote spatial opening sound unchanged")
	spatial._process(.51)
	check(Sfx.world_events.size()==original+3 and Sfx.world_events[-1]=="honey_bubble_pop.ogg","ordinary later reveal still plays")
	spatial.free()
	check(Sfx.get_child_count()==3,"bounded reusable nonspatial players: one per kind")
	for kind in UI.PATHS:
		var voice=Sfx.get_node("UIFeedback_"+kind)
		voice.stop();voice.stream=null;voice.queue_free()
	await get_tree().create_timer(.4,true).timeout
	await get_tree().process_frame
	print("UI_TACTILE %d/%d"%[total-bad,total]);get_tree().quit(int(bad>0))
"""

def extract(source,name):
    return re.search(r"^func "+re.escape(name)+r"\(.*?(?=\nfunc |\Z)",source,re.M|re.S).group().rstrip()

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    ap.add_argument("--candidate",type=Path)
    ap.add_argument("--audio",type=Path)
    a=ap.parse_args();root=a.root;candidate=a.candidate or root
    s=candidate/"scripts";pause=(s/"pause_menu.gd").read_text();main_source=(s/"main.gd").read_text();net=(s/"net_coop.gd").read_text()
    assert 'if visible and main.get("in_cutscene")!=true:UI_FEEDBACK.page_changed(self,before,page,audible)' in pause
    assert '_show(title_root_page if title_settings else "main","",false)' in pause
    assert 'b.focus_entered.connect(func(): remembered_focus = b)' in pause
    assert '_ui_sound(' not in pause
    assert 'UI_FEEDBACK.preview_changed(self,previous,char_i,dir!=0)' in pause
    assert 'if visible and not fresh and previous!=id:UI_FEEDBACK.play(self,"page")' in pause
    play=extract(main_source,"play_as")
    assert play.index("pl.pet = p")<play.index("UI_FEEDBACK.character_changed")<play.index("HONEY_SWAP.swap(last,p,0.,felt_swap)")
    assert play.index("if pl.pet.char_name == n:")<play.index("UI_FEEDBACK.character_changed")
    assert 'not pl.remote and not guest and not in_cutscene' in play
    assert 'if ok:\n\t\tUI_FEEDBACK.character_changed' in extract(main_source,"_dungeon_apply_queued_pick")
    welcome=extract(net,"_welcome")
    assert welcome.index("if p and pl.pet != p:")<welcome.index("UI_FEEDBACK.character_changed")
    assert 'UI_FEEDBACK' not in extract(net,"pick")
    assert 'close(false)' in extract(pause,"_pick") and 'UI_FEEDBACK' not in extract(pause,"_pick")
    print("SOURCE 13/13 exact commit-only swap, midpoint/page, preview, no hover and confirmed guest call sites")
    audio=a.audio or root/"assets/sfx/ambient"
    with tempfile.TemporaryDirectory(prefix="ui-tactile-scope-") as d:
        p=Path(d);scripts=p/"scripts";(scripts/"props").mkdir(parents=True);(scripts/"liquid").mkdir()
        shutil.copy2(s/"ui_feedback.gd",scripts/"ui_feedback.gd")
        shutil.copy2(s/"props/honey_swap.gd",scripts/"props/honey_swap.gd")
        (scripts/"liquid/liquid.gd").write_text(LIQUID)
        (scripts/"pet.gd").write_text(PET)
        (p/"Sfx.gd").write_text(SFX)
        const=re.search(r"^const PAGE_FLIP_SECONDS\s*:=.*$",pause,re.M).group()
        (p/"page_fixture.gd").write_text(PAGE+const+"\n"+extract(pause,"_advance_page_flip")+"\n")
        (p/"title_fixture.gd").write_text(TITLE+extract((s/"cliffside_title.gd").read_text(),"navigate")+"\n")
        picker=(s/"title_save_picker.gd").read_text()
        (p/"picker_fixture.gd").write_text(PICKER+extract(picker,"_choose")+"\n"+extract(picker,"dismiss")+"\n")
        assets=p/"assets/sfx/ambient";assets.mkdir(parents=True)
        for name in ("ui_character_plop.ogg","ui_page_turn.ogg","ui_menu_click.ogg"):shutil.copy2(audio/name,assets/name)
        # Old clips are not part of this isolated checkout: these fixture-only
        # copies allow recording exact existing callbacks by filename. Only
        # the three new OGG assets are genuinely auditioned/imported here.
        old=p/"assets/audio/bog";old.mkdir(parents=True)
        shutil.copy2(audio/"ui_character_plop.ogg",old/"honey_ploop.ogg")
        shutil.copy2(audio/"ui_character_plop.ogg",old/"honey_bubble_pop.ogg")
        (p/"test.gd").write_text(DRIVER)
        (p/"test.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://test.gd" id="1"]\n[node name="Test" type="Node"]\nscript=ExtResource("1")\n')
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="UI tactile scope"\nrun/main_scene="res://test.tscn"\n[autoload]\nSfx="*res://Sfx.gd"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        env=dict(os.environ,XDG_DATA_HOME=str(p/"data"),XDG_CONFIG_HOME=str(p/"config"),XDG_CACHE_HOME=str(p/"cache"))
        for sub in ("data","config","cache"):(p/sub).mkdir()
        for cmd in (["godot","--headless","--path",d,"--editor","--import","--quit"],["godot","--headless","--path",d]):
            proc=subprocess.run(cmd,env=env,capture_output=True,text=True,timeout=35)
            print(proc.stdout,end="");print(proc.stderr,end="")
            if proc.returncode or "SCRIPT ERROR" in proc.stdout+proc.stderr:raise SystemExit(1)
if __name__=="__main__":main()
