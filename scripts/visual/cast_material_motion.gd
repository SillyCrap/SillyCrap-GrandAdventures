extends SkeletonModifier3D
## The texture and bind data are shared. Only spring states and blend weights
## belong to an individual. Mesh deltas are baked in tools/rig/bake_battle_coats.gd.
const DIR := "res://assets/models/folk/coat/"
const FINE := preload("res://scripts/visual/how_fine.gd")
var actor: CharacterBody3D
var air: Node
var body: MeshInstance3D
var coat: MeshInstance3D
var key: String
var chest: int
var _last_anchor := Vector3.INF
var _last_front := Vector3.FORWARD
var _last_speed := Vector3.ZERO
var _cloth := Vector2.ZERO
var _cloth_v := Vector2.ZERO
var _fur := Vector3.ZERO
var _fur_v := Vector3.ZERO
var _last_impact := ""
# Set only by the actor's own face controller. Use a spring target so
# long aim windows do not inject the same impact every rendered frame.
var heat := 0.
var cheeks := false


static func _matches(mesh: ArrayMesh, part: MeshInstance3D) -> bool:
	if not mesh or not part or not part.mesh or not part.skin:
		return false
	if part.mesh.surface_get_array_index_len(0) != mesh.get_meta("source_indices", -1):
		return false
	var names: PackedStringArray = mesh.get_meta("bind_names", PackedStringArray())
	if part.skin.get_bind_count() != names.size():
		return false
	for i in names.size():
		if names[i] != part.skin.get_bind_name(i):
			return false
	return true


static func install(model: Node3D, owner_actor: CharacterBody3D, species: String) -> bool:
	if species not in ["stiffles","larry","ralph","bear","alf","gomez","belton","ram","cat_frantic","pom_eye","general_pom_kai"]:
		return false
	var rigs := model.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1: return false
	var sk := rigs[0] as Skeleton3D
	if sk.has_node("CastMaterials"):return true
	var hide_mesh: ArrayMesh
	var fur_mesh: ArrayMesh
	if species in ["stiffles","larry","ralph","bear","alf","gomez","belton","ram","cat_frantic"]:
		hide_mesh = load(DIR+species+"_hide.res") as ArrayMesh
	if species!="ralph":
		fur_mesh = load(DIR+species+"_coat.res") as ArrayMesh
	var reference := hide_mesh if hide_mesh else fur_mesh
	if not reference: return false
	var part := model.find_child(reference.get_meta("body_name"),true,false) as MeshInstance3D
	if not _matches(reference,part): return false
	var driver = load("res://scripts/visual/cast_material_motion.gd").new()
	driver.name = "CastMaterials"
	driver.actor = owner_actor
	driver.key = species
	driver.cheeks = species in ["stiffles","larry"]
	driver.chest = sk.find_bone("body" if species=="pom_eye" else "chest")
	if hide_mesh:
		if hide_mesh.get_surface_count()!=part.mesh.get_surface_count():
			driver.free()
			return false
		# Assign common source materials before wardrobe, seat tint and
		# emission overrides. No costume is ever copied between instances.
		for i in hide_mesh.get_surface_count():
			if hide_mesh.surface_get_material(i)==null:
				hide_mesh.surface_set_material(i,part.mesh.surface_get_material(i))
		part.mesh = hide_mesh
		part.extra_cull_margin = maxf(.05,part.extra_cull_margin)
		driver.body = part
	if fur_mesh and _matches(fur_mesh,part):
		var locks := MeshInstance3D.new()
		locks.name = "GuardHairs"
		locks.mesh = fur_mesh
		locks.skin = part.skin
		locks.skeleton = part.skeleton
		locks.transform = part.transform
		locks.layers = part.layers
		locks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		locks.visibility_range_end = FINE.swap(25.,13.)
		locks.visibility_range_end_margin = 1.5
		locks.lod_bias = .35 if FINE.lite else .85
		locks.extra_cull_margin = .12
		part.get_parent().add_child(locks)
		driver.coat = locks
	sk.add_child(driver)
	return true


func _ready() -> void:
	air = get_tree().root.get_node_or_null("Wind")


func _reset() -> void:
	_cloth = Vector2.ZERO
	_cloth_v = Vector2.ZERO
	_fur = Vector3.ZERO
	_fur_v = Vector3.ZERO
	_last_speed = Vector3.ZERO
	_last_anchor = Vector3.INF
	_last_impact = ""
	heat = 0.
	_write()


# Integrate in local space, bounded substeps even at low handheld frame rates.
# Lift is one-sided. The robe and towel can flare out, never pull into the skin.
func step(dt: float, flow: Vector3, kick: Vector3, yaw_rate: float, hit: float) -> void:
	var side := clampf(flow.x*.14 - yaw_rate*.085,-1.,1.)
	var lift := clampf(maxf(0.,-flow.z)*.10 + absf(flow.y)*.105 + absf(yaw_rate)*.025,0.,.88)
	var cloth_goal := Vector2(side, maxf(lift,heat*.48))
	var fur_goal := Vector3(minf(.55,absf(flow.y)*.081),clampf(-flow.z*.16,-.42,1.),side)
	fur_goal.x = maxf(fur_goal.x,heat)
	_cloth_v += Vector2(-kick.x*1.26,absf(kick.y)*1.34+absf(kick.z)*.57+hit*6.)
	_fur_v += Vector3(absf(kick.y)*1.76+hit*14.,kick.z*1.65,-kick.x*1.75)
	var steps := maxi(1,ceili(dt*120.))
	var h := dt/steps
	var rate := 13. if key=="bear" else 10.5 if key=="gomez" else 22. if key=="belton" else 17.
	for i in steps:
		_cloth_v += ((cloth_goal-_cloth)*rate*rate-_cloth_v*1.12*rate)*h
		_cloth += _cloth_v*h
		_fur_v += ((fur_goal-_fur)*784.-_fur_v*32.)*h
		_fur += _fur_v*h
		_cloth = _cloth.clamp(Vector2(-1.,0.),Vector2.ONE)
		_fur = _fur.clamp(Vector3(-.28,-.45,-1.),Vector3.ONE)
	_write()


func _write() -> void:
	if is_instance_valid(body) and not cheeks:
		body.set_blend_shape_value(0,_cloth.x)
		body.set_blend_shape_value(1,_cloth.y)
	if is_instance_valid(coat):
		coat.set_blend_shape_value(0,_fur.x)
		coat.set_blend_shape_value(1,_fur.y)
		coat.set_blend_shape_value(2,_fur.z)


func _process_modification_with_delta(dt: float) -> void:
	if dt<=0. or not is_instance_valid(actor):return
	if dt>.12 or not actor.is_visible_in_tree() or not get_skeleton().is_visible_in_tree():
		if _last_anchor.is_finite():_reset()
		return
	var sk := get_skeleton()
	var frame := sk.global_basis.orthonormalized()
	var anchor := sk.to_global(sk.get_bone_global_pose(chest).origin)
	if not _last_anchor.is_finite() or anchor.distance_to(_last_anchor)>2.5:
		_reset()
		_last_anchor = anchor
		_last_front = frame.z
		_last_speed = actor.velocity
		return
	var velocity := actor.velocity.lerp(((anchor-_last_anchor)/dt).limit_length(16.),.42)
	var dv := (frame.transposed()*(velocity-_last_speed)).limit_length(8.)
	var spin := clampf(_last_front.signed_angle_to(frame.z,frame.y)/dt,-9.,9.)
	_last_speed = velocity
	_last_anchor = anchor
	_last_front = frame.z
	var wind: Vector3 = air.at(anchor) if is_instance_valid(air) else Vector3.ZERO
	var clip := ""
	var player: AnimationPlayer = actor.anim
	if is_instance_valid(player):
		clip = player.current_animation
	var impact := 0.
	if clip != _last_impact:
		if clip in ["hit","bear_boxing_stagger","bear_landing"]:impact = 1.
		elif clip in ["bear_boxing_hook","bear_boxing_jab","attack"]:impact = .5
		_last_impact = clip
	step(dt,frame.transposed()*(wind-velocity),dv,spin,impact)
