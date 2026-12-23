extends RefCounted
## Pause-only presentation helpers and a read-only projection of the live game.
## The shared pouch, story, side jobs, and per-seat powers already live in
## their respective systems; the journal must never create or award items.
const INK := Color("#121418")
const SURFACE := Color("#1E2128")
const KEY := Color("#2C3039")
const TEXT := Color("#E8EAF0")
const BLUE := Color("#5A9CFF")
const HONEY := Color("#FFD23F")
const GREEN := Color("#3DD68C")
const VIOLET := Color("#A47CFF")
const TEAL := Color("#2CCFCF")
const RED := Color("#FF5A5A")
const DIM := Color("#A2ADBE")
static var _icons := {}

static func box(fill: Color, edge: Color, pad := 12, radius := 12) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.content_margin_left = pad; b.content_margin_right = pad
	b.content_margin_top = pad*.64; b.content_margin_bottom = pad*.64
	return b

## Carved lacquered timber with inlaid jade corners and a dark Midnight interior.
static func carved_frame() -> StyleBoxTexture:
	var key := "carved_frame"
	if not _icons.has(key):
		var xml := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96"><defs><linearGradient id="wood" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#604538"/><stop offset=".5" stop-color="#2e2424"/><stop offset="1" stop-color="#574033"/></linearGradient></defs><rect x="1" y="1" width="94" height="94" rx="14" fill="url(#wood)" stroke="#ac825c" stroke-width="2"/><rect x="11" y="11" width="74" height="74" rx="7" fill="#121418" stroke="#a18150" stroke-opacity=".7"/><path d="M5 31V5h26M65 5h26v26M91 65v26H65M31 91H5V65" fill="none" stroke="#3a8c7d" stroke-width="3"/><path d="M7 16l9-9 9 9-9 9zm64 0l9-9 9 9-9 9zM7 80l9-9 9 9-9 9zm64 0l9-9 9 9-9 9z" fill="none" stroke="#d7b975" stroke-width="1.2"/><path d="M29 6h38M6 29v38M90 29v38M29 90h38" stroke="#896148" stroke-width="2"/></svg>'
		var im:=Image.new();im.load_svg_from_string(xml,1.)
		_icons[key]=ImageTexture.create_from_image(im)
	var b:=StyleBoxTexture.new()
	b.texture=_icons[key]
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		b.set_texture_margin(side,32.)
		b.set_content_margin(side,24. if side in [SIDE_LEFT,SIDE_RIGHT] else 18.)
	return b

static func section(text: String, color: Color = BLUE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color",color)
	label.add_theme_constant_override("outline_size",0)
	return label

static func note(text: String, size := 19, tint := DIM) -> Label:
	var label := Label.new(); label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",tint)
	label.add_theme_constant_override("outline_size",0)
	return label

static func button_style(button: Button, accent: Color, primary := false) -> void:
	var fill := accent.darkened(.80) if primary else SURFACE
	var b := box(fill,accent.darkened(.50),14,12)
	b.border_width_left=3
	var h := box(accent.darkened(.68),accent,14,12); h.border_width_left=3
	var f := box(Color.TRANSPARENT,accent,14,12); f.set_border_width_all(3)
	button.add_theme_stylebox_override("normal",b)
	button.add_theme_stylebox_override("hover",h)
	button.add_theme_stylebox_override("pressed",h)
	button.add_theme_stylebox_override("focus",f)
	button.add_theme_color_override("font_pressed_color",TEXT)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT

## Original, simple inventory silhouettes: color is reinforcement, text is
## always present. No copyrighted UI artwork and no imported icon font.
static func icon(kind: String, tint: Color) -> Texture2D:
	var id := kind+":"+tint.to_html(false)
	if _icons.has(id): return _icons[id]
	var shapes := {
		"honey": '<path d="M14 9h20l-2 7c8 4 10 9 10 16 0 8-6 11-18 11S6 40 6 32c0-7 2-12 10-16z"/><rect x="12" y="7" width="24" height="7" rx="3"/><path d="M15 29h18v7H15z" fill="#121418"/>',
		"gold": '<circle cx="24" cy="24" r="18"/><circle cx="24" cy="24" r="13" fill="none" stroke="#121418" stroke-width="2"/><path d="M24 14l7 10-7 10-7-10z" fill="#121418"/>',
		"map": '<path d="M5 12l13-4 12 4 13-4v31l-13 4-12-4-13 4z"/><path d="M18 8v31m12-27v31M11 19l8-4 10 13 8-6" fill="none" stroke="#121418" stroke-width="2.5" stroke-linejoin="round"/>',
		"power": '<path d="M28 3L8 27h14l-3 18 21-27H26z"/>',
		"cargo": '<rect x="6" y="8" width="36" height="32" rx="3"/><path d="M6 16h36M6 32h36M16 8v32m16-32v32" stroke="#121418" stroke-width="3"/>',
		"outfit": '<path d="M15 7l9 4 9-4 11 9-6 10-6-4v20H16V22l-6 4-6-10z"/>',
		"tarot": '<rect x="12" y="5" width="26" height="38" rx="3" transform="rotate(10 24 24)"/><path d="M24 12l4 10 11 2-11 3-4 10-4-10-10-3 10-2z" fill="#121418"/>',
		"pet": '<ellipse cx="24" cy="31" rx="13" ry="10"/><circle cx="10" cy="15" r="5"/><circle cx="21" cy="11" r="5"/><circle cx="32" cy="12" r="5"/><circle cx="41" cy="19" r="5"/>',
		"dungeon": '<path d="M7 43V17Q7 4 24 4t17 13v26z"/><path d="M14 43V21q0-10 10-10t10 10v22" fill="#121418"/><path d="M24 17v26" stroke="currentColor" stroke-width="3"/>',
		"people": '<circle cx="16" cy="13" r="7"/><circle cx="34" cy="15" r="6"/><path d="M3 41v-8q0-12 13-12t13 12v8zm26 0v-8q0-7-3-11 17-3 18 10v9z"/>',
		"gear": '<path d="M20 4h8l2 6 5 2 6-3 5 7-4 5v5l4 5-5 7-6-3-5 2-2 7h-8l-2-7-5-2-6 3-5-7 4-5v-5l-4-5 5-7 6 3 5-2z"/><circle cx="24" cy="24" r="8" fill="#121418"/>',
		"quest": '<path d="M10 5h28v38H10z"/><path d="M17 15h14m-14 9h14m-14 9h9" stroke="#121418" stroke-width="3" stroke-linecap="round"/>',
	}
	var xml := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" fill="#'+tint.to_html(false)+'" color="#'+tint.to_html(false)+'">'+str(shapes.get(kind,shapes.quest))+'</svg>'
	var image := Image.new()
	image.load_svg_from_string(xml,1.0)
	var texture := ImageTexture.create_from_image(image)
	_icons[id]=texture
	return texture

## A static read-only display; no focusable fake actions or "locked" awards.
static func card(parent: Control, kind: String, title: String, color: Color, detail := "", value := "") -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := box(SURFACE,color.darkened(.68),11,12); skin.border_width_left=3
	panel.add_theme_stylebox_override("panel",skin)
	parent.add_child(panel)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation",10); panel.add_child(row)
	var img := TextureRect.new(); img.texture=icon(kind,color); img.custom_minimum_size=Vector2(36,36)
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.size_flags_vertical=Control.SIZE_SHRINK_CENTER; row.add_child(img)
	var body := VBoxContainer.new(); body.add_theme_constant_override("separation",3)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row.add_child(body)
	var heading:=note(title,20,TEXT); body.add_child(heading)
	var description:=note(detail,17,DIM); body.add_child(description)
	description.visible=not detail.is_empty()
	var count:=note(value,24,color); count.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	count.autowrap_mode=TextServer.AUTOWRAP_OFF; count.size_flags_horizontal=Control.SIZE_SHRINK_END
	count.size_flags_vertical=Control.SIZE_SHRINK_CENTER; row.add_child(count)
	count.visible=not value.is_empty()
	return {"panel":panel,"heading":heading,"detail":description,"value":count,"icon":img,"body":body}

static func update(c: Dictionary, detail: String, value := "") -> void:
	c.detail.text=detail; c.detail.visible=not detail.is_empty()
	c.value.text=value; c.value.visible=not value.is_empty()

static func snapshot(main, slot: int) -> Dictionary:
	var guest: bool=main!=null and main.guest
	var wallet_slot:int=main.net.my_slot if guest and main.net and main.net.my_slot>0 else (0 if guest else slot)
	var story = main.story if main else null
	var quests = main.quests if main else null
	var pl = main.player(slot) if main else null
	var pet = pl.pet if pl else null
	var power: String = pet.power if pet else ""
	var remaining := maxf(0.0,pet.power_until-pet.power_t) if pet and power in ["honey","gloves","giant"] else 0.0
	var state := {"guest":guest,"wallet_ready":wallet_slot>0,"gold":Game.gold_for(wallet_slot) if wallet_slot>0 else 0,"honey":Game.honey_for(wallet_slot) if wallet_slot>0 else 0,"found":story.found if story else 0,
		"parts":Story.PIECES,"beaten":story.beaten if story else false,"fight":story.fight if story else false,
		"hunger":story.hunger if story else Story.BEAR_HUNGER,"power":power,"remaining":remaining,"jobs":[],"cargo":[],"where":"Uncharted ground"}
	if main and main.exploration_map:
		var chart: Dictionary=main.exploration_map.snapshot(slot)
		for place: Dictionary in chart.get("entries",[]):
			if place.id==chart.get("marker_id",""): state.where=place.title; break
	# Host holds campaign quest progress. The guest receives only its own wallet.
	if guest or not quests: return state
	var jobs: Array = state.jobs
	var cargo: Array = state.cargo
	for id in ["delivery","hat"]:
		var stage: String=quests.state.get(id,"")
		if stage.is_empty(): continue # Not accepted: no unrevealed destination.
		var assigned: int=quests.carrier_seat.get(id,1)
		var carrier := _carrier_slot(main,assigned)
		var carrying := "Player %d (covering Player %d)"%[carrier,assigned] if carrier!=assigned else "Player %d"%carrier
		var title: String="Honey for the monks" if id=="delivery" else "Old Wen's missing hat"
		var objective: String="Carry Bo's honey crate to Abbot Gyal." if id=="delivery" else ("Return the recovered hat to Old Wen." if quests.hat_recovered else "Recover Wen's windblown hat at the Spires.")
		jobs.append({"id":id,"title":title,"detail":"Reward collected." if stage=="done" else "%s • Next: %s"%[carrying,objective],"status":"Completed" if stage=="done" else "Active"})
		if stage=="on" and carrier==slot:
			if id=="delivery": cargo.append("Bo's honey crate")
			elif quests.hat_recovered: cargo.append("Old Wen's hat")
	var bell=quests.rocco_job
	if is_instance_valid(bell) and bell.stage>0:
		var objective: String="Find the red-ribbon bell clapper." if bell.stage==1 else "Return the clapper to Ringside Rocco."
		var assigned: int=bell.carrier_seat
		var carrier := _carrier_slot(main,assigned)
		var carrying := "Player %d (covering Player %d)"%[carrier,assigned] if carrier!=assigned else "Player %d"%carrier
		jobs.append({"id":"rocco","title":"Rocco's missing bell clapper","detail":"Reward collected." if bell.stage==3 else "%s • Next: %s"%[carrying,objective],"status":"Completed" if bell.stage==3 else "Active"})
		if bell.stage==2 and carrier==slot: cargo.append("Rocco's bell clapper")
	return state


## Match the quest system's actual fallback when a saved carrier seat is absent.
static func _carrier_slot(main, assigned: int) -> int:
	var carrier = load("res://scripts/quest_carrier_seats.gd").pet_for(main,assigned)
	for player in main.players:
		if player.pet==carrier and carrier!=null: return player.slot
	return assigned
