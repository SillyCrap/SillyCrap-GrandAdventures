extends SceneTree
const BREAK=preload("res://scripts/ambient/material_break_audio.gd")
const BALLOON=preload("res://scripts/visual/keepie_uppie.gd")
const BITS=preload("res://scripts/effects/bits.gd")
const POT=preload("res://scripts/props/smashable.gd")
class Actor:
	extends Node3D
	var controlled:=true
	var puppet:=false
class Host:
	extends Node3D
	var players:Array=[]
	var guest:=false
	var in_cutscene:=false
	var playing:=true
	var blocked:=false
	func is_playing()->bool:return playing
	func menu_for(_slot:int):return self if blocked else null
class MissingAudio:
	extends Node
	var calls:Array=[]
	func play_contact(_n:String,_at:Vector3,_db:float,_pitch:float)->bool:return false
	func play(n:String,at:Vector3,db:float,pitch:float,bass:float)->void:calls.append([n,at,db,pitch,bass])
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;push_error(label)
func count(sfx:Node,key:String)->int:return sfx.played.count(key)
func _run()->void:
	var world:=Node3D.new()
	root.add_child(world)
	var sfx:=root.get_node("Sfx")
	var pos:=Vector3(2,1,3)
	var before:int=sfx.next
	var bits:=BITS.of(world)
	check(not bits.is_inside_tree(),"first burst precedes deferred Bits parenting")
	bits.burst(pos,"glass",Color.WHITE,3,Vector3.UP,Vector3.ONE*.05,1.6,true)
	check(count(sfx,"contact_glass")==1 and bits.bits.size()==3,"real glass chips play one quiet initial clink")
	var voice:AudioStreamPlayer3D=sfx.pool[before]
	check(voice.playing and voice.global_position==pos and voice.max_distance==16 and voice.volume_db==-13.0,"material chip physical location/near gain")
	await process_frame
	bits.burst(pos,"glass",Color.WHITE,7)
	check(count(sfx,"contact_glass_break")==1 and count(sfx,"contact_glass")==1,"full glass burst uses distinct break, not second clink")
	bits.burst(pos,"clay",Color.WHITE,6)
	check(count(sfx,"contact_ceramic_break")==1,"native clay burst uses ceramic fracture")
	bits.burst(pos,"ice",Color.WHITE,4)
	check(count(sfx,"ice_shatter")==1,"genuine ice stays original")
	bits.burst(pos,"leaf",Color.WHITE,3)
	check(count(sfx,"contact_ceramic_break")==1,"other decorative fragments do not acquire fake fracture cue")
	var fallback:=MissingAudio.new();world.add_child(fallback)
	BREAK.play(fallback,pos,"clay",-2.0,.75,.25)
	check(fallback.calls==[["ice_shatter",pos,-2.0,.75,.25]],"exact original material fallback and impact amount")
	var clay:=POT.new().build(Vector3(0,0,0),"pot")
	world.add_child(clay)
	var porcelain:=POT.new().build(Vector3(1,0,0),"vase")
	world.add_child(porcelain)
	check(clay.smash() and porcelain.smash(),"actual clay pot and porcelain vase fracture")
	check(count(sfx,"contact_ceramic_break")==3,"both real fractures select material sample exactly once")
	check(not clay.smash() and not porcelain.smash() and count(sfx,"contact_ceramic_break")==3,"already broken props cannot replay cues")
	var host:=Host.new()
	world.add_child(host)
	var kid_scene:=BALLOON.new().configure(host)
	host.add_child(kid_scene)
	kid_scene.set_process(false)
	var pet:=Actor.new()
	host.add_child(pet)
	pet.position=BALLOON.CENTER
	host.players=[{"slot":1,"remote":false,"leaving":false,"pet":pet}]
	check(BALLOON.tap_crossed(.2,.25)==-1 and BALLOON.tap_crossed(1.8,.08)==1,"only actual authored hand beat crossing")
	check(BALLOON.tap_crossed(BALLOON.LOOP-.03,.06)==0,"wrap around scenic loop returns to real hand zero")
	check(BALLOON.tap_crossed(.5,2.0)==-1,"stalled frame never catches up taps")
	check(not kid_scene._tap(0),"sleeping scene has no cue")
	kid_scene._balloon=Node3D.new();kid_scene.add_child(kid_scene._balloon)
	kid_scene._scan=1.0
	kid_scene._elapsed=BALLOON.BEAT-.04
	before=sfx.next
	kid_scene._process(.08)
	check(count(sfx,"contact_keepy_uppie")==1,"actual animated hand transfer emits one recorded/constructed latex tap")
	voice=sfx.pool[before]
	check(voice.playing and voice.global_position==BALLOON.HANDS[1] and voice.volume_db==-16.0,"balloon cue spatially at scripted hand, low gain")
	kid_scene._process(.08)
	check(count(sfx,"contact_keepy_uppie")==1,"between hand transfers stays silent")
	host.in_cutscene=true
	kid_scene._elapsed=2.0*BALLOON.BEAT-.04;kid_scene._process(.08)
	check(count(sfx,"contact_keepy_uppie")==1,"cinematic hand transfer silent")
	host.in_cutscene=false;host.blocked=true
	kid_scene._elapsed=3.0*BALLOON.BEAT-.04;kid_scene._process(.08)
	check(count(sfx,"contact_keepy_uppie")==1,"menu hand transfer silent")
	host.blocked=false;pet.position=Vector3(1000,0,1000)
	kid_scene._elapsed=BALLOON.LOOP-.04;kid_scene._process(.08)
	check(count(sfx,"contact_keepy_uppie")==1,"unobserved scenic hand transfer silent")
	pet.position=BALLOON.CENTER;host.guest=true
	check(not kid_scene._tap(0),"existing guest scenery policy retained")
	for p in sfx.pool:p.stop();p.stream=null
	sfx.contact_streams.clear()
	bits.queue_free()
	world.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("MATERIAL_BALLOON_AUDIO_NATIVE ",checks-failures,"/",checks)
	quit(failures)
