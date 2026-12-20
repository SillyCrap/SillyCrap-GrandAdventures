extends SceneTree
## Usage:
## godot --headless --path GAME --script res://tests/queen_cape_contact_trace.gd -- ##   ASSET_GLB STOCK_SOLVER ACTIVE_SOLVER TRACE_JSON
## For optional screenshots, run with a display and add an existing OUTPUT_DIR.
var model_path: String
var baseline_path: String
var current_path: String
var trace_path: String
var capture_dir := ""
func _initialize(): call_deferred(&"run")
func inst(world:Node3D,path:String) -> Array:
	var doc:=GLTFDocument.new()
	var st:=GLTFState.new()
	assert(doc.append_from_file(model_path,st)==OK)
	var actor:=doc.generate_scene(st) as Node3D
	world.add_child(actor)
	var m:=actor.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var solver:RefCounted=load(path).new()
	assert(solver.setup(actor))
	var ap:=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	ap.play("idle")
	ap.seek(.065,true)
	ap.pause()
	return [actor,m,solver]

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<4 or args.size()>5:
		printerr("Usage: queen_cape_contact_trace.gd -- ASSET_GLB STOCK_SOLVER ACTIVE_SOLVER TRACE_JSON [EXISTING_CAPTURE_DIR]")
		quit(2)
		return
	model_path=args[0]
	baseline_path=args[1]
	current_path=args[2]
	trace_path=args[3]
	if args.size()==5: capture_dir=args[4]
	var world:=Node3D.new()
	root.add_child(world)
	var e:=WorldEnvironment.new()
	e.environment=Environment.new()
	e.environment.background_mode=Environment.BG_COLOR
	e.environment.background_color=Color("#57616c")
	e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_energy=.72
	world.add_child(e)
	var l:=DirectionalLight3D.new()
	l.rotation_degrees=Vector3(-42,27,0)
	l.light_energy=1.16
	world.add_child(l)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.20
	world.add_child(cam)
	cam.make_current()
	var left:=inst(world,baseline_path)
	var right:=inst(world,current_path)
	var scene_stat:=[]
	var times:=[0.,0.]
	var biggest:=[0.,0.]
	var max_speed_peak:=0.0
	for i in 420:
		var t:=float(i)/60.0
		var mode:=i/84
		var sag:=.98 if mode<4 else maxf(.06,.98-float(i-336)*.024)
		var seat:=0. if mode<4 else minf(1.,float(i-336)*.027)
		var angles:=[0.,.7,-.85,1.46,-.25]
		var actor_yaw:float=angles[mode]+.22*sin(t*4.5)
		var vel:Vector3=[Vector3(.1,.5,1.3),Vector3(-1.8,.5,1.6),Vector3(2.65,-.40,-.84),Vector3(-1.5,.30,-1.58),Vector3.ZERO][mode]
		var force:=Vector3(2.7*sin(t*8.0),-.8,2.75*cos(t*7.0)) if mode<4 else Vector3.ZERO
		max_speed_peak=maxf(max_speed_peak,vel.length())
		var id:=0
		for subject in [left,right]:
			var m:MeshInstance3D=subject[1]
			m.set_blend_shape_value(0,sag)
			m.set_blend_shape_value(1,seat*.83)
			var model:Node3D=subject[0]
			model.rotation.y=actor_yaw
			var c:RefCounted=subject[2]
			var start:=Time.get_ticks_usec()
			c.step(1./60.,vel,force,seat,true)
			times[id]+=float(Time.get_ticks_usec()-start)
			for k in 3:assert(c.pos[k].is_equal_approx(c.rest[k]))
			biggest[id]=maxf(biggest[id],c.rest[7].distance_to(c.pos[7]))
			id+=1
		if i%3==0 or i in [230,416]:
			var stat:=[i,mode,sag,seat*.83]
			for subject in [left,right]:
				var sol:RefCounted=subject[2]
				var d:=[]
				for k in 9:
					var p:Vector3=sol.pos[k]-sol.rest[k]
					d.append([p.x,p.y,p.z])
				stat.append(d)
			scene_stat.append(stat)
		if not capture_dir.is_empty() and i in [230,416]:
			for view in ["side","rear"]:
				var yaw:= -1.46 if view=="side" else 2.58
				for ix in 2:
					var model:Node3D=[left[0],right[0]][ix]
					model.position.x=-.56 if ix==0 else .56
					model.rotation.y=yaw
				cam.look_at_from_position(Vector3(0,.47,4),Vector3(0,.47,0))
				for wait in 4:
					await process_frame
					await RenderingServer.frame_post_draw
				var label:="turn" if i==230 else "seat"
				assert(root.get_texture().get_image().save_png(capture_dir.path_join("Queen cape - ") +label+" - "+view+".png")==OK)
	var f:=FileAccess.open(trace_path,FileAccess.WRITE)
	assert(f!=null)
	f.store_string(JSON.stringify(scene_stat))
	f.close()
	for subject in [left,right]:
		var c:RefCounted=subject[2]
		c.step(1./60.,Vector3.ZERO,Vector3.ZERO,1.,false)
		assert(c.pos==c.rest)
	print("NATIVE CAPE solver %s frames, pinned collar exact; peak center hem travel %s; max speed %.3f." % [420,biggest,max_speed_peak])
	print("solver microseconds per active step ",times[0]/420.,", ",times[1]/420.)
	quit()
