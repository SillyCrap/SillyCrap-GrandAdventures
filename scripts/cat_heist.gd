extends Node3D
class_name CatHeist
## Starting over, the hard way. A thick fog rolls in; out of it pours a gang of thief cats, who mob the
## players, grab everything (gold, honey, the map), and scarper back into the fog, where they're gone.
## Then the fog lifts, and it's all back to the very beginning.

const CATS := 9
const FOG := 0.075                  # how thick it gets
signal done

var main
var cats: Array = []                # {node, anim, phase, target, at, speed}
var t := 0.0
var fog0 := 0.003
var robbed := false
var vanished := 0                   # (tests)


func start(main_) -> CatHeist:
	main = main_
	name = "CatHeist"
	fog0 = main.env.fog_density if main.env else 0.003
	var scene: PackedScene = load("res://assets/models/folk/cat_frantic.glb") if ResourceLoader.exists("res://assets/models/folk/cat_frantic.glb") else null
	var pets: Array = main.all_pets()
	var centre: Vector3 = pets[0].global_position if not pets.is_empty() else Vector3.ZERO
	for i in CATS:
		var a := TAU * i / CATS + randf_range(-0.2, 0.2)
		var from := centre + Vector3(cos(a), 0, sin(a)) * randf_range(16.0, 20.0)
		var c := Node3D.new()
		if scene:
			var m: Node3D = scene.instantiate()
			m.scale = Vector3.ONE * randf_range(0.8, 1.0)
			Anime.toonify(m)
			c.add_child(m)
			var ap := _find_anim(m)
			if ap and ap.has_animation("run"):
				ap.get_animation("run").loop_mode = Animation.LOOP_LINEAR
				ap.play("run")
		add_child(c)
		c.global_position = from
		c.visible = false
		var target = pets[i % pets.size()] if not pets.is_empty() else null
		cats.append({"node": c, "phase": "wait", "target": target, "from": from, "delay": 1.6 + i * 0.18,
			"spin": randf_range(0, TAU), "speed": randf_range(7.0, 9.0)})
	if main.narrator:
		main.narrator.said.erase("heist")
		main.narrator.beat("heist")
	return self


func _process(dt: float) -> void:
	t += dt
	if main.env:                                                     # the fog: in, hold, out
		var k := smoothstep(0.0, 1.5, t) * (1.0 - smoothstep(9.0, 11.0, t))
		main.env.fog_density = lerpf(fog0, FOG, k)
	for c in cats:
		var n = c.node
		if not is_instance_valid(n):
			continue
		match c.phase:
			"wait":
				if t > c.delay:
					c.phase = "in"; n.visible = true
			"in":                                                    # out of the fog at a sprint
				var tgt: Vector3 = c.target.global_position if c.target and is_instance_valid(c.target) else Vector3.ZERO
				var to: Vector3 = tgt - n.global_position; to.y = 0
				if to.length() < 1.3:
					c.phase = "mob"; c["until"] = t + 1.6
				else:
					n.global_position += to.normalized() * c.speed * dt
					n.rotation.y = atan2(to.x, to.z)
			"mob":                                                   # a scrum round you, grabbing
				var tgt2: Vector3 = c.target.global_position if c.target and is_instance_valid(c.target) else n.global_position
				c.spin += dt * 9.0
				n.global_position = tgt2 + Vector3(cos(c.spin), 0, sin(c.spin)) * 1.1
				n.rotation.y = c.spin + PI * 0.5
				if not robbed:
					_rob()
				if t > c.until:
					c.phase = "out"
					var away: Vector3 = n.global_position - tgt2; away.y = 0
					c["dir"] = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
			"out":                                                   # and off into the fog
				n.global_position += (c.dir as Vector3) * c.speed * 1.3 * dt
				n.rotation.y = atan2(c.dir.x, c.dir.z)
				if n.global_position.distance_to(c.from) < 3.0 or n.global_position.distance_to(c.target.global_position if c.target and is_instance_valid(c.target) else Vector3.ZERO) > 18.0:
					vanished += 1
					n.queue_free()                                   # gone (into the fog, never seen again)
	if t > 11.5 and vanished >= cats.size():
		if main.env:
			main.env.fog_density = fog0
		done.emit()
		queue_free()


## Everything, gone: the gold, the honey, the map. The save starts again from nothing.
func _rob() -> void:
	robbed = true
	var g = get_node_or_null("/root/Game")
	if g:
		g.honey = 0
		g.honey_changed.emit(g.honey, g.honey_total)
		g.add_gold(-g.gold)
	for p in main.all_pets():
		Anime.emote(p, "shock", 1.6)
		if p.speech:
			p.speech.say(["HEY!", "My stuff!", "Not the honey!"][randi() % 3])
	if main.story:
		main.story.reset()
	SaveGame.wipe()
	main.react(main.stiffles, "MY HONEY?!", Color(0.6, 0.3, 0.9), true)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("whoosh", main.stiffles.global_position, 0.0, 0.8)


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null
