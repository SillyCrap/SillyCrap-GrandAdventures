extends Node3D
## A fixed pool, not one real light per glowing mesh. Only selected airborne
## lanterns close to a locally viewed surface get to light the scene.
const ATTACH_RANGE := 27.0
const LOW_MAX := 3.45
const GROUND_FADE := 1.85
const WICK_RANGE := 3.6
const SAMPLE_TIME := .24
const MAX_PROBES := 8
const DUSK := preload("res://scripts/visual/dusk_spill.gd")

var flock: Node3D
var _lamps: Array[OmniLight3D] = []
var _indices := PackedInt32Array()
var _surfaces := PackedFloat32Array()
var _time := 0.0


func configure(pack: Node3D, budget: int) -> void:
	name="FloatingLanternLightPool"
	flock=pack
	for i in clampi(budget,1,2):
		var lamp:=OmniLight3D.new()
		lamp.name="LanternPool%d"%i
		lamp.light_color=Color("#ffd19a")
		lamp.light_energy=0.0
		lamp.omni_attenuation=1.35
		lamp.omni_range=WICK_RANGE
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=19.0
		lamp.distance_fade_length=8.0
		lamp.shadow_enabled=false
		lamp.visible=false
		add_child(lamp)
		_lamps.append(lamp)
		_indices.append(-1)
		_surfaces.append(0.0)


func forget(i: int) -> void:
	for slot in _indices.size():
		if _indices[slot]==i:
			_indices[slot]=-1
			_lamps[slot].visible=false
			_lamps[slot].light_energy=0.0


func _physics_process(dt: float) -> void:
	_time-=dt
	var game:=get_tree().current_scene
	var views:=PackedVector3Array()
	var elevation:=35.0
	if game and game.get("players") is Array:
		var day: Node=game.get("day")
		if is_instance_valid(day):
			elevation=float(day.elevation())
		for pl in game.players:
			if not pl.remote and not pl.leaving and is_instance_valid(pl.pet):
				views.append(pl.pet.global_position)
	if _time<=0.0:
		_time=SAMPLE_TIME
		_refresh(views)
	_update(dt,elevation)


func _refresh(views: PackedVector3Array) -> void:
	var candidates: Array[Vector2] = []
	if not views.is_empty():
		for i in flock.lanterns.size():
			var anchor: Node3D=flock.lanterns[i][0]
			var distance:=INF
			for eye in views:
				distance=minf(distance,eye.distance_to(anchor.global_position))
			if distance<ATTACH_RANGE:
				# Prefer retaining an emitter to prevent small motion trading
				# two nearby lanterns back and forth over the same snow bank.
				candidates.append(Vector2(distance-(3.0 if i in _indices else 0.0),i))
		candidates.sort_custom(func(a: Vector2,b: Vector2)->bool: return a.x<b.x)
	var eligible: Dictionary[int,float]={}
	var space:=get_world_3d().direct_space_state
	for j in mini(MAX_PROBES,candidates.size()):
		var i:=int(candidates[j].y)
		var anchor: Node3D=flock.lanterns[i][0]
		var p:=anchor.global_position
		var ray:=PhysicsRayQueryParameters3D.create(p,p+Vector3.DOWN*LOW_MAX,1)
		var hit:=space.intersect_ray(ray)
		if not hit.is_empty() and hit.collider is StaticBody3D and hit.normal.y>.58 and p.y-hit.position.y>.8:
			eligible[i]=hit.position.y
	for slot in _indices.size():
		var assigned:=_indices[slot]
		if eligible.has(assigned):
			_surfaces[slot]=eligible[assigned]
			eligible.erase(assigned)
		else:
			_indices[slot]=-1 # the departing light fades at its last location
	for i in eligible.keys():
		var open:=_indices.find(-1)
		if open<0:
			break
		_indices[open]=i
		_surfaces[open]=eligible[i]
		_lamps[open].light_energy=0.0


func _update(dt: float, elevation: float) -> void:
	var low_sun:=DUSK.amount(elevation)
	for slot in _indices.size():
		var lamp:=_lamps[slot]
		var desired:=0.0
		var idx:=_indices[slot]
		if idx>=0:
			var anchor: Node3D=flock.lanterns[idx][0]
			var p:=anchor.global_position-anchor.global_basis.y.normalized()*.22
			var h:=p.y-_surfaces[slot]
			var reach:=smoothstep(.52,1.12,h)* (1.0-smoothstep(GROUND_FADE,LOW_MAX-.30,h))
			lamp.global_position=p
			desired=reach*lerpf(.18,.50,low_sun) * (0.97+.03*sin(flock._clock*9.1+idx*2.4))
		lamp.light_energy=lerpf(lamp.light_energy,desired,1.0-exp(-dt*5.0))
		lamp.visible=lamp.light_energy>.018
