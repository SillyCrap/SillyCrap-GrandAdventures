extends Area3D
class_name GoldNugget
## A lump of gold glinting in the snow. Grab it for the money (Medusa charges for the weather). Another turns
## up here a while later.

const RESPAWN := 45.0
var lump: Node3D
var t := 0.0
var gone_until := 0.0
var base_y := 0.0

static var _mesh: Mesh


func build(at: Vector3) -> GoldNugget:
	position = at
	base_y = at.y
	add_to_group("gold")
	var col := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.5
	col.shape = s; col.position.y = 0.3
	add_child(col)
	lump = MeshInstance3D.new()
	(lump as MeshInstance3D).mesh = nugget_mesh()
	lump.position.y = 0.25
	add_child(lump)
	var glint := OmniLight3D.new(); glint.light_color = Color(1, 0.8, 0.3); glint.light_energy = 0.5; glint.omni_range = 1.6
	glint.position.y = 0.4
	lump.add_child(glint)
	body_entered.connect(_on_body)
	return self


# Authored positions keep legacy saves independent of child iteration order.
func save_position_key() -> String:
	var key := Vector3i((global_position*100.0).round())
	return "%d,%d,%d" % [key.x,key.y,key.z]


func cooldown_to_save() -> float:
	return clampf(gone_until-t,0.0,RESPAWN) if not visible else 0.0


func restore_cooldown(seconds: float) -> void:
	var remaining := clampf(seconds,0.0,RESPAWN) if is_finite(seconds) else 0.0
	visible = remaining <= 0.0
	monitoring = visible
	gone_until = t + remaining


## A lumpy nugget: a sphere pushed about by noise, in shiny gold.
static func nugget_mesh() -> Mesh:
	if _mesh == null:
		var sm := SphereMesh.new(); sm.radius = 0.16; sm.height = 0.24; sm.radial_segments = 10; sm.rings = 6
		var st := SurfaceTool.new()
		st.create_from(sm, 0)
		var arr := st.commit_to_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var noise := FastNoiseLite.new(); noise.frequency = 6.0
		for i in verts.size():
			var v := verts[i]
			verts[i] = v * (1.0 + 0.35 * noise.get_noise_3d(v.x, v.y, v.z))
		arr[Mesh.ARRAY_VERTEX] = verts
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var st2 := SurfaceTool.new(); st2.create_from(am, 0); st2.generate_normals()
		_mesh = st2.commit()
		_mesh.surface_set_material(0, Mats.gold())
	return _mesh


func _process(dt: float) -> void:
	t += dt
	if not visible:
		if t > gone_until:
			visible = true
			set_deferred("monitoring", true)
		return
	lump.rotation.y = t * 1.3
	lump.position.y = 0.25 + sin(t * 2.2) * 0.06


func _on_body(b: Node) -> void:
	if b is Pet and visible and Game.wallet_owner(b)>0:
		visible = false
		set_deferred("monitoring", false)
		gone_until = t + RESPAWN
		var g = get_node_or_null("/root/Game")
		if g:
			g.add_gold(1,Game.wallet_owner(b))
		var s = get_node_or_null("/root/Sfx")
		if s:
			s.play("bell", global_position, -4.0, 1.9)
		(b as Pet).event.emit("gold")
