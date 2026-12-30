extends Node3D
class_name SkyLife
## Life in the far sky, so the valley never looks frozen:
##  - flocks of Walter's penguins flying in V formation on long loops over the valley and the peaks
##    (low-poly Walters this far off: navy and white, pilot's cap, red scarf; flippers flapped in the shader);
##  - sky lanterns drifting up out of the valley city, swaying, and fading as they climb.
##  - now and then one penguin loses the plot: it drops out of formation, tumbles, and comes flapping
##    all the way in to smack into something in town. Far off it's the low-poly stand-in; once it's
##    close it swaps to the full model. If it pops near you there's a bass thump and a rumble.
## Each is one MultiMesh, so a sky full of them costs a couple of draw calls.

const FLOCKS := [   # centre of the loop, radii (x, z), height, speed (rad/s), birds
	[Vector3(0, 0, 150), Vector2(110, 60), 34.0, 0.05, 9],
	[Vector3(-60, 0, 230), Vector2(80, 45), 52.0, -0.045, 7],
	[Vector3(70, 0, 110), Vector2(60, 70), 24.0, 0.06, 5],
	[Vector3(0, 0, -160), Vector2(140, 50), 70.0, -0.035, 9],
	[Vector3(-120, 0, -40), Vector2(40, 90), 48.0, 0.05, 6],
]
const AIR_ROUTE=preload("res://scripts/world/walter_air_routes.gd")
const HOME_PRIVACY=preload("res://scripts/world/stump_privacy.gd")
var authored_routes:=false
const SKY_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const SKY_REVEAL=preload("res://scripts/world/sky_cloud_reveal.gd")
const SCENIC_POSE := preload("res://scripts/visual/walter_scenic_pose.gd")
const CLOSE_BIRD := "res://assets/models/folk/walter.glb"
const LANTERNS := 60
const LANTERN_TOP := 75.0
# RenderingServer uses these local-space bounds for each view's native frustum.
# Slack amortizes updates instead of changing the custom AABB every frame.
const BOUNDS_SLACK := 12.0
const BIRD_VERTEX_SWAY := 0.5 # maximum authored shader flap (UV.x <= 1)
var _bird_draw_radius := 0.0
var _lantern_draw_radius := 0.0
var _bounds_started := false
var bounds_refreshes := 0 # instrumentation/tests; no frame-rate claim

var penguins: MultiMeshInstance3D
var lanterns: MultiMeshInstance3D
var _bird_data:Array[Color]=[]
var _point_visible:Array[bool]=[]
var _visibility_clock:=0.0
var _last_view_count:=0
var birds: Array = []              # where each penguin is (the MultiMesh is write-only headless)
var flocks: Array = []             # {centre, radii, h, speed, n, a}
var lights: Array = []             # {pos, rise, phase}
var t := 0.0
var next_straggle := 30.0
var straggler: Dictionary = {}     # {node, low, full, vel, target, tumble, flock_k}
var out_k := -1                    # the formation slot the straggler left (hidden till it rejoins)
var rejoin := 0.0
var straggles := 0                 # crashes so far (tests)
var went_close := false            # the straggler swapped to its full model (tests)
var last_thump := 0.0              # how hard the last crash shook the nearest player, 0..1 (tests)
var released := 0                  # lanterns let go so far (tests)
var rng := RandomNumberGenerator.new()


func build(world_routes:=false) -> SkyLife:
	name = "SkyLife"
	rng.seed = 7
	authored_routes=world_routes
	var count := 0
	for i in FLOCKS.size():
		var f:Array=FLOCKS[i]
		var row:Dictionary={"centre": f[0], "radii": f[1], "h": f[2], "speed": f[3], "n": f[4], "a": rng.randf() * TAU}
		if world_routes:
			var r:Array=AIR_ROUTE.ROUTES[i]
			row.merge({"route":i,"speed":r[3],"n":r[4],"label":r[0]},true)
		flocks.append(row)
		count += int(row.n)
	penguins = _instances(penguin_mesh(), count, bird_material())
	for i in count:
		var custom:=Color(rng.randf(),rng.randf_range(0.85,1.2),0,0)
		_bird_data.append(custom)
		_point_visible.append(false)
		penguins.multimesh.set_instance_custom_data(i,custom)
	add_child(penguins)
	lanterns = _instances(lantern_mesh(), LANTERNS, _lantern_shader())
	for i in LANTERNS:
		lights.append({})
		_release(i, rng.randf_range(-18.0, LANTERN_TOP - 5.0))     # already scattered up the sky
	add_child(lanterns)
	_bird_draw_radius = _draw_radius(penguins.multimesh.mesh, 2.2, BIRD_VERTEX_SWAY)
	_lantern_draw_radius = _draw_radius(lanterns.multimesh.mesh, 1.6, 0.0)
	_step(0.0)
	return self


func _instances(mesh: Mesh, n: int, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))   # they move; never cull them wrongly
	return mi


## Circumscribe every possible rotated/scaled mesh vertex, including the bird
## shader's maximum flap along local Y. Never infer visibility from a single
## camera, so split screens and secondary windows keep their independent culling.
static func _draw_radius(mesh: Mesh, scale_: float, shader_y: float) -> float:
	var a := mesh.get_aabb()
	var extent := a.position.abs().max(a.end.abs())
	extent.y += shader_y
	return extent.length() * scale_ + 0.1


func _refresh_bounds(batch: MultiMeshInstance3D, low: Vector3, high: Vector3, radius: float) -> void:
	if not low.is_finite() or not high.is_finite():
		return
	var tight := AABB(low, high - low).grow(radius)
	if not _bounds_started or not batch.custom_aabb.encloses(tight):
		batch.custom_aabb = tight.grow(BOUNDS_SLACK)
		bounds_refreshes += 1


func _process(dt: float) -> void:
	_step(dt)


func _step(dt: float) -> void:
	t += dt
	var bird_low := Vector3(INF, INF, INF); var bird_high := -bird_low
	var k := 0
	var drawn:=0
	var host:=get_tree().root.get_node_or_null("Main") if is_inside_tree() else null
	var preview:=not is_instance_valid(host)
	var views:Array[Camera3D]=[]
	if not preview:views=SKY_INTEREST.cameras(host)
	_visibility_clock-=dt
	var survey:=_visibility_clock<=0.0 or _last_view_count!=views.size() or dt==0.
	if survey:
		_visibility_clock=.15
		_last_view_count=views.size()
	for f in flocks:
		var formation_drawn:=0
		f.a += f.speed * dt
		var lead := _loop(f, f.a)
		var ahead := _loop(f, f.a + signf(f.speed) * 0.02)
		var fwd := (ahead - lead).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var bank := -signf(f.speed) * 0.25                               # leaning into the turn
		var b := Basis.looking_at(fwd, Vector3.UP).rotated(fwd, bank)
		for i in f.n:
			var row: int = (i + 1) / 2
			var side: float = 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
			var at: Vector3 = lead - fwd * row * 2.6 + right * side * row * 2.2
			at.y += sin(t * 0.7 + i * 1.3) * 0.4 - row * 0.3
			var size := 0.0 if k == out_k else 2.2
			# Stable logical point IDs and animation seeds never depend on camera.
			# Only actual visible points occupy the submitted MultiMesh prefix.
			if survey and not preview:_point_visible[k]=SKY_INTEREST.any_view(views,to_global(at),_bird_draw_radius+4.,500.)
			var world_at := to_global(at) if is_inside_tree() else at
			if HOME_PRIVACY.air_allowed(world_at, _bird_draw_radius) and (preview or (_point_visible[k] and size>0.)):
				bird_low=bird_low.min(at);bird_high=bird_high.max(at)
				penguins.multimesh.set_instance_transform(drawn,Transform3D(b.scaled(Vector3.ONE*size),at))
				penguins.multimesh.set_instance_custom_data(drawn,_bird_data[k])
				drawn+=1
				formation_drawn+=1
			if birds.size() <= k:
				birds.append(at)
			birds[k] = at
			k += 1
		if not preview:
			if formation_drawn>0 and HOME_PRIVACY.air_allowed(to_global(lead),6.) and not f.get("was_visible",false) and t>=float(f.get("next_reveal",0.)):
				if is_instance_valid(SKY_REVEAL.put(self,views,to_global(lead),6.)):f.next_reveal=t+5.
			f.was_visible=formation_drawn>0
	penguins.multimesh.visible_instance_count=drawn
	_refresh_bounds(penguins, bird_low, bird_high, _bird_draw_radius)
	_straggler(dt)
	var w = get_node_or_null("/root/Wind") if is_inside_tree() else null
	var drift := Vector3(1.2, 0, 0.4)
	if w != null:
		var v: Vector3 = w.at(Vector3(0, 10, 120))
		drift = Vector3(v.x, 0, v.z) * 0.25
	var lantern_low := Vector3(INF, INF, INF); var lantern_high := -lantern_low
	for i in LANTERNS:
		var l: Dictionary = lights[i]
		l.pos += (Vector3(0, l.rise, 0) + drift) * dt
		if l.pos.y > LANTERN_TOP:
			_release(i, -18.0)
			l = lights[i]
		var sway := Vector3(sin(t * 0.9 + l.phase) * 0.35, 0, cos(t * 0.7 + l.phase) * 0.35)
		var fade := clampf((LANTERN_TOP - l.pos.y) / 25.0, 0.0, 1.0)
		var xf := Transform3D(Basis(Vector3(0, 0, 1), sin(t + l.phase) * 0.08).scaled(Vector3.ONE * 1.6), l.pos + sway)
		lantern_low = lantern_low.min(xf.origin); lantern_high = lantern_high.max(xf.origin)
		lanterns.multimesh.set_instance_transform(i, xf)
		lanterns.multimesh.set_instance_custom_data(i, Color(fade, l.phase, 0, 0))
	_refresh_bounds(lanterns, lantern_low, lantern_high, _lantern_draw_radius)
	_bounds_started = true


# ------------------------------------------------------------------ the one that falls out

func _main():
	var n := get_parent()
	while n != null and not n.has_method("feel"):
		n = n.get_parent()
	return n


## One penguin peels off the back of a formation and heads for town: either smack into something solid,
## or (half the time) a dive at a player: it lands belly-first short of them and toboggans in, ploughing a
## groove in the snow and bowling over anyone in the way. [at] picks the target (tests); [slide] the dive.
func straggle(at = null, slide = null) -> bool:
	if not straggler.is_empty() or birds.is_empty():
		return false
	var main = _main()
	var lv = get_parent().level if get_parent() and "level" in get_parent() else null
	if slide == null:
		slide = rng.randf() < 0.5
	if at == null and slide:
		if main == null or main.players.is_empty():
			return false
		var who: Node3D = main.players[randi() % main.players.size()].pet
		if not HOME_PRIVACY.air_allowed(who.global_position,16.):return false
		if authored_routes and not AIR_ROUTE.allowed(who.global_position,16.):return false
		var from := birds[_tail_bird()] as Vector3
		var flat := Vector3(who.global_position.x - from.x, 0, who.global_position.z - from.z).normalized()
		at = who.global_position - flat * 9.0                            # touch down short of them
		at.y = who.global_position.y + 0.3
	if at == null:
		var spots: Array = lv.flock.targets if lv and lv.flock else []
		if spots.is_empty():
			return false
		var near := Vector3.ZERO
		if main and not main.players.is_empty():
			near = main.players[randi() % main.players.size()].pet.global_position
		spots = spots.duplicate()
		spots.sort_custom(func(a, b): return _spot(a).distance_to(near) < _spot(b).distance_to(near))
		at = _spot(spots[randi() % mini(3, spots.size())])
	var k := _tail_bird()
	if authored_routes:
		var index:=0;var nearest:=INF
		for f in flocks:
			var tail:=index+int(f.n)-1
			var gap:=to_global(birds[tail]).distance_to(at)
			if gap<nearest:nearest=gap;k=tail
			index+=int(f.n)
		if nearest>180. or not AIR_ROUTE.allowed_segment(to_global(birds[k]),at,16.):return false # no distant cross-mountain or sanctuary pursuit
	# The home restriction applies to both authored and legacy route modes.
	if not HOME_PRIVACY.air_segment_allowed(to_global(birds[k]),at,16.):return false
	out_k = k
	var n := Node3D.new(); n.name = "Straggler"
	add_child(n)
	n.global_position = to_global(birds[k])
	var low := MeshInstance3D.new(); low.mesh = penguin_mesh(); low.material_override = penguins.material_override
	low.scale = Vector3.ONE * 2.2
	n.add_child(low)
	straggler = {"node": n, "low": low, "full": null, "wing_cycle": null, "anatomy": null, "vel": Vector3(0,-2,0), "target": at, "tumble":1.6,"dive":slide,"stage":"fly","t":0.0}
	_straggler_visual(straggler, main,0.)
	return true

func _mount_straggler(e:Dictionary)->void:
	if is_instance_valid(e.full) or not ResourceLoader.exists(CLOSE_BIRD):return
	var n:Node3D=e.node
	var full:Node3D=(load(CLOSE_BIRD) as PackedScene).instantiate()
	full.scale=Vector3.ONE*.55
	full.rotation=Vector3(PI*.42,PI,0)
	n.add_child(full)
	n.set_meta("penguin",full)
	e.full=full
	e.anatomy=SCENIC_POSE.new()
	e.anatomy.setup(full)
	for geo in full.find_children("*","GeometryInstance3D",true,false):geo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for anim in full.find_children("*","AnimationPlayer",true,false):
		if anim.has_animation("flap"):
			e.wing_cycle=anim
			anim.active=false
			break

func _straggler_visual(e:Dictionary,main,dt:float)->void:
	var n:Node3D=e.node
	var near:=_nearest(main,n.global_position)
	# Real local gameplay near the drop/slide stays visually present;
	# pure distant points retain only their inexpensive original far mesh.
	var close:=not is_instance_valid(main) or near<(72. if is_instance_valid(e.full) else 60.)
	if close:
		_mount_straggler(e)
	elif is_instance_valid(e.full):
		var old:Node3D=e.full
		e.wing_cycle=null;e.anatomy=null;e.full=null
		if n.has_meta("penguin"):n.remove_meta("penguin")
		old.free()
	var views:Array[Camera3D]=[]
	if is_instance_valid(main):views=SKY_INTEREST.cameras(main)
	var in_view:=not is_instance_valid(main) or SKY_INTEREST.any_view(views,n.global_position,7.,500.)
	e.low.visible=not is_instance_valid(e.full) and (in_view or near<24.)
	if is_instance_valid(e.full):
		e.full.visible=true
		_flight_flap(e,e.stage in ["fly","up"])
	went_close=went_close or is_instance_valid(e.full)


static func _spot(s) -> Vector3:
	return s.global_position + Vector3(0, 1, 0) if s is Node3D else s


## The last bird in the longest formation (never a leader).
func _tail_bird() -> int:
	var k := 0; var best := 0; var best_n := 0
	for f in flocks:
		if f.n > best_n:
			best_n = f.n; best = k + f.n - 1
		k += f.n
	return best


func _straggler(dt: float) -> void:
	if rejoin > 0.0:
		rejoin -= dt
		if rejoin <= 0.0:
			out_k = -1
	if straggler.is_empty():
		next_straggle -= dt
		if next_straggle <= 0.0 and is_inside_tree():
			next_straggle = rng.randf_range(25.0, 45.0)
			straggle()
		return
	var e := straggler
	var n: Node3D = e.node
	if e.stage != "fly":
		if not HOME_PRIVACY.air_segment_allowed(n.global_position,n.global_position+e.vel*dt,12.) or (authored_routes and not AIR_ROUTE.allowed(n.global_position+e.vel*dt)):
			straggler={};n.queue_free();rejoin=2.;return
		_straggler_visual(e,_main(),dt)
		_sliding(e, n, dt)
		return
	var to: Vector3 = e.target - n.global_position
	if e.dive and e.tumble <= 0.0 and to.length() < 2.5:              # touch down: belly first
		e.stage = "slide"
		var flat := Vector3(e.vel.x, 0, e.vel.z)
		var m = _main()
		if m:                                                              # aimed at whoever's nearest
			var best: Node3D = null
			for p in m.all_pets():
				if p.global_position.distance_to(n.global_position) < 16.0 and (best == null or p.global_position.distance_to(n.global_position) < best.global_position.distance_to(n.global_position)):
					best = p
			if best:
				flat = Vector3(best.global_position.x - n.global_position.x, 0, best.global_position.z - n.global_position.z)
		e.vel = flat.normalized() * 13.0 if flat.length() > 0.5 else Vector3(0, 0, 13.0)
		if e.full:
			e.full.visible = true; e.low.visible = false
			if e.wing_cycle:
				e.wing_cycle.stop()
				e.wing_cycle.active = false
			e.anatomy.step("slide",0.0,dt)
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.play("thud", n.global_position, -2.0, 0.8)
			s.rumble_at(n.global_position,0.4,18.0)
		var fx := get_tree().get_first_node_in_group("snowfx")
		if fx:
			fx.puff(n.global_position, 1.0)
		return
	if e.tumble > 0.0:                                                 # oops: dropping out, flailing
		e.tumble -= dt
		e.vel += Vector3(0, -9.0, 0) * dt
		n.rotate_object_local(Vector3.FORWARD, dt * 9.0)
		n.rotate_object_local(Vector3.RIGHT, dt * 4.0)
	else:                                                              # then flapping hard, straight at it
		var speed := clampf(to.length() * 0.35, 9.0, 26.0)
		e.vel = e.vel.lerp(to.normalized() * speed + Vector3(sin(t * 5.0), sin(t * 7.0) * 0.6, 0) * 1.5, minf(1.0, 2.5 * dt))
		if e.vel.length() > 0.1:
			n.look_at(n.global_position + e.vel, Vector3.UP)
		if e.full:
			e.full.rotation.z = sin(t * 24.0) * 0.4
	var proposed:Vector3=n.global_position+e.vel*dt
	if not HOME_PRIVACY.air_segment_allowed(n.global_position,proposed,12.):
		straggler={};n.queue_free();rejoin=2.;return
	if authored_routes:
		if not AIR_ROUTE.allowed(proposed):
			straggler={};n.queue_free();rejoin=2.;return
		var q:=PhysicsRayQueryParameters3D.create(n.global_position,proposed,1)
		var hit:=n.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			n.global_position=hit.position+hit.normal*.16
			_crash(_main(),_nearest(_main(),n.global_position))
			return
	n.global_position = proposed
	# Advance the same point before issuing the local visual lease.
	var main=_main()
	var near:=_nearest(main,n.global_position)
	_straggler_visual(e,main,dt)
	if to.length() < 0.8 or (e.tumble <= 0.0 and e.vel.dot(to) < 0.0 and to.length() < 3.0):
		_crash(main, near)


func _flight_flap(e: Dictionary, awake: bool) -> void:
	var anim: AnimationPlayer = e.wing_cycle
	if anim == null:
		return
	anim.active = awake
	if awake and not anim.is_playing():
		anim.play("flap",.10,1.40)



## Tobogganing along on his belly: a groove in the snow behind, and anyone in the way goes flying.
var bowled := 0                     # players and folk knocked over by a sliding penguin (tests)

func _sliding(e: Dictionary, n: Node3D, dt: float) -> void:
	e.t += dt
	var main = _main()
	match e.stage:
		"slide":
			var space := n.get_world_3d().direct_space_state
			var q := PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 1.5, n.global_position + Vector3.DOWN * 4.0)
			q.collision_mask = 1
			var hit := space.intersect_ray(q)
			if hit:
				n.global_position.y = hit.position.y + 0.18
			var fwd := Vector3(e.vel.x, 0, e.vel.z).normalized()
			var ahead := PhysicsRayQueryParameters3D.create(n.global_position + Vector3.UP * 0.3, n.global_position + Vector3.UP * 0.3 + fwd * 0.9)
			ahead.collision_mask = 1
			if space.intersect_ray(ahead):                                  # into a wall: SMACK
				_crash(main, _nearest(main, n.global_position))
				return
			n.look_at(n.global_position + fwd, Vector3.UP)
			n.global_position += e.vel * dt
			e.vel = e.vel.move_toward(Vector3.ZERO, 3.2 * dt)
			var lv = get_parent().level if "level" in get_parent() else null
			if lv and lv.snow_ground:
				lv.snow_ground.stamp(n.global_position, 0.35, 0.5, 0.45)      # the groove
			if e.full:
				e.full.rotation.z = sin(e.t * 5.0) * 0.12                    # wobbling along
				e.anatomy.step("slide",e.t,dt)
			_bowl(main, n, fwd)
			if e.vel.length() < 1.2:
				e.stage = "dazed"; e.t = 0.0
				Anime.emote(n, "dizzy", 1.4)
		"dazed":
			if e.full:
				e.anatomy.step("dazed",e.t,dt)
			if e.t > 1.4:                                                   # shakes it off and flaps back up
				e.stage = "up"; e.t = 0.0
				e.vel = Vector3(0, 7.0, 0) + (-n.global_transform.basis.z) * 3.0
		"up":
			_flight_flap(e,true)
			n.global_position += e.vel * dt
			if e.full:
				e.full.rotation.z = sin(e.t * 24.0) * 0.4
			if e.t > 5.0:
				straggles += 1
				straggler = {}
				n.queue_free()
				rejoin = 2.0


func _nearest(main, at: Vector3) -> float:
	var near := 1e9
	if main:
		for pl in main.players:
			near = minf(near, pl.pet.global_position.distance_to(at))
	return near


func _bowl(main, n: Node3D, fwd: Vector3) -> void:
	if main == null:
		return
	var at := n.global_position
	var hit_list: Array = n.get_meta("hit", [])
	for p in main.all_pets():
		if p in hit_list or p.global_position.distance_to(at) > 1.3:
			continue
		hit_list.append(p)
		p.knocked(fwd * 1.6)                                               # bowled clean over
		bowled += 1
		last_thump = 1.0
		main.feel(at, 1.0, 6.0)                                            # the pad thuds
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.rumble_at(at,0.9,6.0)
	if main.folk:
		for f in main.folk.all:
			if f in hit_list or not f.visible or f.global_position.distance_to(at) > 1.3:
				continue
			hit_list.append(f)
			f.get_hit(fwd, 8.0, null)
			bowled += 1
	n.set_meta("hit", hit_list)


func _crash(main, _near: float) -> void:
	var n: Node3D = straggler.node
	var at := n.global_position
	straggles += 1
	var lv = get_parent().level if "level" in get_parent() else null
	if lv and lv.flock:
		lv.flock._poof({"node": n, "crash_at": null, "gone": 0.0})       # feathers and a pop
	last_thump = clampf(1.0 - _nearest(main,at) / 18.0, 0.0, 1.0)
	if last_thump > 0.0:
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.rumble_at(at,0.35 + last_thump * 0.65,18.0)                          # the bass bumps
		if main:
			main.feel(at, 1.0, 18.0)                                    # and the pad gives a thud
	straggler = {}
	n.queue_free()
	rejoin = 6.0                                                        # a dazed replacement flies back up


func _loop(f: Dictionary, a: float) -> Vector3:
	if f.has("route"):return AIR_ROUTE.point(int(f.route),a)
	return f.centre + Vector3(cos(a) * f.radii.x, f.h + sin(a * 2.0) * 4.0, sin(a) * f.radii.y)


## A lantern lets go from a rooftop in the valley city.
func _release(i: int, y: float) -> void:
	var z := rng.randf_range(90.0, 240.0)
	var x := rng.randf_range(-90.0, 90.0) * (0.35 + (z - 62.0) / 260.0)
	lights[i] = {"pos": Vector3(x, y, z), "rise": rng.randf_range(0.7, 1.4), "phase": rng.randf() * TAU}
	released += 1


# ------------------------------------------------------------------ meshes

## Walter in flight, far off: a clean low-poly penguin in his colours (his own model came out ragged this
## small). Navy back, white belly, orange beak and feet, his brown pilot's cap with goggles, and his red scarf
## with its tail streaming out behind. Two flat flippers (UV.x = 1 at the tips, which the shader flaps).
static func penguin_mesh() -> Mesh:
	return stand_in_mesh()


static func bird_material() -> ShaderMaterial:
	return _bird_shader()


static func stand_in_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var navy := Color(0.07, 0.1, 0.2); var white := Color(0.95, 0.96, 1.0); var orange := Color(1.0, 0.55, 0.12)
	var cap := Color(0.42, 0.25, 0.12); var red := Color(0.85, 0.12, 0.1); var glass := Color(0.75, 0.85, 0.95)
	var nose := Vector3(0, 0.02, -0.62); var tail := Vector3(0, 0, 0.6)
	var ring: Array = []
	for k in 8:
		var a := TAU * k / 8.0
		ring.append(Vector3(sin(a) * 0.26, cos(a) * 0.23, -0.05))
	for k in 8:
		var a: Vector3 = ring[k]; var b: Vector3 = ring[(k + 1) % 8]
		var col := white if (a.y + b.y) < -0.05 else navy
		_tri(st, nose, b, a, col, 0.0)
		_tri(st, tail, a, b, col, 0.0)
	# the head end: where the body cone is at a given z, scaled out a touch so it sits on top
	var at := func(z: float, k: int, grow: float) -> Vector3:
		var f: float = (z - nose.z) / (-0.05 - nose.z)
		var r: Vector3 = ring[k % 8]
		return Vector3(r.x * f * grow, nose.y + (r.y - nose.y) * f * grow, z)
	# the red scarf: a band round the neck
	for k in 8:
		var a0: Vector3 = at.call(-0.34, k, 1.12); var b0: Vector3 = at.call(-0.34, k + 1, 1.12)
		var a1: Vector3 = at.call(-0.24, k, 1.12); var b1: Vector3 = at.call(-0.24, k + 1, 1.12)
		_tri(st, a0, b0, b1, red, 0.0); _tri(st, a0, b1, a1, red, 0.0)
	# and its tail, streaming out behind over the back
	var knot: Vector3 = at.call(-0.26, 0, 1.15)
	_tri(st, knot + Vector3(-0.05, 0, 0), knot + Vector3(0.05, 0, 0), Vector3(0.07, 0.17, 0.32), red, 0.0)
	_tri(st, knot + Vector3(0.05, 0, 0), knot + Vector3(-0.05, 0, 0), Vector3(0.07, 0.17, 0.32), red, 0.0)
	# the pilot's cap over the top of the head (the upper half, from the brow back), and the goggles on it
	for k in [6, 7, 0, 1]:
		var a0: Vector3 = at.call(-0.52, k, 1.15); var b0: Vector3 = at.call(-0.52, k + 1, 1.15)
		var a1: Vector3 = at.call(-0.36, k, 1.15); var b1: Vector3 = at.call(-0.36, k + 1, 1.15)
		_tri(st, a0, b0, b1, cap, 0.0); _tri(st, a0, b1, a1, cap, 0.0)
	var top: Vector3 = at.call(-0.47, 0, 1.22)
	for sx in [-1.0, 1.0]:
		var g := top + Vector3(sx * 0.045, 0.0, 0.0)
		_tri(st, g + Vector3(-0.035, 0.0, -0.03), g + Vector3(0.035, 0.0, -0.03), g + Vector3(0.0, 0.03, 0.02), glass, 0.0)
	_tri(st, nose + Vector3(-0.05, 0, 0.05), nose + Vector3(0.05, 0, 0.05), nose + Vector3(0, -0.02, -0.14), orange, 0.0)
	for s in [-1.0, 1.0]:
		_tri(st, tail + Vector3(s * 0.08, -0.05, -0.05), tail + Vector3(s * 0.16, -0.06, 0.12), tail + Vector3(s * 0.02, -0.06, 0.1), orange, 0.0)
		var root_f := Vector3(s * 0.22, 0.02, -0.22); var root_b := Vector3(s * 0.22, 0.02, 0.12)
		var tip := Vector3(s * 0.85, -0.02, 0.1)
		st.set_color(navy); st.set_uv(Vector2(0, 0)); st.add_vertex(root_f)
		st.set_uv(Vector2(1, 0)); st.add_vertex(tip)
		st.set_uv(Vector2(0, 0)); st.add_vertex(root_b)
		st.set_color(white); st.set_uv(Vector2(0, 0)); st.add_vertex(root_b + Vector3(0, -0.01, 0))
		st.set_uv(Vector2(1, 0)); st.add_vertex(tip + Vector3(0, -0.01, 0))
		st.set_uv(Vector2(0, 0)); st.add_vertex(root_f + Vector3(0, -0.01, 0))
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, u: float) -> void:
	for v in [a, b, c]:
		st.set_color(col); st.set_uv(Vector2(u, 0)); st.add_vertex(v)


## A paper sky lantern: a tapered box, glowing brightest at the open bottom (UV.y).
static func lantern_mesh() -> ArrayMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.34; m.bottom_radius = 0.26; m.height = 0.62
	m.radial_segments = 6; m.rings = 1
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.get_mesh_arrays())
	return am


# ------------------------------------------------------------------ shaders

static func _bird_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec3 haze = vec3(0.72, 0.76, 0.86);
uniform bool use_tex = false;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying float dist;
void vertex() {
	float flap = sin(TIME * 9.0 * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x * 6.283);
	VERTEX.y += flap * (use_tex ? UV2.x : UV.x) * 0.5;
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
void fragment() {
	vec3 c = use_tex ? texture(tex, UV).rgb : COLOR.rgb;
	ALBEDO = mix(c, haze, smoothstep(80.0, 420.0, dist) * 0.55);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


static func _lantern_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_opaque;
varying float fade;
void vertex() {
	fade = INSTANCE_CUSTOM.x;
}
void fragment() {
	// paper glowing orange, brightest down at the flame end
	vec3 c = mix(vec3(0.95, 0.32, 0.08), vec3(1.0, 0.8, 0.42), UV.y) * (1.2 + UV.y * 0.9);
	ALBEDO = c;
	ALPHA = fade * 0.95;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m

