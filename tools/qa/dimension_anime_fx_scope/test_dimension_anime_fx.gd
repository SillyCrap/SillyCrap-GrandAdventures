extends SceneTree
const FX := preload("res://scripts/dimension_anime_fx.gd")
const EYE := preload("res://assets/models/folk/snow_enemies/pom_eye/pom_eye.gltf")
const GENERAL := preload("res://assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf")
var bad:=0
var ok:=0
var scene:=Node3D.new()
var eye:Node3D
var general:Node3D
var eye_fx
var general_fx
var front:SubViewport
var oblique:SubViewport
var back:SubViewport
var front_cam:Camera3D
var oblique_cam:Camera3D
var back_cam:Camera3D
var visual:=false

func check(condition:bool,title:String):
	if condition:ok+=1
	else:bad+=1;push_error(title)

func _initialize():run.call_deferred()

func make_cam(size_:Vector2i,at:Vector3,look:Vector3)->Array:
	var vp:=SubViewport.new();vp.size=size_;vp.world_3d=root.world_3d;vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera:=Camera3D.new();camera.fov=32.;vp.add_child(camera);camera.position=at;camera.look_at(look);camera.current=true
	return [vp,camera]

func screenshot(vp:SubViewport,name:String):
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://shots/"+name+".png")

func model_asset(asset:PackedScene,at:Vector3,scale_:float)->Node3D:
	var p:Node3D=asset.instantiate()
	scene.add_child(p);p.position=at;p.scale=Vector3.ONE*scale_
	return p

func animation(p:Node3D,name:String)->AnimationPlayer:
	for a in p.find_children("*","AnimationPlayer",true,false):
		if a.has_animation(name):
			return a
	return null

func run():
	visual = DisplayServer.get_name()!="headless"
	root.add_child(scene)
	eye=model_asset(EYE,Vector3(-1.16,0,0),.83)
	general=model_asset(GENERAL,Vector3(1.10,0,0),1.05)
	var original_eye_sk: Skeleton3D = eye.find_children("*","Skeleton3D",true,false)[0]
	var original_general_sk: Skeleton3D = general.find_children("*","Skeleton3D",true,false)[0]
	var original_mesh: Mesh = eye.find_children("*","MeshInstance3D",true,false)[0].mesh
	var original_bones := original_eye_sk.get_bone_count()
	var original_general_bones := original_general_sk.get_bone_count()
	eye_fx=FX.install(eye,false);general_fx=FX.install(general,true)
	check(eye_fx!=null and general_fx!=null,"native assets have FX")
	check(eye_fx.anchors.size()==4 and general_fx.anchors.size()==6,"all anatomical anchors fitted")
	check(eye_fx.strokes.size()==10 and general_fx.strokes.size()==14,"expected ink, profile and fragment layering")
	check(FX.install(eye,false)==eye_fx,"install idempotent")
	var sk:Skeleton3D=eye.find_children("*","Skeleton3D",true,false)[0]
	check(eye.find_children("*","CollisionObject3D",true,false).is_empty(),"FX adds no collision")
	for fx in [eye_fx,general_fx]:
		for row in fx.strokes:
			check(row.frames.size()==6 and row.frames[0].surface_get_array_len(0)>30,"nonempty authored stroke mesh")
			check(row.ink.cast_shadow==0 and row.mat.depth_draw_mode==BaseMaterial3D.DEPTH_DRAW_DISABLED and not row.mat.no_depth_test,"world occlusion enabled and no shadow")
	var head:BoneAttachment3D=eye_fx.anchors[0]
	var old_pos:Vector3=head.global_position
	var ap:=animation(eye,"attack");ap.play("attack");ap.seek(.25,true);ap.advance(.01)
	await process_frame
	check(head.global_position.distance_to(old_pos)>.0001,"anatomical anchor follows actual rig animation")
	ap.stop()
	check(sk==original_eye_sk and sk.get_bone_count()==original_bones and original_general_sk.get_bone_count()==original_general_bones,"no rig replacement or added bones")
	check(eye.find_children("*","MeshInstance3D",true,false)[0].mesh==original_mesh,"original mesh asset unchanged")
	eye_fx.set_process(false);general_fx.set_process(false)
	eye_fx.set_phase("idle");eye_fx.advance(.1);general_fx.set_phase("idle");general_fx.advance(.1)
	var idle:float=eye_fx.strokes[0].mat.albedo_color.a
	var general_idle:float=general_fx.strokes[0].mat.albedo_color.a
	check(idle>0.23 and idle<.45 and general_idle>idle,"restrained idle, commander stronger")
	eye_fx.set_phase("attack");eye_fx.advance(.1)
	check(eye_fx.strokes[0].mat.albedo_color.a>idle+.2,"attack envelope stronger")
	check(is_equal_approx(general_fx.strokes[0].mat.albedo_color.a,general_idle),"per-actor no global effect")
	eye_fx.set_phase("impact");eye_fx.advance(.05)
	var high:float=eye_fx.strokes[0].mat.albedo_color.a
	eye_fx.advance(.8)
	check(eye_fx.strokes[0].mat.albedo_color.a<high and eye_fx.strokes[0].mat.albedo_color.a>0.2,"impact decays without blackout")
	eye_fx.set_phase("buried")
	check(eye_fx.strokes.all(func(v):return not v.ink.visible),"buried hides only FX")
	eye_fx.set_phase("emerge");eye_fx.advance(.10)
	check(eye_fx.strokes.all(func(v):return v.ink.visible),"emerge restores all layers")
	eye_fx.set_phase("defeat")
	check(eye_fx.strokes.all(func(v):return not v.ink.visible),"defeat hides local FX")
	eye_fx.set_phase("idle");general_fx.set_phase("idle")
	if not visual:
		var mount := eye_fx.anchors[0] as BoneAttachment3D
		eye_fx.queue_free()
		await process_frame
		await process_frame
		check(not is_instance_valid(mount) and is_instance_valid(general_fx),"local FX teardown removes only its own bone mounts")
		print("DIMENSION_FX QA ",ok," PASS / ",bad," FAIL");quit(0 if bad==0 else 1);return
	var world:=WorldEnvironment.new()
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color(.04,.075,.105);env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color(.77,.85,1);env.ambient_light_energy=.40
	world.environment=env;scene.add_child(world)
	var key:=DirectionalLight3D.new();key.rotation_degrees=Vector3(-31,-32,0);key.light_energy=1.18;scene.add_child(key)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-24,140,0);fill.light_color=Color(.69,.86,1);fill.light_energy=.55;scene.add_child(fill)
	var ground:=MeshInstance3D.new();var plane:=PlaneMesh.new();plane.size=Vector2(35,35);ground.mesh=plane
	var m:=StandardMaterial3D.new();m.albedo_color=Color(.34,.42,.46);m.roughness=.96;ground.material_override=m;scene.add_child(ground)
	var out:=make_cam(Vector2i(1024,576),Vector3(0,1.4,6.4),Vector3(0,.86,0));front=out[0];front_cam=out[1]
	out=make_cam(Vector2i(1024,576),Vector3(5.3,1.55,4.7),Vector3(0,.90,0));oblique=out[0];oblique_cam=out[1]
	out=make_cam(Vector2i(1024,576),Vector3(-4.0,1.4,-5.0),Vector3(0,.75,0));back=out[0];back_cam=out[1]
	# The viewports share exactly the same world but each has its own camera.
	check(front.world_3d==oblique.world_3d and oblique.world_3d==back.world_3d and front_cam!=oblique_cam,"independent simultaneous split cameras")
	ap=animation(eye,"idle");ap.play("idle");ap.pause()
	var gp:=animation(general,"idle");gp.play("idle");gp.pause()
	await process_frame
	await screenshot(front,"front-idle")
	await screenshot(oblique,"threequarter-idle")
	await screenshot(back,"reverse-idle")
	eye_fx.set_phase("attack");general_fx.set_phase("attack")
	eye_fx.advance(.12);general_fx.advance(.12)
	ap.play("attack");ap.seek(.22,true);ap.pause();gp.play("attack");gp.seek(.28,true);gp.pause()
	await process_frame
	await screenshot(front,"front-attack")
	await screenshot(oblique,"threequarter-attack")
	await screenshot(back,"reverse-attack")
	for f in 60:
		var t:=float(f)/24.
		if f==0:
			eye_fx.set_phase("emerge");general_fx.set_phase("emerge")
		elif f==17:
			eye_fx.set_phase("attack");general_fx.set_phase("attack")
			ap.play("attack");gp.play("attack")
		elif f==34:
			eye_fx.set_phase("impact");general_fx.set_phase("impact")
		elif f==48:
			eye_fx.set_phase("idle");general_fx.set_phase("idle")
		eye_fx.advance(1.0/24.0);general_fx.advance(1.0/24.0)
		ap.advance(1.0/24.0);gp.advance(1.0/24.0)
		front_cam.position=Vector3(sin(t*.7)*2.0,1.42,6.3)
		front_cam.look_at(Vector3(0,.86,0))
		await process_frame
		await screenshot(front,"preview-%03d"%f)
	print("DIMENSION_FX QA ",ok," PASS / ",bad," FAIL")
	quit(0 if bad==0 else 1)
