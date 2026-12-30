extends Node
class_name Narrator
## The big storybook voice. It narrates what's going on (arriving somewhere new, a puzzle solved, a fall, a
## bonk, someone joining or leaving), and the characters answer back in speech bubbles.
## The words go up in a subtitle bar at the top. What he says is in narrator_lines.gd, recorded by
## tools/voices/record.py into assets/narrator (a line with no recording is only shown: he never borrows another voice).
## Each beat is said once (or, for the ones that keep happening, now and then).
##
## He's one voice, so he says one thing at a time, and there's a queue. With several players on one screen, what
## concerns everyone goes in the bar; what one of them found goes on that player's own view. He says both aloud.
## Somewhere new is never skipped; a quip about a fall or a bonk is, if he's busy (it'd be stale by the time he got to it).

const VOICE_SCENE_GATE := preload("res://scripts/story/voice_scene_gate.gd")
const JINX_WARNING := preload("res://scripts/story/jinx_warning_lane.gd")
const LINES := preload("res://scripts/narrator_lines.gd").LINES
const AGAIN := {"hint_puzzle_size": 75.0, "blob1": 120.0, "blob2": 120.0, "blob3": 120.0, "blob4": 120.0, "fall": 45.0, "bonk": 40.0, "idle": 90.0, "knocked": 50.0, "doored": 70.0, "dived": 90.0,
	"hint_map0": 1.0, "hint_map1": 1.0, "hint_map2": 1.0, "hint_summit": 1.0, "hint_far": 1.0,     # (the guide
	"hint_nudge": 1.0, "hint_sigh": 1.0, "hint_sulk": 1.0}                                          # paces these)
const AREAS := ["terrace", "cliff", "ice", "chasm", "summit_way", "farm", "terraces_top", "shrine", "cloud_dock", "sky_harbour", "jade_valley",
	"bee_cave", "patch", "honey_bog", "lantern_pass", "monk_forest", "monastery", "goat_shrine", "rockfall", "mine", "gloom"]
# Story/honey exposition and objective cues must wait until the Queen
# introduction has actually finished. Incidental non-story gags, power
# pickup feedback, and size-sensitive puzzle hints are not plot spoilers.
const STORY_GATED := ["start","honey1","map1","map3","bear","bearwin","win","cat","heist","bee_cave","pot1","honey_bog","mine","at_honeyvein_lower","at_golden_chasm","at_grand_bee_latis","gloom","gloom_ride","slug"]
const HINT_AFTER := 150.0            # this long with nothing new happening, and the narrator points the way
const HINT_FAR := 70.0               # (sooner when they've wandered right off)
const HINT_GAP := 75.0               # and again, crosser each time, while still nothing happens   # these can come round again, after a while

# For everyone, even with the screen split. (Anything else belongs to whoever it happened to.)
const PARTY_BEATS := ["start", "join", "leave", "map1", "map3", "win", "bear", "bearwin", "honey1", "nextday", "heist", "night1", "storm1",
	"gold10", "slug_won"]
# Only worth saying right now: skipped if he's in the middle of something.
const QUIPS := ["fall", "bonk", "idle", "knocked", "doored", "dived", "squish3", "scoot1", "charge1", "glide1", "dolphin", "fire1"]
const AMBIENT_VIEW := preload("res://scripts/narration_visibility.gd")
const AMBIENT_GAP := 55.0
const STALE := 45.0                  # a place he didn't get round to for this long: they've moved on
# places the map knows that he's already got a line for (or that say nothing: home, and a couple with their own scenes)
const PLACE_BEATS := {"lantern_town": "town_first", "jade_valley": "jade_valley", "honey_bog": "honey_bog", "bee_cave": "bee_cave",
	"medusa_hollow": "shrine", "east_terraces": "farm", "cloud_dock": "cloud_dock", "ice_canyon": "ice", "lantern_pass": "lantern_pass",
	"monastery": "monastery", "goat_shrine": "goat_shrine", "jade_mine": "", "mount_gloom": "gloom"}
const HIGH_LAKE := Vector3(16.0, 169.0, -812.0)
const FARM := preload("res://scripts/world/farm_land.gd")
const MONKS := preload("res://scripts/world/monk_land.gd")

var main: Node
static var here: Narrator
var local_panels := {}
var local_said := {}
var local_queue: Array = []         # what's waiting to be said on one player's view: {slot, beat, clip, text, by}
var voiced := {}                    # beat -> when it was last said aloud
var said := {}                      # beat -> when it was last said
var queue: Array = []               # [text, who it's about, answer, recording, beat]
var busy_until := 0.0
var ambient_next := 0.0
var _pending_dolphin: WeakRef
var _pending_dolphin_slot := 0
var clock := 0.0
var bar: PanelContainer
var label: Label
var shown := 0.0                    # how much of the line has been typed out
var speak := true
var player: AudioStreamPlayer        # the recorded narrator (assets/narrator/<beat>.ogg)
# Opening cutscenes use a separate recorded dialogue lane. Suspend the
# ordinary queue and shared voice; old commentary must not replay after a scene.
var _opening_voice_owner: WeakRef
var _opening_bar_was_visible := false
var _opening_paused_player := false
var _cinematic_suppressed:=false
var _answer_generation:=0
var _story_answer_generation:=0
var _active_beat:=""
var recorded := 0
var squishes := 0
var still_t := 0.0
var lost_t := 0.0                    # time since anything moved the story along
var hints := 0                       # hints given since then (how cross the narrator's got)
var hint_said := ""                  # (tests: the last hint)


func setup(main_: Node, hud: CanvasLayer) -> Narrator:
	main = main_
	here = self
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


## Narrate [beat] from anywhere (props, the sky, townsfolk): finds the narrator in the scene.
static func tell(from: Node, beat_: String, about = null) -> bool:
	if from == null or not from.is_inside_tree() or not is_instance_valid(here) or not here.is_inside_tree():
		return false
	return here.beat(beat_, about, "", from)


## Unlike ambient quips, this is a proved size-sensitive puzzle block.
## Do not queue it behind a story line, and never name a selected hero.
static func hint_puzzle_size(who:Node3D)->bool:
	if not is_instance_valid(here) or not is_instance_valid(who) or not who.is_inside_tree():return false
	if not is_instance_valid(here.main) or not here.main.is_playing() or here._opening_voice_owner!=null or VOICE_SCENE_GATE.cinematic(here.main) or here.clock<here.busy_until or not here.queue.is_empty() or not here.local_queue.is_empty():return false
	for seat in here.main.players:
		if seat.pet!=who or seat.remote or seat.leaving or here.main.menu_for(seat.slot):continue
		if here.clock<float(here.local_panels.get(seat.slot,{}).get("until",0.)):return false
		return here.beat("hint_puzzle_size",who,"",who)
	return false


## A dolphin only gets a line while a local human is actually looking at its model.
static func offer_dolphin(actor: Node3D) -> bool:
	if not is_instance_valid(here) or not here.is_inside_tree():
		return false
	return here._offer_dolphin(actor)

func _offer_dolphin(actor: Node3D) -> bool:
	if not _ambient_ready() or said.has("dolphin"):
		return false
	for pl in main.players:
		if _dolphin_visible(pl, actor) and beat("dolphin", pl.pet):
			_pending_dolphin = weakref(actor)
			_pending_dolphin_slot = pl.slot
			return true
	return false

func _dolphin_visible(pl, actor) -> bool:
	if pl == null or pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not is_instance_valid(pl.cam):
		return false
	if main.menu_for(pl.slot) or pl.pet.fainted or pl.pet.roster_dormant or pl.pet.has_meta("jade_incline_ride") or is_instance_valid(pl.cam._ride):
		return false
	return AMBIENT_VIEW.can_see(pl.cam.cam, actor, pl.pet)

func _discard_unseen_dolphin() -> void:
	if _pending_dolphin == null:
		return
	if main.is_playing() and _opening_voice_owner == null and _dolphin_visible(main.player(_pending_dolphin_slot), _pending_dolphin.get_ref()):
		return
	queue = queue.filter(func(e): return e[4] != "dolphin")
	local_queue = local_queue.filter(func(e): return e.beat != "dolphin")
	said.erase("dolphin")
	voiced.erase("dolphin")
	local_said.erase("%d:dolphin" % _pending_dolphin_slot)
	_pending_dolphin = null

func _ambient_ready() -> bool:
	if main == null or not main.is_playing() or _opening_voice_owner != null or VOICE_SCENE_GATE.cinematic(main) or clock < ambient_next or clock < busy_until or not queue.is_empty() or not local_queue.is_empty():
		return false
	for pl in main.players:
		if not pl.remote and not pl.leaving and not main.menu_for(pl.slot) and is_instance_valid(pl.pet) and not pl.pet.fainted and not pl.pet.roster_dormant:
			return true
	return false

## [who] has just found a place on the World Map ([id] in exploration_map.gd): say so.
func arrived(id: String, who: Node3D) -> bool:
	var b: String = PLACE_BEATS.get(id, "at_" + id)
	return b != "" and beat(b, who)


## Narrate [beat] (once; or again after a while, for the ones in AGAIN). [about] is who it's about
## (they answer, unless the line names someone else). [fill] goes into a %s.
func _story_gated(beat_:String)->bool:
	return beat_ in STORY_GATED or beat_.begins_with("job_") or (beat_.begins_with("hint_") and beat_!="hint_puzzle_size")

func _story_allowed(beat_:String)->bool:
	# The original title exposition belongs only to legacy campaigns.
	# A resumed enrolled campaign already has the real Queen introduction,
	# so a subsequent title/start event must not re-introduce the quest.
	if beat_=="start" and (Game.opening_chapter.enrolled() or (is_instance_valid(main) and "guest" in main and main.get("guest")==true)):return false
	return not _story_gated(beat_) or VOICE_SCENE_GATE.quest_narration_ready(main,Game.opening_chapter)

## No deferred pre-introduction exposition. A dropped request never enters
## said/voiced; defensive purge also prevents a previous chapter's queued
## or in-flight subtitles/audio answering after a restore or new adventure.
func _discard_blocked_story()->void:
	if VOICE_SCENE_GATE.quest_narration_ready(main,Game.opening_chapter):return
	# Cancel only story answer timers, including a non-voiced seat subtitle.
	# Unrelated timer callbacks keep their existing generation.
	_story_answer_generation+=1
	if not queue.is_empty():queue=queue.filter(func(e):return _story_allowed(e[4]))
	if not local_queue.is_empty():local_queue=local_queue.filter(func(e):return _story_allowed(e.beat))
	for info in local_panels.values():
		if not _story_allowed(str(info.get("beat",""))):
			if is_instance_valid(info.get("panel")):info.panel.hide()
			info["until"]=clock
	if not _story_allowed(_active_beat):
		_answer_generation+=1
		_active_beat=""
		busy_until=clock
		if is_instance_valid(player):player.stop();player.stream=null
		if is_instance_valid(bar):bar.hide()
	progress()

## Real Jinx encounter director must verify the urgent lane before moving an actor across an active player path.
func can_warn_jinx()->bool:
	return JINX_WARNING.available(self)

## Called only after the encounter state admitted an actual path crossing.
func warn_jinx(pet:Node3D)->bool:
	return JINX_WARNING.present(self,pet)

func beat(beat_: String, about = null, fill := "", from: Node = null) -> bool:
	if not _story_allowed(beat_):return false
	if _opening_voice_owner!=null or VOICE_SCENE_GATE.cinematic(main):return false
	if not LINES.has(beat_):
		return false
	if beat_ in QUIPS and not _ambient_ready():
		return false
	if main.local_split_menu_mode() and beat_ not in PARTY_BEATS:
		var accepted := _seat_beat(beat_, about if about != null else from, fill)
		if accepted and beat_ in QUIPS:
			ambient_next = clock + AMBIENT_GAP
		return accepted
	var last: float = said.get(beat_, -1e9)
	if said.has(beat_) and (not AGAIN.has(beat_) or clock - last < AGAIN[beat_]):
		return false
	if beat_ in QUIPS and (clock < busy_until or not queue.is_empty()):
		return false
	if queue.size() >= 4:
		queue.pop_front()                                       # don't pile up: the newest matters most
	said[beat_] = clock
	voiced[beat_] = clock
	if _moves_on(beat_):
		progress()                                               # somewhere new, or the story moved on
	var l: Array = LINES[beat_]
	var text: String = l[0] % fill if "%s" in l[0] else l[0]
	queue.append([text, about, l[2], beat_ + ("_" + fill if "%s" in l[0] else ""), beat_])
	if beat_ in QUIPS:
		ambient_next = clock + AMBIENT_GAP
	return true


func _seat_beat(beat_: String, source, fill: String) -> bool:
	if not _story_allowed(beat_):return false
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
	var busy: bool = clock < float(local_panels.get(seat.slot, {}).get("until", 0.0))
	if beat_ in QUIPS and (busy or clock < busy_until or not local_queue.is_empty()):
		return false
	var line: String = LINES[beat_][0]
	if "%s" in line:
		line = line % fill
	local_said[key] = clock
	said[beat_] = clock
	local_queue.append({"slot": seat.slot, "beat": beat_, "clip": beat_ + ("_" + fill if "%s" in LINES[beat_][0] else ""),
		"text": line, "by": clock + STALE, "pet": seat.pet})
	if not busy and beat_ != "dolphin":                            # the words go up at once; the voice as soon as it's free
		_caption(seat, line, clampf(2.5 + line.length() * 0.042, 3.2, 8.0),beat_)
	if _moves_on(beat_):
		progress()
	return true


func _moves_on(beat_: String) -> bool:
	return beat_ in AREAS or beat_.begins_with("at_") or beat_ in ["map1", "map3", "bear", "dolphin_ride", "gloom_ride", "high_lake"]


func _caption(seat, line: String, secs: float, beat_:String="") -> void:
	if not _story_allowed(beat_):return
	var info: Dictionary = local_panels.get(seat.slot, {})
	if not is_instance_valid(info.get("panel")):
		info = _seat_panel(seat.view)
		local_panels[seat.slot] = info
	info.label.text = line
	info.panel.visible = _opening_voice_owner == null
	info["until"] = clock + secs
	info["beat"]=beat_


## Next on one player's view: put the words up again if they've gone, and say them (once: the second player to
## get somewhere just gets the words).
func _say_local() -> void:
	while not local_queue.is_empty():
		var e: Dictionary = local_queue.pop_front()
		var seat = main.player(e.slot)
		if clock > e.by or seat == null or seat.leaving or not is_instance_valid(seat.view):
			continue
		var b: String = e.beat
		if not _story_allowed(b):continue
		if b == "dolphin":
			_pending_dolphin = null
		var talk: float = 2.0 + e.text.length() * 0.05
		if not voiced.has(b) or (AGAIN.has(b) and clock - voiced[b] >= AGAIN[b]):
			voiced[b] = clock
			_active_beat=b
			talk = maxf(_speak(e.clip), 0.0) + 0.5 if _clip(e.clip) else talk
			busy_until = clock + talk
		ambient_next = maxf(ambient_next, clock + talk + 20.0)
		_caption(seat, e.text, talk,b)
		_answer(b, seat.pet, talk)
		return


## The recording of a line, if there is one.
func _clip(clip: String) -> AudioStream:
	var path := "res://assets/narrator/%s.ogg" % clip
	return load(path) if ResourceLoader.exists(path) else null


## Say it. Gives back how long it'll take.
func _speak(clip: String) -> float:
	var rec := _clip(clip)
	if rec == null:
		return 0.0
	if speak:
		if player == null:
			player = AudioStreamPlayer.new(); player.bus = "Voice"; add_child(player)
		player.stream = rec
		player.play()
	recorded += 1
	return rec.get_length()


## And they answer back.
func _answer(beat_: String, about, talk: float) -> void:
	var l: Array = LINES[beat_]
	var who = about
	if l[1] != "":
		who = main.stiffles if l[1] == "Stiffles" else (main.larry if l[1] == "Larry" else about)
	if l[2] == "" or who == null or not is_instance_valid(who) or who.fainted or who.get("roster_dormant") == true:
		return
	# A level reload can remove this pet before the narrator finishes.
	# Connecting to the speech node lets Godot disconnect it on free.
	if is_instance_valid(who.speech):
		var generation:=_answer_generation
		var story_generation:=_story_answer_generation
		var target=weakref(who.speech)
		get_tree().create_timer(talk * 0.85, false).timeout.connect(func():
			if generation==_answer_generation and (not _story_gated(beat_) or story_generation==_story_answer_generation) and _story_allowed(beat_) and not VOICE_SCENE_GATE.cinematic(main) and _opening_voice_owner==null and is_instance_valid(target.get_ref()):target.get_ref().say(l[2]))


func claim_opening_voice(owner: Node) -> bool:
	if not is_instance_valid(owner):
		return false
	if _opening_voice_owner != null:
		return _opening_voice_owner.get_ref() == owner
	_opening_voice_owner = weakref(owner)
	_suppress_cinematic()
	return true

func _suppress_cinematic()->void:
	if _cinematic_suppressed:return
	_cinematic_suppressed=true
	_answer_generation+=1
	queue.clear();local_queue.clear();_pending_dolphin=null
	busy_until=clock
	_active_beat=""
	if is_instance_valid(player):player.stop();player.stream=null
	if is_instance_valid(bar):bar.hide()
	for info in local_panels.values():
		if is_instance_valid(info.get("panel")):info.panel.hide()
		info["until"]=clock

func release_opening_voice(owner: Node) -> bool:
	if _opening_voice_owner == null or _opening_voice_owner.get_ref() != owner:
		return false
	_end_opening_voice()
	return true

func _end_opening_voice() -> void:
	_opening_voice_owner=null
	_opening_paused_player=false
	_opening_bar_was_visible=false
	# No paused line or queued stale location commentary gets replayed.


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
	if _opening_voice_owner != null:
		if is_instance_valid(_opening_voice_owner.get_ref()):
			_suppress_cinematic()
			return
		_end_opening_voice()
	if main==null:return
	if VOICE_SCENE_GATE.cinematic(main):
		_suppress_cinematic()
		return
	if _cinematic_suppressed:
		_cinematic_suppressed=false
		ambient_next=maxf(ambient_next,clock+AMBIENT_GAP)
	clock+=dt
	_discard_blocked_story()
	_discard_unseen_dolphin()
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
		if not _story_allowed(e[4]):return
		_active_beat=e[4]
		if e[4] == "dolphin":
			_pending_dolphin = null
		label.text = e[0]
		label.visible_ratio = 0.0
		shown = 0.0
		bar.visible = true
		var talk: float = _speak(e[3])
		talk = talk + 0.5 if talk > 0.0 else 2.2 + e[0].length() * 0.065          # the recording sets the pace
		busy_until = clock + talk
		ambient_next = maxf(ambient_next, clock + talk + 20.0)
		_answer(e[4], e[1] if e[1] == null or is_instance_valid(e[1]) else null, talk)
	elif not local_queue.is_empty():
		bar.visible = false
		_say_local()
	elif bar.visible:
		bar.visible = false
		_active_beat=""


## Watch the game for beats: where they've got to, and what keeps happening.
func _watch(dt: float) -> void:
	var lv = main.level
	for pl in main.players:
		if pl.leaving or pl.remote or main.menu_for(pl.slot):
			continue
		var p = pl.pet
		# The buried incline's world position crosses unrelated visible regions.
		# Do not report any of those places as visited while the rider is inside.
		if p.has_meta("jade_incline_ride"):
			beat("incline", p)
			continue
		var at: Vector3 = p.global_position
		if at.z < -27.0 and at.z > -49.0 and at.y > -8.0 and absf(at.x) < 35.0:
			_scenery("terrace", p)
		if at.z < lv.CLIFF_Z + 9.0 and at.z > lv.CLIFF_Z - 13.0 and at.y > -8.0 and at.y < 5.0 and absf(at.x) < 22.0: _scenery("cliff", p)
		if at.z < lv.ICE_Z + 8.0 and at.z > lv.ICE_Z and absf(at.x) < 20.0: _scenery("ice", p)
		if at.z < lv.CHASM_Z0 + 7.0 and at.z > lv.CHASM_Z0 and absf(at.x) < 20.0: _scenery("chasm", p)
		if at.z < -152.0 and at.z > -240.0 and at.y > -8.0 and absf(at.x) < 55.0:
			_scenery("summit_way", p)
		if FARM.BOX.has_point(Vector2(at.x, at.z)) and at.x > 48.0 and at.z > -4.0:
			if at.y > 19.0: _scenery("terraces_top", p)
			elif at.y > 4.5: _scenery("farm", p)
		if Vector2(at.x - MedusaHollow.CENTER.x, at.z - MedusaHollow.CENTER.z).length() < 14.0 and absf(at.y - MedusaHollow.CENTER.y) < 4.0: _scenery("shrine", p)
		if at.y > Ridge.PEAK[4] - 1.0 and at.x > Ridge.PEAK[0] and at.x < Ridge.PEAK[2] and at.z > Ridge.PEAK[1] \
				and at.z < Ridge.PEAK[3]: _scenery("cloud_dock", p)
		if at.x > 184.0 and at.x < 340.0 and at.z > -100.0 and at.z < -20.0 and at.y > 30.0 and at.y < 60.0: _scenery("sky_harbour", p)
		if at.y < Valley.Y + 6.0 and at.y > Valley.Y - 30.0 and at.x < -60.0 and at.x > -147.0: _scenery("jade_valley", p)      # (further west is the bog, and a place he won't mention)
		if at.y < Valley.Y + 2.0 and at.y > Valley.Y - 3.0 and preload("res://scripts/world/bog_land.gd").covers(at.x, at.z) and at.x > -201.0: _scenery("honey_bog", p)
		if at.y > 93.0 and at.y < 114.0 and Vector2(at.x + 101.0, at.z + 572.0).length() < 28.0: _scenery("lantern_pass", p)
		if at.y > 66.0 and at.y < 95.0 and at.x < -62.0 and MONKS.covers(at.x, at.z): _scenery("monk_forest", p)              # (inside their gate)
		for pk in [["monastery", "monastery"], ["gloom", "gloom"]]:
			var pd: Array = HighMountain.PADS[pk[0]]
			if absf(at.y - pd[2]) < 6.0 and Vector2(at.x - pd[0], at.z - pd[1]).length() < pd[3] * 0.8: _scenery(pk[1], p)
		if absf(at.y - GoatShrine.TOP.y) < 3.0 and Vector2(at.x - GoatShrine.TOP.x, at.z - GoatShrine.TOP.z).length() < GoatShrine.R: _scenery("goat_shrine", p)
		if Vector2(at.x - JadeMine.MOUTH.x, at.z - JadeMine.MOUTH.z).length() < 16.0 and absf(at.y - JadeMine.MOUTH.y) < 6.0: _scenery("rockfall", p)
		if at.y > HIGH_LAKE.y - 3.0 and at.y < HIGH_LAKE.y + 14.0 and Vector2(at.x - HIGH_LAKE.x, at.z - HIGH_LAKE.z).length() < 62.0: _scenery("high_lake", p)
		if at.y < JadeMine.INSIDE.y + 20.0 and at.y > JadeMine.INSIDE.y - 5.0 and absf(at.x - JadeMine.INSIDE.x) < 30.0: _scenery("mine", p)
	var pt = main.folk.patrol if main.folk and "patrol" in main.folk else null
	if pt and pt.cop and not said.has("patrol"):
		for pl in main.players:
			if not pl.remote and not pl.leaving and not main.menu_for(pl.slot) and not pl.pet.has_meta("jade_incline_ride") and pl.pet.global_position.distance_to(pt.cop.global_position) < 7.0:
				_scenery("patrol", pl.pet)
	for pl in main.players:                                                # (each has their own purse: ten of your own, not between you)
		if not pl.remote and Game.gold_for(pl.slot) >= 10: beat("gold10", pl.pet); break
	if main.day and main.day.dusk() > 0.9: _scenery("night1")
	if main.weather and main.weather.kind == "blizzard" and main.weather.mix > 0.6: _scenery("storm1")
	_guide(dt)
	# standing about for ages
	var moving: bool = main.players.any(func(pl): return pl.pet.has_meta("jade_incline_ride") or Vector2(pl.pet.velocity.x, pl.pet.velocity.z).length() > 0.5)
	still_t = 0.0 if moving else still_t + dt
	if still_t > 45.0:
		still_t = 0.0
		beat("idle")


## Legacy approximate scenery commentary is optional; precise map arrivals still use beat().
func _scenery(name_: String, pet = null) -> bool:
	if not _ambient_ready():
		return false
	if beat(name_, pet):
		ambient_next = clock + AMBIENT_GAP
		return true
	return false


## Nothing new for a while: the story's moved on, so start the clock again.
func progress() -> void:
	lost_t = 0.0
	hints = 0


## The guide. When nothing's moved the story along for a while (or they've wandered right off), say what's next;
## and if that doesn't do it, again, a bit crosser each time: a nudge, a sigh, a sulk, then the hint again.
func _guide(dt: float) -> void:
	if not VOICE_SCENE_GATE.quest_narration_ready(main,Game.opening_chapter):
		progress()
		return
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
		"doored": beat("doored", p)
		"dived": beat("dived", p)
		"honey": beat("honey1", p)
		"scoot": beat("scoot1", p)
		"charge": beat("charge1", p)
		"glide": beat("glide1", p)
		"squished":
			if p == main.larry:
				squishes += 1
				if squishes == 3:
					beat("squish3", p)


## What he's already said, for the save: coming back tomorrow, he doesn't introduce Jade Valley all over again.
func to_save() -> Array:
	return said.keys().filter(func(b): return not AGAIN.has(b) and not b in ["start", "join", "leave", "nextday"] and not b.begins_with("hint_"))


func restore(told) -> void:
	if told is Array:
		for b in told:
			if b is String and LINES.has(b):
				said[b] = clock; voiced[b] = clock
				for slot in range(1, 6):
					local_said["%d:%s" % [slot, b]] = clock
