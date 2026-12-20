extends SceneTree

class FlightCue extends Node3D:
	var walter_flight := 0.0
	var puppet := false
	var net_anim := ""

func _initialize() -> void:
	call_deferred(&"run")

func check(ok: bool, why: String) -> bool:
	if not ok:
		printerr("FLUTTER FAIL: ",why)
		quit(1)
	return ok

func run() -> void:
	var capture:=OS.get_environment("FLUTTER_CAPTURE")
	var flyer:=FlightCue.new()
	root.add_child(flyer)
	var rig = load("res://assets/models/folk/walter_playable.glb").instantiate()
	flyer.add_child(rig)
	var sk: Skeleton3D = rig.find_children("*","Skeleton3D",true,false)[0]
	var anim: AnimationPlayer = rig.find_children("*","AnimationPlayer",true,false)[0]
	var feet=load("res://scripts/visual/walter_air_paddle.gd").new()
	feet.flyer=flyer
	feet.animator=anim
	sk.add_child(feet)
	var l:=sk.find_bone("foot.L");var r:=sk.find_bone("foot.R")
	if not check(l>=0 and r>=0 and anim.has_animation("flap"),"required bones or flap clip missing"): return
	anim.get_animation("flap").loop_mode=Animation.LOOP_LINEAR
	anim.play("flap")
	await process_frame
	if not check(feet.paddle_strength()==0.0 and feet.flutter_cycles==0.0,"flutter activated before flight"): return
	if capture!="":
		var w:=WorldEnvironment.new();var env:=Environment.new()
		env.background_mode=Environment.BG_COLOR;env.background_color=Color("#344356")
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color("#d9e9ff");env.ambient_light_energy=.85
		w.environment=env;root.add_child(w)
		var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-54,-41,0);light.light_energy=1.25
		root.add_child(light)
		var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.56
		root.add_child(cam);cam.look_at_from_position(Vector3(3.8,.7,4.1),Vector3(0,.54,0));cam.make_current()
		var ui:=CanvasLayer.new();root.add_child(ui)
		var title:=Label.new();title.position=Vector2(20,18);title.text="WALTER  •  LOOSE-FOOT FLUTTER"
		title.add_theme_font_size_override("font_size",24);title.add_theme_constant_override("outline_size",5);ui.add_child(title)
		anim.speed_scale=1.62
	var samples: Array = []
	var toe_pitches: Array[Vector2] = []
	feet.modification_processed.connect(func():
		if feet.paddle_strength()>.8:
			var lt := (sk.get_bone_global_pose(l).basis * Vector3(0.0,-0.185,0.060)).normalized()
			var rt := (sk.get_bone_global_pose(r).basis * Vector3(0.0,-0.185,0.060)).normalized()
			toe_pitches.append(Vector2(rad_to_deg(asin(-lt.y)),rad_to_deg(asin(-rt.y))))
			samples.append([feet.flutter_cycles,sk.get_bone_global_pose(l).origin,sk.get_bone_global_pose(r).origin]))
	flyer.walter_flight=1.42
	var count:=0
	for n in 66:
		await process_frame
		if capture!="" and n%2==0:
			await RenderingServer.frame_post_draw
			if not check(root.get_texture().get_image().save_png(capture+"/flutter-%03d.png" % count)==OK,"frame save failed"): return
			count+=1
	if not check(samples.size()>30,"too few pose samples"): return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for pitch in toe_pitches:
		lo = lo.min(pitch)
		hi = hi.max(pitch)
	if not check(lo.x>12.0 and lo.y>12.0, "toes point back up during the kick: %s" % str(lo)): return
	if not check(hi.x-lo.x>35.0 and hi.y-lo.y>35.0, "ankles do not flop enough"): return
	print("TOE PASS: down-angle min/max per foot ",lo," / ",hi)
	var cycles:float=samples.back()[0]-samples.front()[0]
	var left_z:=Vector2(INF,-INF);var right_z:=Vector2(INF,-INF)
	for sample in samples:
		left_z=Vector2(minf(left_z.x,sample[1].z),maxf(left_z.y,sample[1].z))
		right_z=Vector2(minf(right_z.x,sample[2].z),maxf(right_z.y,sample[2].z))
	var sign_last:=0
	var alternations:=0
	for sample in samples:
		var a: float = sample[1].z-(left_z.x+left_z.y)*.5
		var b: float = sample[2].z-(right_z.x+right_z.y)*.5
		var sign_now:=1 if a>.01 and b<-.01 else (-1 if a<-.01 and b>.01 else 0)
		if sign_now!=0:
			if sign_last!=0 and sign_last!=sign_now: alternations+=1
			sign_last=sign_now
	flyer.walter_flight=0.0
	anim.play("walk")
	for n in 4: await process_frame
	if not check(cycles>5.0 and alternations>=7,"not enough alternating feet: %.2f cycles, %d alternations" % [cycles,alternations]): return
	if not check(feet.paddle_strength()==0.0 and feet.flutter_cycles==0.0,"flutter did not stop after flight"): return
	print("FLUTTER PASS: exact Walter rig, %.2f cycles, %d left-right alternations, %d rendered frames" % [cycles,alternations,count])
	quit(0)

