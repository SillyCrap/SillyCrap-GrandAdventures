extends SceneTree
## Sample the actual live atlas, not a hand-written list. The shared outdoor
## sky has no bounds or zone falloff. Check every sector of its two photo
## depths and closer foothill shell from every registered arrival.
const CENTER := Vector3(0.,62.,-417.)
const PHOTO_ARCS := [[.62,2.57,5250.0],[2.12,2.38,3350.0],[-2.63,2.49,5250.0],[-1.03,2.47,3350.0]]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():
		await process_frame
	game.start(1)
	for frame in 9:
		await physics_frame
	var sky: Sky=game.env.sky
	var mat:=sky.sky_material as ShaderMaterial
	assert(mat and mat.shader.resource_path.ends_with("mountain_weather_sky.gdshader"))
	assert(game.player(1).cam.cam.get_world_3d().environment.sky==sky)
	assert(game.player(2).cam.cam.get_world_3d().environment.sky==sky)
	var sites: Array=game.exploration_map._sites()
	assert(sites.size()>=39)
	var checks:=0
	var min_cover:=1.0
	for site: Dictionary in sites:
		# Cover the actual arrival and a raised, offset camera like a
		# nearby ridge or ferry. These are photo-support checks, not
		# assertions that every pixel in a photo contains a mountain.
		for offset: Vector3 in [Vector3.UP*2.,Vector3(22.,42.,-17.)]:
			var eye:=Vector3(site.at)+offset
			for angle in 144:
				var a:=float(angle)*TAU/144.
				var ray:=Vector3(sin(a),0.,-cos(a))
				assert(shell(ray,eye,2050.0).is_normalized())
				var cover:=0.0
				for entry in PHOTO_ARCS:
					var projected:=shell(ray,eye,entry[2])
					var bearing:=atan2(projected.x,-projected.z)
					var relative:=absf(wrapf(bearing-float(entry[0]),-PI,PI)/float(entry[1]))
					cover=maxf(cover,1.0-smoothstep(.31,.49,relative))
				assert(cover>.10,"Range arc gap at %s heading %s" % [site.id,angle])
				min_cover=minf(min_cover,cover)
				checks+=1
	print("WORLD HORIZON PASS: ",sites.size()," live atlas pins × 2 viewpoints × 144 headings = ",checks,
		" outdoor compass checks; minimum max feather coverage = ",min_cover,"; both seats share it")
	game.queue_free()
	await process_frame
	quit()

func shell(view: Vector3, eye: Vector3, radius: float) -> Vector3:
	var offset:=eye-CENTER
	assert(offset.length()<radius)
	var d:=offset.dot(view)
	var reach:=-d+sqrt(d*d+radius*radius-offset.length_squared())
	assert(reach>0.)
	return (offset+view*reach).normalized()
