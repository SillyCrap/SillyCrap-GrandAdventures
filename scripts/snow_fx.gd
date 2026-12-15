extends Node3D
class_name SnowFx
## Everything the snow does when you move through it:
##   footprints (they slowly fill back in), grooves where Larry scoots, puffs kicked up by feet,
##   landings and charges, clumps falling from trees, and breath clouds in the cold air.
## Pets find it in the "snowfx" group. Pieces are recycled from pools, so it never grows without limit.

const MAX_PRINTS := 260
const MAX_PUFFS := 24
const PRINT_LIFE := 14.0

var print_mesh: QuadMesh
var groove_mesh: QuadMesh
var print_mat: StandardMaterial3D
var prints: Array = []          # [MeshInstance3D, born]
var next_print := 0
var puffs: Array[CPUParticles3D] = []
var next_puff := 0


func _ready() -> void:
	add_to_group("snowfx")
	print_mat = StandardMaterial3D.new()
	print_mat.albedo_color = Color(0.55, 0.62, 0.78, 0.55)          # a blue-grey hollow in the snow
	print_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	print_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	print_mat.albedo_texture = _soft_dot()
	print_mat.vertex_color_use_as_albedo = false
	print_mat.disable_receive_shadows = true
	print_mat.render_priority = -1
	print_mesh = QuadMesh.new()
	print_mesh.size = Vector2(0.22, 0.3)
	print_mesh.orientation = PlaneMesh.FACE_Y
	print_mesh.material = print_mat
	groove_mesh = QuadMesh.new()
	groove_mesh.size = Vector2(0.75, 0.6)
	groove_mesh.orientation = PlaneMesh.FACE_Y
	groove_mesh.material = print_mat
	for i in MAX_PUFFS:
		puffs.append(_make_puff())


## A soft-edged blob, so prints and grooves have no hard square corners.
func _soft_dot() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d * d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


func _make_puff() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 14
	p.lifetime = 0.9
	p.local_coords = false
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -3.0, 0)
	p.damping_min = 1.5; p.damping_max = 3.0
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.4
	var m := SphereMesh.new(); m.radius = 0.06; m.height = 0.12; m.radial_segments = 6; m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.97, 1.0, 0.9)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	m.material = mat
	p.mesh = m
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9)); fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	add_child(p)
	return p


## A hoof (or pad) print at [at] (on the snow), pointing [facing].
func footprint(at: Vector3, facing: Vector3, big := false) -> void:
	_mark(at, facing, print_mesh, 1.25 if big else 1.0)


## Larry's bum scoot: a smooth groove.
func groove(at: Vector3, facing: Vector3) -> void:
	_mark(at, facing, groove_mesh, 1.0)


func _mark(at: Vector3, facing: Vector3, mesh: Mesh, scale_: float) -> void:
	var mi: MeshInstance3D
	if prints.size() < MAX_PRINTS:
		mi = MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		prints.append([mi, 0.0])
		next_print = prints.size() - 1
	else:
		next_print = (next_print + 1) % MAX_PRINTS
		mi = prints[next_print][0]
	mi.mesh = mesh
	mi.global_position = at + Vector3(0, 0.012, 0)
	mi.rotation = Vector3(0, atan2(facing.x, facing.z), 0)
	mi.scale = Vector3.ONE * scale_
	mi.transparency = 0.0
	prints[next_print][1] = Time.get_ticks_msec() / 1000.0


## Snow kicked up: [amount] 0..2 (a step is ~0.4, a landing ~1, a charge ~1.5), thrown towards [dir].
func puff(at: Vector3, amount := 1.0, dir := Vector3.UP) -> void:
	var p := puffs[next_puff]
	next_puff = (next_puff + 1) % MAX_PUFFS
	p.global_position = at + Vector3(0, 0.05, 0)
	p.amount = clampi(int(8 + amount * 14), 6, 40)
	p.direction = (dir + Vector3.UP * 0.6).normalized()
	p.initial_velocity_max = 1.6 + amount * 2.0
	p.restart()
	p.emitting = true


## A clump of snow sliding off a branch.
func clump(at: Vector3) -> void:
	puff(at, 1.4, Vector3.DOWN)


## A breath cloud from a mouth at [at], drifting the way they face.
func breath(at: Vector3, facing: Vector3) -> void:
	var p := puffs[next_puff]
	next_puff = (next_puff + 1) % MAX_PUFFS
	p.global_position = at
	p.amount = 6
	p.direction = (facing + Vector3.UP * 0.3).normalized()
	p.spread = 15.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.7
	p.restart()
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(func(): p.spread = 70.0; p.initial_velocity_min = 1.0)


func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for e in prints:                                                  # prints fill back in with fresh snow
		var age: float = now - e[1]
		if age > PRINT_LIFE * 0.5:
			(e[0] as MeshInstance3D).transparency = clampf((age - PRINT_LIFE * 0.5) / (PRINT_LIFE * 0.5), 0.0, 1.0)


## How many prints are showing (tests).
func print_count() -> int:
	var now := Time.get_ticks_msec() / 1000.0
	return prints.filter(func(e): return now - e[1] < PRINT_LIFE).size()
