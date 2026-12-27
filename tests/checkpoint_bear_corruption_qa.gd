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
## Sample the native authentic mesh's actual UV triangle interiors, rather
## than guessing from atlas image coordinates or using a proxy model.
func limb_samples(source:MeshInstance3D,image:Image)->Array:
	var counts:=[0,0,0,0]
	var arrays:Array=source.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var indexes:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var weights:=[Vector3(.33,.33,.34),Vector3(.65,.175,.175),Vector3(.175,.65,.175),Vector3(.175,.175,.65)]
	for i in range(0,indexes.size(),3):
		var a:int=indexes[i];var b:int=indexes[i+1];var c:int=indexes[i+2]
		for w in weights:
			var pos:Vector3=verts[a]*w.x+verts[b]*w.y+verts[c]*w.z
			var uv:Vector2=uvs[a]*w.x+uvs[b]*w.y+uvs[c]*w.z
			var region:=-1
			if pos.y<.145 and pos.x<-.065:region=2
			elif pos.y<.145 and pos.x>.065:region=3
			elif pos.y>.48 and pos.y<.75 and pos.x<-.055 and pos.z>-.04:region=0
			elif pos.y>.53 and pos.y<.82 and pos.x>.085 and pos.z>-.04:region=1
			if region<0:continue
			var color:=image.get_pixel(clampi(int(uv.x*image.get_width()),0,image.get_width()-1),clampi(int(uv.y*image.get_height()),0,image.get_height()-1))
			var pink:=color.r>.14 and color.r>color.g*1.55
			var jade:=color.g>.14 and color.g>color.r*1.55
			if (region in [0,3] and pink) or (region in [1,2] and jade):counts[region]+=1
	return counts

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
	check(gf!=null and gf!=finish and is_equal_approx(gf.emission_energy_multiplier,finish.emission_energy_multiplier) and gs._bear_corruption._mask_stage==effect._mask_stage,"guest same intensity and staged limbs independently leased from received receipts")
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
	# The exact owner-approved early bitmap is not among the new files.
	var early_path:String=FX.MASK_PATHS[0]
	check(FileAccess.get_sha256(early_path)=="ab2c04d4b4b0ed12308c60bfc36d9296ee6f5ec6f8ceaa13a406a2c34c39725e","approved early mask exact source SHA-256 unchanged")
	var boundaries:=[0,9,20,31,41,50]
	var stage_order:=true
	var same_texture:=true
	var all_progress_profiles:=true
	var stable_material=effect._finish
	var previous_stage:=-1
	var previous_texture:Texture2D
	var previous_counts:Array=[0,0,0,0]
	var every_limb:=true
	var coverage_rows:Array=[]
	for wins in range(1,total+1):
		var earned:Array=ids.slice(0,wins);earned.append(ids[0]);earned.append("fake_kettle")
		ctrl.restore({"rewarded":earned});s._process(.2)
		var stage:=0
		for i in boundaries.size():
			if wins>=boundaries[i]:stage=i
		stage_order=stage_order and FX.emission_stage(wins,total)==stage and effect._mask_stage==stage and effect._finish==stable_material
		var profile:Vector2=ctrl.combat_profile()
		var f:float=FX.fraction(FX.unique_wins(ctrl),total)
		all_progress_profiles=all_progress_profiles and FX.unique_wins(ctrl)==wins and is_equal_approx(profile.x,lerpf(2.6,4.1,f)) and is_equal_approx(profile.y,lerpf(1.,1.32,f))
		var texture:Texture2D=effect._finish.emission_texture
		if stage==previous_stage:
			same_texture=same_texture and texture==previous_texture
		else:
			var coverage:Array=limb_samples(mesh(b),texture.get_image())
			coverage_rows.append(coverage)
			if stage>0:
				same_texture=same_texture and texture!=previous_texture
				for j in 4:every_limb=every_limb and coverage[j]>previous_counts[j]
			else:
				var raw:=Image.load_from_file(early_path)
				var used:=texture.get_image()
				raw.convert(Image.FORMAT_RGB8);used.convert(Image.FORMAT_RGB8)
				check(raw.get_data()==used.get_data(),"first eight win band uses exact original early UV bitmap")
			previous_counts=coverage
			previous_stage=stage
			previous_texture=texture
	print("NATIVE LIMB UV coverage samples [left glove, right glove, left paw, right paw] ",coverage_rows)
	check(stage_order and previous_stage==5,"all 56 real receipt counts enter exactly six requested ordered bands (9/20/31/41/50)")
	check(all_progress_profiles,"all stage counts agree with current actual controller combat speed/cadence")
	check(same_texture,"texture resource swapped only at a band boundary; same actor-local material throughout")
	check(every_limb and coverage_rows.size()==6,"actual UV coverage grows independently on both gloves/wrists and both paws/ankles in every band")
	ctrl.restore({});s._process(.2)
	check(effect._arcs.is_empty() and not is_instance_valid(effect._finish) and not (mesh(b).get_active_material(0) as BaseMaterial3D).emission_enabled,"new adventure reset removes all corruption")
	ctrl.restore({"rewarded":[ids[0]]});s._process(.2)
	var live_mesh:=mesh(b)
	s.queue_free();await process_frame
	check(not (live_mesh.get_active_material(0) as BaseMaterial3D).emission_enabled and b.model.find_children("CheckpointCorruptionArc_*","BoneAttachment3D",true,false).is_empty(),"Story teardown restores live actor's original material and frees arc attachments")
	host.queue_free();c.queue_free();await process_frame
	print("BEAR_CORRUPTION_QA ",good,"/",good+bad);quit(int(bad>0))
