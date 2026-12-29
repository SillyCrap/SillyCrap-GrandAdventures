extends Node
class_name BanterDirector
## Who says what, when. Every so often each pet mutters something, says something to you, has a little
## comment about what's around; and things that happen to them get a
## reaction (not every time, and never talking over themselves).

var main: Node
var next_talk := {}              # pet -> when they next fancy saying something
var last_line := {}              # pet -> when they last spoke
var clock := 0.0                 # game time (stops when the game does)


func setup(main_: Node) -> BanterDirector:
	main = main_
	name = "Banter"
	return self


func _pets() -> Array:
	return main.all_pets().filter(func(p): return is_instance_valid(p) and not p.fainted and p.speech != null)


func hook(p) -> void:
	if not p.event.is_connected(_on_event):
		p.event.connect(_on_event.bind(p))


func _now() -> float:
	return clock


func say(p, line: String) -> void:
	if line == "" or p.speech == null:
		return
	p.speech.say(line)
	last_line[p] = _now()


func _ambient(p, line: String) -> void:
	if not line.is_empty() and p.speech and p.speech.reserve_ambient():
		p.speech.say(line, true)
		last_line[p] = _now()


func _on_event(kind: String, p) -> void:
	var now := _now()
	if now - last_line.get(p, -10.0) < 9.0 or randf() > 0.50:
		return
	_ambient(p, Banter.reaction(kind, p.char_name))


func _process(dt: float) -> void:
	clock += dt
	if main == null or not main.is_playing():
		return
	var now := _now()
	for p in _pets():
		hook(p)
		if not next_talk.has(p):
			next_talk[p] = now + randf_range(12.0, 25.0)
		if now < next_talk[p] or p.speech.speaking():
			continue
		next_talk[p] = now + randf_range(28.0, 48.0)
		_chatter(p)


func _chatter(p) -> void:
	var who: String = p.char_name
	var sight := _sight_near(p)
	var r := randf()
	if sight != "" and r < 0.35:
		_ambient(p, Banter.SIGHTS[sight][randi() % Banter.SIGHTS[sight].size()])
	elif p.controlled and r < 0.60:
		_ambient(p, Banter.pick(Banter.TO_PLAYER, who))
	else:
		_ambient(p, Banter.pick(Banter.IDLE, who))


## Something worth a comment nearby?
func _sight_near(p) -> String:
	var lv = main.level
	var at: Vector3 = p.global_position
	for h in p.get_tree().get_nodes_in_group("honey"):
		if h.global_position.distance_to(at) < 5.0:
			return "honey"
	var spots := [["gate", Vector3(-16, 0, 1.4), 5.0], ["incense", Vector3(16.9, 0, -21.8), 2.2], ["pagoda", Vector3(17, 0, -20), 6.0], ["tavern", Vector3(22.6, 0, -6.4), 5.0], ["pond", Vector3(-31.4, 0, 58.6), 6.0],
		["washing", Vector3(-28.4, 0, 26.2), 4.0], ["washing", Vector3(-28.4, 0, 45.6), 4.0], ["bridge", Vector3(0, 0, 18.2), 4.5], ["lantern", Vector3(0, 0, 9), 6.0],
		["ice", lv.CANYON.GATE + Vector3(1.8, 0, 2.4), 5.0], ["log", Vector3(-12.6, lv.SHELF_TOP, -55.8), 4.0],
		["boulder", Vector3(8.6, lv.SHELF_TOP, -56.4), 4.0], ["chasm", Vector3(0, lv.SHELF_TOP, lv.CHASM_Z0 + 2), 6.0]]
	for c in lv.campfires:
		spots.append(["campfire", c.global_position, 4.0])
	for s in spots:
		if Vector2(at.x - s[1].x, at.z - s[1].z).length() < s[2]:
			return s[0]
	if at.z < -120.0:
		return "bear"
	return ""
