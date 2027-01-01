extends Area3D
class_name Campfire
## The broad area saves a seat's checkpoint even when they miss the bowl.
## Its small solid contact volume is only used by player movement and hits.

const BRAZIER := preload("res://scripts/props/honey_tea_brazier.gd")
const CHECKPOINT_HITBOX := preload("res://scripts/props/checkpoint_hitbox.gd")
var lit := false
var light: OmniLight3D
var brazier: Node3D
var hitbox: StaticBody3D
var _impact: Tween
var use_summit_wisp := false
# Optional five world-space floor/clearance-surveyed character root points.
var seat_pads := PackedVector3Array():
	set(value):
		seat_pads = value
		if is_inside_tree() and not seat_pads.is_empty():
			Game.register_checkpoint_pads(checkpoint_position(),seat_pads)
var _checkpoint_pending: Array[Pet] = []
var _heat := 0.0
var _flare := 0.0                  # just lit: it flares up, and settles
var _phase := 0.0


func _init() -> void:
	add_to_group(&"far_rest_props")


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
	hitbox = CHECKPOINT_HITBOX.new()
	add_child(hitbox)
	brazier = BRAZIER.new()
	add_child(brazier)
	light = OmniLight3D.new()
	light.light_color = Color(1.0,.56,.22)
	light.omni_range = 3.2
	light.omni_attenuation = 1.7
	light.light_energy = 0.0
	light.position = Vector3(-.06,1.12,.10)
	add_child(light)
	body_entered.connect(_on_body)
	body_exited.connect(_on_exit)
	return self


func _ready() -> void:
	set_physics_process(false)
	set_process(lit)                  # (the engine turns it on again by itself just before this: they all used to glow before you'd been)
	if not seat_pads.is_empty():
		Game.register_checkpoint_pads(checkpoint_position(),seat_pads)


func _process(delta: float) -> void:
	_phase += delta
	_heat = minf(1.0,_heat+delta*2.1)
	var waver := sin(_phase*5.3)*.08 + sin(_phase*11.4+.5)*.05
	_flare = maxf(0.0,_flare-delta*1.6)
	light.light_energy = _heat*(.80+waver) + 2.6*_flare*_flare


func light_up() -> void:
	if lit:
		return
	lit = true
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.kettle_at(self)
	brazier.set_ignited(true)
	if use_summit_wisp:
		brazier.set_summit_steam()
	set_process(true)


## It's yours now: a tune, a bounce, a flare and a spray of gold. [big] 1 the first time it's ever lit, less when it's been lit already.
func _say_so(tune: String, big: float) -> void:
	_flare = big
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play_near(tune, global_position + Vector3(0,1,0), 34.0, -5.0, 1.0)
	if _impact and _impact.is_valid():
		_impact.kill()
	brazier.rotation = Vector3.ZERO
	_impact = brazier.create_tween()
	_impact.tween_property(brazier,"scale",Vector3(1.0+.13*big,1.0-.16*big,1.0+.13*big),.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_impact.tween_property(brazier,"scale",Vector3(1.0-.05*big,1.0+.08*big,1.0-.05*big),.10).set_trans(Tween.TRANS_SINE)
	_impact.tween_property(brazier,"scale",Vector3.ONE,.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var gold := CPUParticles3D.new()
	gold.name = "Gold"; gold.one_shot = true; gold.explosiveness = .82; gold.amount = int(44 * big); gold.lifetime = 1.5
	gold.position = Vector3(.05,.74,-.07); gold.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; gold.emission_sphere_radius = .10
	gold.direction = Vector3.UP; gold.spread = 34.0; gold.initial_velocity_min = 1.5; gold.initial_velocity_max = 4.3; gold.gravity = Vector3(0,-4.2,0)
	gold.damping_min = .4; gold.damping_max = 1.4; gold.scale_amount_min = .5; gold.scale_amount_max = 1.3
	var fade := Curve.new(); fade.add_point(Vector2(0,.5)); fade.add_point(Vector2(.12,1)); fade.add_point(Vector2(1,0)); gold.scale_amount_curve = fade
	gold.mesh = _spark(); gold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gold); gold.emitting = true
	gold.finished.connect(gold.queue_free)


static var _spark_mesh: SphereMesh
static func _spark() -> Mesh:
	if _spark_mesh == null:
		_spark_mesh = SphereMesh.new(); _spark_mesh.radius = .016; _spark_mesh.height = .032; _spark_mesh.radial_segments = 6; _spark_mesh.rings = 3
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0,.72,.22); m.emission_enabled = true; m.emission = Color(1.0,.62,.16); m.emission_energy_multiplier = 1.6; _spark_mesh.material = m
	return _spark_mesh


## Give accepted contact a small visual knock without moving the collider.
func show_contact(direction: Vector3) -> void:
	if _impact and _impact.is_valid():
		_impact.kill()
	brazier.rotation = Vector3.ZERO
	brazier.scale = Vector3.ONE
	_impact = brazier.create_tween()
	_impact.tween_property(brazier,"rotation",Vector3(direction.z,0.0,-direction.x)*.105,.065)
	_impact.tween_property(brazier,"rotation",Vector3.ZERO,.24).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func checkpoint_position() -> Vector3:
	return global_position + Vector3(0, 0.5, 0)


func _on_body(b: Node) -> void:
	if not b is Pet or not b.controlled or b.puppet:
		return
	var pet := b as Pet
	var main = get_tree().root.get_node_or_null("Main")
	var wagon_transit:bool=main!=null and main.get("story")!=null and main.story._authority() and main.story.checkpoint_bear.native_wagon_passenger(pet)
	if pet.can_return_to_checkpoint() and not wagon_transit:
		_activate_checkpoint(pet)
	elif not _checkpoint_pending.has(pet):
		# A ferry/cart may enter this trigger before controls return, or
		# a physics-driven wagon may still carry a fully controlled rider.
		# Queue only this overlap and wait for a genuine on-foot approach.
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
		elif not overlaps_body(pet):
			_checkpoint_pending.remove_at(i)
		elif pet.can_return_to_checkpoint():
			# The director deliberately clears movement history while a seat
			# is frozen (ferry/cart/cutscene). A single early retry would be
			# discarded before that seat can accumulate genuine contact.
			# Keep the physical entry queued only while the body overlaps.
			var main = get_tree().root.get_node_or_null("Main")
			if main and main.get("story") and main.story._authority() and not main.story.checkpoint_bear._genuine_contact(pet):
				continue
			_checkpoint_pending.remove_at(i)
			_activate_checkpoint(pet)
	if _checkpoint_pending.is_empty():
		set_physics_process(false)


func _activate_checkpoint(pet: Pet) -> void:
	var main = get_tree().root.get_node_or_null("Main")
	if main and main.get("story") and not main.story.checkpoint_bear.contact(self,pet):
		return
	commit_bear_checkpoint(pet)

## Actual stored kettle change and ignition, called only after an authorised
## physical revisit or the local victory that cleared this specific kettle.
func commit_bear_checkpoint(pet: Pet) -> void:
	var new_for_them: bool = Game.set_checkpoint(checkpoint_position(),Game.input_slot(pet.prefix))
	# Only first arrival at this fire plays the ignition/chatter again.
	if new_for_them and lit:
		_say_so("checkpoint_again", .5)
	if not lit:
		light_up()
		_say_so("checkpoint_lit", 1.0)
		pet.play_sound("hello")
		pet.event.emit("campfire")
