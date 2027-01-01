extends Node3D
class_name SkyDolphins
## The great sky dolphins: two of them, blue-whale big (about 28 m nose to flukes), winged, cruising slow
## loops high over the valley. They run so hot that a trail of steam streams off them. Every few minutes
## one comes down for a low, slow pass over the town: its shadow sweeps across the snow, the air hums, and
## anyone underneath gets rained on (they sweat). Not playable; not to be messed with.

const SKY_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const SKY_REVEAL=preload("res://scripts/world/sky_cloud_reveal.gd")
const HOME_PRIVACY=preload("res://scripts/world/stump_privacy.gd")
const FLIGHT_POSE=preload("res://scripts/props/dolphin_flight_pose.gd")
const MODELS := ["res://assets/models/sky/dolphin_seraphic.glb", "res://assets/models/sky/dolphin_angelwing.glb"]
const SCALE := 20.0                 # the models are 1 m tall, ~1.4 m long: this makes them ~28 m long
const HIGH := 110.0                 # cruising height above the town
const LOW := 34.0                   # a low pass, this far over the ground (over the pagoda tops)
const CLEAR := 40.0                 # (and never closer than this to the land below: the high mountain's in the way)
const SPEED := 6.0                  # m/s: slow and heavy

var whales: Array = []              # {node, anim, steam, rain, shadow, centre, radius, a, dir, alt, pass_t, low}
var rained_on := 0                  # times someone got sweated on (tests)
var low_passes := 0
var t := 0.0
var rng := RandomNumberGenerator.new()
var _threaded_shadow:=bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread",false))


func build() -> SkyDolphins:
	name = "SkyDolphins"
	rng.seed = 11
	for i in MODELS.size():
		if not ResourceLoader.exists(MODELS[i]):
			continue
		var w := Node3D.new()
		w.name = "Dolphin%d" % (i + 1); w.add_to_group("dolphin"); w.set_meta("wingspan", SCALE * 1.6)
		add_child(w)
		var e := {"node":w,"anim":null,"face":null,"body":null,"model":MODELS[i],"visual_scale":SCALE,"vertical":-SCALE*.4,"face_seed":.8+i*2.4,"pose_seed":i*1.3,"centre": Vector3(0, 0, 40) + Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-40, 40)),
			"radius": Vector2(210.0 + i * 60.0, 150.0 + i * 40.0), "a": rng.randf() * TAU, "dir": 1.0 if i == 0 else -1.0,
			"alt": HIGH + i * 25.0, "pass_t": rng.randf_range(90.0, 150.0) + i * 70.0, "low": 0.0}
		e.steam = _steam()
		add_child(e.steam)
		e.rain = _rain()
		add_child(e.rain)
		e.shadow = _shadow()
		if _threaded_shadow:e.shadow.hide()
		add_child(e.shadow)
		whales.append(e)
	_far_pods()
	return self


## Far off, a shared flight clock keeps paired animals together. The pair
## rides staggered lanes of the same moving air, with no extra props or FX.
var far: Array = []                  # decorative flyers and their private pose
var _pods: Array = []                # shared course, angle and rate per pod

func _far_pods() -> void:
	var courses := [[Vector3(-260, 0, -120), 330.0, 125.0, 1], [Vector3(240, 0, -60), 300.0, 150.0, 2],
		[Vector3(0, 0, -420), 280.0, 175.0, 1], [Vector3(-120, 0, 260), 340.0, 110.0, 2]]
	for k in courses.size():
		var definition: Array = courses[k]
		var pod := {"center": definition[0], "radius": definition[1], "alt": definition[2]}
		for j in definition[3]:
			var model: String = MODELS[(k + j) % MODELS.size()]
			if not ResourceLoader.exists(model):
				continue
			var flyer := Node3D.new()
			flyer.name = "FarDolphin%d_%d" % [k, j]
			add_child(flyer)
			var visual_scale:=SCALE*rng.randf_range(.6,.8)
			var pose_seed:=rng.randf()*2.0
			var angle := rng.randf() * TAU
			var rate := (0.012 + rng.randf() * 0.006) * (1.0 if k % 2 == 0 else -1.0)
			var lift_phase := rng.randf() * TAU
			if not pod.has("angle"):
				pod["angle"] = angle
				pod["rate"] = rate
				pod["lift_phase"] = lift_phase
				_pods.append(pod)
			far.append({"node":flyer,"anim":null,"face":null,"body":null,"model":model,"visual_scale":visual_scale,"vertical":0.0,"face_seed":1.4+k*1.71+j*2.3,"pose_seed":pose_seed,"pod":pod,"slot":j,"lift":0.0})


var _visual_poll:=0.0
func _mount_whale(e:Dictionary)->void:
	if is_instance_valid(e.body):return
	var packed:=load(e.model) as PackedScene
	if packed==null:return
	var body:=packed.instantiate() as Node3D
	body.transform=FLIGHT_POSE.model_pose(Vector3(0,float(e.vertical),0),float(e.visual_scale),PI,1.0,Vector3(0,.4,0))
	Anime.toonify(body)
	e.node.add_child(body)
	e.body=body
	e.face=preload("res://scripts/props/dolphin_expression.gd").attach(body,float(e.face_seed))
	var ap:=_anim_in(body)
	e.anim=ap
	if ap and ap.has_animation("fly"):
		ap.get_animation("fly").loop_mode=Animation.LOOP_LINEAR
		ap.play("fly")
		ap.speed_scale=.55
		ap.seek(fposmod(float(e.pose_seed)+t*.5,maxf(.01,ap.get_animation("fly").length)),true)

func _release_whale(e:Dictionary)->void:
	if not is_instance_valid(e.body):return
	e.anim=null;e.face=null
	var body:Node3D=e.body
	e.body=null
	e.erase("shadow_ground")
	body.free()

func _visual_tick()->void:
	var host:=get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(host):return
	var views:=SKY_INTEREST.cameras(host)
	for e:Dictionary in whales+far:
		var resident:=is_instance_valid(e.body)
		var radius:float=float(e.visual_scale)*1.6+(12.0 if resident else 5.0)
		var at:Vector3=e.node.global_position+Vector3.UP*float(e.vertical)*.5
		if HOME_PRIVACY.air_allowed(at,float(e.visual_scale)*1.6) and SKY_INTEREST.any_view(views,at,radius,780.0 if resident else 670.0):
			_mount_whale(e)
			if not resident and is_instance_valid(e.body):SKY_REVEAL.put(e.node,views,at,float(e.visual_scale)*1.2)
		else:_release_whale(e)


func _far_course(pod: Dictionary, angle: float) -> Vector3:
	var r: float = pod.radius
	var a: float = pod.lift_phase
	return (pod.center as Vector3) + Vector3(
		cos(angle) * r + 22.0 * sin(angle * 2.0 + a),
		float(pod.alt) + 15.0 * sin(angle + a) + 7.0 * sin(angle * 2.0 - a),
		sin(angle) * r * 0.82 + 15.0 * cos(angle * 2.0 - a))


func _far_step(dt: float) -> void:
	for pod: Dictionary in _pods:
		var phase: float = pod.lift_phase
		var rate: float = pod.rate
		pod.angle = fposmod(float(pod.angle) + rate * (1.0 + 0.19 * sin(t * 0.32 + phase)) * dt, TAU)
	for e: Dictionary in far:
		var pod: Dictionary = e.pod
		var follower: float = e.slot
		var direction := signf(pod.rate)
		var angle: float = float(pod.angle) - direction * follower * 0.073
		var p := _far_course(pod, angle)
		var tangent := (_far_course(pod, angle + 0.017 * direction) - p).normalized()
		var across := tangent.cross(Vector3.UP).normalized()
		var rise := sin(t * 0.32 + float(pod.lift_phase) + follower * 0.67)
		p += across * follower * (19.0 + rise * 3.3) + Vector3.UP * (follower * 10.5 + rise * 4.8)
		var needed := maxf(0.0, _land(p) + CLEAR - p.y)
		e.lift = maxf(needed, move_toward(float(e.lift), needed, 6.0 * dt))
		p.y += e.lift
		var w: Node3D = e.node
		var travel:=FLIGHT_POSE.travel_delta(p,w.position,tangent,dt)
		w.position = p
		w.visible=HOME_PRIVACY.air_allowed(w.global_position,float(e.visual_scale)*1.6)
		# Use the model's nose direction, not the wrapper's reversed +Z.
		# The pod closes a bow and eases out of it instead of holding a fixed roll.
		var bank := direction * (0.16 + 0.11 * sin(angle * 2.0 + float(pod.lift_phase))) + rise * 0.036
		var next_basis:=FLIGHT_POSE.course(travel,tangent,bank)
		w.basis=w.basis.slerp(next_basis,1.0-exp(-dt*3.0)) if dt>0.0 and bool(e.get("course_ready",false)) else next_basis
		e["course_ready"]=true
		var ap: AnimationPlayer = e.anim
		if ap and ap.has_animation("fly"):
			ap.speed_scale = _stroke_rate(float(pod.lift_phase) + follower * 2.24)


func _stroke_rate(phase: float) -> float:
	# Blend into an unhurried glide between rhythmic wing strokes, not an
	# abrupt restart or a whole pod flapping in perfect unison.
	var beat := 0.5 + 0.5 * cos(t * 0.82 + phase)
	return lerpf(0.13, 0.77, smoothstep(0.23, 0.78, beat))


## How high the land is under [p] (the town's terrain, or the high mountain behind it), for keeping clear.
func _land(p: Vector3) -> float:
	var m = get_tree().root.get_node_or_null("Main") if is_inside_tree() else null
	if m == null or m.level == null:
		return 0.0
	var lv = m.level
	var h := 0.0
	if lv.high and p.z < lv.high.Z1 and absf(p.x) < 260.0 and p.z > lv.high.Z0:
		h = lv.high.ground_y(p.x, p.z)
	elif lv.terrain:
		h = lv.terrain.ground_y(p.x, p.z)
	if p.z < -950.0 and absf(p.x) < 150.0:
		h = maxf(h, 240.0)                                             # (the bear's head, behind the peak)
	return h


func _ready() -> void:
	if get_tree().root.get_node_or_null("Main")==null:
		for e:Dictionary in whales+far:_mount_whale(e)
	_step(0.0)


func _physics_process(_dt:float)->void:
	if not _threaded_shadow:return
	for e:Dictionary in whales:
		if not is_instance_valid(e.body) or not e.node.visible:
			e.erase("shadow_ground")
			continue
		# Only the native terrain ray needs the synchronized physics phase.
		# Keep the course, animation, and interpolated visual shadow on render frames.
		e["shadow_ground"]=_ground_y(e.node.global_position)

func _process(dt: float) -> void:
	_visual_poll-=dt
	if _visual_poll<=0.0:
		_visual_poll=.20
		_visual_tick()
	_step(dt)


## Send one down for a low pass over the town now (tests, and the timer).
func swoop(i := 0) -> void:
	if i < whales.size():
		whales[i].low = 0.001
		whales[i].pass_t = rng.randf_range(150.0, 260.0)
		low_passes += 1
		whales[i]["narrated"] = false
		whales[i]["narration_probe"] = 0.0


func _step(dt: float) -> void:
	t += dt
	_far_step(dt)
	var main = _main()
	for i in whales.size():
		var e: Dictionary = whales[i]
		var w: Node3D = e.node
		e.pass_t -= dt
		if e.pass_t <= 0.0 and e.low <= 0.0:
			swoop(i)
		# on a low pass the loop squeezes in over the town and the height drops; then back up
		var lowness := 0.0
		if e.low > 0.0:
			e.low += dt
			lowness = clampf(sin(clampf(e.low / 70.0, 0.0, 1.0) * PI) * 1.6, 0.0, 1.0)
			if e.low > 70.0:
				e.low = 0.0
		var r: Vector2 = e.radius.lerp(Vector2(60.0, 45.0), lowness)
		var mean := (r.x + r.y) * 0.5
		e.a += e.dir * SPEED / mean * dt
		var centre: Vector3 = e.centre.lerp(Vector3(0, 0, 10), lowness)
		var alt: float = lerpf(e.alt, LOW, lowness)
		var at := centre + Vector3(cos(e.a) * r.x, alt + sin(t * 0.21 + i) * 3.0, sin(e.a) * r.y)
		e["lift"] = lerpf(e.get("lift", 0.0), maxf(0.0, _land(at) + LOW - at.y), minf(1.0, dt * 0.6))
		at.y += e.lift
		var tangent:=Vector3(-sin(e.a)*r.x*e.dir,0.0,cos(e.a)*r.y*e.dir)
		var prev := w.global_position if w.is_inside_tree() else at
		var travel:=FLIGHT_POSE.travel_delta(at,w.position,tangent,dt)
		w.position = at
		w.visible=HOME_PRIVACY.air_allowed(w.global_position,float(e.visual_scale)*1.6)
		if not w.visible:
			# No ambient creature, rain, steam or shadow over the hidden wood.
			e.steam.emitting=false;e.rain.emitting=false;e.shadow.visible=false
			continue
		var next_basis:=FLIGHT_POSE.course(travel,tangent,e.dir*.12)
		w.basis=w.basis.slerp(next_basis,1.0-exp(-dt*3.0)) if dt>0.0 and bool(e.get("course_ready",false)) else next_basis
		e["course_ready"]=true
		var fwd:Vector3=-w.basis.z.normalized()
		var ap: AnimationPlayer = e.anim
		if ap and ap.has_animation("fly"):
			ap.speed_scale = lerpf(0.30, 0.64, inverse_lerp(0.13, 0.77, _stroke_rate(i * 2.3)))
		if e.face:
			e.face.attentive = lowness > 0.28
		if is_instance_valid(e.body) and e.low > 0.0 and lowness > 0.28 and not e.get("narrated", false) and t >= float(e.get("narration_probe", 0.0)):
			e.narration_probe = t + 0.35
			e.narrated = Narrator.offer_dolphin(w)
		# steam pours off the hot body; sweat rains from the belly when it's low
		var steam: CPUParticles3D = e.steam
		var visual_on:=is_instance_valid(e.body)
		steam.emitting=visual_on
		# under it on a low pass: a hum in the bones, and the rain
		if main and lowness > 0.4:
			for pl in main.players:
				var p: Node3D = pl.pet
				var flat := Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length()
				if flat < 14.0 and t > float(p.get_meta("rained_until", -1.0)):
					p.set_meta("rained_until", t + 6.0)
					rained_on += 1
					Anime.emote(p, "sweat", 1.6)
					var s = get_node_or_null("/root/Sfx")
					if s:
						s.rumble(0.3)
		if not visual_on:
			e.rain.emitting=false;e.shadow.visible=false
			continue
		steam.global_position = at - fwd * SCALE * 0.65              # off the tail, so it trails behind (you see the whale)
		steam.direction = -fwd + Vector3(0, 0.3, 0)
		var rain: CPUParticles3D = e.rain
		rain.global_position = at - Vector3(0, SCALE * 0.3, 0)
		rain.emitting = lowness > 0.4
		# its shadow on the ground (a soft dark oval, bigger and fainter the higher it is)
		var sh: MeshInstance3D = e.shadow
		sh.visible=not _threaded_shadow or e.has("shadow_ground")
		if sh.visible:
			var ground:float=float(e.shadow_ground) if _threaded_shadow else _ground_y(at)
			sh.global_position = Vector3(at.x, ground + 0.08, at.z)
			sh.rotation.y = atan2(fwd.x, fwd.z)
			var height := at.y - ground
			var k := clampf(1.0 - height / 140.0, 0.0, 1.0)
			sh.scale = Vector3.ONE * lerpf(1.6, 1.0, k)
			(sh.material_override as StandardMaterial3D).albedo_color.a = 0.08 + 0.42 * k * k
		if dt > 0.0 and prev.distance_to(at) > 50.0:
			steam.restart()


func _ground_y(at: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 200.0, at.z), Vector3(at.x, -60.0, at.z))
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else 0.0


func _main():
	var n := get_parent()
	while n != null and not n.has_method("feel"):
		n = n.get_parent()
	return n


func _anim_in(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _anim_in(c)
		if f:
			return f
	return null


# ------------------------------------------------------------------ the effects

## Big soft puffs of steam streaming off the body and rising.
func _steam() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = SCALE * 0.06
	p.spread = 25
	p.initial_velocity_min = 1.0; p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, 0.6, 0)
	p.damping_min = 0.3; p.damping_max = 0.6
	p.scale_amount_min = 1.2; p.scale_amount_max = 2.6
	var sc := Curve.new(); sc.add_point(Vector2(0, 0.4)); sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = WindFx.puff_texture()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0)); ramp.add_point(0.15, Color(1, 1, 1, 0.07)); ramp.add_point(0.6, Color(1, 1, 1, 0.04)); ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


## Sweat: drops falling from the belly in a wide patch.
func _rain() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 260
	p.lifetime = 2.2
	p.local_coords = false
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(SCALE * 0.3, 0.5, SCALE * 0.6)
	p.direction = Vector3.DOWN
	p.spread = 3
	p.initial_velocity_min = 6.0; p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -16, 0)
	p.particle_flag_align_y = true
	var m := WindFx.wisp_mesh(0.7, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.85, 1.0, 0.55)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	p.mesh = m
	return p


## A soft dark oval on the ground under it (works on every renderer, unlike a decal).
func _shadow() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new(); q.size = Vector2(SCALE * 0.9, SCALE * 1.5)
	mi.mesh = q
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2((x - 31.5) / 31.5, (y - 31.5) / 31.5).length()
			img.set_pixel(x, y, Color(0, 0, 0.05, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(1, 1, 1, 0.3)
	m.vertex_color_use_as_albedo = false
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
