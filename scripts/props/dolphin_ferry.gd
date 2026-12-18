extends Node3D
class_name DolphinFerry
## The dolphin ferry: an enormous sky dolphin in harness, a howdah deck of crates on its back, waiting off
## the end of the cargo dock at Cloud Dock, its back level with the planks. Step aboard and it carries
## everyone up and away in a big arc over the mountain to the summit (the other way up, round the climb's
## puzzles), hovers high over it while you drop down, then swims back through the sky to the dock.

const SIZE := 20.0                   # the model is made 1 m tall (~1.4 m long): ~28 m long. Blue whale size.
const FLIGHT := 11.0                 # seconds, end to end
const DOCK_EASE := 0.18              # fractions of the unchanged 11s ride
const DOCK_TURN := 2.45              # seconds of cosmetic turn during the existing dock wait
const SEATS_TWO := [Vector3(-1.15,.35,0),Vector3(1.15,.35,0)]
const SEATS_COOP := [
	Vector3(-1.10,.35,-.93),Vector3(1.10,.35,-.93),
	Vector3(-1.10,.35,.93),Vector3(1.10,.35,.93),Vector3(0,.35,0),
]
const BOARD := 3.0                   # how close to the deck's middle counts as aboard

var stops: Array = []                # where it waits at each end (the saddle)
var lands: Array = []                # where riders are set down at each end
var at_stop := 0
var flying := -1.0                   # >= 0: in the air, this far through
var riders: Array = []               # pets aboard: [pet, offset from the saddle]
var body: Node3D
var anim: AnimationPlayer
var face: SkeletonModifier3D
var rides := 0                       # (tests)
var cooldown := 0.0
var boarding_reach := BOARD          # wharves with a gangway may board from its overlap
var beat_name := "dolphin_ride"      # what the narrator says as it takes off
var cutscene := 0.0                  # > 0: letterbox bars and a big moment, this long (Mount Gloom's)
var main
var _departure_bob := 0.0
var _dock_age := DOCK_TURN


func build(main_, dock: Vector3, summit: Vector3, dock_land: Vector3, summit_land: Vector3) -> DolphinFerry:
	main = main_
	name = "DolphinFerry"
	stops = [dock, summit]
	lands = [dock_land, summit_land]
	var path := "res://assets/models/sky/dolphin_seraphic.glb"
	if ResourceLoader.exists(path):
		body = (load(path) as PackedScene).instantiate()
		body.scale = Vector3.ONE * SIZE
		body.rotation.y = 0.0                                      # imported nose points +Z, along the saddle
		body.position.y = -SIZE * 0.9                               # (its back just under the saddle)
		Anime.toonify(body, 0.008 / SIZE)
		add_child(body)
		face = preload("res://scripts/props/dolphin_expression.gd").attach(body, 1.1 if dock.x >= 0.0 else 3.6)
		anim = _anim_in(body)
		if anim and anim.has_animation("fly"):
			anim.get_animation("fly").loop_mode = Animation.LOOP_LINEAR
			anim.play("fly")
			anim.speed_scale = 0.4
	_saddle()
	position = stops[0]
	return self


## A saddle of crates and a rope harness on its back.
func _saddle() -> void:
	var wood := Mats.wood(); var dark := Mats.dark_wood()
	var seat := MeshInstance3D.new(); var sm := BoxMesh.new(); sm.size = Vector3(6.0, 0.3, 5.0); sm.material = dark
	seat.mesh = sm; seat.position = Vector3(0, -0.15, 0); add_child(seat)
	var deck := AnimatableBody3D.new(); deck.name = "Saddle"                # (stand on it to climb aboard)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(6.0, 0.3, 5.0)
	cs.shape = bs; cs.position = Vector3(0, -0.15, 0); deck.add_child(cs)
	for side in [-1.0, 1.0]:                                             # rails along its sides (open front and back)
		var rail := MeshInstance3D.new(); var rmh := BoxMesh.new(); rmh.size = Vector3(6.0, 0.12, 0.12); rmh.material = dark
		rail.mesh = rmh; rail.position = Vector3(0, 0.9, side * 2.45); add_child(rail)
		var rcs := CollisionShape3D.new(); var rbs := BoxShape3D.new(); rbs.size = Vector3(6.0, 0.9, 0.15)
		rcs.shape = rbs; rcs.position = Vector3(0, 0.45, side * 2.45); deck.add_child(rcs)
		for px in [-2.8, 0.0, 2.8]:
			var post := MeshInstance3D.new(); var pmh := BoxMesh.new(); pmh.size = Vector3(0.14, 0.95, 0.14); pmh.material = dark
			post.mesh = pmh; post.position = Vector3(px, 0.45, side * 2.45); add_child(post)
	add_child(deck)
	for c in [[Vector3(-2.2, 0.45, -1.6), 0.9], [Vector3(2.1, 0.4, -1.7), 0.8], [Vector3(-2.3, 0.4, 1.7), 0.8], [Vector3(2.4, 0.35, 1.5), 0.7]]:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3.ONE * c[1]; bm.material = wood
		m.mesh = bm; m.position = c[0]; add_child(m)
	for z in [-0.6, 0.6]:                                               # the harness ropes round its belly
		var r := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = SIZE * 0.3; tm.outer_radius = SIZE * 0.32
		var rm := StandardMaterial3D.new(); rm.albedo_color = Color(0.42, 0.31, 0.19); tm.material = rm
		r.mesh = tm; r.rotation.z = PI * 0.5; r.position = Vector3(0, -SIZE * 0.32, z * 3.0)
		add_child(r)


func _anim_in(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _anim_in(c)
		if a:
			return a
	return null


func _physics_process(dt: float) -> void:
	if face:
		face.attentive = flying < 0.0 or flying > 0.84
	var t := Time.get_ticks_msec() / 1000.0
	if flying < 0.0:
		cooldown -= dt
		_dock_age = minf(DOCK_TURN, _dock_age + dt)
		var bob := sin(t * 1.1) * 0.15 * smoothstep(0.0, 0.9, _dock_age)
		position = stops[at_stop] + Vector3(0, bob, 0)
		rotation.y = _face(at_stop)
		# A 180° saddle flip leaves the exact existing symmetrical collider
		# footprint. Turn only the dolphin artwork to avoid a dockside sweep.
		if body:
			body.rotation.y = PI * (1.0 - smoothstep(0.12, DOCK_TURN, _dock_age))
		if anim:
			anim.speed_scale = lerpf(anim.speed_scale, 0.4, 1.0 - exp(-dt * 3.5))
		if at_stop == 1:                                                 # (the summit: it doesn't wait up there)
			if cooldown <= 0.0:
				_begin_flight()
			return
		if cooldown <= 0.0 and main:
			var aboard: Array = []
			for p in main.all_pets():
				if is_instance_valid(p) and not p.puppet and not p.fainted:
					var d: Vector3 = p.global_position - global_position
					if Vector2(d.x, d.z).length() < boarding_reach and d.y > -0.6 and d.y < 2.5:
						aboard.append(p)
			if not aboard.is_empty():
				_take_off(aboard)
		return
	flying += dt / FLIGHT
	var k := minf(flying, 1.0)
	var phase := _travel_phase(k)
	var from: Vector3 = stops[at_stop]; var to: Vector3 = stops[1 - at_stop]
	var delta := to - from
	var e := phase * phase * (3.0 - 2.0 * phase)
	var arc := sin(phase * PI)
	# Re-time the original spatial arc instead of making the dolphin fly
	# lower over a cliff. Blend the old idle bob out as it leaves the dock.
	position = from.lerp(to, e) + Vector3.UP * (arc * 60.0
		+ _departure_bob * (1.0 - smoothstep(0.0, 0.19, phase)))
	var tangent := delta * (6.0 * phase * (1.0 - phase)) + Vector3.UP * (cos(phase * PI) * PI * 60.0)
	var underway := smoothstep(0.0, 0.18, phase) * (1.0 - smoothstep(0.82, 1.0, phase))
	rotation.y = _face(at_stop)
	rotation.x = -atan2(tangent.y, Vector2(tangent.x, tangent.z).length()) * 0.53 * underway
	rotation.z = sin(phase * TAU) * 0.115 * underway
	if anim:
		# A slow wings-out glide across the top, a few firmer strokes as
		# the ferry climbs or comes in to dock. No animated rider offsets.
		var stroke := 0.33 + 0.23 * (1.0 - arc * arc)
		anim.speed_scale = lerpf(anim.speed_scale, stroke, 1.0 - exp(-dt * 3.5))
	for r in riders:
		if is_instance_valid(r[0]):
			r[0].global_position = global_transform * (r[1] as Vector3)
			r[0].velocity = Vector3.ZERO
			var forward := global_basis.z
			r[0].facing = Vector3(forward.x,0.0,forward.z).normalized()
	if flying >= 1.0:
		_land()


## Smooth velocity at both ends with a mostly steady clock in between.
## The integral is normalised: original midpoint and arrival time stay fixed.
static func _travel_phase(t: float) -> float:
	if t < DOCK_EASE:
		var u := t / DOCK_EASE
		return DOCK_EASE * u * u * u * (1.0 - 0.5 * u) / (1.0 - DOCK_EASE)
	if t > 1.0 - DOCK_EASE:
		var u := (1.0 - t) / DOCK_EASE
		return 1.0 - DOCK_EASE * u * u * u * (1.0 - 0.5 * u) / (1.0 - DOCK_EASE)
	return (t - DOCK_EASE * 0.5) / (1.0 - DOCK_EASE)


func _begin_flight() -> void:
	_departure_bob = position.y - float(stops[at_stop].y)
	flying = 0.0


func _face(stop: int) -> float:
	var d: Vector3 = stops[1 - stop] - stops[stop]
	return atan2(d.x, d.z)


func _take_off(aboard: Array) -> void:
	_begin_flight()
	rides += 1
	riders.clear()
	for i in aboard.size():
		var p: Pet = aboard[i]
		var local: Vector3 = global_transform.affine_inverse() * p.global_position
		local = Vector3(clampf(local.x, -0.7, 0.7), 0.35, clampf(local.z, -0.8, 0.8))
		if aboard.size()==2:
			local=SEATS_TWO[i]
		elif aboard.size()>2 and i<SEATS_COOP.size():
			local=SEATS_COOP[i]
		p.set_meta("dolphin_ride",self)
		riders.append([p, local])
		p.frozen = true
		if p.speech:
			p.speech.say(["WHEEEE!", "Hold on to something!", "I'm on a DOLPHIN!", "Don't look down don't look down"][randi() % 4])
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("whoosh", global_position, 0.0, 0.7)
	if main and main.narrator:
		main.narrator.beat(beat_name, aboard[0])
	if main and cutscene > 0.0 and main.has_method("cutscene"):
		main.cutscene(cutscene,aboard)


func _land() -> void:
	flying = -1.0
	at_stop = 1 - at_stop
	position = stops[at_stop]
	rotation = Vector3(0, _face(at_stop), 0)
	_dock_age = 0.0
	if body:
		body.rotation.y = PI   # smooth visual reversal after physics has docked
	for i in riders.size():                                             # off, onto the ground beside it
		var p = riders[i][0]
		if is_instance_valid(p):
			p.frozen = false
			p.remove_meta("dolphin_ride")
			# Distinct landing marks on the existing platform; don't drop
			# both players into the same random half-square.
			var seat := (riders[i][1] as Vector3) if riders.size()>1 else Vector3.ZERO
			var foot := global_basis.x * (seat.x*.73) + global_basis.z * (seat.z*.76)
			p.global_position = lands[at_stop] + foot + Vector3.UP*.6
	riders.clear()
	cooldown = 4.0                                                        # (time to get off; then back it goes)


func _exit_tree() -> void:
	for rider in riders:
		var pet := rider[0] as Pet
		if is_instance_valid(pet) and pet.get_meta("dolphin_ride",null)==self:
			pet.remove_meta("dolphin_ride")
			pet.frozen=false
