extends Node3D
## Honey Bog pollinators. Only animation, no actors, triggers, hits, or sound.
## Short independent laps begin/end on genuine reed-head geometry.
const SITES := [
	[Vector2(-159.5,-90.5), Vector2(-166.0,-88.0), 10.6, 2.0],
	[Vector2(-178.0,-113.0), Vector2(-172.0,-118.0), 14.3, 3.2],
]
const ENTER := 22.0
const LEAVE := 26.0
var flights: Array[Dictionary] = []
var _scan := 0.0


static func add_to(bog: Node3D, reeds: Array) -> void:
	if reeds.is_empty():
		return
	var life = new()
	life.name = "BogReedBees"
	bog.add_child(life)
	life._build(reeds)


func _build(heads: Array) -> void:
	for i in SITES.size():
		var row: Array = SITES[i]
		var sought: Vector2 = row[0]
		var pool: Vector2 = row[1]
		var perch := Vector3.INF
		var best := 9.0
		for head: Transform3D in heads:
			var tip := head * Vector3(0.0,0.158,0.0)
			var dist := Vector2(tip.x,tip.z).distance_to(sought)
			if dist < best:
				best = dist
				perch = tip + Vector3.UP * 0.075
		if not perch.is_finite():
			continue
		var origin := Vector2(perch.x,perch.z)
		var inwards := (pool - origin).normalized()
		var path := PathFollow3D.new()
		path.name = "ReedBee%d" % [i+1]
		path.rotation_mode = PathFollow3D.ROTATION_NONE
		var rail := Path3D.new()
		var curve := Curve3D.new()
		var side := Vector2(-inwards.y,inwards.x) * (1.0 if i == 0 else -1.0)
		var local_2d := [Vector2.ZERO, inwards*1.3+side*0.58, inwards*3.9+side*1.22,
			inwards*3.95-side*0.65,inwards*1.1-side*0.88,Vector2.ZERO]
		var heights := [0.0,0.52,1.05,0.72,0.28,0.0]
		for k in local_2d.size():
			var p: Vector2 = local_2d[k]
			var v := perch + Vector3(p.x,heights[k],p.y)
			var delta := Vector3.ZERO
			if k > 0 and k < local_2d.size()-1:
				var d: Vector2 = (local_2d[k+1]-local_2d[k-1]) * 0.20
				delta = Vector3(d.x,0.06,d.y)
			curve.add_point(v,-delta,delta)
		rail.curve = curve
		add_child(rail)
		rail.add_child(path)
		var body := Node3D.new()
		path.add_child(body)
		var wing := _bee(body, i)
		rail.visible = false
		flights.append({"rail":rail,"path":path,"body":body,"wing":wing,"perch":perch,"active":false,
			"t":float(i)*5.1,"duration":row[2],"rest":row[3],"resting":false})
	set_process(not flights.is_empty())


static func _bee(bee: Node3D, i: int) -> Array[MeshInstance3D]:
	# Gold/dark banding reads like the native mine bees, without loading a rig
	# or their AI. One opaque body mesh and two simple flapping wings per bee.
	var amber := Color("#df9e31") if i == 0 else Color("#ecb44d")
	var dark := Color("#49342b")
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = 0.79
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 8
	s.rings = 4
	for row in [[Vector3(0,0,0.04),Vector3(0.107,0.090,0.134),amber],
			[Vector3(0,0,0.034),Vector3(0.112,0.095,0.034),dark],
			[Vector3(0,0,0.116),Vector3(0.090,0.077,0.032),dark],
			[Vector3(0,0,-0.084),Vector3(0.073,0.068,0.073),dark]]:
		var src := SurfaceTool.new()
		src.create_from(s,0)
		var arrays := src.commit_to_arrays()
		var ps: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var dims: Vector3 = row[1]
		for n in indices:
			shell.set_color(row[2])
			shell.set_normal((ns[n] / dims).normalized())
			shell.add_vertex(row[0]+ps[n]*dims)
	var core := MeshInstance3D.new()
	core.mesh = shell.commit()
	core.material_override = finish
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bee.add_child(core)

	var wings: Array[MeshInstance3D] = []
	var wing_mesh := SphereMesh.new()
	wing_mesh.radius = 1.0
	wing_mesh.height = 2.0
	wing_mesh.radial_segments = 8
	wing_mesh.rings = 3
	var silk := StandardMaterial3D.new()
	silk.albedo_color = Color("#e2dec7")
	silk.roughness = 0.50
	wing_mesh.material = silk
	for k in [-1.0,1.0]:
		var wing := MeshInstance3D.new()
		wing.mesh = wing_mesh
		wing.scale = Vector3(0.105,0.012,0.056)
		wing.position = Vector3(k*0.104,0.044,-0.018)
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bee.add_child(wing)
		wings.append(wing)
	return wings


func _process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.25
		var pets := get_tree().get_nodes_in_group("pet")
		for f in flights:
			var reach := LEAVE if f.active else ENTER
			var active := false
			for p in pets:
				if p.controlled and p.visible and p.global_position.distance_squared_to(f.perch) < reach*reach:
					active = true
					break
			f.active = active
			f.rail.visible = active
	for f in flights:
		if not f.active:
			continue
		f.t = fmod(f.t+dt,f.duration+f.rest)
		var u := float(f.t)/float(f.duration)
		f.resting = u >= 1.0
		var leg := clampf(u,0.0,1.0)
		f.path.progress_ratio = smoothstep(0.0,1.0,leg)
		var forward: Vector3 = f.rail.curve.sample_baked(minf(f.path.progress+0.08,f.rail.curve.get_baked_length())) - f.path.position
		if forward.length_squared() > 0.00001:
			f.body.rotation.y = atan2(-forward.x,-forward.z)
		f.body.position.y = 0.0 if f.resting else sin(f.t*16.0)*0.044*sin(leg*PI)
		for i in 2:
			var sign_ := -1.0 if i == 0 else 1.0
			f.wing[i].rotation.z = sign_ * (0.17 if f.resting else 0.70*sin(f.t*53.0))
