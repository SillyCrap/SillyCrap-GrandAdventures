extends Node3D
## What the clouds that look like somebody get up to over Bee-lantis (each of them: cloud_folk.gd).
##   Stiffles and Larry run at each other, butt heads, go up in puffs, and come back together seeing stars.
##   A Ralph gives you the finger till he falls over laughing, and goes on lying down.
##   A dolphin swims round the bowl, with a loop the loop now and then.
##   Bounce on the big cloud (fun_clouds.gd) and the cloud that looks like YOU jumps when you do; one's made for you if there isn't one.
##   Ring the three great bells and they all dance round the city like a merry-go-round, with the Ralph in the middle of it (perform()).
## Everything's in the city's own metres, and by its own clock.
const FOLK := preload("res://scripts/world/cloud_folk.gd")
const SYNTH := preload("res://scripts/synth.gd")
const HOW := preload("res://scripts/visual/how_fine.gd")
const VOICES := "res://assets/sfx/voices/"
const MEET := Vector3(-31, 25, -66); const ALONG := Vector3(-0.905, 0, 0.424)     # where the two of them meet, and which way they come at it
const FAR := 21.0; const TOUCH := 7.0; const ROUND := 27.0                      # from how far, how far off they still are when their heads meet, and how long it all takes
const FROG := Vector3(25, 34, -72); const FROG_ROUND := 25.0
const SWIM := [Vector3(0, 45, -60), Vector2(37, 39)]                             # the middle of the dolphin's rounds, and how wide
const GUESTS := [Vector3(-10, 30, -32), Vector3(14, 34, -34), Vector3(-8, 44, -100), Vector3(40, 30, -96)]
const STAGE := Vector3(0, 21, -64); const WIDE := 42.0; const ONCE := 46.0        # what they go round, how far from the middle, and how long once round would take
const CALLER := Vector3(0, 46, -80)                                             # and the Ralph, over the palace
const BEAT := 0.46; const BARS := 9
const TUNE := [0, 2, 4, 5, 7, 5, 4, -1, 5, 7, 9, 7, 5, 4, 2, -1]

var all := {}                    # who: cloud_folk
var clock := 0.0; var layer := 1
var on := -1.0                   # the dance: how far into it, or -1
var dances := 0                  # how many there've been
var beat := -1
var row: Array[String] = []      # who's in it, left to right
var calls := {}                  # who's been bounced for: when that was
var clash := 0                   # how many times they've met
var _phase := 0.0; var _did := ""; var _frog := 0.0; var _frog_did := ""; var _swum := 0.4; var _loop := -1.0; var _next_loop := 14.0; var _spots := {}


func build(layer_: int) -> Node3D:
	name = "CloudShow"; layer = layer_
	for w in [["stiffles", 7.5], ["larry", 8.4], ["ralph", 7.5], ["dolphin", 12.0]]: _come(w[0], w[1]); all[w[0]].apart = 0.0; all[w[0]].apart_to = 0.0; all[w[0]]._show()
	all.dolphin.act(["fly"]); return self


func _come(who: String, big: float) -> Node3D:
	if not all.has(who): var f := FOLK.new().build(who, big, layer); add_child(f); all[who] = f
	return all[who]


func _sfx() -> Node: return get_node_or_null("/root/Sfx")
func _say(who: String, voice: String, db := -4.0, pitch := 0.8) -> void:
	var sfx := _sfx(); if sfx and ResourceLoader.exists(voice): sfx.play_stream(load(voice), all[who].global_position, db, pitch, "SFX", 120.0, 26.0)


## A few loose bits of cloud, flying off.
func _puff(at: Vector3, big: float) -> void: if get_parent().has_method("puff"): get_parent().puff(to_global(at), big)


# ------------------------------------------------------------------ whoever's bouncing

## Somebody's come down on the big cloud: [who] is their model's name (characters.gd).
func jumped(who: String, fast: float) -> void:
	if on >= 0.0 or not FOLK.WHO.has(who): return
	var f := _come(who, 7.5)
	if who not in ["stiffles", "larry", "ralph"] and not _spots.has(who): _spots[who] = GUESTS[_spots.size() % GUESTS.size()]
	calls[who] = clock; f.gather(1.6); f.jump(clampf(fast * 0.9, 3.0, 11.0))
	var sfx := _sfx(); if sfx: sfx.play("whoosh", f.global_position, -12.0, 0.7)


func _called(who: String, secs := 4.0) -> bool: return clock - float(calls.get(who, -99.0)) < secs


# ------------------------------------------------------------------ the dance

## All of them, in a row over the palace. [with]: the models of whoever's playing.
func perform(with: Array = []) -> void:
	if on >= 0.0: return
	row = ["stiffles", "larry"]; var most := 4 if HOW.lite else 6                      # (whoever's playing first, and then some they know)
	for w: String in with + ["carl", "casey", "cheeks", "belton"]: if FOLK.WHO.has(w) and w not in row and w != "ralph" and row.size() < most: row.append(w)
	row.insert(row.size() / 2, row.pop_at(1)); row.append("ralph")
	on = 0.0; beat = -1; dances += 1
	for w in row: _come(w, 7.5).burst(2.4)
	for w: String in row: if all[w].apart < 0.5: _puff(all[w].position, 5.0)
	var sfx := _sfx(); if sfx: sfx.play("whoosh", to_global(CALLER), -4.0, 0.6)


## Where the [i]th of them is by now, seen from the middle: which way, from straight over the bridge you came by.
func _round(i: int) -> float: return TAU * (float(i) / (row.size() - 1) + (on - 2.4) / ONCE) + 0.5


func _dance(dt: float) -> void:
	on += dt; var start := 2.4; var long := BARS * 4 * BEAT; var t := on - start; var sfx := _sfx()
	if on < 0.9: for w in row: all[w].put(all[w].position, all[w].rotation.y, dt)
	else:
		for i in row.size():
			var f: Node3D = all[row[i]]; if f.apart_to == 1.0 and on < start: f.gather(1.0); f.hop = 0.0; f.rising = 0.0; f.act(["idle"], true)
			var sway := sin(t * PI / BEAT * 0.5) * (1.0 if t > 0.0 and t < long else 0.0); var a := _round(i); var at := STAGE + Vector3(sin(a), 0, cos(a)) * WIDE; var way := a + PI + 0.5
			if row[i] == "ralph": at = CALLER; way = sin(on * 0.35) * 0.9
			f.put(at, way + sway * 0.16, dt, 0.0, -sway * 0.10)
	if t < 0.0: return
	var now := floori(t / BEAT)
	if now != beat and now < BARS * 4:
		beat = now; var bar := now / 4; var step: int = TUNE[now % TUNE.size()]
		if now == 0: for w in row: all[w].act(["dance", "special", "laugh", "act"], true, 1.15)
		if sfx:
			var from := to_global(CALLER)
			if step >= 0: sfx.play_stream(SYNTH.marimba(SYNTH.note(261.6, step)), all[row[now % row.size()]].global_position, 1.0, 1.0, "SFX", 160.0, 40.0)
			if step >= 0 and bar >= 4: sfx.play_stream(SYNTH.chime(SYNTH.note(523.2, step)), from, -7.0, 1.0, "SFX", 160.0, 40.0)
			if now % 4 in [0, 3]: sfx.play_stream(SYNTH.pluck(SYNTH.note(65.4, [0, 0, 3, 2][bar % 4])), from, 1.0, 1.0, "SFX", 160.0, 40.0)
			if now % 2 == 1: sfx.play_stream(SYNTH.rustle(now % 3), from, -9.0, 1.3, "SFX", 160.0, 40.0)
		# a wave goes along the row; and on the last bar everybody
		if bar == BARS - 1: for w in row: all[w].rising = maxf(all[w].rising, 7.0) if all[w].hop <= 0.0 else all[w].rising
		else: var f: Node3D = all[row[now % row.size()]]; if f.hop <= 0.0: f.rising = 9.0
		if now % 8 == 6 and _loop < 0.0: _loop = 0.0
	if t >= long and beat < 1000:                                        # and there they go: all but one
		beat = 1000
		for w in row: if w != "ralph": all[w].burst(2.2); _puff(all[w].position, 6.0)
		all.ralph.act(["special"], true, 0.8)
		if sfx: sfx.play_stream(SYNTH.chime(SYNTH.note(523.2, 10)), to_global(CALLER), 0.0, 1.0, "SFX", 160.0, 40.0); sfx.play("boom", to_global(CALLER), -12.0, 1.5)
		get_parent().finale() if get_parent().has_method("finale") else null
	if t >= long + 1.6 and beat == 1000: beat = 1001; all.ralph.act(["laugh"], true, 1.2); _say("ralph", "res://assets/audio/bog/ralph_giggle_02.ogg", 4.0, 0.72)
	if t >= long + 3.4 and beat == 1001: beat = 1002; all.ralph.burst(2.4); _puff(all.ralph.position, 6.0); if sfx: sfx.play("pop", to_global(CALLER), -2.0, 0.6)
	if t >= long + 4.6: on = -1.0; _phase = 11.0; _did = ""; _frog = 0.0; _frog_did = ""; calls.clear()


# ------------------------------------------------------------------ and what they do when nobody's asking

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	dt = minf(dt, 0.1); clock += dt; _dolphin(dt)
	if on >= 0.0: _dance(dt)
	else: _butting(dt); _lounging(dt)
	for w: String in all:
		if w in ["stiffles", "larry", "ralph", "dolphin"] or (on >= 0.0 and w in row): continue
		var f: Node3D = all[w]; if not _spots.has(w): _spots[w] = GUESTS[_spots.size() % GUESTS.size()]
		if not _called(w, 7.0) and f.apart_to == 0.0 and f.hop <= 0.0: f.burst(0.9)
		if f.visible or f.apart_to == 0.0: var at: Vector3 = _spots[w]; f.put(at + Vector3(0, sin(clock * 0.5), 0), atan2(-42.0 - at.x, -58.0 - at.z), dt)


func _once(what: String) -> bool:
	if _did == what: return false
	_did = what; return true


func _butting(dt: float) -> void:
	var s: Node3D = all.stiffles; var l: Node3D = all.larry
	if _called("stiffles") or _called("larry"):                          # they wait for you
		if _phase > 5.0 and _phase < 14.5: _phase = 14.5; s.gather(1.6); l.gather(1.6)
	else: _phase += dt
	if _phase >= ROUND: _phase -= ROUND; _did = ""
	var t := _phase; var far := FAR; var out := 0.0; var bob := sin(clock * 0.6) * 0.5                       # out: 0 they look at each other, 1 away
	if t < 3.6:
		if _once("stare"): s.act(["rear", "idle"], true, 0.8); l.act(["spit", "idle"], true, 0.7)
		if t > 2.4 and _once("paw"): s.act(["scratch", "brace"]); l.act(["brace", "crouch"])
	elif t < 5.8:
		if _once("run"): s.act(["run"], true, 0.85, 0.2); l.act(["run"], true, 0.85, 0.2); _say("stiffles", VOICES + "goat_1.wav")
		var u := (t - 3.6) / 2.2; far = lerpf(FAR, TOUCH, u * u * (1.6 - 0.6 * u)); if t > 5.35 and _once("butt"): s.act(["headbutt"], false, 1.0, 0.12); l.act(["headbutt"], false, 1.0, 0.12)
	elif t < 9.2:
		far = TOUCH
		if _once("bang"):
			clash += 1; s.burst(2.6); l.burst(2.6); _puff(MEET, 7.0); _puff(MEET + Vector3.UP * 3.0, 5.0); var sfx := _sfx(); if sfx: sfx.play("boom", to_global(MEET), -9.0, 1.25); sfx.play("whoosh", to_global(MEET), -3.0, 0.55); sfx.play_stream(SYNTH.marimba(98.0), to_global(MEET), 0.0, 1.0, "SFX", 140.0, 30.0)
	elif t < 14.5:
		far = TOUCH + 4.0; if _once("back"): s.act(["dizzy"], true, 0.8); l.act(["dizzy"], true, 0.7); s.gather(0.42); l.gather(0.36)
	elif t < 19.0:
		far = TOUCH + 4.0; if _once("laugh"): s.act(["laugh", "happy"]); l.act(["laugh", "happy"])
	elif t < ROUND - 1.4:
		var u := smoothstep(19.0, ROUND - 1.6, t); far = lerpf(TOUCH + 4.0, FAR, u); out = smoothstep(19.0, 20.4, t) if t < ROUND - 3.0 else 1.0; if _once("walk"): s.act(["walk"], true, 0.7); l.act(["walk"], true, 0.7)
	else: out = 1.0 - smoothstep(ROUND - 1.4, ROUND - 0.1, t)
	var way := atan2(ALONG.x, ALONG.z)
	s.put(MEET + ALONG * far + Vector3.UP * bob, way + PI + PI * out, dt); l.put(MEET - ALONG * far - Vector3.UP * bob, way - PI * out, dt)


func _lounging(dt: float) -> void:
	var f: Node3D = all.ralph; if not _called("ralph", 3.0): _frog += dt
	if _frog >= FROG_ROUND: _frog -= FROG_ROUND
	var t := _frog; var what := "finger" if t < 6.5 else "laugh" if t < 9.0 else "over" if t < 10.1 else "float_laugh" if t < 15.5 else "float_flip" if t < 17.9 else "float_laugh " if t < 21.0 else "up" if t < 22.1 else "finger"
	if f.apart_to == 1.0: f.gather(0.6)
	if what != _frog_did:
		_frog_did = what
		match what:
			"finger": f.act(["special", "idle"], true, 0.8)
			"laugh": f.act(["laugh"], true, 1.1); _say("ralph", "res://assets/audio/bog/ralph_giggle_01.ogg", 0.0, 0.75)
			"over": f.act(["topple"], false, 1.0, 0.2)
			"up": f.anim.play(&"topple", 0.3, -1.0, true); f.doing = "up"; _puff(f.position + Vector3.DOWN * 5.0, 3.0)
			"float_flip": f.act(["float_flip"], false)
			_: f.act(["float_laugh"]); _puff(f.position + Vector3.DOWN * 5.0, 4.0)
	var at := FROG + Vector3(sin(clock * 0.09) * 3.0, sin(clock * 0.4) * 0.8, cos(clock * 0.07) * 2.0); f.put(at, atan2(-2.0 - at.x, -30.0 - at.z) + 0.1 * sin(clock * 0.3), dt, 0.85 * smoothstep(9.0, 10.4, t) * (1.0 - smoothstep(20.6, 22.0, t)))      # (tipped your way when he's on his back)


func _dolphin(dt: float) -> void:
	var f: Node3D = all.dolphin; var mid: Vector3 = SWIM[0]; var wide: Vector2 = SWIM[1]; _swum += dt * 6.5 / 38.0; _next_loop -= dt
	if _next_loop <= 0.0: _next_loop = 34.0; if _loop < 0.0: _loop = 0.0
	var road := func(a: float) -> Vector3: return mid + Vector3(cos(a) * wide.x, 4.0 * sin(a * 2.0), sin(a) * wide.y)
	var at: Vector3 = road.call(_swum); var ahead: Vector3 = (road.call(_swum + 0.02) - at).normalized(); var nose := -asin(ahead.y); var over := 0.0
	if _loop >= 0.0:
		_loop += dt / 5.5; if _loop >= 1.0: _loop = -1.0
		else: var e := _loop * _loop * (3.0 - 2.0 * _loop) * TAU; at += Vector3(ahead.x, 0, ahead.z).normalized() * sin(e) * 9.0 + Vector3.UP * (1.0 - cos(e)) * 8.0; over = e
	f.put(at, atan2(ahead.x, ahead.z), dt, nose - over, -0.22 if over == 0.0 else 0.0)
