extends StaticBody3D
## Just the low bowl, not the save volume or the decorative pipe/steam.
## The separate pet-contact layer keeps floor surveys and respawn pad rays
## reading the same terrain they read before this prop gained a solid body.
const LAYER := 1 << 22
const RADIUS := .35
const HEIGHT := .54


func _init() -> void:
	name = "BrazierContact"
	collision_layer = LAYER
	collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.name = "BowlShape"
	var bowl := CylinderShape3D.new()
	bowl.radius = RADIUS
	bowl.height = HEIGHT
	collider.shape = bowl
	collider.position.y = HEIGHT * .5
	add_child(collider)
