extends Node3D
## Incline hoist between the outdoor cut and the mine station. The interior
## is authored far underground, but rider positions advance every physics
## tick along the complete route: no intermediate or endpoint teleport.
## The enclosed cab is shown only in its rider's viewport. This also occludes
## the buried rock mass rather than exposing a fly-through of the outside map.
const LAYERS := preload("res://scripts/props/lantern_air.gd")
const LENGTH_SECONDS := 12.0
const WOOD := Color("#73513e")
const IRON := Color("#38464a")
const GLOW := Color("#ffb66c")

var actor: Pet
var gameplay_camera: PetCamera
var ride_camera: Camera3D
var cab: Node3D
var stage_light: ShaderMaterial
var from: Vector3
var to: Vector3
var facing: Vector3
var direction: Vector3
var elapsed := 0.0
var duration := LENGTH_SECONDS
var old_layer: int
var old_mask: int
var old_frozen := false
var old_forced := {}
var complete := false

static func start(p: Pet, destination: Vector3, look: Vector3, owner: Node3D, game) -> void:
	if not is_instance_valid(p) or p.has_meta("passing") or p.puppet or p.fainted or p.frozen:
		return
	var ride = load("res://scripts/jade_incline_ride.gd").new()
	ride.name = "JadeInclineHoist"
	ride.actor = p
	ride.from = p.global_position
	ride.to = destination
	ride.facing = look.slide(Vector3.UP).normalized()
	ride.direction = (destination - p.global_position).slide(Vector3.UP).normalized()
	ride.duration = clampf(p.global_position.distance_to(destination) / 69.0, 7.0, 13.0)
	ride.old_layer = p.collision_layer
	ride.old_mask = p.collision_mask
	ride.old_frozen = p.frozen
	ride.old_forced = p.forced.duplicate()
	p.set_meta("passing", true)
	p.set_meta("jade_incline_ride", ride)
	p.frozen = true
	p.velocity = Vector3.ZERO
	p.forced = {}
	p.collision_layer = 0
	p.collision_mask = 0
	owner.add_child(ride)
	if game:
		for seat in game.players:
			if seat.pet == p and not seat.leaving and seat.cam and seat.vp:
				ride._interior(seat)
				break

func _interior(seat) -> void:
	gameplay_camera = seat.cam
	var layer: int = LAYERS.private_layer("p%d_" % seat.slot)
	cab = Node3D.new()
	add_child(cab)
	cab.global_transform = Transform3D(Basis.looking_at(direction, Vector3.UP), from)
	var shell := _finish(Color("#22272a"))
	var trim := _cab_finish(WOOD, false)
	var metal := _cab_finish(IRON, true)
	var lamp := _finish(GLOW)
	var dark_metal := _finish(Color("#232329"))
	# Seat, lower walls, roof, end bulkhead and the open bars of the cab.
	_panel(Vector3(0,-.12,0),Vector3(3.5,.25,4.7),trim,layer)
	_panel(Vector3(0,2.82,0),Vector3(3.5,.19,4.7),trim,layer)
	_panel(Vector3(0,1.34,2.29),Vector3(3.5,2.67,.15),trim,layer)
	for side: float in [-1.0,1.0]:
		_panel(Vector3(side*1.65,.46,0),Vector3(.13,.95,4.6),trim,layer)
		_panel(Vector3(side*1.65,2.53,0),Vector3(.14,.25,4.6),metal,layer)
		for z: float in [-2.15,-1.25,-.34,.57,1.48,2.15]:
			_panel(Vector3(side*1.64,1.39,z),Vector3(.12,2.78,.11),metal,layer)
		_panel(Vector3(side*1.51,2.24,-1.72),Vector3(.28,.29,.25),dark_metal,layer)
		_panel(Vector3(side*1.35,2.24,-1.72),Vector3(.064,.19,.17),lamp,layer)
		for end: float in [-2.12,2.17]:
			_panel(Vector3(side*1.64,2.50,end),Vector3(.24,.53,.27),metal,layer)
	# Look through the cage at the tunnel lining. World distance drives the
	# crossing ties and amber lamp niches, not an idle repeating timer.
	stage_light = ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = TUNNEL
	stage_light.shader = shader
	for s: float in [-1.0,1.0]:
		_panel(Vector3(s*2.39,1.4,-2.35),Vector3(.07,4.7,13.5),stage_light,layer)
	_panel(Vector3(0,1.5,-9.0),Vector3(4.9,5.0,.13),shell,layer)
	_panel(Vector3(0,-.42,-2.5),Vector3(4.9,.13,13.),shell,layer)
	_panel(Vector3(0,3.75,-2.5),Vector3(4.9,.13,13.),shell,layer)
	for x: float in [-.64,.64]:
		_panel(Vector3(x,-.30,-3.9),Vector3(.08,.12,9.),metal,layer)
	# A lit rail frame is fixed to the actual cabin and gives the motion cues
	# around it something stable to move against.
	for x: float in [-1.56,-.78,0.,.78,1.56]:
		_panel(Vector3(x,1.36,-2.16),Vector3(.09,2.74,.10),metal,layer)
	_panel(Vector3(0,1.12,-2.16),Vector3(3.4,.12,.13),trim,layer)
	var sign := Label3D.new()
	sign.text = "JADEITE INCLINE\n" + ("MINE EXCHANGE" if to.y < from.y else "SURFACE STATION")
	sign.font_size = 32
	sign.pixel_size = .006
	sign.outline_size = 7
	sign.modulate = Color("#ffd08a")
	sign.position = Vector3(0,2.29,-2.08)
	sign.layers = layer
	sign.no_depth_test = false
	cab.add_child(sign)
	ride_camera = Camera3D.new()
	ride_camera.name = "JadeInclinePassengerView"
	ride_camera.cull_mask = layer
	ride_camera.near = .1
	ride_camera.far = 16.0
	ride_camera.fov = 69.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#161c1d")
	ride_camera.environment = env
	seat.vp.add_child(ride_camera)
	_place_camera()
	ride_camera.make_current()

func _finish(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _cab_finish(color: Color, iron: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = CAB_FINISH
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("base",color)
	mat.set_shader_parameter("iron",iron)
	return mat

func _panel(at: Vector3, size: Vector3, mat: Material, layer: int) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.layers = layer
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.position = at
	cab.add_child(visual)

func _place_camera() -> void:
	if not is_instance_valid(ride_camera) or not is_instance_valid(cab):
		return
	var xform := cab.global_transform
	var wobble := sin(elapsed * 15.0) * .016 * sin(PI * clampf(elapsed/duration,0.,1.))
	var body := xform * Vector3(-.33,1.46+wobble,1.34)
	var aim := xform * Vector3(.58,1.23,-3.7)
	ride_camera.look_at_from_position(body, aim)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(actor):
		queue_free()
		return
	elapsed += dt
	var t := clampf(elapsed / duration, 0.,1.)
	# Continuous acceleration/braking, with a shallow bowed profile in the
	# middle and the exact station coordinates at both ends.
	var progress := t*t*(3.0-2.0*t)
	var at := from.lerp(to, progress) - Vector3.UP * sin(progress*PI) * 8.0
	actor.global_position = at
	actor.velocity = Vector3.ZERO
	if is_instance_valid(cab):
		cab.global_position = at
		stage_light.set_shader_parameter("distance_run", from.distance_to(to)*progress)
		_place_camera()
	if t >= 1.0:
		_finish_ride()

func _finish_ride() -> void:
	if complete:
		return
	complete = true
	_restore_actor()
	if is_instance_valid(gameplay_camera) and gameplay_camera.cam:
		gameplay_camera.snap()
		gameplay_camera.cam.make_current()
	queue_free()

func _restore_actor() -> void:
	if not is_instance_valid(actor) or not actor.has_meta("jade_incline_ride"):
		return
	if actor.get_meta("jade_incline_ride") != self:
		return
	actor.collision_layer = old_layer
	actor.collision_mask = old_mask
	actor.frozen = old_frozen
	actor.velocity = Vector3.ZERO
	actor.facing = facing
	actor.forced = old_forced
	actor.remove_meta("jade_incline_ride")
	actor.remove_meta("passing")

func _exit_tree() -> void:
	_restore_actor()
	if is_instance_valid(ride_camera):
		ride_camera.queue_free()

const TUNNEL := """
shader_type spatial;
render_mode unshaded;
uniform float distance_run;
varying vec3 cabin;
void vertex() { cabin = VERTEX; }
void fragment() {
	float z = cabin.z - distance_run * .47;
	float grit = sin(z*6. + sin(cabin.y*3.)*3.)*sin(cabin.y*14. - z*3.);
	float fractures = (1.-smoothstep(.02,.11,abs(sin(cabin.y*6.+sin(z*4.)*.85))))*.28;
	float niche = (1.-smoothstep(.05,.27,abs(fract(z*.18)-.24)));
	float light = niche * exp(-abs(cabin.y-.62)*2.8);
	float timber = (1.-smoothstep(.07,.16,abs(fract(z*.48)-.50)));
	vec3 stone = mix(vec3(.08,.103,.10),vec3(.19,.225,.203),grit*.35+.55)*(1.-fractures);
	ALBEDO = mix(stone,vec3(.26,.18,.11),timber*.66) + vec3(.72,.40,.14)*light;
}
"""

const CAB_FINISH := """
shader_type spatial;
render_mode unshaded;
uniform vec4 base : source_color;
uniform bool iron;
varying vec3 local;
varying vec3 face;
void vertex() { local = VERTEX; face = NORMAL; }
void fragment() {
	vec2 uv = mix(local.xz, vec2(local.x+local.z,local.y),1.-abs(face.y));
	float grain = sin(uv.y*103.+sin(uv.x*4.)*.95+sin(uv.x*1.1)*4.);
	float rings = sin(uv.y*33.+sin(uv.x*6.5)*1.3+sin(uv.x*2.4)*3.);
	float seams = smoothstep(.43,.49,abs(fract(uv.y*4.)-.5));
	float pits = sin(uv.x*170.+uv.y*47.)*sin(uv.y*206.-uv.x*14.);
	float shade = 0.78 + .20*dot(normalize(vec3(.33,.92,-.38)),face);
	float variation = iron ? (1.+.12*pits+.07*rings) : (1.+.10*grain+.09*rings-.32*seams);
	ALBEDO = base.rgb*shade*variation;
}
"""

func station_for_join() -> Vector3:
	return to + facing * 1.25
