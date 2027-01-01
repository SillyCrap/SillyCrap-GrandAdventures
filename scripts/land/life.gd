extends Node
## Makes the land notice who's on it. Leaves part round them and trees they've knocked swing till they've had enough; snow and mud take
## their footprints, grass lies down behind them; mud holds on to their feet; loose snow gives way at the edge of a drop.
##
##   poke(where, which way)      sets a tree swinging, from anywhere
##   swipe(tree, where, which way)   a punch at whatever grows there
##   under(tree, where)          what's underfoot: {} off the land, or {"snow", "mud", "wet", "green", "road", "scree", "land", "things"}
##   A pet's meta "underfoot" says how fast it can go there (pet.gd), and is_on(p) whether the land's looking after its footprints.

const TREAD := preload("res://scripts/land/tread.gd")
const WATER := preload("res://scripts/land/features/water.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const CONTACT_DORMANT := &"far_rest_land_contact_dormant"
const PHYSICS_SETTING := preload("res://scripts/visual/asset_physics.gd")
const PRINT_SETTING := preload("res://scripts/visual/snow_footprints.gd")
static var _me: Node
var at := PackedVector3Array()
var off := PackedVector3Array()
var speed := PackedVector3Array()
var movers := PackedVector4Array()
var steps := {}                           # who -> [how far since the last step, which foot, how far since the last bit of trail, was in the air, fell how fast]
var _next := 0
var _still := false
var _t := 0.0
var _creak := 12.0


static func wake(tree: SceneTree) -> void:
	if not is_instance_valid(_me): _me = new(); _me.name = "LandLife"; tree.root.add_child.call_deferred(_me)


static func is_on(p: Node) -> bool: return is_instance_valid(_me) and p.has_meta(&"underfoot")


static func poke(where: Vector3, shove: Vector3) -> void:
	if not is_instance_valid(_me): return
	var i: int = _me._next
	for k in 8: if _me.at[k].distance_to(where) < 0.6: i = k
	if i == _me._next: _me._next = (i + 1) % 8; _me.off[i] = Vector3.ZERO; _me.speed[i] = Vector3.ZERO
	_me.at[i] = where; _me.speed[i] += shove * 5.0; _me._still = false


## Somebody's swung at what grows there, solid or not: a punch, a butt, a bottle. Trees and bushes shake and lose their snow; ferns, reeds and grass
## are knocked flat for a moment and what's lying round them flies up. True if there was a tree or a bush.
static func swipe(tree: SceneTree, where: Vector3, way: Vector3, hard := 1.0, reach := 1.3) -> bool:
	var hit := false; way = Vector3(way.x, 0, way.z).normalized() * hard
	for t in tree.get_nodes_in_group("land_things"):
		for i in t.around(where, reach): t.knock(i, way * 0.6); hit = true
	if hit: return true
	var u := under(tree, where)
	if u.is_empty() or (u.snow < 0.1 and u.green < 0.1): return false
	poke(where, way * 0.5); var bits = load("res://scripts/effects/bits.gd").of(u.things); var low := where; low.y = u.y
	if u.snow > 0.15:
		for k in 6: bits.throw(low + Vector3(randf_range(-0.4, 0.4), 0.15, randf_range(-0.4, 0.4)), way * randf_range(0.8, 2.2) + Vector3.UP * randf_range(1.0, 2.4), Vector3.ONE * randf_range(0.05, 0.13), Color(0.93, 0.955, 0.99), "snow")
	else: bits.burst(low + Vector3.UP * 0.3, "leaf", Color("55703c"), 5, way + Vector3.UP, Vector3.ONE * 0.3, 1.6)
	return false


static func under(tree: SceneTree, where: Vector3) -> Dictionary:
	return _under_things(where,tree.get_nodes_in_group("land_things"))


static func _under_things(where:Vector3,things:Array)->Dictionary:
	for t in things:
		var here: Vector3 = t.to_local(where); var g = t.land.g
		if not g.box().has_point(Vector2(here.x, here.z)):continue
		var floor_:float=g.height(here.x,here.z)
		if absf(here.y-floor_)>1.6:continue
		var out := {"land": t.land, "things": t, "y": t.to_global(Vector3(here.x, floor_, here.z)).y}
		for l in ["snow", "mud", "wet", "green", "road", "scree"]: out[l] = g.read(g.layer(l), here.x, here.z)
		return out
	return {}


func _init() -> void: at.resize(8); off.resize(8); speed.resize(8); movers.resize(8)


## Per-physics-frame broadphase snapshot of the static land Things. The original
## query inverted the same global transform twice per actor/candidate and grew
## its unchanged rectangle every time. Store these exact operands once per
## tick (not persistently, so moved/reparented/added regions work next tick).
static func _proximity_snapshot(things: Array) -> Array:
	var entries: Array = []
	for t in things:
		var world:Transform3D=t.global_transform
		var box:Rect2=t.land.g.box()
		entries.append([world.affine_inverse(),box.grow(2.0),t,box,world])
	return entries


static func _near_land(where: Vector3, entries: Array) -> bool:
	for entry in entries:
		var local: Vector3 = (entry[0] as Transform3D) * where
		if (entry[1] as Rect2).has_point(Vector2(local.x, local.z)):
			return true
	return false


## Same original underfoot result, including first-overlapping owner,
## using the immutable transforms/boxes from this physics tick.
static func _under_entries(where:Vector3,entries:Array)->Dictionary:
	for entry in entries:
		var here:Vector3=(entry[0] as Transform3D)*where
		if not (entry[3] as Rect2).has_point(Vector2(here.x,here.z)):continue
		var t:Node3D=entry[2];var g=t.land.g
		var floor_:float=g.height(here.x,here.z)
		if absf(here.y-floor_)>1.6:continue
		var out:Dictionary={"land":t.land,"things":t,"y":((entry[4] as Transform3D)*Vector3(here.x,floor_,here.z)).y}
		for l in ["snow","mud","wet","green","road","scree"]:out[l]=g.read(g.layer(l),here.x,here.z)
		return out
	return {}


## Bound only exact WATER.depth's support, not a region's visible or
## physics boundary. Rivers can extend beyond the land grid; the same
## immutable path bounds are built by Path.ready for native and baked
## rows. A polygon lake's round-indexed cell can extend half a grid step
## beyond its ordinary rect, while radial lakes use their actual ring.
## Missing/unrecognized operands deliberately bypass the new broadphase.
static func _water_bounds(land)->Variant:
	var box:=Rect2();var first:=true
	for r in land.rivers:
		var line=r.get("line")
		if not is_instance_valid(line) or not "_query_bounds" in line:return null
		if line._near.is_empty():continue # near() returns INF even before ready
		var b:Rect2=line._query_bounds
		if not b.has_area() or not b.is_finite():return null
		box=b if first else box.merge(b);first=false
	for l in land.lakes:
		var b:Rect2
		if l.has("inside"):
			b=land.g.box().grow(float(land.g.step)*0.5+0.01)
		elif l.has("ring") and l.ring.size()==40 and l.get("at") is Vector2:
			var reach:float=float(l.ring.max())+.51
			if reach<=0.0 or not is_finite(reach):return null
			b=Rect2(l.at-Vector2.ONE*reach,Vector2.ONE*reach*2.)
		else:return null
		if not b.has_area() or not b.is_finite():return null
		box=b if first else box.merge(b);first=false
	return box


static func _water_snapshot(things:Array)->Array:
	var entries:Array=[]
	for t in things:
		if t.land.rivers.is_empty() and t.land.lakes.is_empty():continue
		entries.append([t,t.global_transform.affine_inverse(),_water_bounds(t.land)])
	return entries


static func _water_at(entry:Array,where:Vector3)->Vector2:
	var local:Vector3=(entry[1] as Transform3D)*where
	var bounds:Variant=entry[2]
	if bounds is Rect2 and not bounds.has_point(Vector2(local.x,local.z)):return Vector2(0.0,-INF)
	return WATER.depth(entry[0].land,local)


## Only FarRest's explicitly sleeping actors may skip contact work.
## A body externally woken before the next FarRest tick immediately resumes.
static func _contact_active(p:Node) -> bool:
	return p is CharacterBody3D and p.is_visible_in_tree() and not (p.get_meta(CONTACT_DORMANT,false) and not p.is_physics_processing())


func _physics_process(dt: float) -> void:
	var m := load("res://scripts/land/plants.gd").paint() as ShaderMaterial; var most := 0.0; var k := 0; _t += dt; var look := _t > 0.10; TREAD.one().turn(dt)
	if look: _t = 0.0
	for i in 8:
		speed[i] += (-off[i] * 46.0 - speed[i] * 1.6) * dt; off[i] = (off[i] + speed[i] * dt).limit_length(0.8); most = maxf(most, off[i].length() + speed[i].length() * 0.1); movers[i] = Vector4.ZERO
	var things: Array = get_tree().get_nodes_in_group("land_things")
	if not things.is_empty():
		var proximity: Array = []
		var water_regions:=_water_snapshot(things)
		for p in get_tree().get_nodes_in_group("pet") + get_tree().get_nodes_in_group("folk"):
			if not _contact_active(p): continue
			var tall: float = p.body_h if "body_h" in p else p.height if "height" in p else 1.2; var where: Vector3 = p.global_position
			if proximity.is_empty(): proximity = _proximity_snapshot(things)
			var near := _near_land(where, proximity)
			if not near:
				if p.has_meta(&"underfoot"): p.remove_meta(&"underfoot")
				continue
			if k < 8: movers[k] = Vector4(where.x, where.y + tall * 0.35, where.z, tall * 0.40); k += 1
			var wet := false
			for entry in water_regions:
				var t:Node3D=entry[0]
				var q: Vector2 = _water_at(entry,where)
				if q.x > 0.06: wet = true; LIQUID.wade(p, q.x, "water", t.to_global(Vector3(0, q.y, 0)).y, dt)
			if not wet:
				if p.has_meta(&"wading"): p.remove_meta(&"wading")
				_tread(p, tall, dt, proximity)
			if look and p.velocity.length() > 1.2:
				for t in things:                                                  # (brushing past a bush, or a low bough: the snow comes off)
					var i: int = t.nearest(where + Vector3.UP * 0.3, 0.5 + tall * 0.45)
					if i < 0: continue
					t.shed(i); if p.velocity.length() > 5.0: poke(t.to_global(t.list[i][4].origin), p.velocity.limit_length(9.0) * 0.05)
		_creak -= dt
		if _creak < 0.0: _creak = randf_range(9.0, 26.0); things.pick_random().creak()
	if k == 0 and most < 0.01:
		if not _still: _still = true; m.set_shader_parameter("stirred", false)
		return
	_still = false; m.set_shader_parameter("stirred", true); m.set_shader_parameter("movers", movers); m.set_shader_parameter("stirs", at); m.set_shader_parameter("shoves", off)


## Somebody's feet.
func _tread(p: CharacterBody3D, tall: float, dt: float, entries:Array) -> void:
	if not steps.has(p): steps[p] = [0.0, false, 0.0, false, 0.0]; p.tree_exited.connect(func(): steps.erase(p), CONNECT_ONE_SHOT)
	var s: Array = steps[p]; var v := p.velocity; var flat := Vector2(v.x, v.z); var where := p.global_position
	if not p.is_on_floor(): s[3] = true; s[4] = minf(s[4], v.y); return
	var landed: bool = s[3] and s[4] < -3.0; var hard := clampf(-s[4] / 12.0, 0.0, 1.0); s[3] = false; s[4] = 0.0; s[0] += flat.length() * dt; s[2] += flat.length() * dt
	var stride := tall * (0.42 if flat.length() < 4.0 else 0.6)
	if s[0] < stride and s[2] < 0.2 and not landed: return
	var u := _under_entries(where,entries)
	if u.is_empty():
		if p.has_meta(&"underfoot"): p.remove_meta(&"underfoot")
		s[0] = 0.0; s[2] = 0.0; return
	var make_traces := PRINT_SETTING.enabled() or PHYSICS_SETTING.enabled()
	var mud: float = u.mud * (1.0 - u.snow); p.set_meta(&"underfoot", 1.0 - 0.42 * smoothstep(0.3, 0.8, mud) - 0.16 * smoothstep(0.5, 1.0, u.snow)); var tread = TREAD.one(); var way := flat.limit_length(4.0) / 4.0; var ahead := flat.normalized() if flat.length() > 0.3 else Vector2(0, 1); var fx := get_tree().get_first_node_in_group("snowfx"); var sfx = get_tree().root.get_node_or_null("Sfx"); var slide: bool = p.get("scooting") == true
	if s[2] >= 0.2:                                                              # their way through: a trough in the snow, a parting in the grass
		s[2] = 0.0
		if make_traces:tread.press(where, tall * (0.34 if slide else 0.20), 0.85 if slide else 0.34, way)
	if landed:
		if make_traces:tread.press(where, tall * (0.26 + 0.22 * hard), 0.75 + 0.25 * hard, Vector2.ZERO)
		if mud > 0.35:
			_splat(p, where, 5 + int(9 * hard), 1.4 + 2.2 * hard)
			if sfx: sfx.play("squish", where, -4.0, 0.7)
		elif u.snow > 0.3 and fx: fx.puff(where, 0.5 + hard)
		u.things.shaken(where, hard)
	if s[0] < stride: return
	s[0] = 0.0; s[1] = not s[1]; var foot := where + Vector3(ahead.y, 0, -ahead.x) * tall * (0.12 if s[1] else -0.12); u.things.trod(foot, tall)
	if slide: return
	if make_traces:tread.press(foot, tall * 0.085, 1.0, way, 1.35)
	if mud > 0.35:
		if sfx: sfx.play("squish", foot, -15.0 if flat.length() < 4.0 else -9.0, randf_range(0.65, 0.9))
		_splat(p, foot, 1 if flat.length() < 4.0 else 4, 0.8 + flat.length() * 0.18)
	elif u.wet > 0.7:
		if sfx: sfx.play("plop", foot, -14.0, 1.2)
	elif u.snow > 0.3:
		if sfx: sfx.play("snow_step", foot, -14.0 if flat.length() < 4.0 else -8.0, clampf(1.5 - tall * 0.35, 0.7, 1.3))
		if fx and flat.length() > 4.0: fx.puff(foot, 0.4, -Vector3(ahead.x, 0, ahead.y))
	elif sfx and flat.length() > 1.0:
		# Actual scree under the hoof, not every dry surface or a second step.
		var gravel:bool = u.scree > .40 and u.green < .45
		if not gravel or not sfx.has_method("play_contact") or not sfx.play_contact("gravel",foot,-10.0 if flat.length()<4.0 else -8.0,randf_range(.92,1.08)):
			sfx.play("snow_step", foot, -21.0, 1.7)


func _splat(p: Node3D, where: Vector3, many: int, hard: float) -> void:
	var bits = load("res://scripts/effects/bits.gd").of(p)
	for i in many: bits.throw(where + Vector3(randf_range(-0.1, 0.1), 0.06, randf_range(-0.1, 0.1)), Vector3(randf_range(-0.7, 0.7), randf_range(0.8, 1.6), randf_range(-0.7, 0.7)) * hard, Vector3.ONE * randf_range(0.03, 0.08), Color("4a3423").darkened(randf() * 0.3), "mud")

