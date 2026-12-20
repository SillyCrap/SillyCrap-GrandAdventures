extends Node
class_name Narrator
## The big storybook voice. It narrates what's going on (arriving somewhere new, a puzzle solved, a fall, a
## bonk, someone joining or leaving), and the characters answer back in speech bubbles.
## The words go up in a subtitle bar at the top; the voice is the computer's own speech, deep and slow,
## until recorded lines replace it. Each beat is said once (or, for the ones that keep happening, now and then).

## beat -> [what the narrator says, who answers ("" = whoever it's about), what they say back]
const LINES := {
	"start": ["High in the frozen mountains, two heroes set out to save the honey. Well. One hero. And Larry.", "Larry", "I can HEAR you."],
	"terrace": ["The path climbed. So, reluctantly, did the llama.", "Larry", "I climb with dignity."],
	"cliff": ["A cliff. Far too tall for a goat. Unless, perhaps, the goat had a llama-shaped trampoline.", "Larry", "Don't. You. Dare."],
	"lift": ["With a creak and a groan, the old lift remembered what it was for.", "Larry", "Finally. An elevator."],
	"ice": ["A wall of ice blocked the canyon. Somewhere, a goat's forehead began to tingle.", "Stiffles", "It's tingling!"],
	"smash": ["Ice: nil. Goat skull: one.", "Stiffles", "Undefeated!"],
	"chasm": ["Before them lay a chasm, wide and hungry. Only a truly gassy hero could cross it.", "Larry", "...I've been training for this."],
	"bridge": ["And lo, the bridge slid out. Nobody had to fart anymore. Probably.", "Stiffles", "Aww."],
	"summit_way": ["The summit was close now. Cold, windy, and smelling faintly of llama.", "Larry", "That's the mountain."],
	"win": ["And so they reached the top. Somewhere, the bear felt a little bit nervous.", "Stiffles", "Bear's next!"],
	"fall": ["Gravity, as ever, won.", "", "I'm FINE."],
	"bonk": ["The rock, unimpressed, stayed exactly where it was.", "Stiffles", "Rude."],
	"squish3": ["Larry's back had now been used as a trampoline three times. A personal best.", "Larry", "Please stop counting."],
	"honey1": ["The first honey! Sticky, golden, and immediately sniffed.", "Stiffles", "Smells like victory."],
	"scoot1": ["Larry discovered the bum scoot. Nothing would ever be the same.", "Larry", "No regrets."],
	"charge1": ["Stiffles lowered his head. Somewhere, a boulder began to sweat.", "Stiffles", "Hehehe."],
	"glide1": ["And with a mighty toot, Larry took to the skies.", "Larry", "Don't light a match."],
	"join": ["And then, out of nowhere, %s turned up. Nobody was quite sure who'd invited them.", "", "Hi!"],
	"leave": ["%s has left the adventure. Abruptly. With a bang.", "", ""],
	"idle": ["Our heroes stood perfectly still, admiring the snow. For a very, very long time.", "Stiffles", "...are we waiting for something?"],
	"knocked": ["Friendship, it turns out, can be measured in head-butts.", "Larry", "Unfriended."],
	"map1": ["A scrap of old paper, flapping in the snow. A piece of a map. Maps, as everyone knows, lead to treasure.", "Stiffles", "Or snacks!"],
	"map3": ["The map was whole at last. And right at the top, someone had drawn a bear. A very big, very grumpy bear.", "Larry", "I hate this map."],
	"bear": ["The bear awoke. He was huge. He was hungry. And he could smell honey on their breath.", "Stiffles", "...hi?"],
	"bearwin": ["Stuffed to the ears with honey, the great bear curled up and began to snore. The mountain was saved. Mostly by snacks.", "Larry", "Teamwork."],
	"cat": ["A cat in a chef's hat. Stealing honey. Nobody asked questions, because nobody wanted the answers.", "", "HEY!"],
	"herder": ["The Jui Jui Herder did not believe in sharing. He believed in sticks.", "", "OW!"],
	"badjui": ["A bad jui jui. Nobody knows what makes them bad. Everybody knows what happens next.", "", "Uh oh."],
	"nextday": ["And so the sun sank, and sank... and then thought better of it, and came right back up. The very next day.", "Larry", "Did anyone actually sleep?"],
	"heist": ["Out of the fog they came. Cats. Dozens of cats. And when the fog lifted, so had everything our heroes owned.", "Stiffles", "...my honey."],
	"penguin_larry_lift": ["Talk about getting high! Larry, next time pack less honey weed!", "", ""],
	"dolphin_ride": ["And so our heroes hitched a ride on a dolphin. A flying dolphin. Nobody asked how. Nobody wanted to know.", "Larry", "I think I'm gonna be sick."],
	"bee_cave": ["Deep under the mountain, where the honey runs down the walls, the Queen Bee kept her court. On a turtle. Upside down. Don't ask.", "Stiffles", "...is the turtle okay?"],
	"pot1": ["The pot did not survive. The honey, however, was absolutely fine.", "Stiffles", "Worth it."],
	"patch": ["Our heroes wandered into Alf's patch. Nobody would ever speak of the next twenty minutes.", "Larry", "Why is everything so... green?"],
	# arriving somewhere new
	"terraces_top": ["Five terraces, five waterfalls, and one very tired llama. The view, everyone agreed, was worth it.", "Larry", "I'm not agreeing to anything."],
	"shrine": ["Hidden in the rocks, a shrine. Very quiet. Very old. Very full of statues that looked... surprised.", "Stiffles", "Don't look her in the eye."],
	"cloud_dock": ["Cloud Dock. Where the cargo flies, the cranes creak, and the dolphins take no tips.", "Stiffles", "Can we ride one? CAN WE?"],
	"jade_valley": ["Down, down, down the mountain, to Jade Valley. Lanterns, noodles, and absolutely no bears.", "Larry", "Finally, somewhere civilised."],
	"patrol": ["The Honey Patrol. Law, order, and two scoops of rocky road. Mostly the rocky road.", "Larry", "Is he... going to arrest anyone?"],
	"blob1": ["Player one has opened a menu. Directly on top of player five. Player five would like a word.", "", "HELLO? I'm IN here!"],
	"blob2": ["Player two's menu is now sitting squarely on player five's face. Player five is thrilled. Truly.", "", "Can't see a THING."],
	"blob3": ["Player three, in their wisdom, has parked a menu right over player five. Player five has filed a complaint.", "", "Excuse me. EXCUSE me."],
	"blob4": ["Player four's menu has swallowed player five whole. Player five sends their regards. From underneath.", "", "...is it over yet?"],
	"honey_bog": ["The honey bog. Warm, golden, sticky, and absolutely full of frogs. Nobody knew why. The frogs weren't telling.", "Larry", "My hooves are stuck. Again."],
	"lantern_pass": ["Lantern Pass, where every lantern is a wish. And every wish, it turned out, was for more lanterns.", "Stiffles", "Can I make a wish?"],
	"monastery": ["Frostbite Monastery. The monks had taken a vow of silence. The bell, unfortunately, had not.", "Larry", "Don't ring it. Don't you dare."],
	"goat_shrine": ["At the top of the pillar, the goats had built a shrine. To Stiffles. Nobody, least of all Stiffles, could explain why.", "Stiffles", "Finally. Recognition."],
	"rockfall": ["A rockfall. The path was gone. But beside it, an old mine. Dark. Deep. And smelling faintly of something nobody wanted to name.", "Larry", "Oh no. Oh no no no."],
	"mine": ["The jadeite mine. Where stinky bees dig for the honey inside the rock, and nobody, under any circumstances, lights a match.", "Stiffles", "What is that SMELL?"],
	"gloom": ["Mount Gloom. Smoke. Fire. A great flaming eye. One does not simply walk to the Bear.", "Larry", "So we're... not walking?"],
	"gloom_ride": ["And when all hope seemed lost... out of the ash and the fire came a dolphin. A flying dolphin. Wearing a saddle. Somewhere above, the Eye of Honey blinked twice, in disbelief.", "Stiffles", "WHEEEEEEE!"],
	# the guide: what's next, when they've lost the thread (and the narrator's patience, bit by bit)
	"hint_map0": ["Somewhere up the mountain path behind the terraces, a scrap of map was flapping in the wind. Waiting.", "Stiffles", "Up we go!"],
	"hint_map1": ["Up on the high shelf, a pocket of boulders guarded a scrap of map. If only someone had a thick enough skull.", "Stiffles", "Ooh! Me! Pick me!"],
	"hint_map2": ["Up on the high shelf, under a fallen log, a scrap of map waited for something low, wide and shameless.", "Larry", "...I'm choosing to be flattered."],
	"hint_summit": ["The map was whole. The bear was at the top. The heroes, for some reason, were not.", "Larry", "Fine. FINE. Up we go."],
	"hint_far": ["Our heroes had wandered a very long way from the story. The story, for its part, was up the mountain. Just saying.", "Stiffles", "We were sightseeing!"],
	"hint_nudge": ["The narrator would like to remind everyone that the honey will not save itself.", "Stiffles", "Five more minutes!"],
	"hint_sigh": ["Still here? The story is that way. This is just... snow.", "Larry", "It's nice snow, though."],
	"hint_sulk": ["Fine. Take your time. It's not as if the narrator has other books to read.", "Stiffles", "Is he... sulking?"],
	"dolphin": ["High above, a dolphin the size of a church drifted by, sweating gently. This was, apparently, normal.", "Larry", "Is it... raining?"],
}
const AGAIN := {"blob1": 120.0, "blob2": 120.0, "blob3": 120.0, "blob4": 120.0, "fall": 45.0, "bonk": 40.0, "idle": 90.0, "knocked": 50.0,
	"hint_map0": 1.0, "hint_map1": 1.0, "hint_map2": 1.0, "hint_summit": 1.0, "hint_far": 1.0,     # (the guide
	"hint_nudge": 1.0, "hint_sigh": 1.0, "hint_sulk": 1.0}                                          # paces these)
const AREAS := ["terrace", "cliff", "ice", "chasm", "summit_way", "terraces_top", "shrine", "cloud_dock", "jade_valley",
	"bee_cave", "patch", "honey_bog", "lantern_pass", "monastery", "goat_shrine", "rockfall", "mine", "gloom"]
const HINT_AFTER := 150.0            # this long with nothing new happening, and the narrator points the way
const HINT_FAR := 70.0               # (sooner when they've wandered right off)
const HINT_GAP := 75.0               # and again, crosser each time, while still nothing happens   # these can come round again, after a while

# Story and party updates stay shared. A camera-local landmark, quip or
# traversal callout is caption-only in couch co-op (audio is shared).
const PARTY_BEATS := ["start", "join", "leave", "map1", "map3", "win", "bearwin", "honey1", "nextday", "heist"]
const BROAD_LOCAL_BEATS := ["terrace", "cliff", "ice", "chasm", "summit_way", "jade_valley"]
const LOCAL_GAP := 12.0

var main: Node
var local_panels := {}
var local_said := {}
var said := {}                      # beat -> when it was last said
var queue: Array = []               # [text, who answers (a pet or null), answer]
var busy_until := 0.0
var clock := 0.0
var bar: PanelContainer
var label: Label
var shown := 0.0                    # how much of the line has been typed out
var voice_id := ""
var _voice_checked := false
var speak := true
var player: AudioStreamPlayer        # the recorded narrator (assets/narrator/<beat>.ogg)
var recorded := 0
var squishes := 0
var still_t := 0.0
var lost_t := 0.0                    # time since anything moved the story along
var hints := 0                       # hints given since then (how cross the narrator's got)
var hint_said := ""                  # (tests: the last hint)


func setup(main_: Node, hud: CanvasLayer) -> Narrator:
	main = main_
	name = "Narrator"
	bar = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiTheme.PANEL, 0.82)                          # (the Bridge's look, like the menus)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 26; sb.content_margin_right = 26; sb.content_margin_top = 12; sb.content_margin_bottom = 14
	sb.border_color = Color(UiTheme.GOLD, 0.6); sb.set_border_width_all(2)
	bar.add_theme_stylebox_override("panel", sb)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.offset_top = 14
	bar.custom_minimum_size = Vector2(760, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.visible = false
	label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	label.custom_minimum_size = Vector2(700, 0)
	bar.add_child(label)
	hud.add_child(bar)
	return self


## The deepest-sounding voice the computer has (if it can speak at all).
func _pick_voice() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		voice_id = ""                       # (the recordings still play; the computer voice was only a fallback)
		return
	var voices := DisplayServer.tts_get_voices()
	var best := ""
	for v in voices:
		var nm: String = String(v.get("name", "")).to_lower()
		if String(v.get("language", "")).begins_with("en"):
			if best == "" or "male" in nm or "david" in nm or "george" in nm or "daniel" in nm:
				best = v.get("id", "")
	voice_id = best


## Narrate [beat] from anywhere (props, the sky, townsfolk): finds the narrator in the scene.
static func tell(from: Node, beat_: String, about = null) -> void:
	if from == null or not from.is_inside_tree():
		return
	var n = from.get_tree().root.find_child("Narrator", true, false)
	if n:
		n.beat(beat_, about)


## Narrate [beat] (once; or again after a while, for the ones in AGAIN). [about] is who it's about
## (they answer, unless the line names someone else). [fill] goes into a %s.
func beat(beat_: String, about = null, fill := "") -> bool:
	if not LINES.has(beat_):
		return false
	if main.local_split_menu_mode() and beat_ not in PARTY_BEATS:
		return _seat_beat(beat_, about, fill)
	var last: float = said.get(beat_, -1e9)
	if said.has(beat_) and (not AGAIN.has(beat_) or clock - last < AGAIN[beat_]):
		return false
	if queue.size() >= 3:
		queue.pop_front()                                       # don't pile up: the newest matters most
	said[beat_] = clock
	if beat_ in AREAS or beat_ in ["map1", "map3", "bear", "dolphin_ride", "gloom_ride"]:
		progress()                                               # somewhere new, or the story moved on
	var l: Array = LINES[beat_]
	var text: String = l[0] % fill if "%s" in l[0] else l[0]
	var answerer = about
	if l[1] != "":
		answerer = main.stiffles if l[1] == "Stiffles" else (main.larry if l[1] == "Larry" else about)
	queue.append([text, answerer, l[2], beat_ + ("_" + fill if "%s" in l[0] else "")])
	return true


func _seat_beat(beat_: String, source, fill: String) -> bool:
	if not source is Node3D or not is_instance_valid(source):
		return false
	var seat = null
	var distance := 18.0
	for pl in main.players:
		if pl.remote or pl.leaving or not is_instance_valid(pl.view):
			continue
		if pl.pet == source:
			seat = pl
			break
		var here: float = pl.pet.global_position.distance_to(source.global_position)
		if here < distance:
			distance = here
			seat = pl
	if not seat or main.menu_for(seat.slot):
		return false
	var key := "%d:%s" % [seat.slot, beat_]
	if local_said.has(key) and (not AGAIN.has(beat_) or clock-float(local_said[key]) < AGAIN[beat_]):
		return false
	var info: Dictionary = local_panels.get(seat.slot, {})
	if not is_instance_valid(info.get("panel")):
		info = _seat_panel(seat.view)
		local_panels[seat.slot] = info
	var weight := 1 if beat_ in BROAD_LOCAL_BEATS else 2
	var replacement := int(info.get("frame",-1)) == Engine.get_process_frames() and weight > int(info.get("weight",0))
	if not replacement and clock < float(info.get("next",0.0)):
		return false
	var line: String = LINES[beat_][0]
	if "%s" in line:
		line = line % fill
	local_said[key] = clock
	info.label.text = line
	info.panel.show()
	info["frame"] = Engine.get_process_frames()
	info["weight"] = weight
	info["until"] = clock + clampf(2.5 + line.length()*.042, 3.2, 8.0)
	info["next"] = clock + LOCAL_GAP
	if beat_ in AREAS or beat_ in ["bear", "dolphin_ride", "gloom_ride"]:
		progress()
	return true


func _seat_panel(view: Control) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = "LocalNarration"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 14
	panel.offset_right = -14
	panel.offset_top = 42
	panel.offset_bottom = 44
	panel.grow_vertical = Control.GROW_DIRECTION_END
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.11,.09,.08,.74)
	style.set_corner_radius_all(7)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	var words := Label.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_font_size_override("font_size", 17)
	words.add_theme_color_override("font_color", Color(1.0,.94,.79))
	panel.add_child(words)
	view.add_child(panel)
	panel.hide()
	return {"panel":panel, "label":words}


func _tick_seat_panels() -> void:
	var split: bool = main.local_split_menu_mode()
	for slot: int in local_panels.keys():
		var info: Dictionary = local_panels[slot]
		if not is_instance_valid(info.panel):
			local_panels.erase(slot)
		else:
			info.panel.visible = split and clock < float(info.get("until",0.0)) and not main.menu_for(slot)


var _low := false
func _process(dt: float) -> void:
	clock += dt
	if main == null:
		return
	_tick_seat_panels()
	var low: bool = main.pause != null and main.pause.is_open()        # a menu's up: say it along the bottom, out of its way
	if low != _low:
		_low = low
		bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if low else Control.PRESET_CENTER_TOP)
		bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		bar.grow_vertical = Control.GROW_DIRECTION_BEGIN if low else Control.GROW_DIRECTION_END
		if low:
			bar.offset_bottom = -14
		else:
			bar.offset_top = 14
	if main.is_playing():
		_watch(dt)
	if clock < busy_until:
		if bar.visible:                                          # type the line out
			shown = minf(1.0, shown + dt * 2.2)
			label.visible_ratio = shown
		return
	if not queue.is_empty():
		var e: Array = queue.pop_front()
		label.text = e[0]
		label.visible_ratio = 0.0
		shown = 0.0
		bar.visible = true
		var talk: float = 2.2 + e[0].length() * 0.065
		var path := "res://assets/narrator/%s.ogg" % (e[3] if e.size() > 3 else "")
		var rec: AudioStream = load(path) if e.size() > 3 and ResourceLoader.exists(path) else null
		if rec:
			talk = rec.get_length() + 0.5                          # the recording sets the pace
		busy_until = clock + talk
		if speak:
			if rec:
				if player == null:
					player = AudioStreamPlayer.new(); player.bus = "Voice"; add_child(player)
				player.stream = rec
				player.play()
				recorded += 1
			else:
				# Recorded dialogue needs no speech service at startup.
				if not _voice_checked:
					_voice_checked = true
					_pick_voice()
				if voice_id != "":
					DisplayServer.tts_stop()
					DisplayServer.tts_speak(e[0], voice_id, 80, 0.62, 0.88)
		if e[1] != null and is_instance_valid(e[1]) and e[2] != "" and not e[1].fainted and e[1].get("roster_dormant") != true:   # and they answer back
			# A level reload can remove this pet before the narrator finishes.
			# Connecting to the speech node lets Godot disconnect it on free.
			var reply: String = e[2]
			var speech = e[1].speech
			if is_instance_valid(speech):
				get_tree().create_timer(talk * 0.85, false).timeout.connect(speech.say.bind(reply))
	elif bar.visible:
		bar.visible = false


## Watch the game for beats: where they've got to, and what keeps happening.
func _watch(dt: float) -> void:
	var lv = main.level
	var split: bool = main.local_split_menu_mode()
	for pl in main.players:
		if pl.leaving or (split and pl.remote):
			continue
		var p = pl.pet
		# The buried incline's world position crosses unrelated visible regions.
		# Do not report any of those places as visited while the rider is inside.
		if p.has_meta("jade_incline_ride"):
			continue
		var at: Vector3 = p.global_position
		if at.z < -27.0 and (not split or (at.z > -49.0 and at.y > -8.0 and absf(at.x) < 35.0)):
			beat("terrace", p)
		if at.z < lv.CLIFF_Z + 9.0 and at.y < 5.0: beat("cliff", p)
		if at.z < lv.ICE_Z + 8.0 and at.z > lv.ICE_Z: beat("ice", p)
		if at.z < lv.CHASM_Z0 + 7.0 and at.z > lv.CHASM_Z0: beat("chasm", p)
		if at.z < -152.0 and (not split or (at.z > -240.0 and at.y > -8.0 and absf(at.x) < 55.0)):
			beat("summit_way", p)
		if at.y > 16.0 and at.x > 68.0 and at.z > 18.0 and at.z < 48.0: beat("terraces_top", p)
		if Vector2(at.x - MedusaHollow.CENTER.x, at.z - MedusaHollow.CENTER.z).length() < 9.0 and absf(at.y - MedusaHollow.CENTER.y) < 4.0: beat("shrine", p)
		if at.y > Ridge.PEAK[4] - 1.0 and at.x > Ridge.PEAK[0] and at.x < Ridge.PEAK[2] and at.z > Ridge.PEAK[1] \
				and at.z < Ridge.PEAK[3]: beat("cloud_dock", p)
		if at.y < Valley.Y + 6.0 and at.y > Valley.Y - 30.0 and at.x < -60.0: beat("jade_valley", p)
		if at.y < Valley.Y + 2.0 and at.y > Valley.Y - 3.0 and Valley.BOG.has_point(Vector2(at.x, at.z)): beat("honey_bog", p)
		for pk in [["lantern_pass", "lantern_pass"], ["monastery", "monastery"], ["gloom", "gloom"]]:
			var pd: Array = HighMountain.PADS[pk[0]]
			if absf(at.y - pd[2]) < 6.0 and Vector2(at.x - pd[0], at.z - pd[1]).length() < pd[3] * 0.8: beat(pk[1], p)
		if absf(at.y - GoatShrine.TOP.y) < 3.0 and Vector2(at.x - GoatShrine.TOP.x, at.z - GoatShrine.TOP.z).length() < GoatShrine.R: beat("goat_shrine", p)
		if Vector2(at.x - JadeMine.MOUTH.x, at.z - JadeMine.MOUTH.z).length() < 16.0 and absf(at.y - JadeMine.MOUTH.y) < 6.0: beat("rockfall", p)
		if at.y < JadeMine.INSIDE.y + 20.0 and at.y > JadeMine.INSIDE.y - 5.0 and absf(at.x - JadeMine.INSIDE.x) < 30.0: beat("mine", p)
	var pt = main.folk.patrol if main.folk and "patrol" in main.folk else null
	if pt and pt.cop and not said.has("patrol"):
		for pl in main.players:
			if not pl.pet.has_meta("jade_incline_ride") and pl.pet.global_position.distance_to(pt.cop.global_position) < 7.0:
				beat("patrol", pl.pet)
	_guide(dt)
	# standing about for ages
	var moving: bool = main.players.any(func(pl): return pl.pet.has_meta("jade_incline_ride") or Vector2(pl.pet.velocity.x, pl.pet.velocity.z).length() > 0.5)
	still_t = 0.0 if moving else still_t + dt
	if still_t > 45.0:
		still_t = 0.0
		beat("idle")


## Nothing new for a while: the story's moved on, so start the clock again.
func progress() -> void:
	lost_t = 0.0
	hints = 0


## The guide. When nothing's moved the story along for a while (or they've wandered right off), say what's next;
## and if that doesn't do it, again, a bit crosser each time: a nudge, a sigh, a sulk, then the hint again.
func _guide(dt: float) -> void:
	var st = main.story
	if _guide_subject().has_meta("jade_incline_ride"):
		return
	if st == null or st.fight or st.beaten:
		lost_t = 0.0
		return
	lost_t += dt
	var goal := _goal()
	var far := _far_from_story()
	var wait: float = (HINT_FAR if far else HINT_AFTER) if hints == 0 else HINT_GAP
	if lost_t < wait or clock < busy_until or not queue.is_empty():
		return
	var steps := [goal, "hint_nudge", "hint_sigh", "hint_sulk"]
	var b: String = "hint_far" if far and hints == 0 else steps[hints % steps.size()]
	if beat(b, _guide_subject()):
		hint_said = b
		hints += 1
		lost_t = 0.0


func _guide_subject():
	if main.local_split_menu_mode():
		for pl in main.players:
			if not pl.remote and not pl.leaving:
				return pl.pet
	return main.stiffles


## What to do next: the nearest map piece still out there, or (with the whole map) the bear at the top.
func _goal() -> String:
	var st = main.story
	if st.has_map():
		return "hint_summit"
	var best := ""; var d := INF
	var at: Vector3 = _guide_subject().global_position
	for a in st.pieces:
		if is_instance_valid(a) and a.has_meta("hint") and at.distance_to(a.global_position) < d:
			d = at.distance_to(a.global_position); best = a.get_meta("hint")
	return best if best != "" else "hint_nudge"


## Down in Jade Valley, out at Cloud Dock or the far terraces: a long way from the map and the bear.
func _far_from_story() -> bool:
	var at: Vector3 = _guide_subject().global_position
	return at.y < -6.0 or at.x > 40.0 or at.x < -45.0


## Things the pets report (hooked up to every pet's event signal).
func on_event(kind: String, p) -> void:
	match kind:
		"fall": beat("fall", p)
		"bonk": beat("bonk", p)
		"knocked": beat("knocked", p)
		"honey": beat("honey1", p)
		"scoot": beat("scoot1", p)
		"charge": beat("charge1", p)
		"glide": beat("glide1", p)
		"squished":
			if p == main.larry:
				squishes += 1
				if squishes == 3:
					beat("squish3", p)
