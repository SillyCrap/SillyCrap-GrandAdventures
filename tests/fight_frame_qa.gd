extends SceneTree
## Measure actual projection of each endpoint at representative view sizes.
const FRAME := preload("res://scripts/combat/fight_frame.gd")
var failures := 0
var checks := 0

func check(ok:bool, message:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var foe := Node3D.new()
	root.add_child(foe)
	var untouched := FRAME.new()
	for size in [Vector2i(1280,720),Vector2i(640,720),Vector2i(320,180),Vector2i(360,480),Vector2i(512,384)]:
		var vp := SubViewport.new()
		vp.size = size
		root.add_child(vp)
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.current = true
		for wide in [true,false]:
			for at in [Vector3(4.,0.,0.),Vector3(-4.,-.4,-1.),Vector3(.2,1.,-8.)]:
				var frame := FRAME.new()
				foe.global_position = at
				for i in 90:frame.step(1./60.,Vector3.ZERO,foe,0.,Vector2(size),wide)
				cam.rotation.x = frame.pitch(-.1)
				cam.fov = frame.fov(38.)
				cam.position = Vector3.UP+frame.offset*frame.weight+cam.basis.z*frame.distance(3.4)
				for pos in [Vector3.ZERO,at]:
					for height in [0.,1.65]:
						var point:Vector3 = pos+Vector3.UP*height
						var uv := cam.unproject_position(point)/Vector2(size)
						check(not cam.is_position_behind(point) and Rect2(.035,.05,.93,.88).has_point(uv),"Clipped %s %s at %s" % [size,at,uv])
				check(frame.pitch(-.6)==-.6 and frame.distance(8.)==8. and frame.fov(78.)==78.,"Preserve wider manual view")
				for i in 100:frame.step(1./60.,Vector3.ZERO,null,0.,Vector2(size),wide)
				check(frame.weight==0. and frame.offset==Vector3.ZERO and frame.distance(3.4)==3.4,"Release to preset")
		vp.free()
	check(untouched.weight==0.,"Other seat unchanged")
	print("Fight framing ",checks-failures,"/",checks)
	quit(int(failures>0))
