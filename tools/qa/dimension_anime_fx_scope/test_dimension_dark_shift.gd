extends SceneTree
const FX := preload("res://scripts/dimension_anime_fx.gd")
const EYE := preload("res://assets/models/folk/snow_enemies/pom_eye/pom_eye.gltf")
const GENERAL := preload("res://assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf")
var ok:=0
var bad:=0
var scene:=Node3D.new()
var eye:Node3D
var general:Node3D
var efx
var gfx
var cameras: Array[SubViewport]=[]
var views: Array[Camera3D]=[]
func check(b:bool,msg:String):
	if b:ok+=1
	else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
func model(asset:PackedScene,at:Vector3,scale_:float)->Node3D:
	var p:Node3D=asset.instantiate();scene.add_child(p);p.position=at;p.scale=Vector3.ONE*scale_;return p
func camera(at:Vector3,look:Vector3):
	var vp:=SubViewport.new();vp.size=Vector2i(1280,720);vp.world_3d=root.world_3d;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(vp)
	var cam:=Camera3D.new();cam.fov=30.;vp.add_child(cam);cam.position=at;cam.look_at(look);cam.current=true;cameras.append(vp);views.append(cam)
func shot(i:int,n:String):
	await RenderingServer.frame_post_draw
	cameras[i].get_texture().get_image().save_png("res://darkshots/"+n+".png")
func ap_for(p:Node3D)->AnimationPlayer:
	for ap in p.find_children("*","AnimationPlayer",true,false):
		if ap.has_animation("idle"):return ap
	return null
func setup_stage():
	var w:=WorldEnvironment.new();var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color(.04,.075,.105);env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.77,.85,1);env.ambient_light_energy=.40;w.environment=env;scene.add_child(w)
	var l:=DirectionalLight3D.new();l.rotation_degrees=Vector3(-31,-32,0);l.light_energy=1.18;scene.add_child(l)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-24,140,0);fill.light_color=Color(.69,.86,1);fill.light_energy=.55;scene.add_child(fill)
	var ground:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(35,35);ground.mesh=plane;var mat:=StandardMaterial3D.new();mat.albedo_color=Color(.34,.42,.46);mat.roughness=.96;ground.material_override=mat;scene.add_child(ground)
func run():
	root.add_child(scene);eye=model(EYE,Vector3(-1.02,0,0),.83);general=model(GENERAL,Vector3(1.02,0,0),1.05)
	efx=FX.install(eye,false);gfx=FX.install(general,true);efx.set_process(false);gfx.set_process(false)
	for fx in [efx,gfx]:
		check(is_instance_valid(fx.shift_surface) and fx.shift_surface.skin!=null and fx.shift_surface.mesh!=null,"true source skinned mesh selected")
		check(fx.shift_surface.material_overlay==null,"overlay absent between sporadic shifts")
		check(fx.shift_material.shader.get_shader_uniform_list().size()>=4,"native shader compiled with parameters")
		check(fx.shift_material.get_shader_parameter("source_tex")==fx.shift_surface.get_active_material(0).albedo_texture,"uses exact original albedo iris color mask")
		fx.set_phase("idle")
	var base_material:Material=efx.shift_surface.get_active_material(0)
	var base_mesh:Mesh=efx.shift_surface.mesh
	var base_skin:Skin=efx.shift_surface.skin
	efx.shift_wait=.12;gfx.shift_wait=1.2
	efx.advance(.08);gfx.advance(.08)
	check(not efx.shift_active,"no early overlay")
	efx.advance(.07)
	check(efx.shift_active and efx.shift_surface.material_overlay==efx.shift_material,"native local overlay only active during pulse")
	check(not gfx.shift_active and gfx.shift_surface.material_overlay==null,"second actor unaffected by first shift")
	var early_step:float=efx.shift_material.get_shader_parameter("slice_step")
	efx.advance(.05)
	check(efx.shift_material.get_shader_parameter("slice_step")!=early_step,"broken pixels make a bounded lateral step within the hold")
	check(float(efx.shift_material.get_shader_parameter("amount"))>.6,"brief hold has dark enough envelope")
	check(efx.shift_surface.get_active_material(0)==base_material and efx.shift_surface.mesh==base_mesh and efx.shift_surface.skin==base_skin,"source rig/material/mesh retained")
	efx.advance(.40)
	check(not efx.shift_active and efx.shift_surface.material_overlay==null and efx.shift_wait>=2.15,"idle returns seamlessly and waits before another")
	efx.set_phase("attack");efx.shift_wait=.01;efx.advance(.1)
	check(efx.shift_active and efx.shift_material.get_shader_parameter("amount")>.8,"attack pulse stronger while remaining local")
	efx.set_phase("defeat")
	check(not efx.shift_active and efx.shift_surface.material_overlay==null,"defeat clears overlay")
	efx.set_phase("buried");efx.advance(2.)
	check(efx.shift_surface.material_overlay==null,"buried never darkens")
	efx.set_phase("emerge");efx.advance(2.)
	check(efx.shift_surface.material_overlay==null,"emerge keeps actual snow/model readable")
	efx.set_phase("idle");efx.shift_wait=.1
	# Eight seconds of actual cadence. Expect sparse short shifts, no screen strobe.
	var frames:=0;var starts:=0
	var last_start:=-100.0
	var min_gap:=100.0
	for i in 480:
		var was:bool=efx.shift_active
		efx.advance(1./60.)
		if efx.shift_active:frames+=1
		if efx.shift_active and not was:
			starts+=1
			var t:=float(i)/60.
			if last_start>=0:min_gap=minf(min_gap,t-last_start)
			last_start=t
	check(starts>=2 and starts<=5 and frames<80 and min_gap>1.8,"idle sparse cadence and hold budget")
	print("SHIFT_CADENCE idle starts=",starts," duty=",float(frames)/480.," min_gap=",min_gap)
	var other:=StandardMaterial3D.new()
	efx._clear_dark_shift();efx.shift_surface.material_overlay=other;efx.shift_wait=.0;efx.advance(.1)
	check(efx.shift_surface.material_overlay==other and not efx.shift_active,"other native overlay left untouched")
	efx.shift_surface.material_overlay=null
	efx._clear_dark_shift();gfx._clear_dark_shift()
	if DisplayServer.get_name()=="headless":
		efx.set_phase("attack");efx.shift_wait=.0;efx.advance(.1)
		var source=efx.shift_surface
		efx.queue_free();await process_frame;await process_frame
		check(source.material_overlay==null and is_instance_valid(source),"teardown clears own overlay and preserves actual source")
		print("DARK_SHIFT_QA ",ok," PASS / ",bad," FAIL");quit(0 if bad==0 else 1);return
	setup_stage()
	camera(Vector3(0,1.35,5.8),Vector3(0,.86,0));camera(Vector3(4.8,1.42,4.6),Vector3(0,.90,0));camera(Vector3(-3.9,1.35,-4.6),Vector3(0,.76,0))
	check(cameras[0].world_3d==cameras[1].world_3d and views[0]!=views[1],"simultaneous native split-camera world-local effect")
	var eap:=ap_for(eye);eap.play("idle");eap.seek(.22,true);eap.pause()
	var gap:=ap_for(general);gap.play("idle");gap.seek(.22,true);gap.pause()
	efx.set_phase("attack");gfx.set_phase("attack");efx.shift_wait=50.;gfx.shift_wait=50.;efx.advance(.1);gfx.advance(.1)
	for i in 3:await shot(i,"baseline-"+str(i))
	# Both sources, same exact pose/cameras; deliberately capture the hold.
	efx.shift_wait=0.;gfx.shift_wait=0.;efx._advance_dark_shift(.10);gfx._advance_dark_shift(.10)
	efx.shift_material.set_shader_parameter("pattern_seed",3.2);gfx.shift_material.set_shader_parameter("pattern_seed",6.4)
	for i in 3:await shot(i,"dark-"+str(i))
	efx._clear_dark_shift();gfx._clear_dark_shift()
	for i in 3:await shot(i,"returned-"+str(i))
	# Natural staggered schedule, native animated rig and camera (not a
	# slide sequence). One viewport updates while others retain final stills.
	cameras[1].render_target_update_mode=SubViewport.UPDATE_DISABLED;cameras[2].render_target_update_mode=SubViewport.UPDATE_DISABLED
	efx.set_phase("idle");gfx.set_phase("idle");efx.shift_wait=.54;gfx.shift_wait=1.21
	for f in 96:
		var t:=float(f)/24.
		if f==45:
			efx.set_phase("attack");gfx.set_phase("attack");eap.play("attack");gap.play("attack")
		elif f==67:
			efx.set_phase("idle");gfx.set_phase("idle");eap.play("idle");gap.play("idle")
		efx.advance(1./24.);gfx.advance(1./24.)
		eap.advance(1./24.);gap.advance(1./24.)
		views[0].position=Vector3(sin(t*.58)*1.55,1.35,5.8);views[0].look_at(Vector3(0,.86,0))
		await process_frame
		await shot(0,"preview-%03d"%f)
	print("DARK_SHIFT_QA ",ok," PASS / ",bad," FAIL")
	quit(0 if bad==0 else 1)
