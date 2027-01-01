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
const DIM := Color("#B3BFCD")
static var _icons := {}
const FIELD_BOOK := preload("res://scripts/pause_fieldbook.gd")
const OPENING := preload("res://scripts/opening_chapter_state.gd")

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
	return FIELD_BOOK.book()

static func section(text: String, color: Color = BLUE) -> Label:
	var label := Label.new()
	label.text = text
	FIELD_BOOK.heading(label,21)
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
	button.add_theme_stylebox_override("normal",FIELD_BOOK.plaque(accent,"primary" if primary else "normal"))
	for style in ["hover","pressed","focus","disabled"]:
		button.add_theme_stylebox_override(style,FIELD_BOOK.plaque(accent,style))
	for state in ["font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		button.add_theme_color_override(state,Color("#F2F7FA"))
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
	var hex:=tint.to_html(false)
	var xml := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 48 48"><defs><linearGradient id="shine" x2="0" y2="1"><stop stop-color="#'+tint.lightened(.53).to_html(false)+'"/><stop offset=".75" stop-color="#'+hex+'"/><stop offset="1" stop-color="#'+tint.darkened(.35).to_html(false)+'"/></linearGradient></defs><rect x="2" y="2" width="44" height="44" rx="9" fill="#121b1e" stroke="#'+tint.darkened(.40).to_html(false)+'"/><path d="M10 4h28" stroke="#'+hex+'" stroke-opacity=".55"/><g transform="translate(5 5) scale(.8)" fill="url(#shine)" color="#'+hex+'">'+str(shapes.get(kind,shapes.quest))+'</g></svg>'
	var image := Image.new()
	image.load_svg_from_string(xml,1.0)
	var texture := ImageTexture.create_from_image(image)
	_icons[id]=texture
	return texture

## A static read-only display; no focusable fake actions or "locked" awards.
static func card(parent: Control, kind: String, title: String, color: Color, detail := "", value := "") -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var skin := FIELD_BOOK.plaque(color,"normal",11.,9)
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
		"hunger":story.hunger if story else Story.BEAR_HUNGER,"power":power,"remaining":remaining,"jobs":[],"cargo":[],"where":"Uncharted ground","opening":{},"tarot":{}}
	if main and main.exploration_map:
		var chart: Dictionary=main.exploration_map.snapshot(slot)
		for place: Dictionary in chart.get("entries",[]):
			if place.id==chart.get("marker_id",""): state.where=place.title; break
	# Host holds campaign progress; guest receives only its own wallet and Tarot.
	if guest:
		if main.net and main.net.get("guest_opening") is Dictionary:state.opening=main.net.guest_opening
		if main.net and main.net.get("guest_tarot_entry") is Dictionary and main.net.get("guest_tarot_cards") is Array:state.tarot=tarot_projection(main.net.guest_tarot_entry,main.net.guest_tarot_cards)
		if main.net and main.net.get("guest_side_jobs") is Array:
			state.jobs=main.net.guest_side_jobs;state.cargo=main.net.guest_side_cargo
		return state
	state.opening=opening_snapshot(main,slot)
	state.tarot=tarot_snapshot(slot)
	if not quests:return state
	var ordinary:=ordinary_jobs_projection(main,slot)
	state.jobs=ordinary.jobs;state.cargo=ordinary.cargo
	return state


## Lightweight projection shared by the local menu and authoritative LAN.
## No map discovery, opening-story inspection or world asset creation here.
# One ordinary job catalog order for the live projection and menu card/guide
# creation. Rocco's special nonrepeatable job is separate below.
const SIDE_JOB_IDS := ["delivery","hat","cheeks_drill","tiny_snowman","carl_milk_run","kids_hide_seek","bean_tag_challenge","gomez_barrel","granny_chimes","alf_band_practice","alf_honey_weed","purrcy_berry_errand","purrcy_gold_trick","walter_ground_school","casey_spare_jug","ralph_missing_creel","belton_footwork","moo_shu_patrol","pip_rope_practice","rusty_loading","wu_lunch_cover","tenzo_stillness","croaker_laughing_fit","ja_wu_perimeter_test"]

static func ordinary_jobs_projection(main,slot:int)->Dictionary:
	var jobs:Array=[]
	var cargo:Array=[]
	var quests=main.quests
	if not is_instance_valid(quests):return {"jobs":jobs,"cargo":cargo}
	for id in SIDE_JOB_IDS:
		var stage: String=quests.state.get(id,"")
		if stage.is_empty(): continue # Not accepted: no unrevealed destination.
		var assigned: int=quests.carrier_seat.get(id,1)
		var carrier := _carrier_slot(main,assigned,id)
		if (stage=="done" and quests.completed_seats.get(id,1)!=slot) or (stage=="on" and assigned!=slot and carrier!=slot):continue
		var carrying := "Player %d (covering Player %d)"%[carrier,assigned] if carrier!=assigned else "Player %d"%carrier
		var title: String="Honey for the monks" if id=="delivery" else ("Cheeks’ hurdle drill" if id=="cheeks_drill" else "Old Wen's missing hat")
		var objective: String="Carry Bo's honey crate to Abbot Gyal." if id=="delivery" else ("Return the recovered hat to Old Wen." if quests.hat_recovered else "Recover Wen's windblown hat at the Spires.")
		if id=="cheeks_drill":objective="Report to Cheeks." if quests.trial_done else "Cross the three logs in order at the training course."
		if id=="tiny_snowman":
			title="Tiny’s snowman"
			objective=quests.snowman_objective()
		if id=="carl_milk_run":
			title="Carl’s milk run"
			objective="Deliver Auntie Clover’s sealed milk pail to Carl’s warm milk stall."
		if id=="alf_band_practice":
			title="Alf’s band practice"
			objective=quests.alf_objective()
		if id=="granny_chimes":
			title="Granny’s wind chimes"
			objective=quests.granny_objective()
		if id=="gomez_barrel":
			title="Gomez’s barrel fire"
			objective=quests.gomez_objective()
		if id=="kids_hide_seek":
			title="Hide and seek with the kids"
			objective=quests.hide_objective()
		if id=="bean_tag_challenge":
			title="Bean’s tag challenge"
			objective=quests.bean_tag.objective()
		if quests.k_is_terrace(id):
			title=quests.terrace_jobs.title(id);objective=quests.terrace_jobs.objective(id)
		if quests.k_is_anti(id):
			if (stage=="done" and quests.completed_seats.get(id,0)!=slot) or (stage=="on" and assigned!=slot):continue
			title=quests.anti.title(id);objective=quests.anti.objective(id)
		jobs.append({"id":id,"title":title,"detail":(quests.anti.result(id) if quests.k_is_anti(id) else "Reward collected.") if stage=="done" else "%s • %d min left • Next: %s"%[carrying,quests.remaining_minutes(id),objective],"status":"Completed" if stage=="done" else "Active"})
		if stage=="on" and carrier==slot:
			if id=="delivery": cargo.append("Bo's honey crate")
			elif id=="carl_milk_run":cargo.append("Clover’s sealed milk pail")
			elif id=="gomez_barrel" and quests.gomez_phase()==1:cargo.append("Gomez’s split logs")
			elif id=="hat" and quests.hat_recovered: cargo.append("Old Wen's hat")
			elif quests.k_is_anti(id) and quests.anti.has_cargo(id):cargo.append(quests.anti.cargo_name(id))
			elif quests.k_is_terrace(id) and quests.terrace_jobs.has_cargo(id):cargo.append(quests.terrace_jobs.cargo_name(id))
	var bell=quests.rocco_job
	if is_instance_valid(bell) and bell.stage>0:
		var objective: String="Find the red-ribbon bell clapper." if bell.stage==1 else "Return the clapper to Ringside Rocco."
		var assigned: int=bell.carrier_seat
		var carrier := _carrier_slot(main,assigned,"rocco")
		# The bell job is personal too. While active, preserve the real local
		# fallback carrier; once paid, show it only to the recorded owner.
		if slot!=assigned and (bell.stage==3 or slot!=carrier):
			return {"jobs":jobs,"cargo":cargo}
		var carrying := "Player %d (covering Player %d)"%[carrier,assigned] if carrier!=assigned else "Player %d"%carrier
		jobs.append({"id":"rocco","title":"Rocco's missing bell clapper","detail":"Reward collected." if bell.stage==3 else "%s • Next: %s"%[carrying,objective],"status":"Completed" if bell.stage==3 else "Active"})
		if bell.stage==2 and carrier==slot: cargo.append("Rocco's bell clapper")
	return {"jobs":jobs,"cargo":cargo}


## Match the quest system's actual fallback when a saved carrier seat is absent.
static func _carrier_slot(main, assigned: int, job:="") -> int:
	var quests=main.quests
	var carrier=quests._job_pet(job) if is_instance_valid(quests) and quests.JOBS.has(job) else load("res://scripts/quest_carrier_seats.gd").pet_for(main,assigned,not (job=="rocco" and quests.rocco_job.remote_claim))
	for player in main.players:
		if player.pet==carrier and carrier!=null: return player.slot
	return assigned


## Shared local chapter, not a player-owned copy. Never create a quest from
## a menu visit, atlas discovery, a legacy save or a missing cast model.
static func opening_snapshot(main, slot: int) -> Dictionary:
	var chapter = Game.opening_chapter
	if not chapter.enrolled():return {}
	if chapter.complete():
		return {"detail":"Opening chapter complete.","status":"Completed"}
	var stage: String=chapter.stage()
	var ordinal := [OPENING.AMBUSH,OPENING.QUEEN,OPENING.MAYOR,OPENING.JOURNEY,OPENING.REVEAL].find(stage)+1
	var objective: String=chapter.objective()
	if stage==OPENING.JOURNEY:
		match chapter.route_leg():
			0:objective="Leave Jade Valley through the gate with the group."
			1:objective="Follow the road with the group to the Queen's cave."
			2:objective="Walk through the cave passage to the overlook."
	if stage==OPENING.AMBUSH:objective="Enter Jade Valley's gate street and defeat the entire ambush."
	if chapter.pending_native_source(main):
		return {"detail":"Travel toward Jade Valley. Its original story actors and street will be checked before entry.","status":"Travel to Jade Valley"}
	if not chapter.world_certified(main) or (main.net!=null and main.net.mode not in [0,1]):
		return {"detail":"Saved step %d: %s Waiting for the world and story cast."%[ordinal,objective],"status":"Paused"}
	var lead := "You lead the group." if slot==1 else "Follow Player 1's lead."
	return {"detail":objective+" "+lead,"status":"%d / 5"%ordinal}

## The real mansion pickup starts a personal card record. The activation
## and arena hooks are still dormant in the assembled game, so show only
## that recorded progress, never an unimplemented destination or reward.
static func tarot_snapshot(slot: int) -> Dictionary:
	return tarot_projection(Game.tarot_progression.state(slot),Game.tarot_for(slot))

static func tarot_projection(entry:Dictionary,cards:Array)->Dictionary:
	if entry.is_empty():return {}
	var id:int=int(entry.get("card",0))
	if id not in cards and entry.get("phase")!="dropped":return {}
	var phase:String=entry.get("phase","")
	var sealed:Array=entry.get("sealed",[])
	var detail: String="Bring Tarot #%d to Medusa in her hidden Hollow. Interact to activate the key."%id
	var status: String="Visit Medusa"
	if id==2 and phase=="found":detail="Take Tarot #2 to Medusa in her hidden Hollow. The next summoning is not open yet."
	if id==1:
		return {"detail":"Return to Rider–Waite mansion and reclaim the dropped card." if phase=="dropped" else "Defeat Moldfang in Rider–Waite mansion. You may leave and return, but Moldfang recovers.", "status":"Recover dropped Tarot #1" if phase=="dropped" else "Mansion battle"}
	if phase=="activated":
		status="Activated"
		var destination: String={1:"Honey Bog's brewing spur",3:"the Queen's cave"}.get(id,"its assigned entrance")
		detail="Tarot #%d is awake. Summoning site: %s. The normal encounter entrance is not connected yet."%[id,destination]
	if not sealed.is_empty():detail+=" Sealed cards recorded: %d."%sealed.size()
	return {"detail":detail,"status":status}
