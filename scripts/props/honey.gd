extends StaticBody3D
class_name HoneyPot
## A clay pot of honey, sitting in the snow. Solid: you don't just walk into it. Ram it (a head-butt, a
## charge, a punch) or stomp on it (land on it from a jump) and it breaks: clay shards everywhere, a splash
## of honey, and a glowing blob of honey that pops out to grab (HoneyDrop).

const MATERIAL_AUDIO := preload("res://scripts/ambient/material_break_audio.gd")
const MODEL := "res://assets/models/props/honey_jar.glb"
const HEIGHT := 0.62
var broken := false
var collectible_id := ""
var authored_site := Vector3.ZERO
var authored_world_site := Vector3.ZERO


func build(at: Vector3, persistent_id := "") -> HoneyPot:
	position = at
	authored_site = at
	# Pass an explicit persistent_id when moving an existing pot to a new layout.
	collectible_id = persistent_id
	add_to_group("honeypot")
	add_to_group("honey")                                     # (the save remembers which ones are left)
	var path := MODEL
	if ResourceLoader.exists(path):
		var jar := (load(path) as PackedScene).instantiate() as Node3D
		jar.scale = Vector3.ONE * HEIGHT
		add_child(jar)
		Anime.toonify(jar)
	var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.3; sh.height = HEIGHT
	cs.shape = sh; cs.position.y = HEIGHT * 0.5
	add_child(cs)
	Game.honey_total += 1
	return self


## Settle onto whatever's under it (pots were placed floating, where the old ones bobbed).
func _ready() -> void:
	# Record the authored world position before the collision ray settles it.
	authored_world_site = global_position
	if collectible_id.is_empty():
		collectible_id = "pot:%d:%d" % [roundi(authored_world_site.x * 100), roundi(authored_world_site.z * 100)]
	# Pots live not only on the level root but in the shrine and mine too.
	var owner_level := get_parent()
	var ancestor := owner_level
	while ancestor != null and ancestor.get_parent() != null:
		if ancestor.get_parent().get("level") == ancestor:
			owner_level = ancestor
			break
		ancestor = ancestor.get_parent()
	var sites: Dictionary = owner_level.get_meta(&"honey_collectible_sites", {})
	sites[collectible_id] = authored_world_site
	owner_level.set_meta(&"honey_collectible_sites", sites)
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.DOWN * 4.0)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		global_position = hit.position


## Rammed or stomped: it breaks, and out pops the honey.
func smash(_charge := false) -> bool:
	if broken:
		return false
	broken = true
	remove_from_group("honey")
	Narrator.tell(self, "pot1")
	var parent := get_parent()
	for k in 10:                                                          # clay shards
		var c := RigidBody3D.new(); c.add_to_group("falls_in"); c.set_meta(&"size", 0.12)
		var mi := MeshInstance3D.new(); var m := BoxMesh.new()
		m.size = Vector3(randf_range(0.06, 0.14), randf_range(0.03, 0.05), randf_range(0.06, 0.12))
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.6, 0.33, 0.2) if k % 3 else Color(1.0, 0.65, 0.1)
		m.material = mat; mi.mesh = m; c.add_child(mi)
		var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = m.size; cs.shape = b; c.add_child(cs)
		c.collision_layer = 0; c.collision_mask = 1
		parent.add_child(c)
		c.global_position = global_position + Vector3(randf_range(-0.2, 0.2), randf_range(0.1, HEIGHT), randf_range(-0.2, 0.2))
		c.linear_velocity = Vector3(randf_range(-3, 3), randf_range(2, 5), randf_range(-3, 3))
		c.angular_velocity = Vector3(randf(), randf(), randf()) * 10.0
		var tw := c.create_tween(); tw.tween_interval(2.2); tw.tween_callback(c.queue_free)
	var s = get_node_or_null("/root/Sfx")
	if s:
		MATERIAL_AUDIO.play(s,global_position,"clay",-2.0,.75,.25)
		s.play("squish", global_position, -4.0, 0.9)
	Liquid.splash(global_position + Vector3.UP * 0.15, 0.75, "honey"); Liquid.puddle(parent, global_position, 0.75, 40.0)      # (and you can stand in it)
	var drop := HoneyDrop.new().build((parent as Node3D).to_local(global_position + Vector3(0, 0.5, 0)), collectible_id)
	parent.add_child(drop)
	drop.pop(Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)))
	queue_free()
	return true


## Straight into someone's stash (no smashing): the save tests, and anything that hands honey over.
func _on_body(b: Node) -> void:
	if b is Pet and Game.wallet_owner(b)>0 and not broken:
		broken = true
		remove_from_group("honey")
		Game.record_finite_pot(collectible_id)
		(b as Pet).event.emit("honey")
		Game.add_honey(Game.wallet_owner(b))
		queue_free()
