extends Node3D
## Original Lantern Town kids playing keepie-uppie in the east plaza.
## Scenery only: no collision, input capture, checkpoint or quest effects.
const GATE := preload("res://scripts/story/voice_scene_gate.gd")
const KID_MODEL := "res://assets/models/folk/ratkid.glb"
const CENTER := Vector3(-5.4, .05, -3.4)
const HANDS := [Vector3(-6.8,.82,-4.2), Vector3(-5.9,.80,-1.7), Vector3(-3.9,.82,-2.1), Vector3(-3.8,.81,-5.2)]
const BEAT := 1.85
const LOOP := BEAT*4.
const WAKE := 24.0
const KEEP := 31.0
var _main: Node3D
var _kids: Array[Node3D] = []
var _anims: Array[AnimationPlayer] = []
var _clips: Array[StringName] = []
var _balloon: Node3D
var _elapsed := .57
var _scan := 0.0


func configure(host: Node3D) -> Node3D:
	name = "KeepieUppie"
	_main = host
	return self


func _process(dt: float) -> void:
	var awake_before:=is_instance_valid(_balloon)
	_scan -= dt
	if _scan <= 0.:
		_scan = .30
		if _near(KEEP if is_instance_valid(_balloon) else WAKE):
			if not is_instance_valid(_balloon): _wake()
		elif is_instance_valid(_balloon):
			_sleep()
	if not is_instance_valid(_balloon): return
	var hand:=tap_crossed(_elapsed,dt) if awake_before else -1
	_elapsed = fposmod(_elapsed+dt,LOOP)
	_pose()
	if hand>=0:_tap(hand)


## The exact authored hand-to-hand crossing, not a proximity or score.
## Ignore a stalled/seeked frame and never replay a tap merely on wake.
static func tap_crossed(before:float,dt:float)->int:
	if not is_finite(before) or not is_finite(dt) or dt<=0.0 or dt>.5:return -1
	var a:=floori(before/BEAT)
	var b:=floori((before+dt)/BEAT)
	return posmod(b,HANDS.size()) if b>a else -1


func _tap(hand:int)->bool:
	if not is_instance_valid(_balloon) or not is_instance_valid(_main) or hand<0 or hand>=HANDS.size():return false
	if not _main.is_playing() or GATE.cinematic(_main):return false
	# Existing visual participant/guest policy is also the audio policy.
	if not _near(KEEP):return false
	for seat in _main.players:
		if not seat.remote and not seat.leaving:
			if _main.has_method("menu_for") and _main.menu_for(seat.slot)!=null:return false
			break
	var sfx:=get_node_or_null("/root/Sfx")
	return bool(sfx and sfx.has_method("play_contact") and sfx.play_contact("keepy_uppie",HANDS[hand],-16.0,.97+float(hand)*.025))


func _near(radius: float) -> bool:
	if not is_instance_valid(_main) or _main.get("guest")==true:
		return false
	var seats: Array = _main.get("players")
	for seat in seats:
		if seat.remote or seat.leaving or not is_instance_valid(seat.pet): continue
		if seat.pet.controlled and not seat.pet.puppet and seat.pet.global_position.distance_squared_to(CENTER)<radius*radius:
			return true
	return false


func _wake() -> void:
	var scene := load(KID_MODEL) as PackedScene
	if not scene: return
	var hues := [Color(1,.83,.74), Color(.75,.89,1), Color(.88,1,.77), Color(1,.84,.97)]
	for i in HANDS.size():
		var kid := scene.instantiate() as Node3D
		var players := kid.find_children("*","AnimationPlayer",true,false)
		if players.is_empty():
			kid.free()
			_sleep()
			return
		kid.name = "BalloonKid%d" % (i+1)
		kid.scale = Vector3.ONE*[.63,.57,.62,.59][i]
		for part: MeshInstance3D in kid.find_children("*","MeshInstance3D",true,false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if not part.mesh: continue
			for surface in part.mesh.get_surface_count():
				var src := part.get_active_material(surface) as BaseMaterial3D
				if not src: continue
				var dye := src.duplicate() as BaseMaterial3D
				dye.albedo_color *= hues[i]
				part.set_surface_override_material(surface,dye)
		add_child(kid)
		_kids.append(kid)
		_anims.append(players[0] as AnimationPlayer)
		_clips.append(&"")
	_balloon = Node3D.new()
	_balloon.name = "KeepieBalloon"
	add_child(_balloon)
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color("41aef0")
	blue.roughness = .27
	blue.emission_enabled = true
	blue.emission = Color("254366")
	blue.emission_energy_multiplier = .26
	var latex := SphereMesh.new()
	latex.radius = .20
	latex.height = .49
	latex.radial_segments = 18
	latex.rings = 10
	latex.material = blue
	_piece(latex,Vector3.ZERO)
	var knot := SphereMesh.new()
	knot.radius = .028
	knot.height = .062
	knot.radial_segments = 8
	knot.rings = 4
	knot.material = blue
	_piece(knot,Vector3(0,-.232,0))
	var cord := CylinderMesh.new()
	cord.top_radius = .0075
	cord.bottom_radius = .0065
	cord.height = .248
	cord.radial_segments = 6
	var string_material := StandardMaterial3D.new()
	string_material.albedo_color = Color("e9e3d5")
	cord.material = string_material
	_piece(cord,Vector3(.028,-.368,0)).rotation.z = .23
	_pose()


func _piece(shape: Mesh, offset: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = offset
	_balloon.add_child(part)
	return part


func _sleep() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_kids.clear()
	_anims.clear()
	_clips.clear()
	_balloon = null


func _pose() -> void:
	var turn := int(_elapsed/BEAT)
	var u := fposmod(_elapsed,BEAT)/BEAT
	var from: Vector3 = HANDS[turn]
	var next: Vector3 = HANDS[(turn+1)%HANDS.size()]
	var path := from.lerp(next,u)
	path.y += 4.*(1.12+.12*float(turn%2))*u*(1.-u)
	_balloon.global_position = path
	_balloon.rotation.z = sin(_elapsed*3.1)*.15
	for i in _kids.size():
		var station: Vector3 = HANDS[i]
		var since_tap := fposmod(_elapsed-float(i)*BEAT+LOOP*.5,LOOP)-LOOP*.5
		var dash := smoothstep(-1.19,-.22,since_tap)*(1.-smoothstep(.13,.88,since_tap))
		var outward := (Vector3(station.x,0,station.z)-CENTER).normalized()
		var tangent := Vector3(-outward.z,0,outward.x)
		var run := Vector3(station.x,.035,station.z)+outward*lerpf(.96,.19,dash)
		run += tangent*sin(_elapsed*TAU/LOOP+float(i)*1.6)*.62*(1.-dash)
		run.y += .19*maxf(0.,1.-absf(since_tap+.014)/.24)
		_kids[i].global_position = run
		var target: Vector3 = HANDS[(i+1)%HANDS.size()] if absf(since_tap)<.19 else path
		var toward := target-run
		_kids[i].rotation.y = atan2(toward.x,toward.z)
		var clip: StringName = &"act" if absf(since_tap)<.23 else &"walk"
		if not _anims[i].has_animation(clip): clip = &"idle"
		if _anims[i].has_animation(clip) and (_clips[i]!=clip or not _anims[i].is_playing()):
			_clips[i] = clip
			_anims[i].play(clip,.09,1.25 if clip==&"walk" else 1.12)
