extends Area3D
## A real one-way jump challenge between two existing districts, not a
## ferry, ride, teleporter, or floor in the gap. Jumping on the short lip
## starts the original player's steerable glide with a site-local wind speed.
const AIR_SPEED := 17.0
const AIR_TIME := 2.00
var _heading := Vector3.RIGHT

func setup(lip: Vector3, heading: Vector3) -> void:
	name = "WestSpiresWindLaunch"
	position = lip + Vector3(-.61,.50,0)
	_heading=heading.normalized()
	collision_layer=0
	collision_mask=1 # the same physical layer used by the original bridge terrain
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(1.34,2.20,2.38)
	hit.shape=box
	add_child(hit)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)

func _on_enter(body: Node3D) -> void:
	if body is Pet:
		body.set_meta("spire_wind_lip",self)

func _on_exit(body: Node3D) -> void:
	if body.has_meta("spire_wind_lip") and body.get_meta("spire_wind_lip")==self:
		body.remove_meta("spire_wind_lip")

func try_depart(hero: Pet, intent: Vector3) -> bool:
	if not hero.controlled or not hero.can_return_to_checkpoint() or hero.menu_input_blocked:
		return false
	if intent.length_squared()<.05 or intent.normalized().dot(_heading)<.58:
		return false
	if not overlaps_body(hero):
		return false
	hero.start_spire_wind_glide(_heading, AIR_SPEED, AIR_TIME)
	return true
