extends SceneTree
## Real ordinary Npc import, actual Story authoritative projection and
## local visual lifetime with two same-model instances (no shared mutation).
var good:=0
var bad:=0
var FX
class Board:
	extends Node3D
	var guest:=false
	var net
	var folk
	var level
	var story
	func is_playing():return true
	func bear_beaten():pass
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->void:
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func world(guest:=false)->Board:
	var b:=Board.new();b.guest=guest;root.add_child(b)
	var stub:=GDScript.new()
	stub.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
"""
	assert(stub.reload()==OK)
	b.folk=stub.new().setup(b);b.add_child(b.folk);b.folk.set_process(false)
	# Exact real normal story actor and same-source sentinel. No alternate
	# Tarot/Belton material path should ever be touched.
	var bear=b.folk._add({"name":"The Bear","role":"bear","model":"bear","height":3.,"at":Vector3(0,0,0),"voice":"bear","state":"sleep","vary":false})
	var other=b.folk._add({"name":"Sentinel Bear","role":"bear","model":"bear","height":3.,"at":Vector3(8,0,0),"voice":"bear","state":"sleep","vary":false})
	var bull=b.folk._add({"name":"Belton","role":"belton","model":"belton","height":1.55,"at":Vector3(10,0,0),"voice":"bull","vary":false})
	for n in [bear,other,bull]:n.set_physics_process(false)
	b.story=load("res://scripts/story.gd").new().setup(b);b.add_child(b.story);b.story.bear=bear
	b.story.set_process(false);b.story.set_physics_process(false);b.story._guest_bear_initialized=true
	return b
func mesh(n)->MeshInstance3D:
	for m in n.model.find_children("*","MeshInstance3D",true,false):
		if m.mesh and m.mesh.get_surface_count()>0:return m as MeshInstance3D
	return null
func camera(at:Vector3)->Camera3D:
	var c:=Camera3D.new();c.position=at;c.add_to_group("player_cam");root.add_child(c);c.make_current();return c
func run():
	FX=load("res://scripts/visual/checkpoint_bear_corruption.gd")
	var host:=world()
	var c:=camera(Vector3(0,2,7))
	var s=host.story;var ctrl=s.checkpoint_bear
	var ids:Array=ctrl.required_ids();var total:int=ids.size()
	check(total>30,"real unique required kettle IDs from authored progression "+str(total))
	var b=host.folk.by_name["The Bear"];var sentinel=host.folk.by_name["Sentinel Bear"];var bull=host.folk.by_name["Belton"]
	var m:=mesh(b);var other:=mesh(sentinel);var bm:=mesh(bull)
	var original:Material=m.get_active_material(0);var original_override:Material=m.get_surface_override_material(0)
	var other_base:=other.get_active_material(0);var bull_base:=bm.get_active_material(0)
	var effect=s._bear_corruption
	s._process(.2)
	check(m.get_active_material(0)==original and effect._arcs.is_empty(),"zero wins no visual resource/arc allocation")
	var prior:=0.;var monotonic:=true
	for i in range(1,total+1):
		var stage:Dictionary=FX.visual_parameters(i,total)
		monotonic=monotonic and stage.emission>=prior and stage.arcs<=3 and stage.period>=1.39
		prior=stage.emission
	check(monotonic and FX.fraction(total-1,total)==1.,"monotonic bounded receipt stages match final fight denominator")
	ctrl.restore({"rewarded":[ids[0],ids[0],"invalid_fake"]})
	s._process(.2)
	var finish:=m.get_surface_override_material(0) as BaseMaterial3D
	check(FX.unique_wins(ctrl)==1 and effect._last_count==1 and finish!=null and finish!=original,"first genuine unique receipt creates one actor-local material")
	if finish==null:quit(1);return
	check(finish.emission_texture is Texture2D and finish.emission_enabled and finish.emission_operator==BaseMaterial3D.EMISSION_OP_MULTIPLY,"actual native eye/fur UV emission mask decoded with multiply operator")
	var original_base:=original as BaseMaterial3D
	check(finish.albedo_texture==original_base.albedo_texture and finish.normal_texture==original_base.normal_texture and finish.roughness_texture==original_base.roughness_texture,"original Bear PBR textures retained exactly")
	var img:Image=finish.emission_texture.get_image()
	var pink:=0;var green:=0
	for y in range(0,img.get_height(),2):
		for x in range(0,img.get_width(),2):
			var color:=img.get_pixel(x,y)
			pink+=int(color.r>.55 and color.g<.25)
			green+=int(color.g>.55 and color.r<.25)
	check(img.get_size()==Vector2i(1024,1024) and pink>0 and green>0,"authored actual texture contains strong distinct pink and green eye colors")
	var count:int=effect._arcs.size()
	check(count==3 and effect._mounts.all(func(n):return n is BoneAttachment3D and n.get_parent() is Skeleton3D) and effect._arcs.all(func(a):return a.mesh.get_surface_count()==1 and a.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF),"three low-geometry cached lightning arcs attach actual head/chest bones without shadow lights")
	var energy:=finish.emission_energy_multiplier
	check(energy>0. and energy<1.,"early win subtle emission "+str(energy))
	ctrl.restore({"rewarded":ids.slice(0,total/2)})
	s._process(.2)
	check(finish==m.get_active_material(0) and finish.emission_energy_multiplier>energy and effect._arcs.size()==count,"mid-stage brighter without remounting mesh/material")
	var middle:=finish.emission_energy_multiplier
	ctrl.restore({"rewarded":ids.slice(0,total-1)})
	s._process(.2)
	check(finish.emission_energy_multiplier>middle and is_equal_approx(finish.emission_energy_multiplier,2.7),"last encounter full escalated intensity")
	var phases:Dictionary={}
	for i in 30:
		s._process(.12)
		for j in effect._arcs.size():
			if effect._arcs[j].visible:phases[j]=true
	check(phases.size()==3,"late corruption pulses all three actual local lightning meshes over a bounded cycle")
	check(other.get_active_material(0)==other_base and bm.get_active_material(0)==bull_base and not original_base.emission_enabled and not FX.ordinary_bear(sentinel) and not FX.ordinary_bear(bull),"no shared Bear material change, sentinel and Belton remain vanilla")
	# Actual host Story uses its current real network snapshot: no new wire
	# state. Guest applies the same validated unique checkpoint receipts.
	var row:Array=s.network_bear_state();check(row.size()==8 and row[7].size()==total-1,"actual authoritative network projection contains only canonical earned receipt set")
	var guest:=world(true);var gs=guest.story
	check(gs.apply_network_bear_state(row) and not gs._authority(),"actual guest Story accepts validated existing host receipt projection")
	gs._process(.2)
	var gf:=mesh(guest.folk.by_name["The Bear"]).get_surface_override_material(0) as BaseMaterial3D
	check(gf!=null and gf!=finish and is_equal_approx(gf.emission_energy_multiplier,finish.emission_energy_multiplier),"guest same intensity independently leased from received receipts")
	gs._bear_corruption.clear();guest.queue_free();await process_frame
	# Dormant finale never repeats combat lightning.
	s.beaten=true;s._process(.2)
	check(finish.emission_energy_multiplier<.7 and effect._arcs.all(func(a):return not a.visible),"summit resolution leaves latent tint but shuts off all arcs")
	s.beaten=false
	# Locally distant views release material/props; return restores stage.
	c.global_position=Vector3(0,2,100)
	s._process(.2)
	check(effect._arcs.is_empty() and m.get_surface_override_material(0)==original_override,"distance releases local effect and restores original override")
	c.global_position=Vector3(0,2,7);s._process(.2)
	check(is_instance_valid(effect._finish) and is_equal_approx(effect._finish.emission_energy_multiplier,2.7),"local return rebuilds exact current receipt intensity")
	# Real streaming release/remount on the ordinary Npc (same saved receipts).
	b.stream_visual=true;b.state="idle";b.act_until=0.;b.release_visual()
	s._process(.2)
	check(not b.has_visual() and effect._arcs.is_empty(),"real NPC visual unload releases entire effect")
	b.ensure_visual();s._process(.2)
	check(b.has_visual() and effect._arcs.size()==3 and is_equal_approx(effect._finish.emission_energy_multiplier,2.7),"real NPC remount reapplies current receipt state")
	ctrl.restore({});s._process(.2)
	check(effect._arcs.is_empty() and not is_instance_valid(effect._finish) and not (mesh(b).get_active_material(0) as BaseMaterial3D).emission_enabled,"new adventure reset removes all corruption")
	ctrl.restore({"rewarded":[ids[0]]});s._process(.2)
	var live_mesh:=mesh(b)
	s.queue_free();await process_frame
	check(not (live_mesh.get_active_material(0) as BaseMaterial3D).emission_enabled and b.model.find_children("CheckpointCorruptionArc_*","BoneAttachment3D",true,false).is_empty(),"Story teardown restores live actor's original material and frees arc attachments")
	host.queue_free();c.queue_free();await process_frame
	print("BEAR_CORRUPTION_QA ",good,"/",good+bad);quit(int(bad>0))
