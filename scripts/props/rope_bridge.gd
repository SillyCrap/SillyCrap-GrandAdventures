extends Node3D
class_name RopeBridge
## A rope-and-plank bridge slung between two peaks: planks on a sagging curve, rope hand-lines on posts at
## each end. Walk on it and it bounces under you (the planks dip where you are and ripple out); it creaks.
## Low (unseen) rails keep you from stepping off by accident, but a jump will take you over.

const FOLEY:=preload("res://scripts/ambient/rail_bridge_foley.gd")
const WIDTH := 1.8
const PLANK := 0.34                  # each plank's length along the bridge
var a := Vector3.ZERO
var b := Vector3.ZERO
var sag := 1.0
class Board:
	var rest: Transform3D
	var t: float
	var slot: int
	var deck: MultiMesh
	var arc: float

var planks: Array[Board] = []
var body: StaticBody3D
var _transport_audio: Node3D
var _creak_poll:=0.
static var _dressed_plank: ArrayMesh
var bounce := 0.0                   # (tests) how much it's been bounced


func _init() -> void:
	add_to_group(&"far_rest_props")


func build(from: Vector3, to: Vector3, sag_ := 1.0, dressed := false, gates := true) -> RopeBridge:      # (gates: the big frames you walk through at either end)
	name = "RopeBridge"
	a = from; b = to; sag = sag_
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := flat.length()
	var yaw := atan2(flat.x, flat.z)
	var across := Vector3(flat.z, 0, -flat.x).normalized()
	var wood := Mats.wood(); var dark := Mats.dark_wood()
	var n := int(length / (PLANK + 0.08))
	# The boards still dip independently. Draw them in two wood finishes
	# and share the bevelled profile even on the exposed high crossings.
	var grain := RandomNumberGenerator.new()
	grain.seed = 8297
	var timber := MultiMesh.new()
	var stained := MultiMesh.new()
	var counts := [0,0]
	for k in n:
		var board := Board.new()
		board.t = (k+0.5)/n
		board.arc = sin(PI * board.t)
		var width := WIDTH * (grain.randf_range(.96,1.07) if dressed else randf_range(.92,1.05))
		var depth := grain.randf_range(.365,.394) if dressed else PLANK
		var roll := grain.randf_range(-.017,.017) if dressed else randf_range(-.03,.03)
		var angles := Vector3(-atan2(slope(board.t),1.0),yaw,roll)
		var size := Vector3(width,.126 if dressed else .07,depth)
		board.rest = Transform3D(Basis.from_euler(angles).scaled_local(size),point(board.t))
		var shade := int((k%8 == 0 or k%9 == 0) if dressed else k%5 == 0)
		board.deck = stained if shade else timber
		board.slot = counts[shade]
		counts[shade] += 1
		planks.append(board)
	for i in 2:
		if counts[i] == 0:
			continue
		var batch := MultiMeshInstance3D.new()
		batch.name = "StainedPlanks" if i else "OakPlanks"
		var deck := stained if i else timber
		deck.transform_format = MultiMesh.TRANSFORM_3D
		deck.mesh = _beveled_deck_plank()
		deck.instance_count = counts[i]
		batch.multimesh = deck
		batch.material_override = dark if i else wood
		add_child(batch)
	for board in planks:
		board.deck.set_instance_transform(board.slot,board.rest)
	var cord := CylinderMesh.new()
	cord.radial_segments = 6
	cord.rings = 0
	cord.height = 1.
	cord.top_radius = 1.
	cord.bottom_radius = 1.
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:                                             # rope hand-lines, and the ropes under
		for h in [0.95, -0.02]:
			var segs := 24
			for k in segs:
				var t0 := float(k) / segs; var t1 := float(k + 1) / segs
				var p0: Vector3 = point(t0) + across * side * (WIDTH * 0.5 + 0.05) + Vector3.UP * h
				var p1: Vector3 = point(t1) + across * side * (WIDTH * 0.5 + 0.05) + Vector3.UP * h
				_rope(lines, cord, p0, p1, (0.047 if h > 0.5 else 0.044) if dressed else (0.035 if h > 0.5 else 0.03))
		for k in range(0, 13):                                           # ties from hand-line to deck
			var t := float(k) / 12.0
			var base: Vector3 = point(t) + across * side * (WIDTH * 0.5 + 0.05)
			_rope(lines, cord, base, base + Vector3.UP * 0.95, 0.02)
	var rigging := MeshInstance3D.new()
	rigging.name = "HandLinesAndTies"
	rigging.mesh = lines.commit()
	rigging.material_override = Mats.fiber_finish(true)
	add_child(rigging)
	for end in [[a, 0.0], [b, 1.0]]:                                    # posts at each end
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new(); var pm := CylinderMesh.new()
			pm.radial_segments = 12
			pm.rings = 0
			pm.top_radius = 0.1; pm.bottom_radius = 0.13; pm.height = 1.9; pm.material = dark
			post.mesh = pm
			post.position = (end[0] as Vector3) + across * side * (WIDTH * 0.5 + 0.12) + Vector3.UP * 0.75
			add_child(post)
	if dressed:
		_build_trestles(across, length, wood, dark, gates)
	body = StaticBody3D.new()                                            # what you walk on
	add_child(body)
	var segs2 := maxi(6, int(length / 1.2))
	for k in segs2:
		var t0 := float(k) / segs2; var t1 := float(k + 1) / segs2
		var p0 := point(t0); var p1 := point(t1)
		var d := p1 - p0
		var mid := (p0 + p1) * 0.5
		var basis := Basis.looking_at(d.normalized(), Vector3.UP)
		for part in [[Vector3(WIDTH + 0.1, 0.2, d.length() + 0.06), Vector3(0, -0.13, 0)],
				[Vector3(0.12, 0.96, d.length() + .055), Vector3(-(WIDTH * 0.5 + 0.05), 0.45, 0)],
				[Vector3(0.12, 0.96, d.length() + .055), Vector3(WIDTH * 0.5 + 0.05, 0.45, 0)]]:
			var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = part[0]
			cs.shape = bs
			cs.transform = Transform3D(basis, mid + basis * (part[1] as Vector3))
			body.add_child(cs)
	_transport_audio=FOLEY.new()
	_transport_audio.name="BridgeContactFoley"
	add_child(_transport_audio)
	return self


## Visible reinforcements only; the original baked deck and rail colliders don't move.
func _build_trestles(across: Vector3, length: float, wood: Material, dark: Material, gates := true) -> void:
	var forward := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
	var rope := Mats.fiber_finish(true)
	var tie := Mats.dark_wood()
	var edge := WIDTH * 0.5 + 0.24
	var panels := maxi(4, roundi(length / 3.7))
	for k in range(1, panels):
		var t := float(k) / panels
		var center := point(t)
		_bar(center - across * (edge + 0.12) - Vector3.UP * 0.225,
			center + across * (edge + 0.12) - Vector3.UP * 0.225, 0.23, 0.22, dark)
		for side in [-1.0, 1.0]:
			var stanchion := center + across * (WIDTH * 0.5 + 0.18) * float(side)
			_bar(stanchion - Vector3.UP * 0.25, stanchion + Vector3.UP * 1.04, 0.113, 0.10, dark)
			_bar(stanchion + Vector3.UP * 0.83, stanchion + Vector3.UP * 0.91, 0.145, 0.14, rope)
			var start_bay := point(float(k - 1) / panels) + across * edge * float(side)
			var end_bay := center + across * edge * float(side)
			_bar(start_bay - Vector3.UP * 0.17, end_bay - Vector3.UP * 0.41, 0.102, 0.13, dark)
	for side in [-1.0, 1.0]:
		for k in panels:
			var p := point(float(k) / panels) + across * edge * float(side) - Vector3.UP * 0.42
			var q := point(float(k + 1) / panels) + across * edge * float(side) - Vector3.UP * 0.42
			_bar(p, q, 0.16, 0.15, dark)
	if not gates:
		return
	for end in [0.0, 1.0]:
		var t: float = end
		var shore := point(t)
		var toward_land := forward * (-1.0 if t == 0.0 else 1.0)
		var left := shore - across * (edge + 0.1)
		var right := shore + across * (edge + 0.1)
		for p in [left, right]:
			var pier: Vector3 = p
			_bar(pier - Vector3.UP * 0.6, pier + Vector3.UP * 2.22, 0.27, 0.25, dark)
			_bar(pier + Vector3.UP * 0.88, pier + Vector3.UP * 1.04, 0.34, 0.32, rope)
			_bar(pier + Vector3.UP * 2.14, pier + Vector3.UP * 2.27, 0.36, 0.35, tie)
			_bar(pier + toward_land * 0.83 - Vector3.UP * 0.29, pier + Vector3.UP * 0.92, 0.15, 0.16, wood)
		_bar(left - across * 0.19 + Vector3.UP * 2.23, right + across * 0.19 + Vector3.UP * 1.58,
			0.23, 0.23, dark)
		# High lintels stay well clear of the deck; players pass between the two anchor frames.


func _bar(p: Vector3, q: Vector3, width: float, depth: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var timber := BoxMesh.new()
	timber.size = Vector3(width, p.distance_to(q), depth)
	timber.material = mat
	mi.mesh = timber
	mi.transform = Transform3D(_basis_y_to((q - p).normalized()), (p + q) * 0.5)
	add_child(mi)


static func _beveled_deck_plank() -> ArrayMesh:
	if _dressed_plank != null:
		return _dressed_plank
	const OUTLINE = [Vector2(-0.45, -0.5), Vector2(0.45, -0.5), Vector2(0.5, -0.43),
		Vector2(0.5, 0.43), Vector2(0.45, 0.5), Vector2(-0.45, 0.5), Vector2(-0.5, 0.43), Vector2(-0.5, -0.43)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var sections: Array[PackedVector3Array] = []
	for j in 4:
		var layer := PackedVector3Array()
		var y: float = [-0.5, -0.29, 0.27, 0.5][j]
		var taper := 0.95 if j == 0 or j == 3 else 1.0
		for p in OUTLINE:
			layer.append(Vector3(p.x * taper, y, p.y * taper))
		sections.append(layer)
	for j in 3:
		for k in OUTLINE.size():
			var n := (k + 1) % OUTLINE.size()
			var a := sections[j][k]
			var b := sections[j + 1][k]
			var c := sections[j + 1][n]
			var d := sections[j][n]
			_plank_tri(st, a, c, b, true)
			_plank_tri(st, a, d, c, true)
	for k in OUTLINE.size():
		var n := (k + 1) % OUTLINE.size()
		_plank_tri(st, Vector3(0.0, 0.5, 0.0), sections[3][k], sections[3][n], false)
		_plank_tri(st, Vector3(0.0, -0.5, 0.0), sections[0][n], sections[0][k], false)
	st.generate_normals()
	st.generate_tangents()
	st.index()
	_dressed_plank = st.commit()
	return _dressed_plank


static func _plank_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, side: bool) -> void:
	var edge := b - a
	var next := c - a
	var vertical_uv := side and absf(edge.cross(next).z) > absf(edge.cross(next).x)
	for p in [a, b, c]:
		var q: Vector3 = p
		var uv := Vector2(q.x, q.z)
		if side:
			uv = Vector2(q.x if vertical_uv else q.z, q.y)
		st.set_uv(uv + Vector2(0.5, 0.5))
		st.add_vertex(q)


## A point on the deck, [t] 0 at one end, 1 at the other: a straight run with a sag in the middle.
func point(t: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)


func slope(t: float) -> float:
	var e := 0.01
	var p0 := point(maxf(t - e, 0.0)); var p1 := point(minf(t + e, 1.0))
	var run := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	return (p1.y - p0.y) / maxf(run, 0.001)


func _rope(batch: SurfaceTool, cord: CylinderMesh, p0: Vector3, p1: Vector3, r: float) -> void:
	var basis := _basis_y_to((p1-p0).normalized()).scaled_local(Vector3(r,p0.distance_to(p1),r))
	batch.append_from(cord,0,Transform3D(basis,(p0+p1)*.5))


func _basis_y_to(d: Vector3) -> Basis:
	var x := d.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = d.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(d).normalized()
	return Basis(x, d, z)


## The bounce: anyone on it pushes the planks down where they stand, rippling out either side.
var sway := 0.0                       # how far the middle's swinging in the wind (m)


func _process(dt: float) -> void:
	var on: Array[float] = []
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var length_sq := maxf(.0001,ab.length_squared())
	var start := Vector2(a.x,a.z)
	for group in [&"pet",&"folk"]:
		for f in get_tree().get_nodes_in_group(group):
			var fp: Vector3 = f.global_position
			var offset := Vector2(fp.x,fp.z) - start
			var t := clampf(offset.dot(ab)/length_sq,0.0,1.0)
			if (offset-ab*t).length_squared() < WIDTH*WIDTH and absf(fp.y-point(t).y) < 1.2:
				on.append(t)
	var tt := Time.get_ticks_msec() / 1000.0
	# the wind: the bridge swings a little sideways in it, most in the middle, more in a gust
	var wind = get_node_or_null("/root/Wind")
	var across := Vector3(-(b.z - a.z), 0, b.x - a.x).normalized()
	var blow := 0.0
	if wind:
		var wv: Vector3 = wind.at((a + b) * 0.5)
		blow = clampf(absf(wv.dot(across)) * 0.03 + wind.gust * 0.12, 0.0, 0.3) * signf(wv.dot(across) + 0.001)
	sway = lerpf(sway, blow, minf(1.0, dt * 0.8))
	var drift := across * (sway + sin(tt * .9)*absf(sway)*.4)
	for board in planks:
		var dip := 0.0
		for t in on:
			var gap := absf(board.t-t)
			dip += .22*exp(-196.0*gap*gap) + .06*sin(tt*9.0-gap*30.0)*exp(-gap*8.0)
		# The walkway collider stays at its rest height. Keep the single
		# footfall, but soften extra load when all five crowd the same board.
		if dip > .24:
			dip = .24 + .08*(1.0-exp(-12.5*(dip-.24)))
		bounce += absf(dip)*dt
		var xf := board.rest
		xf.origin += drift*board.arc
		xf.origin.y += sin(tt*1.3 + board.t*6.0)*.015 - dip
		board.deck.set_instance_transform(board.slot,xf)

## Sound reads authentic physical support in physics time, independently of
## the original visual board dip loop above. No collider or deck pose edits.
func _deck_support(f:CharacterBody3D,guest:bool)->bool:
	if not f.is_visible_in_tree() or ("roster_dormant" in f and f.get("roster_dormant")==true) or ("hidden_for_player" in f and f.get("hidden_for_player")==true):return false
	# Guest visible puppet feet are presentation, not gameplay authority;
	# they still need actual deck support and a non-airborne pose.
	var puppet:bool="puppet" in f and f.get("puppet")==true
	if puppet:
		if not guest or absf(f.velocity.y)>=.45:return false
	elif not f.is_on_floor():return false
	var ray:=PhysicsRayQueryParameters3D.create(f.global_position+Vector3.UP*.18,f.global_position-Vector3.UP*.23,body.collision_layer,[f.get_rid()])
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider==body and hit.normal.y>.55 and absf(hit.position.y-f.global_position.y)<.17

func _physics_process(dt:float)->void:
	if not is_instance_valid(body) or not is_instance_valid(_transport_audio):return
	_creak_poll+=dt
	if _creak_poll<.12:return
	var elapsed:=_creak_poll;_creak_poll=0.
	var ear:=FOLEY.listener(self)
	if not is_instance_valid(ear):
		_transport_audio.bridge_step(elapsed,0.,Vector3.INF,Vector3.INF,sway,null);return
	var ab:=Vector2(b.x-a.x,b.z-a.z)
	var length_sq:=maxf(.0001,ab.length_squared())
	var start:=Vector2(a.x,a.z)
	var local_ear:=to_local(ear.global_position)
	var ear_t:=clampf((Vector2(local_ear.x,local_ear.z)-start).dot(ab)/length_sq,0.,1.)
	if ear.global_position.distance_squared_to(to_global(point(ear_t)))>FOLEY.BRIDGE_REACH*FOLEY.BRIDGE_REACH:
		_transport_audio.bridge_step(elapsed,0.,Vector3.INF,Vector3.INF,sway,null);return
	var main=get_tree().get_first_node_in_group(&"stiffles_graphics_host")
	var guest:bool=is_instance_valid(main) and main.get("guest")==true
	var weight_total:=0.
	var supported:Dictionary={}
	var centroid:=Vector3.ZERO
	var closest:=Vector3.INF
	var best:=INF
	for group in [&"pet",&"folk"]:
		for actor in get_tree().get_nodes_in_group(group):
			if not actor is CharacterBody3D or supported.has(actor.get_instance_id()):continue
			var local:=to_local(actor.global_position)
			var offset:=Vector2(local.x,local.z)-start
			var t:=offset.dot(ab)/length_sq
			if t<0. or t>1. or (offset-ab*t).length_squared()>1.21:continue
			if absf(local.y-point(t).y)>.42 or not _deck_support(actor,guest):continue
			supported[actor.get_instance_id()]=true
			# Same per-actor deck dip coefficient as the original visual, with
			# less tension at the anchors; focus the sound at real loaded boards.
			var weight:=.22*(.35+.65*sin(PI*t))
			var at:=to_global(point(t))
			weight_total+=weight;centroid+=at*weight
			var d:=at.distance_squared_to(ear.global_position)
			if d<best:best=d;closest=at
	if weight_total>.001:centroid/=weight_total
	else:centroid=Vector3.INF
	_transport_audio.bridge_step(elapsed,minf(weight_total,.65),closest,centroid,sway,ear)
