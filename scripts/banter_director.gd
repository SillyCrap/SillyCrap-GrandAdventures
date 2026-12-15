extends Node
class_name BanterDirector
## Who says what, when. Every so often each pet mutters something, says something to you, has a little
## back-and-forth with whoever's near, or comments on what's around; and things that happen to them get a
## reaction (not every time, and never talking over themselves).

var main: Node
var next_talk := {}              # pet -> when they next fancy saying something
var last_line := {}              # pet -> when they last spoke
var pending: Array = []          # [when, pet, line]: replies waiting their turn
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


func _on_event(kind: String, p) -> void:
	var now := _now()
	if now - last_line.get(p, -10.0) < 2.5 or randf() > 0.75:
		return
	say(p, Banter.reaction(kind, p.char_name))


func _process(dt: float) -> void:
	clock += dt
	if main == null or not main.is_playing():
		return
	var now := _now()
	for e in pending.duplicate():                                  # replies
		if now >= e[0]:
			pending.erase(e)
			if is_instance_valid(e[1]) and not e[1].fainted:
				say(e[1], e[2])
	for p in _pets():
		hook(p)
		if not next_talk.has(p):
			next_talk[p] = now + randf_range(4.0, 10.0)
		if now < next_talk[p] or p.speech.speaking():
			continue
		next_talk[p] = now + randf_range(16.0, 30.0)
		_chatter(p)


func _chatter(p) -> void:
	var who: String = p.char_name
	var other = _nearest_other(p, 8.0)
	var sight := _sight_near(p)
	var r := randf()
	if sight != "" and r < 0.35:
		say(p, Banter.SIGHTS[sight][randi() % Banter.SIGHTS[sight].size()])
	elif other != null and r < 0.65:
		var options := Banter.EXCHANGES.filter(func(x): return x[0] == who)
		if options.is_empty():
			say(p, Banter.pick(Banter.IDLE, who))
			return
		var x: Array = options[randi() % options.size()]
		say(p, x[1])
		pending.append([_now() + 1.8 + x[1].length() * 0.04, other, x[2]])
		next_talk[other] = maxf(next_talk.get(other, 0.0), _now() + 8.0)
	elif p.controlled and r < 0.85:
		say(p, Banter.pick(Banter.TO_PLAYER, who))
	else:
		say(p, Banter.pick(Banter.IDLE, who))


func _nearest_other(p, radius: float):
	var best = null
	for q in _pets():
		if q != p and q.global_position.distance_to(p.global_position) < radius:
			if best == null or q.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position):
				best = q
	return best


## Something worth a comment nearby?
func _sight_near(p) -> String:
	var lv = main.level
	var at: Vector3 = p.global_position
	for h in p.get_tree().get_nodes_in_group("honey"):
		if h.global_position.distance_to(at) < 5.0:
			return "honey"
	var spots := [["gate", Vector3(0, 0, -12.5), 6.0], ["pagoda", Vector3(14, 0, -8.5), 8.0], ["incense", Vector3(9, 0, -6), 4.0],
		["washing", Vector3(-10.4, 0, 5.5), 4.0], ["washing", Vector3(10.4, 0, 5.5), 4.0], ["lantern", Vector3(0, 0, 9), 6.0],
		["ice", Vector3(0, lv.SHELF_TOP, lv.ICE_Z + 3.0), 5.0], ["log", Vector3(-11, lv.SHELF_TOP, -68), 4.0],
		["boulder", Vector3(11, lv.SHELF_TOP, -68), 4.0], ["chasm", Vector3(0, lv.SHELF_TOP, lv.CHASM_Z0 + 2), 6.0]]
	for c in lv.campfires:
		spots.append(["campfire", c.global_position, 4.0])
	for s in spots:
		if Vector2(at.x - s[1].x, at.z - s[1].z).length() < s[2]:
			return s[0]
	if at.z < -120.0:
		return "bear"
	return ""
