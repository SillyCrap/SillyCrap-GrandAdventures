extends SceneTree
## The clouds that look like somebody, over Bee-lantis (scripts/world/cloud_show.gd), by themselves and by their own clock:
##   godot --headless --path . --fixed-fps 60 --script res://tests/cloud_show_qa.gd
const FOLK := preload("res://scripts/world/cloud_folk.gd")
const STEP := 1.0 / 30.0
var bad := 0; var city: Node3D; var show: Node3D

func _initialize() -> void: _run.call_deferred()
func ok(good: bool, what: String) -> void:
	if not good: bad += 1
	print(("ok   " if good else "BAD  ") + what)


## So many seconds of it; [each] gets a look in every step.
func go(secs: float, each := Callable()) -> void:
	for k in int(secs / STEP):
		show._process(STEP); if each.is_valid(): each.call()
		if k % 60 == 0: await process_frame


func _run() -> void:
	var world := Node3D.new(); root.add_child(world); current_scene = world; city = load("res://scripts/bee_latis_arrival.gd").new(); city.name = "GrandBeeLatis"; world.add_child(city)
	for k in 3: await physics_frame
	show = city.clouds.show_; show.set_process(false)
	# everybody you can play has got one, on the bones they've got themselves
	var played: Array = load("res://scripts/characters.gd").new().get("ALL") if load("res://scripts/characters.gd").get_script_constant_map().is_empty() else []
	for list in load("res://scripts/characters.gd").get_script_constant_map().values(): if list is Array and list.size() > 5 and list[0] is Dictionary and list[0].has("model"): played = list
	ok(played.size() >= 10, "%d to play" % played.size())
	for c in played: if c.model != "super_slug": ok(FOLK.WHO.has(c.model), "there's a cloud for %s" % c.name)
	for w: String in FOLK.WHO:
		var f: Node3D = FOLK.new().build(w, 7.5, 1 << 19); world.add_child(f); var n: int = f.skins[0].skin.get_bind_count(); var most := 0
		for m: MeshInstance3D in f.skins: for b in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]: most = maxi(most, b)
		ok(f.skins.size() == 2 and most < n and f.anim != null and f.find_children("*", "MeshInstance3D", true, false).size() == 2, "%s: a lump, its wisps, %d bones, and nothing left of the model" % [w, n]); f.free()
	for m: GeometryInstance3D in show.find_children("*", "GeometryInstance3D", true, false): if m.layers != 1 << 19 or m.cast_shadow != 0: ok(false, "%s is seen from outside, or throws a shadow" % m.name)
	# left to themselves
	var seen := {}; var out := [0]
	var look := func() -> void:
		for w in show.all:
			var f: Node3D = show.all[w]; if f.visible and (absf(f.position.x) > 60.0 or f.position.y < 14.0 or f.position.y > 75.0 or f.position.z > 4.0 or f.position.z < -118.0): out[0] += 1; if out[0] < 4: print("     %s at %s" % [w, f.position])
		seen[show.all.ralph.doing] = true
		if show.all.stiffles.apart > 0.99: seen["gone"] = true
		if seen.has("gone") and show.all.stiffles.apart < 0.01 and show.all.larry.apart < 0.01: seen["back"] = true
	await go(29.0, look); ok(show.clash == 1 and seen.has("gone") and seen.has("back"), "they've butted heads (%d), gone up in puffs and come back together" % show.clash)
	ok(["special", "laugh", "topple", "float_laugh", "float_flip", "up"].all(func(m): return seen.has(m)), "the Ralph's had his laugh lying down"); ok(out[0] == 0, "nobody's been through a cliff (%d)" % out[0])
	# somebody bounces
	show.jumped("carl", 9.0); var high := [0.0]; await go(2.0, func() -> void: high[0] = maxf(high[0], show.all.carl.hop)); ok(show.all.carl.visible and high[0] > 3.0, "there's a Carl up there, and he jumps when Carl does: %.1f m" % high[0])
	show.jumped("stiffles", 9.0); high[0] = 0.0; await go(1.0, func() -> void: high[0] = maxf(high[0], show.all.stiffles.hop)); ok(high[0] > 3.0, "so does Stiffles: %.1f m" % high[0])
	await go(12.0, look); ok(not show.all.carl.visible, "and when nobody's bouncing any more he's gone again")
	# the three bells
	for i in 3: city._rung(0.5, null, i)
	ok(show.on < 0.0, "a bee's push doesn't start it"); var who: Node3D = load("res://scripts/pet.gd").new(); who.setup("stiffles", "p1_"); world.add_child(who); who.global_position = city.to_global(Vector3(0, -5.4, -42.6))
	for i in 3: city._rung(0.5, who, i)
	ok(show.on >= 0.0 and city.notes == 7 and city.tune == 0, "three bells, and they're off"); ok(show.row.size() >= 5 and "stiffles" in show.row and "larry" in show.row and "ralph" in show.row, "in it: %s" % [show.row]); var danced := {}
	await go(12.0, func() -> void:
		look.call(); for w in show.row: if show.all[w].hop > 0.5: danced[w] = true)
	ok(danced.size() == show.row.size(), "every one of them's had a jump: %s" % [danced.keys()]); ok(show.row.all(func(w): return show.all[w].apart < 0.01), "and they're all there")
	await go(12.0, look); ok(show.on < 0.0 and city.clouds.danced, "it comes to an end"); await go(6.0, look); ok(show.all.stiffles.visible and show.all.larry.visible and show.all.ralph.visible, "and they're back at what they were doing"); ok(out[0] == 0, "nobody's been through a cliff (%d)" % out[0])
	for i in 3: city._rung(0.5, who, i)
	ok(show.on >= 0.0 and show.dances == 2, "ring them again and they'll do it again")
	print("CLOUD SHOW QA: %s" % ("PASS" if bad == 0 else "%d BAD" % bad)); quit(1 if bad else 0)
