extends Node3D
## Who lives on the honey bog: a lot of Ralphs. Everybody down here breathes what comes out of the bee cave, so nobody's in a hurry.
## They sit on the edges of the boardwalks with their feet over, float about on their backs (frogs are their own boats; some are tied up by the
## toe), swim home, lie in hammocks, mind the shops, fish for something in honey, laugh at nothing and give you the finger while they do it.
## And now and then one of them laughs till they go over backwards into the lake.
##
##   on(folk, bog)      folk.gd does this. They're made a few at a time, and they rest while there's nobody down here to see them.
##   bless(at)          the cave's sneezed (bog_sneeze.gd): they've got manners, and they get wet.
##
## The six whose names everybody knows (Old Croaker, Lily...) walk about in folk.gd, because in a game over the network the host moves those.
## These here are only for show: every machine has its own, nobody bumps into them, and nothing in the story needs them.
##
## A frog's day is a list of [what, seconds, where, which way]: round and round. What: "perch" "loll" "sling" "strum" "fish" "stand" "sell" (they
## stay there), "float", "swim", "climb", "hop", "leap" (out of the honey, straight up onto something), "topple" (over backwards, into it).

const LOCAL := preload("res://scripts/mountain_locals.gd")
const POSES := preload("res://scripts/visual/ralph_poses.gd")
const LAND := preload("res://scripts/world/bog_land.gd")
const TOWN := preload("res://scripts/world/bog_town.gd")
const LIQUID := preload("res://scripts/liquid/liquid.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const HUT := preload("res://scripts/buildings/frog_hut.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const TOP := LAND.HONEY
const MID := Vector2(-180.0, -84.0)
const NEAR := 62.0                                 # somebody this close to the middle, and they're awake
const LINES := [
	"Ribbit. Why's that funny? That's so funny.", "I'm not stuck. I'm committed.", "The lake's breathing, man. No, wait. That's me.", "Don't get up. I can't.", "I had a point. It floated off.",
	"Shh. The pagoda's looking at us.", "Is it Tuesday? It feels like Tuesday down here.", "I came here to buy milk. That was in spring.", "You've got very nice hooves. Anybody ever tell you that?", "I can hear my toes.",
	"Come on in. It's not wet. It's worse.", "Who's a frog? You're a frog. We're all a bit frog.", "I'd wave, but look where my arm is.", "That's not smoke. That's weather.", "*giggles* ...Sorry. What?", "I counted all the stars last night. It was a lamp."]
const FISHING := ["Nothing's biting. It's honey.", "Caught a boot yesterday. Lovely boot.", "Shh. You'll wake the bait.", "Been here since lunch. Not sure which one."]
const BLESSINGS := ["BLESS YOU!", "BLESS YOU, CAVE!", "Eww. AGAIN!", "Cover your mouth!", "Heh. Heh heh. Gross."]
const SPLASHED := ["Worth it.", "Again! Again!", "Oh no. I'm home.", "Who put a lake there?", "*glub* Hah!"]

var folk
var bog: Node3D
var frogs: Array = []
var awake := true
var _to_make: Array = []
var _waiting_home_detail:=false
var _look := 0.0
var _hee := 4.0
var _quiet := 0.0                                  # nobody's rude till then: one at a time
var _dice := RandomNumberGenerator.new()


static func on(folk_, bog_: Node3D) -> Node3D: var me = new(); me.name = "BogFrogs"; me.folk = folk_; me.bog = bog_; bog_.add_child(me); return me


func _ready() -> void:
	add_to_group(&"bog_frog"); _dice.seed = 77
	_waiting_home_detail=bog.has_method("home_detail_pending") and bog.home_detail_pending()
	if not _waiting_home_detail:_to_make = _who()


# ---------------------------------------------------------------------------------------------- one of them

class Frog extends LOCAL.Resident:
	const GIGGLES := ["ralph_giggle_01", "ralph_giggle_02", "ralph_giggle_03", "ralph_giggle_04"]
	const STAYS := ["perch", "loll", "sling", "strum", "fish", "stand", "sell", "tend"]
	var bog
	var day := []                                  # (nothing: they walk about, like anybody)
	var step := 0
	var detour := []                               # what's come up instead
	var t := 0.0
	var began := Vector3.ZERO
	var push := Vector3.ZERO                       # floating: which way they've been shoved
	var off := Vector3.ZERO                        # and how far that's got them
	var next_rude := 0.0
	var look_at_: Node3D
	var look_until := 0.0
	var goods := ""
	var smokes := true
	var fell := 0                                  # times they've been in (tests)
	var tie: Node3D                                # the rope on their toe
	var tied_to := Vector3.ZERO
	var toe := -1
	var rocks: Node3D                              # the rocking chair they're in
	var bones: Skeleton3D
	var _scan := 0.0
	var _splashed := false
	var _kicked := false

	func now() -> Array: return detour[0] if not detour.is_empty() else day[step]
	func doing() -> String: return "" if day.is_empty() else now()[0]

	func _physics_process(dt: float) -> void:
		if stream_visual and not has_visual():
			clock+=dt
			if is_instance_valid(tie):tie.visible=false
			return
		if is_instance_valid(tie):tie.visible=true
		if day.is_empty(): super(dt); _notice(dt); return
		clock += dt; t += dt; var s: Array = now(); var to: Vector3 = s[2]; var before := global_position; velocity = Vector3.ZERO; state = "idle"
		match s[0]:
			"float":
				push = push.lerp(Vector3.ZERO, minf(1.0, dt * 0.9)); off += push * dt; off = off.lerp(Vector3.ZERO, minf(1.0, dt * 0.05)); var big := 0.12 if tie else 0.35
				if off.length() > 2.2: off = off.normalized() * 2.2
				var ease_in := minf(1.0, t * 0.6); var a := clock * 0.11 + phase * 0.0; global_position = began.lerp(to + off + Vector3(cos(a), 0, sin(a * 1.3)) * big, ease_in * ease_in * (3.0 - 2.0 * ease_in)); global_position.y = to.y + 0.012 * sin(clock * 1.3)
				facing = (float(s[3]) + 0.12 * sin(clock * 0.31)) if s.size() > 3 else facing + dt * 0.045
				if clock > extra.get("next_ring", 0.0): extra["next_ring"] = clock + randf_range(2.6, 4.4); LIQUID.ring(global_position, 0.022)
			"swim":
				var way := to - global_position; way.y = 0.0; var kick := 0.5 + 0.5 * sin(t * TAU / 1.1); global_position += way.limit_length(dt * (0.55 + 1.25 * kick)); global_position.y = move_toward(global_position.y, to.y, dt * 0.6)
				if way.length() > 0.05: facing = lerp_angle(facing, atan2(way.x, way.z), minf(1.0, dt * 3.0))
				if kick > 0.9 and not _kicked: _kicked = true; LIQUID.ring(global_position - Vector3(sin(facing), 0, cos(facing)) * 0.4, 0.045)
				elif kick < 0.4: _kicked = false
				if way.length() < 0.08: _next(); return
			"climb", "hop", "leap", "bound":
				var long: float = {"climb": 0.9, "hop": 0.46, "leap": 0.75, "bound": 0.72}[s[0]]; var k := clampf((t - (0.12 if s[0] in ["hop", "bound"] else 0.0)) / long, 0.0, 1.0); var up: float = {"climb": 0.0, "hop": 0.34, "leap": 1.0, "bound": 1.15}[s[0]]
				global_position = began.lerp(to, k); global_position.y = lerpf(began.y, to.y, smoothstep(0.0, 0.8, k) if s[0] == "leap" else k) + up * 4.0 * k * (1.0 - k); var way := to - began
				if s[0] == "leap" and s.size() > 3: facing = lerp_angle(facing, s[3], k)
				elif Vector2(way.x, way.z).length() > 0.1: facing = lerp_angle(facing, atan2(way.x, way.z), minf(1.0, dt * 10.0))
				if k >= 1.0: squash = -0.2; _next(); return
			"topple":
				var k := clampf((t - 0.42) / 0.62, 0.0, 1.0); var fall_ := (began.y - to.y) * k * k; global_position = began.lerp(to, k); global_position.y = began.y - fall_ + 0.25 * sin(PI * k) * (1.0 - k)
				if k >= 0.9 and not _splashed: _splashed = true; fell += 1; LIQUID.splash(Vector3(global_position.x, to.y, global_position.z), 0.85, "honey"); _laugh(3.0)
			_:
				global_position = to if rocks == null else rocks.seat()
				if s.size() > 4: global_position.y = s[4].top()
				var want: float = s[3] if s.size() > 3 else facing
				if clock < look_until and is_instance_valid(look_at_): var d := look_at_.global_position - to; want += clampf(angle_difference(want, atan2(d.x, d.z)), -0.7, 0.7) if s[0] != "stand" and s[0] != "sell" and s[0] != "tend" else angle_difference(want, atan2(d.x, d.z))
				facing = lerp_angle(facing, want, minf(1.0, dt * 4.0))
				if s[0] == "sell": _serve(goods)
		if s[0] in ["float", "topple"] or s[0] in STAYS: if t > float(s[1]) and (day.size() > 1 or not detour.is_empty()): _next(); return
		_animate(dt); _notice(dt)
		if rocks: model_root.rotation.x += rocks.lean()
		if tie and not has_meta("inverted_drifter"): _tied()

	func _next() -> void:
		var was: String = now()[0]
		if not detour.is_empty(): detour.pop_front()
		else: step = (step + 1) % day.size()
		t = 0.0; began = global_position; _splashed = false; push = Vector3.ZERO; off = Vector3.ZERO; act_until = 0.0 if was != "topple" else act_until; var is_: String = now()[0]
		if is_ == "leap": LIQUID.splash(began, 0.4, "honey"); LIQUID.smeared(self, 5.0)
		elif is_ == "climb": LIQUID.smeared(self, 6.0); _sound("honey_squelch", -14.0)
		elif is_ == "topple": hold("topple", 1.1)

	## What the model's doing for each of those.
	func _drive_anim(flat: float, dt: float) -> void:
		if day.is_empty(): super(flat, dt); return
		if anim == null or clock < act_until: return
		var s: String = now()[0]; var want: String = {"stand": "idle", "sell": "idle", "tend": "idle", "hop": "air", "leap": "air", "bound": "air"}.get(s, s)
		if s in ["hop", "bound"] and t < 0.12: want = "crouch"
		if want != cur_anim or not anim.is_playing(): anim.play(want, 0.12 if s in ["hop", "leap", "bound", "topple"] else 0.3); anim.speed_scale = 1.0; cur_anim = want

	func _pose_of() -> String: var s := doing(); return "loll" if s == "strum" else "perch" if s == "fish" else s
	func play_act() -> void:
		if anim and anim.has_animation(_pose_of() + "_flip"): hold(_pose_of() + "_flip", 2.2)
		else: super()
	func hold(move: String, secs: float) -> void: super(_pose_of() + "_laugh" if move == "laugh" and anim and anim.has_animation(_pose_of() + "_laugh") else move, secs)

	func _sound(name_: String, db := -7.0) -> void: Sfx.play_stream(load("res://assets/audio/bog/%s.ogg" % name_), global_position + Vector3.UP * 0.5 * height, db, voice_pitch * randf_range(0.94, 1.06), "Voice", 34.0, 4.0)

	## A fit of the giggles. Sometimes it turns into coughing.
	func _laugh(secs := 2.2) -> void:
		if doing() in ["swim", "climb", "hop", "leap", "bound"]: return
		hold("laugh", secs); extra["laugh_until"] = clock + secs * 0.8; _sound(GIGGLES.pick_random())
		if randf() < 0.22: get_tree().create_timer(1.3, false).timeout.connect(func(): if is_instance_valid(self): _sound(["ralph_cough_01", "ralph_wheeze_01"].pick_random(), -9.0))

	## The finger. With a chuckle.
	func rude(who: Node3D) -> void:
		extra["flips"] = extra.get("flips", 0) + 1; next_rude = clock + randf_range(26.0, 50.0); look_at_ = who; look_until = clock + 3.4; play_act(); _sound(GIGGLES.pick_random(), -5.0)
		var nm: String = who.get("char_name") if who.get("char_name") else "pal"
		if randf() < 0.4 and not speech.speaking(): say(Folk.pick(Folk.RALPH_FLIP).replace("{who}", nm))
		if randf() < 0.3 and folk: folk.flipped(who)
		get_tree().create_timer(2.2, false).timeout.connect(func(): if is_instance_valid(self) and randf() < 0.7: _laugh(1.8))

	## Who's about, and what they're up to.
	func _notice(dt: float) -> void:
		_scan -= dt
		if has_meta("inverted_drifter") and doing() == "float":
			# Save the puff for the part of the roll where the tip is clear.
			var lap := floori(clock / 13.)
			var beat := fposmod(clock, 13.)
			if beat >= 3. and beat < 7. and extra.get("inverted_puff", -1) != lap \
					and smokes and not (speech and speech.voice.playing) and bog.somebody(global_position, 26.):
				extra["inverted_puff"] = lap
				extra["next_puff"] = clock
				_smoking()
		elif smokes and bog.somebody(global_position, 26.0) and not doing() in ["swim", "climb", "hop", "leap", "bound", "topple"] and clock > extra.get("next_puff", 0.0): _smoking(); extra["next_puff"] = clock + randf_range(6.0, 13.0)
		if _scan > 0.0: return
		_scan = 0.12
		if not day.is_empty():
			extra["at_stop"] = doing() in STAYS or doing() == "float"
			if doing() != "sell": _local_conversation()
		var p := _nearest_pet(7.5) as Pet
		if p == null or absf(p.global_position.y - global_position.y) > 3.0: return
		var gap := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length(); var fast := Vector2(p.velocity.x, p.velocity.z).length()
		if not day.is_empty() and gap < 1.15 + 0.25 * height and (fast > 6.0 or p.butt > 0.0 or p.charging > 0.0) and clock > extra.get("next_hit", 0.0): extra["next_hit"] = clock + 1.0; get_hit(p.facing, 1.4 if p.charging > 0.0 else 0.8, p); return
		if doing() == "float" and gap < 1.3: push += Vector3(global_position.x - p.global_position.x, 0, global_position.z - p.global_position.z).normalized() * 0.5
		if bog.may_be_rude(self) and gap < 6.5 and (day.is_empty() or doing() in STAYS or doing() == "float") and not speech.speaking():
			bog.was_rude()
			if day.is_empty(): next_rude = clock + randf_range(30.0, 60.0); flip(p)
			else: rude(p)

	## Bumped, butted, charged at: into the honey with them, if there's any about.
	func get_hit(dir: Vector3, force: float, by: Node3D = null) -> void:
		if day.is_empty(): super(dir, force, by); return
		var s: Array = now(); dir.y = 0.0; dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
		if s[0] in ["topple", "climb", "hop", "leap", "swim"]: return
		hits += 1; _yelp(force)
		if s[0] == "float": push += dir * 3.4 * force; LIQUID.splash(global_position, 0.3 * force, "honey"); hold("laugh", 2.0); _sound(GIGGLES.pick_random(), -5.0); return
		Sfx.play("punch", global_position + Vector3.UP * height * 0.6, -6.0 + force * 4.0, 1.0, 0.2 * force)
		var wet: Variant = _wet(s[2], dir)
		if wet == null or s[0] in ["sling", "sell", "tend"]:
			squash = -0.25; flinch = 0.6; play_act()
			if by: look_at_ = by; look_until = clock + 3.0
			return
		facing = atan2(-dir.x, -dir.z); detour = [["topple", 1.1, wet], ["float", randf_range(4.0, 7.0), wet], ["leap", 0.0, s[2], s[3] if s.size() > 3 else facing]]; t = 0.0; began = global_position; _splashed = false; hold("topple", 1.1)
		if randf() < 0.6: say(Folk.pick(Folk.OUCH_SMALL))
		get_tree().create_timer(2.6, false).timeout.connect(func(): if is_instance_valid(self) and not speech.speaking(): say(bog.SPLASHED.pick_random()))

	## The nearest honey that way, if it's close enough to fall in.
	func _wet(at: Vector3, dir: Vector3) -> Variant:
		if at.y > bog.TOP + 1.8: return null
		for turn in [0.0, 0.5, -0.5, 1.0, -1.0]:
			for far in [1.5, 2.1]: var q: Vector3 = at + dir.rotated(Vector3.UP, turn) * far; if bog.deep(q) > 0.35: return Vector3(q.x, bog.TOP, q.z)
		return null

	func _tied() -> void:
		if not is_instance_valid(tie) or not is_instance_valid(bones) or toe<0:return
		var end := bones.global_transform * bones.get_bone_global_pose(toe).origin; var way := end - tied_to
		if way.length() > 0.1: var b := Basis.looking_at(-way.normalized()) * Basis.from_scale(Vector3(1, 1, way.length() / 2.6)); tie.global_transform = Transform3D(b, tied_to - b.y * 3.0)


# ---------------------------------------------------------------------------------------------- who, and where

## Everybody: [name, how tall, how low they talk, their day, what else]. The first ones are the ones a phone gets.
func _who() -> Array:
	var out := []; var made: Dictionary = bog.made
	# On the edge of the boardwalk you come in by: two of them, side by side, and it's all very funny.
	var a := edge("EastWalk", Vector2(-161.0, -100.2), -0.46); var b := edge("EastWalk", Vector2(-161.0, -100.2), 0.46); out.append(["Chuckles", 0.88, 1.05, [["perch", 0.0, a[0], a[1]]], {}]); out.append(["Hiccup", 0.76, 1.22, [["perch", 0.0, b[0], b[1]]], {}])
	# Laughs till they go over. Off the pagoda's dock, and off the village's.
	out.append(["Whoopsie", 0.95, 0.96, flopper("PagodaDock", 9.0), {}])
	var shop := spot("HoneyPotExchange", "counter"); out.append(["Mr. Sticky Fingers", 1.0, 0.92, [["sell", 0.0, shop, toward(shop, spot("HoneyPotExchange", "customer"))]], {"goods": "market_rice_cake", "says": ["All honey pots are full. The empty ones are also full of expectations.", "Please pay before sticking your tongue to the merchandise."]}])
	out.append(["Moored Ralph", 1.02, 0.88, [["float", 0.0, Vector3(-184.6, TOP, -118.0), 0.35]], {"inverted": true, "tied": Vector3(-184.45, TOP + 0.5, -115.15)}])
	out.append(["Lap Ralph", 0.9, 1.0, swimmer([Vector2(-170.6, -87.9), Vector2(-162.4, -85.6), Vector2(-161.7, -81.4), Vector2(-166.6, -85.2)]), {}])
	var h := hammock("LazyHut"); out.append(["Sleepy Ralph", 0.96, 0.85, [["sling", 0.0, h[0], h[1]]], {"says": ["Five more minutes. ...Years.", "I'm on my break. It started in March.", "Zzz... ribbit... zzz..."]}])
	var f := edge("SouthWalk", Vector2(-187.0, -82.6)); out.append(["Fishing Ralph", 1.05, 0.82, [["fish", 0.0, f[0], f[1]]], {"rod": true, "says": FISHING}])
	var l := bean("GigglePavilionLounge", "seat_0"); out.append(["Beanbag Ralph", 0.9, 1.1, [["loll", 0.0, l[0], l[1]]], {}])
	if FINE.lite:
		out.append(_tea_keeper()) # existing retailer also needed on lite/mobile
		return out
	out.append(["Oopsie", 0.84, 1.12, flopper("VillageDock", 14.0), {}])
	l = bean("GigglePavilionLounge", "seat_1"); out.append(["Other Beanbag Ralph", 1.04, 0.9, [["loll", 0.0, l[0], l[1]]], {}])
	l = bean("CroakingHall", "seat", true); out.append(["Banjo Ralph", 0.98, 0.9, [["strum", 0.0, l[0], l[1]]], {"lute": true, "says": ["This one's called 'Where Are My Legs'.", "I only know the one song. It's a long one.", "Requests? No."]}])
	l = bean("MudbankHut", "seat", true); out.append(["Croak the Cobbler", 0.92, 1.05, [["loll", 0.0, l[0], l[1]]], {"goods": "market_bells", "says": ["Don't lick the glue. It's honey. Actually... no, don't.", "I sell bells to warn people that your boots are squeaking."]}])
	l = bean("LilyPagodaLounge", "seat_1"); out.append(["Pagoda Ralph", 0.86, 1.15, [["loll", 0.0, l[0], l[1]]], {}])
	l = bean("MirrorPavilionLounge", "seat_2"); out.append(["Mirror Ralph", 1.0, 0.95, [["loll", 0.0, l[0], l[1]]], {}])
	for q in [["LonelyHut", "Granny Croak", 0.84, 1.24, ["In my day the honey came up to HERE.", "This chair's older than you. So's the smoke.", "Rock, rock, rock. That's my cardio.", "Get off my lily pads. ...No, stay. It's quiet."]]]:
		var c: Node3D = made[q[0] + "Rocker"]; out.append([q[1], q[2], q[3], [["loll", 0.0, c.seat(), c.global_rotation.y]], {"rocks": c, "says": q[4]}])
	h = hammock("MudbankHut"); out.append(["Hammock Ralph", 0.9, 1.0, [["sling", 0.0, h[0], h[1]]], {}])
	a = edge("CaveWalk", Vector2(-183.6, -122.4)); out.append(["Cave Ralph", 0.94, 0.98, [["perch", 0.0, a[0], a[1]]], {"says": ["It's going to sneeze. I can feel it in my knees.", "Best seat in the house. Stickiest, too."]}])
	a = edge("WestWalk", Vector2(-193.0, -81.8)); out.append(["West Ralph", 0.82, 1.18, [["perch", 0.0, a[0], a[1]]], {}])
	out.append(["Basin Ralph", 1.0, 0.92, swimmer([Vector2(-189.2, -84.6), Vector2(-192.2, -94.8), Vector2(-191.8, -98.2), Vector2(-190.6, -80.6)]), {}])
	out.append(["Drifting Ralph", 0.88, 1.08, [["float", 0.0, Vector3(-172.4, TOP, -104.6)]], {"inverted": true}]); out.append(["Afternoon Ralph", 1.06, 0.84, [["float", 0.0, Vector3(-184.4, TOP, -108.6)]], {}])
	var pads: Array = bog.pads.big; var isle := Vector3(-167.0, LAND.ground_y(-167.0, -79.6), -79.6); var trip := [["stand", 7.0, isle, 1.4]]
	for i in [1, 0, 1]: var at: Vector3 = pads[i].home; trip.append(["bound", 0.0, at]); trip.append(["stand", 1.1 if i == 1 else 4.4, at, 1.4 if i == 1 else -1.6, pads[i]])
	trip.append(["bound", 0.0, isle]); out.append(["Hopping Ralph", 0.86, 1.15, trip, {"says": ["Don't stand still. It EATS you.", "Hop, hop, hop... what was I doing?", "The big ones hold you. For a bit. Heh."]}])
	out.append(_tea_keeper())
	var works: Node3D = made.RollingWorks; var inn := spot("RollingWorks", "in"); var side := works.global_basis.x
	out.append(["Madame Croak", 1.2, 0.8, [["stand", 9.0, inn + side * 0.9, works.rotation.y + 2.4], ["stand", 7.0, inn + side * 0.9, works.rotation.y]], {"says": ["One for the customer, two for me. That's exactly how scales work, dear.", "No licking the scale! It already needs a bath."]}])
	out.append(["Wax Auditor Ribbert", 0.80, 1.13, [["stand", 8.0, inn - side * 0.9, works.rotation.y - 2.2], ["stand", 11.0, inn - side * 0.9, works.rotation.y + 0.3]], {"says": ["Certified beeswax. I asked a bee. She stung the paperwork.", "The wax is official. The accounting is... amphibious."]}])
	var step_ := spot("RollingWorks", "steps"); out.append(["Skim the Rat", 0.89, 1.07, [], {"as": "rat", "walk": [inn.lerp(spot("RollingWorks", "door"), 0.4) - side * 0.2, step_], "says": ["I didn't steal any honey. I just reduced the shipment for tax purposes.", "That was a quality-control lick. Completely professional."]}])      # not a frog. Works here anyway
	var lane := []; for q: Vector2 in LAND.LANE: lane.append(Vector3(q.x, LAND.ground_y(q.x, q.y), q.y))
	out.append(["Puddle Inspector", 0.92, 1.05, [], {"walk": lane.slice(1, 4), "says": ["I inspect puddles. This one's not quite sticky enough.", "Do you think frogs can get waterlogged? Asking for my ankles."]}])
	out.append(["Reed Hat Ralphie", 0.86, 1.12, [], {"walk": lane.slice(3, 6), "says": ["My hat is extremely fashionable, according to me.", "The honey tax is a spoonful for every hop."]}])
	return out


func _tea_keeper()->Array:
	var tea := spot("TeaStall", "counter")
	return ["Auntie Ribbit", 0.94, 1.2, [["tend", 0.0, tea, toward(tea, spot("TeaStall", "customer"))]], {"says": ["Honey tea keeps my insides from freezing. The counter up the path supplies it.", "One cup of tea. Three cups of honey. A splash of pond."]}]

func spot(what: String, socket: String) -> Vector3: var n: Node3D = bog.made[what]; return n.global_transform * (n.get_meta("sockets")[socket] as Vector3)
static func toward(from: Vector3, to: Vector3) -> float: return atan2(to.x - from.x, to.z - from.z)
static func deep(at: Vector3) -> float: return TOP - LAND.ground_y(at.x, at.z)      # how much honey there is there


## The edge of a boardwalk on the side of [p], between two posts (and [along] metres off the middle of that), and which way that looks.
static func edge(walk: String, p: Vector2, along_ := 0.0) -> Array:
	var best := INF; var out := []; var line := TOWN.way(walk, 0.25); var long := (line.size() - 1) * 0.25; var gap := long / maxi(1, roundi(long / TOWN.BOARDWALK.POST))
	for i in line.size():
		var from := fposmod(i * 0.25 - gap * 0.5 - along_ + gap * 0.5, gap) - gap * 0.5; if absf(from) > 0.13: continue
		var q := Vector2(line[i].x, line[i].z); var d := q.distance_to(p)
		if d < best:
			var along: Vector3 = line[mini(i + 2, line.size() - 1)] - line[maxi(i - 2, 0)]; var side := Vector2(-along.z, along.x).normalized(); if side.dot(p - q) < 0.0: side = -side
			best = d; out = [line[i] + Vector3(side.x, 0, side.y) * 1.02 + Vector3(0, 0.03, 0), atan2(side.x, side.y)]
	return out


## Something soft to lie back in: facing whoever else is there, or ([out]) out over the porch.
func bean(what: String, socket: String, out := false) -> Array: var at := spot(what, socket); var mid: Vector3 = bog.made[what].global_position; return [at, toward(mid, at) if out else toward(at, mid)]


func hammock(hut: String) -> Array: return [spot(hut, "hammock"), (bog.made[hut] as Node3D).rotation.y - 1.19 + PI * 0.5]


## Stands on a swim dock with their back to the honey, laughing. You can see it coming.
func flopper(dock: String, secs: float) -> Array:
	var d: Node3D = bog.made[dock]; var k: Dictionary = d.get_meta("sockets"); var flop: Vector3 = k.flop; var slip: Vector3 = k.slip; var way := func(x: float, y: float, z: float) -> Vector3: return d.global_transform * Vector3(x, y, z)
	var s := 1.0 if deep(way.call(2.9, 0, flop.z + 0.4)) > deep(way.call(-2.9, 0, flop.z + 0.4)) else -1.0
	var stand: Vector3 = way.call(1.02 * s, flop.y, flop.z + 0.4); var wet: Vector3 = way.call(2.4 * s, 0, flop.z + 0.7); var back := toward(wet, stand); var foot: Vector3 = way.call(0, 0, slip.z + 0.5); var up: Vector3 = way.call(0, flop.y, slip.z - (flop.y - slip.y) * 2.7 - 0.25)
	return [["stand", secs, stand, back], ["topple", 1.1, wet], ["float", 9.0, wet], ["swim", 0.0, way.call(2.3 * s, 0, slip.z + 0.9)], ["swim", 0.0, foot], ["climb", 0.0, up], ["hop", 0.0, up.lerp(stand, 0.5)], ["hop", 0.0, stand]]


## Round the lake, with a rest on their back at every other corner.
static func swimmer(points: Array) -> Array:
	var out := []
	for i in points.size(): var p := Vector3(points[i].x, TOP, points[i].y); out.append(["swim", 0.0, p]); if i % 2 == 0: out.append(["float", 14.0 + 5.0 * i, p])
	return out


# ---------------------------------------------------------------------------------------------- putting them there

func _make(w: Array) -> void:
	var o: Dictionary = w[4]; var walk: Array = o.get("walk", []); var at: Vector3 = w[3][0][2] if not w[3].is_empty() else walk[0]
	var n := Frog.new(); n.bog = self; n.setup({"name": w[0], "role": LOCAL.RESIDENT_ROLE, "model": o.get("as", "ralph"), "height": w[1], "at": at, "voice": o.get("as", "ralph"), "pitch": w[2], "gait": "walk" if o.has("as") else "hop", "roam": 0.0, "speed": 0.95, "vary": true}, folk)
	n.name = String(w[0]).validate_node_name().replace(" ", ""); n.remove_from_group("folk"); n.add_to_group(&"wader"); n.collision_layer = 0
	if o.get("inverted",false):
		n.set_meta("inverted_drifter",true)
	n.on_visual_ready(func(m):
		n.bones=n._find_skeleton(m)
		if not o.has("as"):POSES.apply(n.anim,n.bones)
		if o.get("inverted", false) and n.face_pose:
			n.face_pose.smoke_socket()
		if o.has("tied") and is_instance_valid(n.bones):
			n.toe = n.bones.find_bone("foot.R")
			# The roll is applied after physics, so sample the finished pose.
			if o.get("inverted", false) and not n.bones.skeleton_updated.is_connected(n._tied):
				n.bones.skeleton_updated.connect(n._tied))
	n.lines.assign(o.get("says", _some_lines(hash(w[0])))); n.goods = o.get("goods", ""); n.day = w[3]; n.began = at; n.t = _dice.randf_range(0.0, 6.0) if n.day.size() < 2 else 0.0; n.next_rude = _dice.randf_range(3.0, 12.0); n.extra["next_puff"] = _dice.randf_range(1.0, 9.0)
	if not n.day.is_empty() and n.day[0].size() > 3: n.facing = n.day[0][3]
	for p: Vector3 in walk + walk.slice(1, -1): n.routine.append([p, "view", 2.5])
	if not walk.is_empty(): n.extra["routine_reach"] = 0.35
	if o.has("as"): n.smokes = false; n.next_rude = INF                                 # (that's a frog thing)
	var roll := Node3D.new(); n.model_root.add_child(roll); n.extra["blunt"] = roll      # (it's already in their mouth: this only says there's smoke)
	add_child(n); n.position = at; frogs.append(n)
	n.on_visual_ready(func(model):
		for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			m.visibility_range_end=FINE.reach(105.0)
			if FINE.lite:m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	if o.has("tied"): n.tied_to = o.tied; n.tie = MAKER.own("toe rope", {"style": "frog", "seed": 1, "place": "marsh"}, _draw_rope, 40.0); n.tie.top_level = true; n.add_child(n.tie)
	if o.has("rocks"): n.rocks = o.rocks; o.rocks.sitter = n
	if o.has("rod"): var rod := MAKER.own("honey rod", {"style": "frog", "seed": 1, "place": "marsh"}, _draw_rod, 45.0); rod.scale = Vector3.ONE * w[1]; n.model_root.add_child(rod)
	if o.has("lute"): var j := MAKER.own("frog lute", {"style": "frog", "seed": 1, "place": "marsh"}, _draw_lute, 45.0); j.scale = Vector3.ONE * w[1] * 0.62; j.position = Vector3(0.03, 0.26, 0.24) * w[1]; j.rotation = Vector3(-0.5, 0.0, 1.12); n.model_root.add_child(j); _tune(n)
	_sleep(n, not awake)


func _some_lines(seed_: int) -> Array: return range(4).map(func(k): return LINES[(absi(seed_) + k * 5) % LINES.size()])


func _tune(n: Node3D) -> void: var s: AudioStreamOggVorbis = load("res://assets/audio/bog/bog_banjo_loop.ogg"); s.loop = true; _loop(n, s, -9.0, 5.0, 34.0)
static func _loop(at: Node3D, s: AudioStream, db: float, unit: float, reach: float) -> void: var p := AudioStreamPlayer3D.new(); p.stream = s; p.bus = &"Ambience"; p.volume_db = db; p.unit_size = unit; p.max_distance = reach; p.autoplay = true; at.add_child(p)


## (Drawn three metres up, and hung three metres lower: what's near the ground gets muddy.)
static func _draw_rope(s, _r, _look: Dictionary, _p) -> void:
	s.at = s.at * Transform3D(Basis.IDENTITY, Vector3(0, 3, 0)); s.hang(3.2, 0.0, 0.3); var line := PackedVector3Array(); for i in 13: var t := i / 12.0; line.append(Vector3(0, -0.75 * t * (1.0 - t), t * 2.6))
	s.tube(line, 0.016, "rope", 5); s.unhang(); var coil := PackedVector3Array(); for i in 16: coil.append(Vector3(cos(i * 1.2) * 0.13, (i - 8) * 0.012, sin(i * 1.2) * 0.13))
	s.tube(coil, 0.017, "rope", 5)


## A cane, a string, and a cork. (The model's sat with its seat at the bottom of this, looking along +Z.)
static func _draw_rod(s, _r, _look: Dictionary, _p) -> void:
	var tip := Vector3(0.10, 1.02, 1.95); s.tube(PackedVector3Array([Vector3(-0.02, 0.22, 0.12), Vector3(0.02, 0.52, 0.62), Vector3(0.06, 0.86, 1.32), tip]), PackedFloat32Array([0.022, 0.018, 0.012, 0.006]), "bamboo", 7)
	s.hang(tip.y, 0.0, 0.35); s.tube(PackedVector3Array([tip, tip + Vector3(0.02, -1.0, 0.06), tip + Vector3(0.02, -2.02, 0.03)]), 0.004, "cream", 4); s.turned(PackedVector2Array([Vector2(0, -0.05), Vector2(0.035, -0.02), Vector2(0.045, 0.01), Vector2(0.02, 0.045), Vector2(0.006, 0.09), Vector2(0, 0.09)]), tip + Vector3(0.02, -2.06, 0.03), "red_paint", 9); s.unhang()


static func _draw_lute(s, _r, _look: Dictionary, _p) -> void: s.at = s.at * Transform3D(Basis.IDENTITY, Vector3(0, -0.27, 0)); HUT._lute(s)


# ---------------------------------------------------------------------------------------------- all of them

func _process(dt: float) -> void:
	if _waiting_home_detail:
		if not is_instance_valid(bog) or bog.home_detail_pending():return
		_waiting_home_detail=false;_to_make=_who()
	if not _to_make.is_empty() and Engine.get_process_frames() % 3 == 0: _make(_to_make.pop_front())
	_quiet -= dt; _look -= dt; _hee -= dt
	if _look < 0.0:
		_look = 0.4; var near := false
		for e in _eyes(): if Vector2(e.x, e.z).distance_to(MID) < (NEAR + 8.0 if awake else NEAR) and e.y < 40.0: near = true; break
		if near != awake:
			awake = near
			for n in frogs: _sleep(n, not near)
	if awake and _hee < 0.0:                                                     # somebody down here's always laughing
		_hee = randf_range(2.6, 6.5); var can := frogs.filter(func(n): return somebody(n.global_position, 24.0) and n.clock > n.act_until and not n.speech.speaking())
		if not can.is_empty(): can.pick_random()._laugh(randf_range(1.4, 2.6))
		if randf() < 0.45 and not frogs.is_empty(): frogs.pick_random()._sound("frog_croak_0%d" % randi_range(1, 6), -10.0)


func _eyes() -> Array:
	var out := []; var cam := get_viewport().get_camera_3d(); if cam: out.append(cam.global_position)
	if folk: for p in folk.pets(): if is_instance_valid(p): out.append(p.global_position)
	return out


static func _sleep(n: Node3D, yes: bool) -> void: n.visible = not yes; n.process_mode = Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT


func somebody(at: Vector3, near: float) -> bool: return _eyes().any(func(e): return e.distance_to(at) < near)
func may_be_rude(n) -> bool: return _quiet < 0.0 and n.clock > n.next_rude
func was_rude() -> void: _quiet = randf_range(3.5, 7.0)


## The cave's sneezed: [at] is where it came from. The blast gets to them one after another.
func bless(at: Vector3) -> void:
	if not awake: return
	var said_ := 0
	for n in frogs:
		if n.day.is_empty() or n.doing() in ["sell","tend"]: continue
		var way: Vector3 = n.global_position - at; way.y = 0.0; var far := way.length(); var speaks := said_ < 3 and somebody(n.global_position, 40.0)
		if speaks: said_ += 1
		get_tree().create_timer(0.15 + far / 24.0, false).timeout.connect(func():
			if not is_instance_valid(n): return
			if n.doing() == "float": n.push += way.normalized() * 5.0 / (1.0 + far * 0.05); n._laugh(2.0)
			elif far < 34.0 and n.doing() in ["perch", "stand", "fish"]: n.get_hit(way, 0.6)
			else: n._laugh(2.2))
		if speaks: get_tree().create_timer(1.1 + 0.7 * said_, false).timeout.connect(func(): if is_instance_valid(n): n.say(BLESSINGS[(said_ * 3 + randi() % 2) % BLESSINGS.size()]))
