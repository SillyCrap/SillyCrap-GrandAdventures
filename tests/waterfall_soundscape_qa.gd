extends SceneTree
const FALL=preload("res://scripts/ambient/waterfall_soundscape.gd")
const LIQUID=preload("res://scripts/ambient/liquid_soundscape.gd")
const LONG=preload("res://scripts/land/long_fall.gd")
class Body:
	extends Node3D
	var bubble_visit:=false
	var roster_dormant:=false
class Rig:
	extends Node3D
	var cam:Camera3D
class Host:
	extends Node3D
	var players:Array=[]
	var level:Node3D
	var playing:=true
	var in_cutscene:=false
	var blocked:=false
	var dungeon:=false
	func is_playing()->bool:return playing
	func menu_for(_slot:int):return self if blocked else null
	func dungeon_has_visit(_slot:int)->bool:return dungeon
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;push_error(label)
func seat(host:Host,remote:bool,slot:int)->Dictionary:
	var vp:=SubViewport.new();host.add_child(vp);vp.audio_listener_enable_3d=not remote
	var cam:=Rig.new();vp.add_child(cam)
	cam.cam=Camera3D.new();cam.add_child(cam.cam);cam.cam.current=true
	var pet:=Body.new();host.add_child(pet)
	return {"remote":remote,"leaving":false,"slot":slot,"pet":pet,"cam":cam,"vp":vp}
func _run()->void:
	var host:=Host.new();root.add_child(host)
	host.level=Node3D.new();host.add_child(host.level)
	var remote:=seat(host,true,1)
	var local:=seat(host,false,2);host.players=[remote,local]
	var liquid:=LIQUID.new().setup(host);host.add_child(liquid);liquid.set_physics_process(false)
	var audio:=FALL.new().setup(liquid);host.add_child(audio);audio.set_physics_process(false)
	var lip:=Vector3(20,20,3);var wide:=7.0;var drop:=12.0
	var long:=LONG.make(lip,lip.y-drop,Vector2.RIGHT,wide)
	var marker:=long.get_node_or_null("WaterfallImpactSound") as Node3D
	check(is_instance_valid(marker) and not marker.is_inside_tree(),"actual detached tall fall marks physical impact without audio node")
	host.level.add_child(long)
	var expected:=lip+Vector3(LONG.leap(drop),-drop+.2,0)
	check(marker.global_position.distance_to(expected)<.001,"actual falling sheet catch coordinates after world transform")
	check(float(marker.get_meta("width"))==wide and float(marker.get_meta("drop"))==drop,"actual source width/drop captured")
	var short:=LONG.make(Vector3(40,4,40),0.,Vector2.RIGHT,2.)
	host.level.add_child(short)
	check(short.get_node_or_null("WaterfallImpactSound")==null,"small rapid does not acquire a loud crash marker")
	var dup:=FALL.mark(host.level,expected+Vector3.RIGHT*.8,7,15)
	var second:=FALL.mark(host.level,expected+Vector3.RIGHT*35.0,10,30)
	var far:=FALL.mark(host.level,expected+Vector3.RIGHT*200.,8,25)
	var strongest:=FALL.profile(10.,30.)
	var smallest:=FALL.profile(2.,8.)
	check(strongest.x>smallest.x and strongest.y>smallest.y and strongest.z>smallest.z and strongest.x<=-5.0,"big waterfall has stronger capped close profile and gradual wider tail")
	local.cam.cam.global_position=expected+Vector3(0,1,0)
	await physics_frame
	check(liquid.listener()==local.cam.cam,"same production local listener as liquid soundscape, not remote")
	var desired:Dictionary=audio.wanted(local.cam.cam.global_position)
	check(desired.size()==2 and desired.has(marker.get_instance_id()) and desired.has(second.get_instance_id()) and not desired.has(dup.get_instance_id()),"two genuine plunge leases; overlapping marker deduped and far source silent")
	audio._physics_process(.4)
	check(audio.leases.size()==2 and audio.get_child_count()==2,"bounded native waterfall players, only two")
	var row:Dictionary=audio.leases[marker.get_instance_id()]
	var p:AudioStreamPlayer3D=row.player
	var path:=FALL.CRASH if ResourceLoader.exists(FALL.CRASH) else FALL.LEGACY
	var expected_clip:=load(path) as AudioStream
	check(p.playing and p.stream is AudioStreamOggVorbis and p.stream.loop and is_equal_approx(p.stream.get_length(),expected_clip.get_length()),"native positional crash OGG loop via "+("new authentic asset" if path==FALL.CRASH else "old exact clip fallback"))
	check(p.global_position==expected and p.unit_size==row.profile.y and p.max_distance==row.profile.z and p.bus==&"Ambience","actual waterfall toe/range/bus, not camera-locked")
	check(p.doppler_tracking==AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED,"stationary plunge source has no fake movement pitch")
	var close_gain:float=row.target
	audio._target(row,expected+Vector3(0,0,-35))
	check(row.target<close_gain and row.target>=-30.0,"explicit distance tail further softens native inverse-distance mix")
	var wall:=StaticBody3D.new();host.level.add_child(wall)
	wall.position=expected+Vector3(0,1,-3)
	var col:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=Vector3(8,5,.5);col.shape=shape;wall.add_child(col)
	await physics_frame;await physics_frame
	audio._target(row,expected+Vector3(0,1,-6))
	check(row.cutoff==2600.0 and row.target<close_gain-6.0,"real static wall muffles nearby roar")
	var fake_water:=Node3D.new();host.level.add_child(fake_water)
	var alternate:=expected+Vector3(0,0,25)
	var fake_honey:=Node3D.new();host.level.add_child(fake_honey)
	liquid.anchors={fake_water.get_instance_id():{"node":weakref(fake_water),"kind":"mountain","points":[expected,alternate]},fake_honey.get_instance_id():{"node":weakref(fake_honey),"kind":"honey","points":[expected]}}
	var wet:Dictionary=liquid.wanted(local.cam.cam.global_position)
	check(wet.has(fake_water.get_instance_id()) and wet[fake_water.get_instance_id()].at==alternate,"coincident generic river source suppressed, separate flowing water kept")
	check(wet.has(fake_honey.get_instance_id()) and wet[fake_honey.get_instance_id()].at==expected,"honey deliberately not reclassified as water crash")
	host.in_cutscene=true
	audio._physics_process(.01)
	check(audio.leases.is_empty() and not p.playing,"scene gate immediately silences waterfall voice")
	await process_frame
	check(audio.get_child_count()==0,"no leaked retired roar nodes")
	host.in_cutscene=false;host.dungeon=true
	audio._physics_process(.4)
	check(audio.leases.is_empty(),"actual dungeon visit excludes ordinary-world waterfall")
	host.dungeon=false;local.pet.bubble_visit=true
	audio._physics_process(.4)
	check(audio.leases.is_empty(),"Bubble World isolated")
	local.pet.bubble_visit=false;local.pet.set_meta("niu_mirror_review",true)
	audio._physics_process(.4)
	check(audio.leases.is_empty(),"real alternate-realm actor metadata isolates waterfall")
	local.pet.remove_meta("niu_mirror_review")
	audio._physics_process(.4)
	check(not audio.leases.is_empty(),"ordinary world resumes after private return")
	var primary:=seat(host,false,3);host.players=[primary,remote,local]
	primary.cam.cam.global_position=expected+Vector3(300,10,0)
	audio._clear();audio._physics_process(.4)
	check(audio.leases.has(marker.get_instance_id()) and audio.leases.size()<=2,"P2-near real waterfall wakes even with P1 listener distant")
	primary.cam.cam.global_position=local.cam.cam.global_position
	audio._physics_process(.4)
	check(audio.leases.size()<=2,"overlapping local listeners preserve device-wide two waterfall cap")
	host.players=[remote,local]
	marker.queue_free()
	audio._physics_process(.01)
	check(not audio.leases.has(marker.get_instance_id()),"retired source drops immediately, no persistent voice")
	host.queue_free()
	await process_frame;await create_timer(.2).timeout
	print("WATERFALL_SOUNDSCAPE_NATIVE ",checks-failures,"/",checks)
	quit(failures)
