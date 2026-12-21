extends SceneTree

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var ctor=load("res://scripts/props/sky_lanterns.gd")
	var floor:=StaticBody3D.new()
	floor.position.y=-.5
	var collision:=CollisionShape3D.new()
	var slab:=BoxShape3D.new()
	slab.size=Vector3(50.,1.,50.)
	collision.shape=slab
	floor.add_child(collision)
	root.add_child(floor)
	var flyer=ctor.new().build(Vector3.ZERO,4,9.).with_near_spill()
	root.add_child(flyer)
	flyer.set_process(false)
	var pool=flyer.get_node("FloatingLanternLightPool")
	pool.set_physics_process(false)
	var points: Array[Vector3]=[Vector3(-4,1.65,0),Vector3(3,2.50,2),Vector3(0,4.5,0),Vector3(12,1.4,0)]
	for i in points.size():
		flyer.lanterns[i][0].position=points[i]
	await physics_frame
	await physics_frame
	var nearby:=PackedVector3Array([Vector3(0,1,1)])
	pool._refresh(nearby)
	pool._update(.80,3.)
	assert(pool._lamps.size()==2 and 0 in pool._indices and 1 in pool._indices)
	for i in pool._lamps.size():
		var lamp: OmniLight3D=pool._lamps[i]
		var anchor: Node3D=flyer.lanterns[pool._indices[i]][0]
		assert(lamp.visible and lamp.light_energy>.06 and lamp.light_energy<=.50 and not lamp.shadow_enabled)
		assert(lamp.omni_range<=3.6 and lamp.omni_attenuation>=1.3)
		assert(lamp.distance_fade_enabled and lamp.global_position.distance_to(anchor.global_position)<.3)
	var mover:=int(pool._indices[0])
	flyer.lanterns[mover][0].position+=Vector3.RIGHT*.7
	pool._update(.20,3.)
	assert(pool._lamps[0].global_position.distance_to(flyer.lanterns[mover][0].global_position)<.3)
	var dusk: float=pool._lamps[0].light_energy
	pool._update(.80,36.)
	assert(pool._lamps[0].light_energy<dusk*.50)
	flyer.lanterns[mover][0].position.y=4.
	pool._update(1.0,3.)
	assert(not pool._lamps[0].visible,"Climb fades light before the shell leaves the sky")
	flyer._launch(mover)
	assert(pool._indices[0]==-1 and not pool._lamps[0].visible,"Relaunch should not drag a flash down from the sky")
	pool._refresh(PackedVector3Array([Vector3(800,10,800)]))
	pool._update(1.0,3.)
	for lamp in pool._lamps:
		assert(not lamp.visible)
	var distant=ctor.new().build(Vector3(0,20,0),2)
	root.add_child(distant)
	assert(distant.get_child_count()>0 and not distant.find_child("FloatingLanternLightPool",false,false))
	print("SKY LANTERN SPILL PASS: two-light cap, tiny light radius and energy cap, flight tracking, ascent and camera fade, dusk response, distant pack untouched.")
	quit()
