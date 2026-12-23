extends Node3D
## Honey Bog pollinators. Only animation, no actors, triggers, hits, or sound.
## Short independent laps begin/end on genuine reed-head geometry.
const SITES := [
	[Vector2(-159.5,-90.5), Vector2(-166.0,-88.0), 10.6, 2.0],
	[Vector2(-178.0,-113.0), Vector2(-172.0,-118.0), 14.3, 3.2],
]
const ENTER := 22.0
const LEAVE := 26.0
const BUZZ_HZ := 14.0
const DETAIL_REACH := 8.0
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
		var rig := preload("res://scripts/reed_pollinator.gd").new()
		body.add_child(rig)
		var wing: Array[Node3D] = rig.build(i)
		var streak := _buzz_streak(body)
		rail.visible = false
		flights.append({"rail":rail,"path":path,"body":body,"rig":rig,"wing":wing,"streak":streak,"near":false,"perch":perch,"active":false,
			"t":float(i)*5.1,"duration":row[2],"rest":row[3],"resting":false})
	set_process(not flights.is_empty())


# The same worker body is used by the four Bee-lantis courier flights.
# Preserve their existing constructor/wing API; their owner still drives
# travel and primary wing beats, while the new body has independent limbs.
static func _bee(bee: Node3D,i:int)->Array[Node3D]:
	var rig:=preload("res://scripts/reed_pollinator.gd").new()
	bee.add_child(rig)
	rig.automatic_flight=true
	return rig.build(i)

static var _streak_mesh: ArrayMesh
static func _buzz_streak(bee: Node3D) -> MeshInstance3D:
	if _streak_mesh==null:
		var mat:=StandardMaterial3D.new()
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo=true
		var strips:=SurfaceTool.new()
		strips.begin(Mesh.PRIMITIVE_TRIANGLES)
		strips.set_material(mat)
		# Two tiny tapered marks beyond each hinge. They cue a fast beat without
		# drawing an extra wing or a large glow over the player.
		for sign_: float in [-1.,1.]:
			for i in 2:
				var z:=.052+float(i)*.035
				var a:=Vector3(sign_*.123,-.012-i*.017,z)
				var b:=Vector3(sign_*(.243-i*.044),.086-i*.021,z+.026)
				var middle:=a.lerp(b,.42)
				var w:=Vector3(0,.009,.015)
				var clear:=Color(.97,.91,.70,0.)
				var tint:=Color(.97,.91,.70,.20-float(i)*.05)
				for j in [a,middle+w,middle-w,middle+w,b,middle-w]:
					strips.set_color(clear if j==a or j==b else tint)
					strips.add_vertex(j)
		_streak_mesh=strips.commit()
	var mesh:=MeshInstance3D.new()
	mesh.name="WingBuzz"
	mesh.mesh=_streak_mesh
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.visible=false
	bee.add_child(mesh)
	return mesh


func _process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.25
		var pets := get_tree().get_nodes_in_group("pet")
		for f in flights:
			var reach := LEAVE if f.active else ENTER
			var active := false
			var near := false
			for p in pets:
				if p.controlled and p.visible:
					active = active or p.global_position.distance_squared_to(f.perch)<reach*reach
					near = near or p.global_position.distance_squared_to(f.body.global_position)<DETAIL_REACH*DETAIL_REACH
			f.active = active
			f.near = near
			f.rail.visible = active
			if not active:
				f.streak.visible=false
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
		var beat := float(f.t)*TAU*BUZZ_HZ
		f.streak.visible = f.near and not f.resting
		f.streak.rotation.x=.10*sin(beat)
		for i in 2:
			var sign_ := -1.0 if i == 0 else 1.0
			f.wing[i].rotation.z = sign_ * (0.17 if f.resting else 0.66*sin(beat))
		f.rig.pose(float(f.t),f.resting)

