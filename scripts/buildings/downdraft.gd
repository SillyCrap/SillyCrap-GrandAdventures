extends Node3D
## What a dolphin's wings do to a dock. Whenever one comes in, sets off or goes by, the snow lifts off the boards and streams
## away from it, harder the nearer and the quicker it is; the drifts thin out and the lanterns swing. Then it all settles, and
## in time it snows over again. (Under a volcano it's ash.)
##
##   DOWNDRAFT.on(parent, at, Vector2(12, 8), 0.8)                       for any deck: [at] is the middle of its back edge, +Z out, as harbour.gd
##   anything with wings:  add_to_group("dolphin"); set_meta("wingspan", 32.0)
##
## harbour.gd puts one on every wharf. It costs nothing until a dolphin's near and somebody's there to see it.

const STIR := preload("res://scripts/buildings/stir.gd")
const SEEN := 95.0                        # how near somebody has to be
const COMES_BACK := 45.0                  # seconds of ordinary snowfall to cover it again

var size := Vector2(10, 8)
var snow := 0.6
var body: Node                            # building_body.gd: the deck, if it has drifts of its own
var blow := 0.0                           # how hard it's blowing just now, 0..1
var left := 1.0                           # how much there is to blow, 0..1
var gusts := 0                            # (tests)
var _want := 0.0
var _way := Vector3.FORWARD
var _from := Vector3.ZERO
var _last := {}                           # who -> where they were
var _since := 0.0
var _hush := 0.0
var _streams: CPUParticles3D
var _billows: CPUParticles3D
var _lights: Array[Vector3] = []
static var _dot: ImageTexture


static func on(parent: Node3D, at: Transform3D, size_: Vector2, snow_ := 0.6, ash := false, body_: Node = null) -> Node3D:
	var it = load("res://scripts/buildings/downdraft.gd").new(); it.name = "Downdraft"; it.transform = at; it.size = size_; it.snow = snow_; it.body = body_; it._make(Color(0.36, 0.34, 0.34) if ash else Color(0.95, 0.975, 1.0)); parent.add_child(it); return it


func _make(tint: Color) -> void:
	_streams = _spray(clampi(int(size.x * size.y * 0.9), 50, 150), 1.5, Vector2(0.20, 0.75), 0.95, tint); _streams.gravity = Vector3(0, -0.15, 0); _streams.flatness = 0.85; _streams.damping_min = 1.0; _streams.damping_max = 2.4            # low, along the boards
	_billows = _spray(clampi(int(size.x * size.y * 0.4), 26, 70), 2.8, Vector2(1.2, 3.2), 0.60, tint * Color(0.86, 0.92, 1.0)); _billows.gravity = Vector3(0, 0.25, 0); _billows.damping_min = 1.2; _billows.damping_max = 2.6            # and up in the air behind


func _spray(many: int, long: float, big: Vector2, thick: float, tint: Color) -> CPUParticles3D:
	if _dot == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32: var d := Vector2(x - 15.5, y - 15.5).length() / 15.5; img.set_pixel(x, y, Color(1, 1, 1, pow(maxf(1.0 - d, 0.0), 1.5)))
		img.generate_mipmaps(); _dot = ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(tint, thick); m.albedo_texture = _dot; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.billboard_keep_scale = true
	var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = m; var grow := Curve.new(); grow.max_value = 2.0; grow.add_point(Vector2(0, 0.35)); grow.add_point(Vector2(0.3, 1.0)); grow.add_point(Vector2(1, 1.9)); var fade := Gradient.new(); fade.set_color(0, Color(1, 1, 1, 0)); fade.add_point(0.18, Color.WHITE); fade.set_color(2, Color(1, 1, 1, 0))
	var p := CPUParticles3D.new(); p.mesh = q; p.emitting = false; p.amount = many; p.lifetime = long; p.lifetime_randomness = 0.4; p.randomness = 0.7; p.local_coords = false; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(size.x * 0.5, 0.03, size.y * 0.5)
	p.position = Vector3(0, 0.22, size.y * 0.5); p.scale_amount_min = big.x; p.scale_amount_max = big.y; p.scale_amount_curve = grow; p.color_ramp = fade; p.spread = 14.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.visibility_aabb = AABB(Vector3(-30, -8, -30), Vector3(60, 24, 60)); add_child(p); return p


func _ready() -> void:
	add_to_group("downdraft")
	if get_parent() is Node3D:
		for l in get_parent().find_children("*", "OmniLight3D", true, false): _lights.append((l as Node3D).position)


func _physics_process(dt: float) -> void:
	_since += dt; _hush -= dt
	if _since > 0.1: _look(_since); _since = 0.0
	if _want < 0.01 and blow < 0.01:
		if left < 1.0: _lie(minf(1.0, left + dt / COMES_BACK * (body.falling() if body else 1.0)))
		return
	blow = move_toward(blow, _want, dt * (2.6 if _want > blow else 0.75)); var much := blow * (0.5 + 0.5 * left) * clampf(snow * 1.6, 0.0, 1.0); var on_ := blow > 0.05 and snow > 0.03
	for p in [_streams, _billows]:
		p.emitting = on_; p.color = Color(1, 1, 1, much)
	if not on_: return
	var way := global_basis.inverse() * _way; var air = get_tree().root.get_node_or_null("Wind"); var wind: Vector3 = air.at(global_position) if air else Vector3.ZERO
	_streams.direction = way + Vector3(0, 0.12, 0); _streams.initial_velocity_min = 2.0 + 5.0 * blow; _streams.initial_velocity_max = 5.0 + 10.0 * blow
	_billows.direction = way + Vector3(0, 0.75, 0); _billows.initial_velocity_min = 1.2 + 2.0 * blow; _billows.initial_velocity_max = 2.5 + 6.0 * blow; _billows.gravity = Vector3(0, 0.25, 0) + wind * 0.35
	if body: body.blown(_from, blow, dt)
	_lie(maxf(0.0, left - dt * blow * 0.6))


## How it's lying: thinner as it goes.
func _lie(now: float) -> void:
	var was := left; left = now
	if body and body.has_method("dusted") and (int(was * 40.0) != int(now * 40.0) or now >= 1.0): body.dusted(lerpf(snow * 0.30, snow, now))


## Who's flapping about?
func _look(dt: float) -> void:
	_want = 0.0; var watched := false
	for p in get_tree().get_nodes_in_group("pet"):
		if p is Node3D and p.global_position.distance_to(global_position) < SEEN: watched = true; break
	if not watched:
		_last.clear()
		return
	for d in get_tree().get_nodes_in_group("dolphin"):
		var at: Vector3 = d.global_position; var was: Vector3 = _last.get(d.get_instance_id(), at); _last[d.get_instance_id()] = at; var going := (at - was) / dt; var fast := going.length()
		if fast < 0.7 or fast > 150.0: continue                       # (waiting; or it's been put somewhere else)
		var here := global_transform.affine_inverse() * at; var edge := Vector3(clampf(here.x, -size.x * 0.5, size.x * 0.5), 0, clampf(here.z, 0.0, size.y)); var span: float = d.get_meta("wingspan", 30.0)
		var near := 1.0 - smoothstep(span * 0.25, span * 1.6, here.distance_to(edge)); var hard := near * smoothstep(0.7, 13.0, fast) * clampf(span / 24.0, 0.2, 1.0)
		if hard <= _want: continue
		_want = hard; _from = at; var off := global_transform * Vector3(0, 0, size.y * 0.5) - at; off.y = 0.0; going.y = 0.0; _way = (off.normalized() + going.limit_length(12.0) * 0.045 + Vector3(0.001, 0, 0)).normalized()
	if _want > 0.25 and _hush <= 0.0:
		gusts += 1; _hush = 2.6; var sfx = get_tree().root.get_node_or_null("Sfx")
		if sfx: sfx.play("whoosh", global_transform * Vector3(0, 1, size.y * 0.5), -13.0 + 9.0 * _want, 0.55)
	if _want > 0.12 and not _lights.is_empty() and randf() < 0.5:
		var l: Vector3 = _lights.pick_random(); STIR.poke(global_transform * l if not get_parent() is Node3D else (get_parent() as Node3D).global_transform * l, (_way + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))) * 0.32 * _want)
