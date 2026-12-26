extends Node3D
## A local, silent snow-penguin: watches the pool, waddles in, makes a small
## loop, and settles on the same bedrock shelf. Reuses the existing penguin
## art and real phase-driven weighted bones, one mesh ripple, no AI bodies, lights or sound.
const SCENIC_POSE := preload("res://scripts/visual/walter_scenic_pose.gd")
const PENGUIN := "res://assets/models/folk/walter.glb"
const LOOK_IN := 24.0
const LOOK_OUT := 29.0
const WATER_LAP := 8.4
const WALK_TIME := 2.1
const START_SWIM := 6.9
const END_SWIM := START_SWIM+WATER_LAP
const PERIOD := 24.8
var bird: Node3D
var anatomy:=SCENIC_POSE.new()
var ring: MeshInstance3D
var rim: StandardMaterial3D
var shelf: Vector3
var entry: Vector3
var into: Vector3
var flats := PackedFloat32Array()
var time := 0.0
var _scan := 0.0
var active := false
var mode := "shore"


## [terrain]: anything with a visual_surface_y(x, z, samples), so a piece of land of its own will do (scripts/world/farm_place.gd)
static func add_to(scene: Node3D, terrain, samples: PackedVector3Array, pool: Vector3, radii: Vector2, lookout: Vector3) -> void:
	var loc := _shelf(terrain,samples,pool,radii,lookout)
	if loc.is_empty():
		return
	var life = new()
	life.name = "TarnShoreLife"
	life.shelf = loc[0]
	life.entry = loc[1]
	life.flats = loc[2]
	var dir: Vector3 = pool - life.entry
	dir.y = 0.0
	life.into = dir.normalized()
	scene.add_child(life)
	life._make()


## Find a real waterline cut where dry rock is gentle enough to stand on,
## and the view from the trail is above the shaping bank.
static func _shelf(terrain, source: PackedVector3Array, pool: Vector3, radii: Vector2, lookout: Vector3) -> Array:
	# Start on the northwest side visible from the lookout; never overlap the
	# inlet southeast of this shelf or the outlet on the far bank.
	for dir: Vector2 in [Vector2(-.54,-.84),Vector2(-.83,-.56), Vector2(-.97,-.25),Vector2(-.26,-.96),Vector2(0,-1)]:
		var edge := Vector3(dir.x*radii.x,0,dir.y*radii.y)
		for r in range(83,113,3):
			var at := pool + edge * (float(r)*.01)
			var dry: float = terrain.visual_surface_y(at.x,at.z,source)
			if dry < pool.y+.035 or dry > pool.y+.50:
				continue
			at.y = dry + .018
			var surface := pool + edge * (float(r)*.01-.21)
			var front: float = terrain.visual_surface_y(surface.x,surface.z,source)
			if front > pool.y-.26:
				continue
			var clear := true
			var normal := edge.normalized()
			var side := normal.cross(Vector3.UP)
			for a: Vector3 in [at+normal*.16,at-normal*.16,at+side*.18,at-side*.18]:
				if absf(terrain.visual_surface_y(a.x,a.z,source)-dry) > .28:
					clear = false
					break
			if not clear:
				continue
			for j in range(1,15):
				var qp := (lookout+Vector3.UP*1.4).lerp(at+Vector3.UP*.40,float(j)/15.0)
				if qp.y < terrain.visual_surface_y(qp.x,qp.z,source)+.10:
					clear=false
					break
			if not clear:
				continue
			var floors := PackedFloat32Array()
			for j in 21:
				var qp := at.lerp(surface,float(j)/20.0)
				floors.append(terrain.visual_surface_y(qp.x,qp.z,source))
			return [at,surface,floors]
	return []


func _wake_bird() -> void:
	if is_instance_valid(bird):return
	var source:=load(PENGUIN) as PackedScene
	if source==null:return
	bird=source.instantiate() as Node3D
	bird.name = "TarnPenguin"
	bird.scale = Vector3.ONE*.64
	bird.process_mode = Node.PROCESS_MODE_DISABLED
	for mesh: MeshInstance3D in bird.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bird)
	anatomy.setup(bird)
	# The authored model feet are already at the base, as in the hub rig.
	bird.position = shelf

func _make() -> void:
	var disk := TorusMesh.new()
	disk.inner_radius = .29
	disk.outer_radius = .319
	disk.rings = 16
	disk.ring_segments = 5
	rim = StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rim.albedo_color = Color(.75,.88,.91,.34)
	ring = MeshInstance3D.new()
	ring.mesh = disk
	ring.material_override = rim
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.visible = false
	visible = false


func _process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0:
		_scan = .25
		var reach := LOOK_OUT if active else LOOK_IN
		active = false
		for p in get_tree().get_nodes_in_group("pet"):
			if p.controlled and p.visible and p.global_position.distance_squared_to(shelf) < reach*reach:
				active = true
				break
		visible = active
		if active:_wake_bird()
		elif is_instance_valid(bird):
			bird.free();bird=null
			anatomy=SCENIC_POSE.new()
	if not active or not is_instance_valid(bird):
		return
	time = fmod(time+dt,PERIOD)
	var direction := into
	ring.visible = false
	if time < START_SWIM-WALK_TIME or time >= END_SWIM+WALK_TIME:
		mode = "shore"
		bird.position = shelf + Vector3.UP*.012
		direction = into.rotated(Vector3.UP,sin(time*1.53)*.23)
		bird.rotation.x = -.08*sin(time*3.0) - .12*pow(maxf(sin(time*1.87),0.0),6)
	elif time < START_SWIM or time >= END_SWIM:
		mode = "waddle"
		var out := time >= END_SWIM
		var k := (1.0-(time-END_SWIM)/WALK_TIME) if out else (time-START_SWIM+WALK_TIME)/WALK_TIME
		var at := shelf.lerp(entry,k)
		var idx := clampf(k,0.0,1.0)*20.0
		var y := lerpf(flats[floori(idx)],flats[ceili(idx)],fmod(idx,1.0))
		at.y = maxf(entry.y-.15,y)+.022+absf(sin(time*16.0))*.034
		bird.position = at
		bird.rotation.x = .12*sin(time*14.0)
		direction = -into if out else into
	else:
		mode = "paddle"
		var k := (time-START_SWIM)/WATER_LAP
		var side := into.cross(Vector3.UP)
		bird.position = entry + into*(2.2*sin(k*PI)) + side*(.82*sin(k*TAU))
		bird.position.y = entry.y-.15 + .035*sin(time*11.0)
		direction = into*(2.2*PI*cos(k*PI)) + side*(.82*TAU*cos(k*TAU))
		bird.rotation.x = sin(time*6.0)*.11
		var pulse := fmod(time*2.0,1.0)
		ring.position = Vector3(bird.position.x,entry.y+.035,bird.position.z)-direction.normalized()*.15
		ring.scale = Vector3.ONE*(.74+pulse*.71)
		rim.albedo_color = Color(.75,.88,.91,.40*(1.0-pulse))
		ring.visible = true
	anatomy.step(mode,time,dt)
	if direction.length_squared() > .00001:
		bird.rotation.y = atan2(direction.x,direction.z)
