extends SceneTree
class FixtureMain extends Node3D:
	var players:Array=[]
	var pets:Array=[]
	var folk:Node=null
	func all_pets()->Array:return pets
class Seat extends RefCounted:
	var pet:Node3D
	var cam:Camera3D
	var vp:SubViewport
var checks:=0
func _initialize():run.call_deferred()
func check(ok:bool, label:String):
	if not ok:
		printerr("FAIL ",label)
		quit(1)
		assert(ok,label)
	checks+=1
	print("PASS ",label)
func camera(parent:Node,at:Vector3,target:Vector3)->Camera3D:
	var c:=Camera3D.new()
	parent.add_child(c)
	c.global_position=at
	c.look_at(target,Vector3.UP)
	c.make_current()
	return c
func view(parent:Node,world:World3D,at:Vector3,target:Vector3)->SubViewport:
	var vp:=SubViewport.new()
	vp.world_3d=world
	vp.size=Vector2i(480,320)
	vp.use_occlusion_culling=true
	parent.add_child(vp)
	camera(vp,at,target)
	return vp
func seat(main:FixtureMain,at:Vector3,target:Vector3)->Seat:
	var p:=Seat.new()
	p.pet=Node3D.new()
	main.add_child(p.pet)
	p.pet.global_position=at
	main.pets.append(p.pet)
	p.cam=camera(main,at,target)
	p.cam.current=false
	p.vp=view(main,main.get_world_3d(),at,target)
	main.players.append(p)
	return p
func run():
	var saves=load("res://scripts/save_game.gd")
	var gfx=load("res://scripts/game_graphics.gd")
	var panels=load("res://scripts/visual/opaque_panel_runtime.gd")
	var house_factory=load("res://scripts/architecture.gd")
	var waterfall=load("res://scripts/land/long_fall.gd")
	var rest_type=load("res://scripts/far_rest.gd")
	var budget_type=load("res://scripts/world_budget.gd")
	saves.load_settings()
	check(saves.get_setting("decorative_particle_rest")==1 and saves.get_setting("opaque_panel_occlusion")==1,"independent fresh defaults on")
	check(gfx.clean_value("decorative_particle_rest",42)==0 and gfx.clean_value("opaque_panel_occlusion","yes")==0,"invalid values fail off")
	saves.apply_settings(false)
	check(panels.panel_requested() and panels.particle_requested(),"startup applies both default runtime requests")
	var main:=FixtureMain.new()
	root.add_child(main)
	var level:=Node3D.new()
	main.add_child(level)
	var h:Node3D=house_factory.house(4.3,3.45,1,"green",false,false,true,0,false)
	level.add_child(h)
	var shell:MeshInstance3D=h.get_node("HouseShellWithOpenings")
	var orig_mesh:=shell.mesh
	var orig_material:=shell.material_override
	var body:StaticBody3D=h.get_children().filter(func(n):return n is StaticBody3D)[0]
	var collider:CollisionShape3D=body.get_child(0)
	check(shell.has_meta(panels.TAG) and orig_material.shader.code.sha256_text()==panels.PLASTER_SHADER,"actual factory registers exact reviewed opaque panel source")
	var budget=budget_type.new()
	budget.set_ranges(h,false)
	var center:Vector3=(shell.global_transform*shell.mesh.get_aabb()).get_center()
	var near:=center+Vector3(0,0,18)
	root.use_occlusion_culling=true
	var rootcam:=camera(root,near,center)
	var a:=seat(main,near,center)
	var b:=seat(main,near,center)
	var top:=Node3D.new()
	level.add_child(top)
	top.global_position=Vector3(500,0,0)
	waterfall._mist(top,Vector3(0,-30,0),30.0,5.0)
	var rest=rest_type.new()
	rest.gather(level)
	var runtime:Node=rest.panel_runtime
	runtime.refresh_now()
	runtime.refresh_now()
	check(runtime.active_count()==1 and rest.decorative_particles.enabled,"default requests activate eligible native proxy and effects rest")
	saves.set_setting("opaque_panel_occlusion",0)
	saves.set_setting("decorative_particle_rest",0)
	check(runtime.active_count()==0 and not rest.decorative_particles.enabled,"explicit opt-out deactivates both runtime features")
	# Disabling frees hidden old proxy via queue_free at end of frame.
	await process_frame
	await process_frame
	saves.set_setting("opaque_panel_occlusion",1)
	runtime.refresh_now()
	runtime.refresh_now()
	check(runtime.active_count()==1 and runtime.candidate_owner_count()==1,"persisted occlusion setting builds and activates genuine grouped native proxy")
	var proxy:OccluderInstance3D=shell.get_node("CertifiedOpaquePanels")
	check(proxy.visible and proxy.occluder is ArrayOccluder3D,"real OccluderInstance3D enabled, not a placeholder")
	var data:Dictionary=shell.get_meta(panels.TAG)
	check(proxy.occluder.get_indices().size()==data.parts.size()*36 and proxy.occluder.get_vertices().size()==data.parts.size()*8,"grouped exact disconnected inset boxes, no bridging window openings")
	check(not rest.decorative_particles.enabled and saves.get_setting("decorative_particle_rest")==0,"occlusion toggle leaves independent CPU effect setting off")
	b.vp.get_camera_3d().global_position=center+Vector3(0,0,shell.visibility_range_end+30.)
	b.vp.get_camera_3d().look_at(center,Vector3.UP)
	runtime.refresh_now()
	check(not proxy.visible and runtime.active_count()==0,"P2 actual camera exits owner draw range, immediate global hide")
	b.vp.get_camera_3d().global_position=near
	b.vp.get_camera_3d().look_at(center,Vector3.UP)
	runtime.refresh_now()
	check(proxy.visible,"all seats near re-enable certified proxy")
	b.vp.get_camera_3d().cull_mask=0
	runtime.refresh_now()
	check(not proxy.visible,"camera excludes source layer, fail closed")
	b.vp.get_camera_3d().cull_mask=1048575
	runtime.refresh_now()
	check(proxy.visible,"cull mask restored")
	h.visible=false
	runtime.refresh_now()
	check(not proxy.is_visible_in_tree() and runtime.active_count()==0,"hidden source ancestor safely disables")
	h.visible=true
	runtime.refresh_now()
	check(proxy.visible,"source visible restores eligibility")
	var reaction:=view(main,main.get_world_3d(),top.global_position+Vector3(0,0,10),top.global_position)
	runtime.refresh_now()
	check(not proxy.visible,"additional same-world reaction viewport independently protects source and prevents global false cull")
	saves.set_setting("decorative_particle_rest",1)
	rest.tick(main,0.016,true)
	check(rest.decorative_particles.enabled and rest.decorative_particles.resting_count()==0,"extra reaction camera preserves nearby waterfall CPU effects despite both local pets far")
	reaction.render_target_update_mode=SubViewport.UPDATE_DISABLED
	rest.tick(main,0.016,true)
	runtime.refresh_now()
	check(rest.decorative_particles.resting_count()==3 and proxy.visible,"inactive reaction view no longer blocks ordinary CPU rest and certified occlusion")
	reaction.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	rest.tick(main,0.016,true)
	runtime.refresh_now()
	check(rest.decorative_particles.resting_count()==0 and not proxy.visible,"reactivated actual viewport immediately wakes and globally hides")
	reaction.queue_free()
	await process_frame
	await process_frame
	rest.tick(main,0.016,true)
	runtime.refresh_now()
	check(rest.decorative_particles.resting_count()==3 and proxy.visible,"removed viewport pruned; actual cached world inventory requalifies both features")
	saves.set_setting("opaque_panel_occlusion",0)
	check(not proxy.visible and runtime.active_count()==0 and rest.decorative_particles.resting_count()==3,"occlusion off hides immediately without waking unrelated CPU effects")
	saves.set_setting("decorative_particle_rest",0)
	check(rest.decorative_particles.resting_count()==0,"particle setting off restores owned modes immediately")
	saves.load_settings()
	check(saves.get_setting("opaque_panel_occlusion")==0 and saves.get_setting("decorative_particle_rest")==0,"both disabled preferences persisted")
	saves.set_setting("decorative_particle_rest",1)
	saves.set_setting("opaque_panel_occlusion",1)
	await process_frame
	runtime.refresh_now()
	var fresh_proxy:OccluderInstance3D=shell.get_node("CertifiedOpaquePanels")
	check(fresh_proxy!=null and fresh_proxy.visible,"on-off-on rebuilds actual validated proxy")
	var mat:ShaderMaterial=shell.material_override
	mat.set_shader_parameter("displace",0.05)
	runtime.refresh_now()
	check(not fresh_proxy.visible,"in-place material displacement live mutation fails closed")
	mat.set_shader_parameter("displace",0.0)
	runtime.refresh_now()
	check(fresh_proxy.visible,"restoring exact opaque displacement state qualifies")
	orig_mesh.emit_changed()
	check(not fresh_proxy.visible,"source mesh change signal immediately hides cached proof")
	runtime.refresh_now()
	check(runtime.active_count()==0,"changed source must be recertified, cannot silently reactivate")
	saves.set_setting("asset_physics",1)
	saves.set_setting("snow_footprints",1)
	check(saves.get_setting("asset_physics")==1 and saves.get_setting("snow_footprints")==1,"existing decorative graphics settings still set independently")
	saves.set_setting("opaque_panel_occlusion",0)
	saves.set_setting("decorative_particle_rest",0)
	check(saves.get_setting("asset_physics")==1 and saves.get_setting("snow_footprints")==1,"new toggles do not change existing asset physics or footprints")
	saves.set_setting("asset_physics",0)
	saves.set_setting("snow_footprints",0)
	check(shell.mesh==orig_mesh and shell.material_override==orig_material and collider.disabled==false and body.collision_layer==1 and h.get_node("RecessedClosedGlass").visible,"original geometry/material/collision/window visibility preserved")
	rest.wake_all()
	rootcam.queue_free()
	main.queue_free()
	await process_frame
	await process_frame
	print("PERFORMANCE RUNTIME QA ",checks," PASS; native objects + saved switches; NOT rendered GPU validation")
	quit(0)
