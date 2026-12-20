extends Area3D
class_name Campfire
## The last brazier each player passes is that seat's checkpoint. The prop
## below is cosmetic and does not alter the surveyed trigger or landing pads.

const BRAZIER := preload("res://scripts/props/honey_tea_brazier.gd")
var lit := false
var light: OmniLight3D
var brazier: Node3D
var use_summit_wisp := false
# Optional five world-space floor/clearance-surveyed character root points.
var seat_pads := PackedVector3Array():
	set(value):
		seat_pads = value
		if is_inside_tree() and not seat_pads.is_empty():
			Game.register_checkpoint_pads(checkpoint_position(),seat_pads)
var _checkpoint_pending: Array[Pet] = []
var _heat := 0.0
var _phase := 0.0


func build(at: Vector3, pass_radius := 0.0) -> Campfire:
	position = at
	_phase = fposmod(at.x * 0.37 + at.z * 0.23,TAU)
	set_process(false)
	var trigger := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3,3,4)
	if pass_radius>0.0:
		shape.size = Vector3(pass_radius*2.0,3.0,pass_radius*2.0)
	trigger.shape = shape
	trigger.position.y = 1.5
	add_child(trigger)
	brazier = BRAZIER.new()
	add_child(brazier)
	light = OmniLight3D.new()
	light.light_color = Color(1.0,.56,.22)
	light.omni_range = 2.45
	light.omni_attenuation = 1.7
	light.light_energy = 0.0
	light.position = Vector3(.09,.87,-.11)
	add_child(light)
	body_entered.connect(_on_body)
	body_exited.connect(_on_exit)
	return self


func _ready() -> void:
	set_physics_process(false)
	if not seat_pads.is_empty():
		Game.register_checkpoint_pads(checkpoint_position(),seat_pads)


func _process(delta: float) -> void:
	_phase += delta
	_heat = minf(1.0,_heat+delta*2.1)
	var waver := sin(_phase*5.3)*.08 + sin(_phase*11.4+.5)*.05
	light.light_energy = _heat*(1.48+waver)


func light_up() -> void:
	if lit:
		return
	lit = true
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.loop_at("fire_loop",self,-10.0)
	brazier.set_ignited(true)
	if use_summit_wisp and brazier._vapor != null:
		var plume_material := brazier._vapor.material_override.duplicate() as ShaderMaterial
		plume_material.set_shader_parameter("rise",.82)
		brazier._vapor.material_override = plume_material
	set_process(true)


func checkpoint_position() -> Vector3:
	return global_position + Vector3(0, 0.5, 0)


func _on_body(b: Node) -> void:
	if not b is Pet or not b.controlled or b.puppet:
		return
	var pet := b as Pet
	if pet.can_return_to_checkpoint():
		_activate_checkpoint(pet)
	elif not _checkpoint_pending.has(pet):
		# If the ferry or cart puts the player inside the trigger before
		# returning their controls, bank the arrival once they are released.
		_checkpoint_pending.append(pet)
		set_physics_process(true)


func _on_exit(b: Node) -> void:
	if b is Pet:
		_checkpoint_pending.erase(b)
		if _checkpoint_pending.is_empty():
			set_physics_process(false)


func _physics_process(_delta: float) -> void:
	for i in range(_checkpoint_pending.size()-1,-1,-1):
		var pet := _checkpoint_pending[i]
		if not is_instance_valid(pet) or not pet.controlled or pet.puppet:
			_checkpoint_pending.remove_at(i)
		elif pet.can_return_to_checkpoint():
			_checkpoint_pending.remove_at(i)
			if overlaps_body(pet):
				_activate_checkpoint(pet)
	if _checkpoint_pending.is_empty():
		set_physics_process(false)


func _activate_checkpoint(pet: Pet) -> void:
	Game.set_checkpoint(checkpoint_position(),Game.input_slot(pet.prefix))
	# Only first arrival at this fire plays the ignition/chatter again.
	if not lit:
		light_up()
		pet.play_sound("hello")
		pet.event.emit("campfire")
