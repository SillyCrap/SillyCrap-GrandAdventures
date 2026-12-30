#!/usr/bin/env python3
"""Native OGG/pooled spatial player, production mouth observer and exact event seams.
Uses real source methods on isolated small fixture actors, not a full world or ENet session."""
import argparse, os, re, shutil, subprocess, tempfile
from pathlib import Path

def method(source,name):
    return re.search(r"^func "+re.escape(name)+r"\(.*?(?=\n(?:func |static func |@rpc|var |const )|\Z)",source,re.M|re.S).group().rstrip()

FILES=["jui_bite.ogg","jui_munch.ogg","jui_swallow.ogg","jui_spicy_hiss.ogg","jui_seed_spit.ogg","ja_wu_stick_swing.ogg","ja_wu_stick_impact.ogg"]
FACE='''extends Node
var action=""
var action_age:=0.
var action_length:=1.42
var character="stiffles"
var snack=null
var protected=false
var calls:=0
func chew(_fruit=false,spicy=false):
	calls+=1;action="spicy" if spicy else "chew"
	action_age=0.;action_length=2.81 if spicy else 1.42
func _protected():return protected
'''
PET='''extends CharacterBody3D
class_name Pet
var face_pose=preload("res://face.gd").new()
var char_name="Stiffles"
var body_h:=1.
var knocked_count:=0
func _ready():add_child(face_pose)
func knocked(_dir):knocked_count+=1
'''
NPC='''extends CharacterBody3D
class_name Npc
var pose=preload("res://face.gd").new()
var extra={}
var folk=null
var clock:=2.
var state="idle"
var facing:=0.
var speed:=1.5
var height:=1.15
var whacks:=0
var puppet=false
var damage_count:=0
func _ready():add_child(pose)
func _current_face()->Node:return pose
func _stick():pass
func _alive(o):return o if is_instance_valid(o) else null
func _herder_foe(_grove,_region):return null
func say(_text):pass
func play_act():pass
func townfolk_damage(_foe,_dir,_force,_kind):damage_count+=1;return false
func get_hit(_dir,_force,_actor):damage_count+=1
'''
GROVE='''extends Node
var allowed=true
var receipts:=0
func guard_region(_h):return "lantern_0"
func guard_ready(_id):return true
func guarded(_at,_id):return true
func local_chase(_h,_foe,_id,_leaving=false):return allowed
func guard_points(_id):return []
func safe_step(_h,_to):return allowed
func record_lan_whack(_foe):receipts+=1
'''
SFX='''extends Node
var pool:Array[AudioStreamPlayer3D]=[]
var next:=0
var events:Array=[]
var generic:Array=[]
func _ready():
	if AudioServer.get_bus_index("SFX")<0:
		AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,"SFX")
	for i in 32:
		var p=AudioStreamPlayer3D.new();p.bus="SFX";add_child(p);pool.append(p)
func play_stream(s:AudioStream,at:Vector3,db:=0.,pitch:=1.,bus:="SFX",reach:=70.,unit:=6.):
	events.append([s.resource_path.get_file(),at,db,pitch,bus,reach,unit])
	_native_play_stream(s,at,db,pitch,bus,reach,unit)
func play(name,at,db,pitch,bass=0.):generic.append([name,at,db,pitch,bass])
'''
LAUNCH='''extends Node3D
const RANGE:=28.
const RADIUS:=.038
const SOLID:=1|8|(1<<22)
var fired=false
var canceled=false
var pet
var direction:=Vector3.ZERO
var seed:ShapeCast3D
func _remove_sight():pass
func cancel():canceled=true
'''
NET='''extends Node
class Conversion:
	const RESULTS=["","ok","busy","no_charge"]
	static func valid_view(v):return v==[1]
const JUI_CONVERSION=Conversion
var main
var my_slot:=2
var _jui_private_revision:=-1
var _jui_request_serial:=0
var _jui_request_ack:=0
var _jui_use_serial:=0
var _jui_use_body:=0
var guest_jui=[]
var guest_jui_result=""
var guest:=true
func is_guest():return guest
func prime(serial,body):
	_jui_request_serial=serial;_jui_use_serial=serial;_jui_use_body=body.get_instance_id()
'''
DRIVER='''extends Node3D
const Audio=preload("res://scripts/jui_foley.gd")
const L=preload("res://scripts/jui_power_lan.gd")
class Session:
	extends Node
	var guest=true
	var level=null
	var folk=null
	var powerups=[]
	var local
	var in_cutscene=false
	func all_pets():return [local]
	func player(_slot):return self
	var pet:
		get:return local
	func react(_a,_b,_c):pass
var total:=0
var failed:=0
var pet:Pet
var npc:Npc
var grove
var main:Session
var ack
var projection=L.new()
func check(ok,label):
	total+=1;failed+=int(not ok)
	print(("PASS " if ok else "FAIL ")+label)
func count(last):
	return Sfx.events.filter(func(e):return e[0]==last).size()
func age(actor,face,t):
	face.action_age=t
	var helper=actor.get_node_or_null("JuiEatingAudio")
	if helper:
		helper.set_process(false)
		helper._process(.01)
func reset_events():
	Sfx.events.clear();Sfx.generic.clear()
func _ready():
	pet=Pet.new();add_child(pet);pet.position=Vector3(4,1,3)
	npc=Npc.new();add_child(npc);npc.position=Vector3(5.3,1,3)
	main=Session.new();add_child(main);main.local=pet
	grove=load("res://grove.gd").new();add_child(grove);npc.extra.grove=grove
	ack=load("res://ack.gd").new();add_child(ack);ack.main=main
	for file in Audio.PATHS.values():
		var clip=load(Audio.DIR+file) as AudioStream
		check(clip is AudioStreamOggVorbis and clip.get_length()>.04 and clip.get_length()<2.,"actual imported OGG "+file)
	pet.chew(false)
	check(pet.get_node_or_null("JuiEatingAudio")==null,"non-fruit chewing has no fruit foley")
	pet.chew(true)
	age(pet,pet.face_pose,.15)
	check(count("jui_bite.ogg")==0,"no premature bite before native .31 phase")
	age(pet,pet.face_pose,.31)
	check(count("jui_bite.ogg")==1 and Sfx.pool[0].playing and Sfx.pool[0].bus=="SFX" and Sfx.pool[0].max_distance==9.,"one actual bite through native spatial pool")
	age(pet,pet.face_pose,.32)
	check(count("jui_bite.ogg")==1,"same phase cannot replay bite")
	age(pet,pet.face_pose,.51);age(pet,pet.face_pose,.89)
	check(count("jui_munch.ogg")==2,"Stiffles native two staggered chews")
	age(pet,pet.face_pose,1.13)
	check(count("jui_swallow.ogg")==1,"one native normal swallow")
	age(pet,pet.face_pose,1.42)
	check(not pet.get_node("JuiEatingAudio").is_processing() and count("jui_swallow.ogg")==1,"finished action stops the observer")
	pet.chew(true);pet.face_pose.protected=true;age(pet,pet.face_pose,.31);pet.face_pose.protected=false
	check(count("jui_bite.ogg")==1,"protected/cancelled animation cannot emit bite")
	pet.chew(true);age(pet,pet.face_pose,.12);pet.face_pose.action="";age(pet,pet.face_pose,.4)
	check(count("jui_bite.ogg")==1,"interrupted consumption cannot emit delayed bite")
	check(pet.find_children("JuiEatingAudio","",false,false).size()==1,"one reusable observer per eater")
	reset_events();npc.chew(true);age(npc,npc.pose,.31)
	check(count("jui_bite.ogg")==1,"actual NPC fruit chew wrapper")
	npc.pose.action="";age(npc,npc.pose,.5)
	reset_events();pet.face_pose.chew(true,true);Audio.eating(pet,pet.face_pose,true)
	age(pet,pet.face_pose,.31);age(pet,pet.face_pose,.47);age(pet,pet.face_pose,.65);age(pet,pet.face_pose,1.13)
	check(count("jui_bite.ogg")==1 and count("jui_spicy_hiss.ogg")==1 and count("jui_swallow.ogg")==0,"spicy bite and heat, no false swallow during aim")
	check(count("jui_munch.ogg")<=1,"spicy chew stops when real aiming phase closes")
	var launch=load("res://launch.gd").new();add_child(launch);launch.pet=pet
	launch._launch(Vector3.ZERO,Vector3.FORWARD,Vector3.INF)
	check(launch.canceled and count("jui_seed_spit.ogg")==0,"invalid physical launch never spits")
	launch=load("res://launch.gd").new();add_child(launch);launch.pet=pet
	var mouth:=pet.position+Vector3.UP
	launch._launch(mouth,Vector3.FORWARD,mouth)
	check(is_instance_valid(launch.seed) and count("jui_seed_spit.ogg")==1 and Sfx.generic.is_empty(),"actual valid physical seed gets one mouth spit, no duplicate whoosh")
	reset_events()
	npc.extra.foe=pet;npc._herder()
	check(npc.whacks==1 and count("ja_wu_stick_swing.ogg")==1 and count("ja_wu_stick_impact.ogg")==0,"native committed .42s swing sounds now, impact not premature")
	npc._herder()
	check(count("ja_wu_stick_swing.ogg")==1,"native swing cooldown keeps sound single")
	await get_tree().create_timer(.5,false).timeout
	check(count("ja_wu_stick_impact.ogg")==1 and npc.damage_count==1 and pet.knocked_count==1 and grove.receipts==1 and Sfx.generic.is_empty(),"validated native impact replaces generic punch and retains receipt/damage/knock")
	npc.puppet=true;npc._whack(pet,Vector3.LEFT);npc.puppet=false
	grove.allowed=false;npc._whack(pet,Vector3.LEFT);grove.allowed=true
	var pos=pet.position;pet.position=Vector3(20,1,3);npc._whack(pet,Vector3.LEFT);pet.position=pos
	check(count("ja_wu_stick_impact.ogg")==1 and npc.damage_count==1,"puppet, blocked and distant whack are not heard or credited")
	reset_events()
	projection.apply(main,[["h",10,pet.char_name,pet.position]])
	projection.apply(main,[["h",10,pet.char_name,pet.position]])
	check(count("ja_wu_stick_impact.ogg")==1 and Sfx.generic.is_empty(),"real guest whack packet dedup, no duplicate generic punch")
	# Existing wild/anti/store guest presentation dispatch.
	pet.face_pose.action="";reset_events()
	var row=[null,null,pet.position,null,null,null,null,null,null,null,null,pet.char_name,"stored"]
	projection._consume_fx(main,row)
	row[12]="plain";projection._consume_fx(main,row)
	check(pet.face_pose.action=="" and count("jui_bite.ogg")==0 and Sfx.generic.size()==2,"stored and anti-cargo guest receipts retain pop not eating")
	row[12]="honey";projection._consume_fx(main,row);age(pet,pet.face_pose,.31)
	check(count("jui_bite.ogg")==1,"existing actual wild guest receipt invokes real fruit chew")
	# Real reliable acknowledgement method with exact private pending use identity.
	pet.face_pose.action="";reset_events();ack.prime(1,pet)
	ack._jui_inventory_state(2,1,[1],1,"busy")
	check(pet.face_pose.action=="" and ack._jui_use_serial==0,"failed crafted use ACK emits nothing and clears pending")
	ack.prime(2,pet)
	ack._jui_inventory_state(3,2,[1],2,"ok")
	check(pet.face_pose.action=="" and ack._jui_use_serial==2,"other seat ACK ignored")
	ack._jui_inventory_state(2,2,[1],2,"ok")
	age(pet,pet.face_pose,.31)
	check(count("jui_bite.ogg")==1 and ack._jui_use_serial==0,"successful exact local body use ACK gives one bite")
	ack._jui_inventory_state(2,2,[1],2,"ok")
	ack._jui_inventory_state(2,3,[1],2,"ok")
	age(pet,pet.face_pose,.32)
	check(count("jui_bite.ogg")==1,"duplicate action and later same acknowledgement silent")
	ack.prime(3,pet)
	var other=Pet.new();add_child(other);main.local=other
	ack._jui_inventory_state(2,4,[1],3,"ok")
	check(other.face_pose.action=="" and ack._jui_use_serial==0,"changed local actor receives no stale chew")
	main.local=pet;ack.prime(4,pet);main.in_cutscene=true
	ack._jui_inventory_state(2,5,[1],4,"ok")
	check(ack._jui_use_serial==0 and count("jui_bite.ogg")==1,"cutscene receipt cannot produce delayed action foley")
	ack.prime(5,pet);ack._clear_jui_inventory()
	check(ack._jui_use_serial==0 and ack._jui_use_body==0,"disconnect clears pending presentation identity")
	var quiet=true
	for e in Sfx.events:
		quiet=quiet and e[2]<0 and e[3]>0. and e[4]=="SFX" and e[5]<=14.
	check(quiet,"quiet spatial parameters and positive pitch")
	# Release actual imported clips from the pool before native teardown.
	for player in Sfx.pool:player.stop();player.stream=null
	Audio._clips.clear()
	for child in get_children():
		if child is Node3D and child!=pet and child!=npc:child.queue_free()
	await get_tree().create_timer(.5,true).timeout
	await get_tree().process_frame
	print("JUI_FOLEY %d/%d"%[total-failed,total]);get_tree().quit(int(failed!=0))
'''
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2])
    ap.add_argument("--candidate",type=Path)
    ap.add_argument("--audio",type=Path)
    a=ap.parse_args();base=a.root/"scripts";s=(a.candidate or a.root)/"scripts"
    pet=(s/"pet.gd").read_text();npc=(s/"npc.gd").read_text();spicy=(s/"spicy_jui.gd").read_text();net=(s/"net_coop.gd").read_text()
    power=(base/"props/power_up.gd").read_text();conv=(base/"jui_conversion_runtime.gd").read_text()
    take=method(power,"take")
    assert take.index('Game.jui_conversions.store_berry(slot)')<take.index('who.chew(true)')
    assert take.index('if kind=="spicy":return')<take.index('who.chew(true)')
    assert take.index('anti.collect_berry(who,self)')<take.index('who.chew(true)')
    assert conv.index('var consumed:String=g.jui_conversions.spend_equipped(slot)')<conv.index('p.chew(true)')
    assert 'if fruit:preload("res://scripts/jui_foley.gd").eating(self,face_pose)' in method(pet,"chew")
    assert 'if fruit:preload("res://scripts/jui_foley.gd").eating(self,pose)' in method(npc,"chew")
    swing=method(npc,"_herder");hit=method(npc,"_whack")
    assert swing.index('play_act();whacks+=1')<swing.index('.stick_swing(self)')<swing.index('create_timer(.42,false)')
    assert hit.index('grove.local_chase')<hit.index('.stick_impact(')<hit.index('townfolk_damage(')
    assert 'p.face_pose.chew(true,true)' in spicy and '.eating(p,p.face_pose,true)' in spicy
    assert method(spicy,"_launch").index('seed=ShapeCast3D.new()')<method(spicy,"_launch").index('.seed_spit(mouth)')
    assert 'static func offline' in spicy and 'net.mode==0' in spicy
    assert 'if action=="use":' in method(net,"request_jui") and '_jui_use_body=pl.pet.get_instance_id()' in method(net,"request_jui")
    assert 'const PROTO := 14' in net
    print("SOURCE 13/13 real success paths, native commitment/impact, offline spice, unchanged protocol and reliable ACK capture")
    audio=a.audio or a.root/"assets/sfx/ambient"
    with tempfile.TemporaryDirectory(prefix="jui-foley-") as d:
        p=Path(d);scripts=p/"scripts";(scripts/"visual").mkdir(parents=True)
        for name,source in [("jui_foley.gd",s),("jui_power_lan.gd",s),("visual/jui_acting.gd",base)]:shutil.copy2(source/name,scripts/name)
        (p/"face.gd").write_text(FACE)
        (p/"pet.gd").write_text(PET+"\n"+method(pet,"chew")+"\n")
        (p/"npc.gd").write_text(NPC+"\n"+method(npc,"chew")+"\n"+method(npc,"_herder")+"\n"+method(npc,"_whack")+"\n")
        (p/"grove.gd").write_text(GROVE)
        (p/"sfx.gd").write_text(SFX+"\n"+method((base/"sfx.gd").read_text(),"play_stream").replace("func play_stream(","func _native_play_stream(",1)+"\n")
        (p/"launch.gd").write_text(LAUNCH+"\n"+method(spicy,"_launch")+"\n")
        (p/"ack.gd").write_text(NET+"\n"+method(net,"_jui_inventory_state")+"\n"+method(net,"_clear_jui_inventory")+"\n")
        (p/"folk.gd").write_text("extends Node\nclass_name Folk\nstatic func pick(a):return a[0]\n")
        (p/"anime.gd").write_text("extends Node\nfunc emote(_a,_b,_c=0.):pass\n")
        (p/"powerup.gd").write_text("extends Node3D\nclass_name PowerUp\nfunc build(_at,_main,_kind):return self\nfunc make_lan_replica():pass\nfunc apply_lan_row(_row,_first):pass\n")
        dest=p/"assets/sfx/ambient";dest.mkdir(parents=True)
        for file in FILES:shutil.copy2(audio/file,dest/file)
        (p/"test.gd").write_text(DRIVER)
        (p/"test.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://test.gd" id="1"]\n[node name="Test" type="Node3D"]\nscript=ExtResource("1")\n')
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Jui foley scope"\nrun/main_scene="res://test.tscn"\n[autoload]\nSfx="*res://sfx.gd"\nAnime="*res://anime.gd"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        env=dict(os.environ,XDG_DATA_HOME=str(p/"data"),XDG_CONFIG_HOME=str(p/"config"),XDG_CACHE_HOME=str(p/"cache"))
        for sub in ["data","config","cache"]:(p/sub).mkdir()
        for cmd in [["godot","--headless","--path",d,"--editor","--import","--quit"],["godot","--headless","--path",d]]:
            proc=subprocess.run(cmd,env=env,capture_output=True,text=True,timeout=40)
            print(proc.stdout,end="");print(proc.stderr,end="")
            if proc.returncode or "SCRIPT ERROR" in proc.stdout+proc.stderr:raise SystemExit(1)
if __name__=="__main__":main()
