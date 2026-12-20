extends RefCounted
## Keep local feedback tied to a seat's avatar, not the camera currently
## drawing the same shared 3D world or the one shared audio listener.
const VIEW_LAYERS := preload("res://scripts/props/lantern_air.gd")
const STORM_VIEW_REACH := 108.0
const THUMP_REACH := 58.0


static func game(from: Node) -> Node:
	return from.get_tree().root.get_node_or_null("Main") if from.is_inside_tree() else null


static func view_layers(from: Node, center: Vector3) -> int:
	var main := game(from)
	if not main:
		return 1 # standalone effect preview
	var mask := 0
	for pl in main.players:
		if pl.remote or pl.leaving or not is_instance_valid(pl.pet) or pl.pet.fainted or pl.pet.roster_dormant:
			continue
		if pl.pet.global_position.distance_squared_to(center) <= STORM_VIEW_REACH*STORM_VIEW_REACH:
			mask |= VIEW_LAYERS.private_layer("p%d_" % pl.slot)
	return mask


static func thump_strength(at: Vector3, actor: Vector3) -> float:
	return pow(clampf(1.0-at.distance_to(actor)/THUMP_REACH,0.0,1.0),1.28)


static func set_layers(node: Node, mask: int) -> void:
	if node is GeometryInstance3D:
		node.layers = mask
	for child in node.get_children():
		set_layers(child, mask)
