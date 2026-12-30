#!/usr/bin/env python3
"""Actual native shuttle and bridge bodies plus production foley.
Isolated route/floor and local/guest presentation fixture; no full world or ENet."""
import argparse, os, re, shutil, subprocess, tempfile
from pathlib import Path
def method(s,n,static=False):
    return re.search(r"^"+("static " if static else "")+r"func "+re.escape(n)+r"\(.*?(?=\n(?:static func|func|var|const|@rpc) |\Z)",s,re.M|re.S).group().rstrip()
FILES=["minecart_wheel_loop.ogg","minecart_brake.ogg","rope_bridge_creak_01.ogg","rope_bridge_creak_02.ogg"]
PET='''extends CharacterBody3D
class_name Pet
var controlled=true
var puppet=false
var fainted=false
var frozen=false
var hidden_for_player=false
var roster_dormant=false
var bubble_visit=null
var moving:=Vector3.ZERO
func _physics_process(dt):
	velocity.x=moving.x;velocity.z=moving.z
	velocity.y-=20.*dt
	move_and_slide()
'''
MATS='''extends RefCounted
class_name Mats
static func wood()->Material:return StandardMaterial3D.new()
static func dark_wood()->Material:return StandardMaterial3D.new()
static func fiber_finish(_a)->Material:return StandardMaterial3D.new()
static func wood_texture()->Texture2D:return null
static func handheld_materials_enabled()->bool:return false
'''
SFX='''extends Node
var pool:Array[AudioStreamPlayer3D]=[]
var next:=0
var events:Array=[]
func _ready():
	if AudioServer.get_bus_index("SFX")<0:
		AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,"SFX")
	for i in 32:
		var p=AudioStreamPlayer3D.new();p.bus="SFX";add_child(p);pool.append(p)
func play_stream(s:AudioStream,at:Vector3,db:=0.,pitch:=1.,bus:="SFX",reach:=70.,unit:=6.):
	events.append([s.resource_path.get_file(),at,db,pitch,bus,reach,unit])
	_native_play_stream(s,at,db,pitch,bus,reach,unit)
'''
DRIVER='''extends Node3D
const Audio=preload("res://scripts/ambient/rail_bridge_foley.gd")
const Cart=preload("res://scripts/jade_shuttle_cart.gd")
const Baseline=preload("res://baseline_cart.gd")
const Bridge=preload("res://scripts/props/rope_bridge.gd")
class CamControl:
	extends Node
	var cam:Camera3D
	var _ride=null
class Main:
	extends Node
	var players=[]
	var in_cutscene=false
	var playing=true
	var guest=false
	var private=false
	var menu=false
	var net=null
	func is_playing():return playing
	func menu_for(_seat):return self if menu else null
	func dungeon_has_visit(_seat):return private
var main=Main.new()
var ear:Camera3D
var remote_ear:Camera3D
var local_pet:Pet
var remote_pet:Pet
var total:=0
var failed:=0
func check(ok,label):
	total+=1;failed+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func make_actor(at:Vector3)->Pet:
	var pet=Pet.new()
	var cs=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(.45,.9,.45);cs.shape=box;cs.position.y=.45;pet.add_child(cs)
	add_child(pet);pet.position=at;pet.add_to_group("pet")
	return pet
func make_view(at:Vector3,slot,pet:Pet,remote:bool):
	var view=SubViewport.new();view.size=Vector2i(640,360);view.world_3d=get_world_3d();view.audio_listener_enable_3d=true;add_child(view)
	var cam=Camera3D.new();view.add_child(cam);cam.position=at;cam.make_current()
	var c=CamControl.new();add_child(c);c.cam=cam
	main.players.append({"slot":slot,"remote":remote,"leaving":false,"pet":pet,"vp":view,"cam":c})
	return cam
func count(file):
	return Sfx.events.filter(func(x):return x[0]==file).size()
func creaks():
	return count("rope_bridge_creak_01.ogg")+count("rope_bridge_creak_02.ogg")
func settle(n:int):
	for i in n:await get_tree().physics_frame
func _ready():
	add_child(main);main.add_to_group("stiffles_graphics_host")
	local_pet=make_actor(Vector3(-50.,3.,-50.));remote_pet=make_actor(Vector3(0.,2.,0.))
	local_pet.set_physics_process(false);remote_pet.set_physics_process(false)
	remote_ear=make_view(Vector3(0.,2.,0.),1,remote_pet,true);ear=make_view(Vector3(0.,2.,4.),2,local_pet,false)
	await settle(2)
	check(Audio.listener(self)==ear,"first actual local output camera excludes remote seat")
	for file in ["minecart_wheel_loop","minecart_brake","rope_bridge_creak_01","rope_bridge_creak_02"]:
		var clip=load(Audio.DIR+file+".ogg") as AudioStream
		check(clip is AudioStreamOggVorbis and clip.get_length()>.04,"actual imported OGG "+file)
	var route=PackedVector3Array([Vector3(0.,0.,0.),Vector3(0.,0.,6.),Vector3(0.,0.,12.),Vector3(0.,0.,24.)])
	var cart=Cart.new().build(route,Vector3.INF,Vector3.INF,true,false)
	add_child(cart);cart.set_physics_process(false)
	var original=Baseline.new().build(route,Vector3.INF,Vector3.INF,true,false);add_child(original);original.set_physics_process(false)
	check(cart._cart is AnimatableBody3D and cart._rail_audio.get_parent()==cart._cart and is_equal_approx(cart._rail_audio.position.y,.31),"audio attached at real axle on original moving platform")
	cart._rail_audio.cart_step(.1,0.,false,0.)
	check(cart._rail_audio._wheel==null and count("minecart_brake.ogg")==0,"idle platform no wheel or brake")
	cart._depart();original._depart()
	var same=true;var saw_wheel=false;var min_pitch:=99.;var max_pitch:=0.;var low_vol:=99.;var high_vol:=-99.
	for i in 250:
		cart._advance(.06,[] as Array[CharacterBody3D]);original._advance(.06,[] as Array[CharacterBody3D])
		ear.global_position=cart._cart.global_position+Vector3(0.,2.,3.)
		same=same and cart.network_state()==original.network_state() and cart._cart.transform.is_equal_approx(original._cart.transform)
		var voice=cart._rail_audio._wheel
		if is_instance_valid(voice) and voice.playing:
			saw_wheel=true;min_pitch=minf(min_pitch,voice.pitch_scale);max_pitch=maxf(max_pitch,voice.pitch_scale)
			low_vol=minf(low_vol,voice.volume_db);high_vol=maxf(high_vol,voice.volume_db)
		if not cart.is_traveling:break
		await get_tree().physics_frame
	check(same and cart.trips==1 and cart.current_stop==1 and not cart.is_traveling,"real original and audio cart route/arrival states and poses identical")
	check(saw_wheel and max_pitch-min_pitch>.1 and high_vol-low_vol>3.,"actual wheel loop speed-dependent gain/pitch")
	check(cart._rail_audio._wheel.stream.loop and cart._rail_audio._wheel.bus=="SFX" and cart._rail_audio._wheel.max_distance==Audio.CART_REACH,"native looping spatial wheel with normal SFX settings")
	check(count("minecart_brake.ogg") in [1,2] and not cart._rail_audio._wheel.playing,"genuine deceleration/arrival then immediate stationary silence")
	var brake_count=count("minecart_brake.ogg")
	for i in 50:cart._rail_audio.cart_step(.1,0.,false,0.)
	check(count("minecart_brake.ogg")==brake_count,"idle stop cannot repeat brake")
	# Actual return trip with a private/cinematic/menu gate.
	cart._depart()
	for i in 30:cart._advance(.06,[] as Array[CharacterBody3D]);ear.global_position=cart._cart.global_position+Vector3(0.,2.,3.)
	check(cart._rail_audio._wheel.playing,"real reverse trip loops from same wagon")
	main.in_cutscene=true;cart._advance(.06,[] as Array[CharacterBody3D])
	check(not cart._rail_audio._wheel.playing,"cutscene immediately silences loop")
	main.in_cutscene=false;main.menu=true;cart._advance(.06,[] as Array[CharacterBody3D])
	check(not cart._rail_audio._wheel.playing,"local menu cannot reserve wheel sound")
	main.menu=false;main.private=true;cart._advance(.06,[] as Array[CharacterBody3D])
	check(not cart._rail_audio._wheel.playing,"private dungeon listener isolated")
	main.private=false;cart._advance(.06,[] as Array[CharacterBody3D])
	check(cart._rail_audio._wheel.playing,"real moving local cart recovers normal sound after gate")
	cart._rail_audio.cart_step(.1,0.,false,0.,true)
	# Real guest native interpolation, no fabricated movement on a snap.
	var guest_cart=Cart.new().build(route,Vector3.INF,Vector3.INF,true,false)
	add_child(guest_cart);guest_cart.set_physics_process(false);main.guest=true
	ear.global_position=Vector3(0,2,20)
	brake_count=count("minecart_brake.ogg")
	guest_cart.apply_network_state([20.,8.,true,0,1]);guest_cart._guest_tick(.06)
	check(guest_cart._rail_audio._wheel==null and count("minecart_brake.ogg")==brake_count,"initial authoritative guest position snap has no sound")
	for i in 7:
		guest_cart.apply_network_state([20.+.3*(i+1),8.,true,0,1]);guest_cart._guest_tick(.06)
	check(guest_cart._rail_audio._wheel.playing,"actual received guest interpolation gives local wheel loop")
	guest_cart.apply_network_state([22.5,5.,true,0,1]);guest_cart._guest_tick(.06)
	check(count("minecart_brake.ogg")==brake_count+1,"actual received speed decrease gives one brake")
	for i in 12:guest_cart._guest_tick(.06)
	check(not guest_cart._rail_audio._wheel.playing and count("minecart_brake.ogg")==brake_count+1,"stale unchanged pose stops loop and emits no extra brake")
	guest_cart.apply_network_state([0.,0.,false,0,0]);guest_cart._guest_tick(.06)
	check(count("minecart_brake.ogg")==brake_count+1,"guest far snap to stop never emits false arrival")
	main.guest=false;main.playing=false
	for a in [cart,guest_cart,original]:a.queue_free()
	await settle(2);main.playing=true
	# Global practical limit from four supposed real rolling sources at
	# the same local camera: each owns only a single reusable loop.
	var helpers=[]
	ear.global_position=Vector3(0,3,0)
	for i in 4:
		var h=Audio.new();h.configure_cart();add_child(h);h.position=Vector3(i+1.,2.,0.);helpers.append(h)
	for j in 3:
		for h in helpers:h.cart_step(.06,5.,true,.3)
	var voices=0
	for h in helpers:voices+=int(is_instance_valid(h._wheel) and h._wheel.playing)
	check(voices==3,"maximum three nearest rolling loops across device")
	for h in helpers:h.queue_free()
	await settle(2)
	# Actual bridge build, physical colliders and native actor support.
	var bridge=Bridge.new().build(Vector3(0.,3.,30.),Vector3(12.,3.,30.),.5)
	add_child(bridge);bridge.set_physics_process(false)
	ear.global_position=Vector3(5.,4.,32.)
	bridge._physics_process(.15)
	var walker=make_actor(bridge.to_global(bridge.point(.5))+Vector3.UP*.4)
	await settle(24)
	check(walker.is_on_floor() and bridge._deck_support(walker,false),"native grounded feet supported by real bridge collider")
	walker.puppet=true
	check(not bridge._deck_support(walker,false),"host puppet cannot masquerade as real load even with stale floor flag")
	walker.puppet=false
	var before=creaks();bridge._physics_process(.15)
	check(creaks()==before+1,"first actual weighted deck load produces one local creak")
	for i in 25:bridge._physics_process(.15)
	check(creaks()==before+1,"stationary supported load is not a repetitious per-step creak")
	# Load deflection follows movement of physical body on actual floor.
	walker.moving=Vector3(1.8,0.,0.)
	for i in 150:
		await get_tree().physics_frame
		if i%7==0:bridge._physics_process(.15)
	walker.moving=Vector3.ZERO
	check(creaks()==before+2,"moving real weight produces just one additional sparse creak at interval")
	var after=creaks()
	# Unrelated surface directly above the deck: no false audio support.
	var slab=StaticBody3D.new();add_child(slab);slab.position=bridge.point(.3)+Vector3.UP*.26
	var shape=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(2.,.15,1.4);shape.shape=box;slab.add_child(shape)
	walker.position=slab.position+Vector3.UP*.11;walker.velocity=Vector3.ZERO
	await settle(15)
	check(walker.is_on_floor() and not bridge._deck_support(walker,false),"other nearby floor is not the bridge's actual deck")
	bridge._physics_process(.15)
	check(creaks()==after,"non-bridge support cannot creak")
	# Guest visual foot pose must still land on actual native bridge floor.
	var proxy=make_actor(bridge.point(.75)+Vector3.UP*.01)
	proxy.set_physics_process(false);proxy.puppet=true;proxy.velocity=Vector3.ZERO
	await settle(2)
	check(not bridge._deck_support(proxy,false) and bridge._deck_support(proxy,true),"guest grounded visual foot needs real support and host cannot treat puppet as load")
	proxy.position.y+=.5
	check(not bridge._deck_support(proxy,true),"airborne guest pose cannot creak")
	main.in_cutscene=true
	bridge._physics_process(.15)
	check(creaks()==after,"cutscene gate no private bridge audio")
	main.in_cutscene=false
	var quiet=true
	for evt in Sfx.events:quiet=quiet and evt[2]<0. and evt[3]>0. and evt[4]=="SFX" and evt[5]<=Audio.CART_REACH
	check(quiet,"all one-shot transport cues quiet spatial positive pitch")
	for p in Sfx.pool:p.stop();p.stream=null
	for child in get_children():child.queue_free()
	await get_tree().create_timer(.6,true).timeout
	await get_tree().process_frame
	print("TRANSPORT_FOLEY %d/%d"%[total-failed,total]);get_tree().quit(int(failed!=0))
'''
def main():
    ap=argparse.ArgumentParser();ap.add_argument("--root",type=Path,default=Path(__file__).resolve().parents[2]);ap.add_argument("--candidate",type=Path);ap.add_argument("--audio",type=Path)
    a=ap.parse_args();base=a.root/"scripts";cand=(a.candidate or a.root)/"scripts"
    old=(base/"jade_shuttle_cart.gd").read_text();new=(cand/"jade_shuttle_cart.gd").read_text()
    for name in ["_speed_target","express_profile","_depart","_occupants","_pose","_station_enter","_station_exit","network_state","apply_network_state"]:
        assert method(old,name)==method(new,name),name
    abr=(base/"props/rope_bridge.gd").read_text();bbr=(cand/"props/rope_bridge.gd").read_text()
    assert method(abr,"_process")==method(bbr,"_process").split("\n## Sound reads",1)[0].rstrip()
    assert method(abr,"point")==method(bbr,"point")
    assert method(abr,"slope")==method(bbr,"slope")
    assert "hit.collider==body" in bbr and "is_on_floor()" in method(bbr,"_deck_support")
    assert "absf(target-last)>catch_up" in method(new,"_guest_tick")
    print("SOURCE 14/14 exact original route/pose/control/network/bridge visual intact, continuous guest and deck support gates")
    audio=a.audio or a.root/"assets/sfx/ambient"
    with tempfile.TemporaryDirectory(prefix="transport-foley-") as d:
        p=Path(d);sc=p/"scripts";(sc/"ambient").mkdir(parents=True);(sc/"props").mkdir();(sc/"story").mkdir()
        for file in ["jade_shuttle_cart.gd","props/rope_bridge.gd","ambient/rail_bridge_foley.gd"]:shutil.copy2(cand/file,sc/file)
        shutil.copy2(base/"jade_wheel_contact.gd",sc/"jade_wheel_contact.gd")
        (sc/"jade_worksite_finishes.gd").write_text("extends RefCounted\nstatic func wood(_m,_t):pass\nstatic func rail(_m):pass\n")
        (sc/"story/voice_scene_gate.gd").write_text("extends RefCounted\n"+method((base/"story/voice_scene_gate.gd").read_text(),"cinematic",True)+"\n")
        (p/"baseline_cart.gd").write_text(old);(p/"pet.gd").write_text(PET);(p/"mats.gd").write_text(MATS)
        (p/"sfx.gd").write_text(SFX+"\n"+method((base/"sfx.gd").read_text(),"play_stream").replace("func play_stream(","func _native_play_stream(",1)+"\n")
        dest=p/"assets/sfx/ambient";dest.mkdir(parents=True)
        for f in FILES:shutil.copy2(audio/f,dest/f)
        (p/"test.gd").write_text(DRIVER)
        (p/"test.tscn").write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://test.gd" id="1"]\n[node name="Test" type="Node3D"]\nscript=ExtResource("1")\n')
        (p/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Transport foley scope"\nrun/main_scene="res://test.tscn"\n[autoload]\nSfx="*res://sfx.gd"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\n')
        env=dict(os.environ,XDG_DATA_HOME=str(p/"data"),XDG_CONFIG_HOME=str(p/"config"),XDG_CACHE_HOME=str(p/"cache"))
        for sub in ["data","config","cache"]:(p/sub).mkdir()
        for cmd in [["godot","--headless","--path",d,"--editor","--import","--quit"],["godot","--headless","--path",d]]:
            proc=subprocess.run(cmd,env=env,capture_output=True,text=True,timeout=50)
            print(proc.stdout,end="");print(proc.stderr,end="")
            if proc.returncode or "SCRIPT ERROR" in proc.stdout+proc.stderr:raise SystemExit(1)
if __name__=="__main__":main()
