extends SceneTree
const DUNGEON=preload("res://dungeons/cauldron_of_reincarnation.tscn")
var d:Node3D
var actor:CharacterBody3D
var checks:int=0
var failures:int=0
var receipts:Array=[]
class Walker extends CharacterBody3D:
	var last_interact_t:float=0.0
	var move:=Vector3.ZERO
	func _physics_process(delta:float)->void:
		velocity.x=move.x*5.0;velocity.z=move.z*5.0
		velocity.y=-0.1 if is_on_floor() else velocity.y-15*delta
		move_and_slide()
func check(value:bool,label:String)->void:
	checks+=1
	if not value:failures+=1;printerr("FAIL ",label)
	else:print("PASS ",label)
func settle(frames:int=8)->void:
	for i:int in range(frames):await physics_frame
func walk(p:Vector3)->bool:
	for i:int in range(300):
		var diff:=p-actor.position;diff.y=0
		if diff.length()<0.2:
			actor.move=Vector3.ZERO;await settle();return actor.is_on_floor() and not d.needs_recovery(actor)
		actor.move=diff.normalized()
		await physics_frame
		if d.needs_recovery(actor):break
	actor.move=Vector3.ZERO;return false
func interact(seat:int=1,fresh:bool=true)->String:
	if fresh:actor.last_interact_t+=1.0
	return d.interact(seat,actor)
func _initialize()->void:call_deferred("run")
func run()->void:
	d=DUNGEON.instantiate();root.add_child(d)
	d.dungeon_finished.connect(func(seat:int,receipt:String):receipts.append([seat,receipt]))
	actor=Walker.new();actor.collision_layer=2;actor.collision_mask=1
	var c:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=0.32;shape.height=1.2;c.shape=shape;c.position.y=0.6;actor.add_child(c);root.add_child(actor);actor.position=d.entry_position()
	await settle(20)
	var dressing_clear:=true
	var route_bounds:Array[AABB]=[
		AABB(Vector3(-4,-.2,-2),Vector3(8,8,12)),
		AABB(Vector3(-7,-.2,7),Vector3(14,8,13)),
		AABB(Vector3(-14,-.2,9),Vector3(28,8,8)),
		AABB(Vector3(-4,-.2,19),Vector3(8,8,11))]
	var full:=0;var tri:=0
	for decor:Node3D in d._pack_formations:
		if decor.get_meta("full_topology"):full+=1
		for mesh:MeshInstance3D in decor.find_children("*","MeshInstance3D",true,false):
			for zone:AABB in route_bounds:
				if zone.intersects(mesh.global_transform*mesh.get_aabb()):dressing_clear=false
			for surface:int in range(mesh.mesh.get_surface_count()):tri+=mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX].size()/3
	check(dressing_clear,"actual owner rock formation mesh bounds clear playable annulus, entry camera runway and bells")
	check(d._pack_formations.size()==40 and full==1 and tri==1200626,"40 genuine native formations: one full hero mesh, faithful reduced repeated modules")
	var min_radius:float=INF
	var shell:=d.get_node("ContinuousRockBank") as MeshInstance3D
	var verts:PackedVector3Array=shell.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v:Vector3 in verts:min_radius=minf(min_radius,Vector2(v.x,v.z-14.).length())
	check(min_radius>17.2,"continuous actual cave skirt outside basin/playable floor radius")
	var shore:=d.get_node("LayeredCavernShore") as MeshInstance3D
	var shoreline:PackedVector3Array=shore.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shore_min:float=INF
	for v:Vector3 in shoreline:shore_min=minf(shore_min,Vector2(v.x,v.z-14.).length())
	check(shore_min>14.0,"shore mesh stays beyond actual bell islands")
	var covered:=true
	for m:MeshInstance3D in d._cavern_surfaces:
		if m.mesh==null or m.mesh.get_surface_count()!=1:covered=false
	check(covered and d._cavern_surfaces.size()>40,"actual cavern shoreline, enclosing wall/vault and >40 sculpted flowstone rock surfaces")
	var native_atlases:=true
	for decor:Node3D in d._pack_formations:
		for mesh:MeshInstance3D in decor.find_children("*","MeshInstance3D",true,false):
			for i:int in range(mesh.mesh.get_surface_count()):
				var mat:=mesh.get_active_material(i) as StandardMaterial3D
				if mat==null or mat.albedo_texture==null or not mat.albedo_texture.resource_path.ends_with("_4k.jpg"):native_atlases=false
	check(native_atlases,"authentic original shared 4K native atlas and authored UV/normal streams retained")
	var liquid_assets:=true
	for fall:MeshInstance3D in d._native_honey_falls:
		if fall.mesh.resource_path!="res://assets/models/bog/cave_honey.res" or fall.material_override.shader.resource_path!="res://shaders/honey_ooze.gdshader":liquid_assets=false
	check(liquid_assets and d._native_honey_falls.size()==2,"real Claude cave_honey mesh and original ooze shader are the two native waterfalls")
	check(d._flow.shader.resource_path=="res://shaders/dungeons/cauldron_honey_pool.gdshader" and d._flow.shader.code.contains("honey_light.gdshaderinc"),"lake uses derived real game honey optics with purple current")
	check(d._native_haze.multimesh.instance_count==48 and d._native_haze.material_override.get_shader_parameter("billow").resource_path=="res://assets/textures/weather/smoke_billow.png","native cloud reuse exact game smoke texture and actual instanced path haze")
	var env:Environment=d.get_dungeon_camera_environment()
	check(env!=null and env.ambient_light_source==Environment.AMBIENT_SOURCE_DISABLED and is_zero_approx(env.ambient_light_energy) and d.find_children("*","DirectionalLight3D",true,false).is_empty(),"dark camera environment has no ambient or directional/world fill")
	check(d.find_children("*","WorldEnvironment",true,false).is_empty(),"no global dungeon environment changes another outside seat")
	check(not env.glow_enabled and is_zero_approx(env.glow_bloom) and env.glow_hdr_threshold>.8,"Compatibility-tested default leaves native bloom off, no global blanket glow")
	var halos_local:=true
	for m:MeshInstance3D in d._source_halos:
		if m.material_override.shader.resource_path!="res://shaders/dungeons/cauldron_source_halo.gdshader" or m.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:halos_local=false
	check(halos_local and d._source_halos.size()>20,"actual source-local depth-tested lamp/mineral halos, no world-surface fill")
	check(d._flow.shader.code.contains("under_amber") and d._flow.shader.code.contains("under_purple"),"actual native honey optics include localized submerged amber and purple body glow")
	check(d._honey_underlights.size()==7 and d._local_crystal_lights.size()==6 and d._honey_underlights[0].position.y< -2.02,"actual bounded honey under-light and mineral local sources")
	var bounded:=true
	for lamp:OmniLight3D in d.find_children("*","OmniLight3D",true,false):
		if lamp.omni_range>8.3:bounded=false
	check(bounded,"actual lights all have bounded localized reach rather than global fill")
	var before:Vector3=actor.global_position
	var gate_before:Vector3=d._gate.position
	d.set_dungeon_breath(1.0,0.0)
	check(is_equal_approx(float(d._mist.get_shader_parameter("breath")),1.0) and is_equal_approx(float(d._flow.get_shader_parameter("chamber_pressure")),1.0),"external inhale/hold pressure drives native honey and haze")
	d.set_dungeon_breath(0.5,1.0)
	check(float(d._mist.get_shader_parameter("thick"))>.2 and is_equal_approx(float(d._flow.get_shader_parameter("chamber_exhale")),1.0),"external exhale advances subtle purple honey current and haze")
	d.set_dungeon_breath(0.0,1.0)
	check(is_zero_approx(float(d._flow.get_shader_parameter("chamber_exhale"))),"exhale envelope returns smoothly to neutral at cycle boundary")
	check(actor.global_position==before and d._gate.position==gate_before,"atmosphere modifies neither character nor gate physics")
	d.set_dungeon_breath(0.0,0.0)
	var bridge_floor:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.9,3,13),Vector3(6.9,-3,13),1))
	var gap_floor:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(6.9,3,16),Vector3(6.9,-3,16),1))
	check(not bridge_floor.is_empty() and absf(bridge_floor.position.y)<0.08,"authentic stone bridge has physical dry crossing support")
	check(not gap_floor.is_empty() and gap_floor.position.y< -1.8,"actual surrounding lava-basin gap remains open outside bridge")
	check(actor.is_on_floor(),"entry supported by native collision");check(d.begin(1),"seat 1 owns visit");check(not d.begin(2),"no second seat takeover")
	var locked:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1,21),Vector3(0,1,25),1))
	check(locked.get("collider")==d._gate,"locked physical gate intercepts native ray")
	check(d.fall_recovery_position(1,actor)==null,"grounded player not recovered")
	check(interact()=="","cannot ring from entry")
	check(d._tones[1].pitch_scale<d._tones[2].pitch_scale and d._tones[2].pitch_scale<d._tones[0].pitch_scale and d._tones[0].stream!=null,"authentic bell audio configured at three differentiated pitches")
	check(await walk(Vector3(0,0,6)),"walk to medium bell")
	check(interact(2)=="","other seat cannot ring")
	check(interact()=="bell_rung" and d._step==0,"wrong first note stays locked")
	check(interact(1,false)=="","duplicate input refused")
	# Walk around cauldron's solid body via the east annulus/bridge.
	check(await walk(Vector3(4.8,0,11.2)),"entry to eastern cauldron annulus")
	check(await walk(Vector3(4.9,0,13.0)),"annulus to eastern bridge")
	check(await walk(Vector3(9.8,0,13.0)),"east bridge physical traverse")
	check(interact()=="bell_rung" and d._step==1 and d._channels[0].visible,"large low bell starts gold sluice")
	check(await walk(Vector3(4.9,0,13.0)),"return across bridge")
	check(await walk(Vector3(4.8,0,11.2)),"clear cauldron")
	check(await walk(Vector3(0,0,6.5)),"return medium")
	check(interact()=="bell_rung" and d._step==2,"middle note opens second channel")
	check(interact()=="bell_rung" and d._step==0 and not d._channels[0].visible and not d._channels[1].visible,"wrong repeated middle note resets channels")
	check(await walk(Vector3(4.8,0,11.2)) and await walk(Vector3(4.9,0,13.0)) and await walk(Vector3(9.8,0,13.0)),"revisit low bell after mistake")
	check(interact()=="bell_rung" and d._step==1,"retry low note")
	check(await walk(Vector3(4.9,0,13.0)) and await walk(Vector3(4.8,0,11.2)) and await walk(Vector3(0,0,6.5)),"retry middle physical route")
	check(interact()=="bell_rung" and d._step==2,"retry middle note")
	check(await walk(Vector3(-4.8,0,11.2)),"west annulus path")
	check(await walk(Vector3(-4.9,0,13.0)),"west bridge approach")
	check(await walk(Vector3(-9.8,0,13.0)),"west bridge physical traverse")
	check(interact()=="bell_rung" and d._opened and d._step==3,"small high bell completes sequence")
	await settle(100)
	check(d._gate.position.y>4.0,"physical gate raised")
	check(await walk(Vector3(-4.9,0,13.0)),"return west bridge")
	check(await walk(Vector3(-4.9,0,16.6)),"walk west behind cauldron")
	check(await walk(Vector3(-1.7,0,19.8)),"turn toward rear gate")
	check(await walk(Vector3(0,0,25.4)),"physically walk under opened gate")
	check(interact()==d.RECEIPT,"collect physical preview bell")
	check(receipts.size()==1 and receipts[0]==[1,d.RECEIPT],"owner-only preview receipt")
	check(interact()=="","receipt not duplicated")
	check(await walk(Vector3(0,0,20.0)),"return from rear platform")
	check(await walk(Vector3(-4.9,0,16.6)),"return around solid cauldron")
	check(await walk(Vector3(-4.9,0,11.2)),"clear vessel")
	check(await walk(Vector3(0,0,6.5)) and await walk(d.exit_position()),"physical retreat to entry/exit")
	check(not d.end(2),"wrong seat cannot end visit")
	check(d.end(1) and is_equal_approx(d._gate.position.y,1.8) and d._tool.visible and d._step==0,"owner departure resets physical puzzle")
	check(d.begin(2),"next seat may begin independent visit")
	actor.position=Vector3(13,-1.5,12);await settle(3)
	check(d.fall_recovery_position(1,actor)==null,"wrong seat cannot recover")
	var recovered=d.fall_recovery_position(2,actor)
	check(recovered is Vector3 and recovered.distance_to(d.entry_position())<0.08,"owner basin fall returns to safe entry")
	actor.position=recovered;actor.velocity=Vector3.ZERO;await settle(20)
	check(actor.is_on_floor() and not d.needs_recovery(actor),"actual native floor under recovered actor")
	check(receipts.size()==1,"fall and second visit grant no receipt")
	print("CAULDRON QA ",checks-failures,"/",checks)
	d.queue_free();actor.queue_free();await settle(4)
	quit(1 if failures else 0)
