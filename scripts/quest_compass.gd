extends Node3D
## A collected torn map, brought out as a little physical compass. Per local seat,
## no HUD. Consumable stock is separate from permanent story discoveries;
## it only points at genuine active objectives.
const ROCCO := preload("res://scripts/rocco_bell_quest.gd")
const IDS := ["opening", "story", "delivery", "hat", "cheeks_drill", "tiny_snowman", "carl_milk_run", "kids_hide_seek", "gomez_barrel", "granny_chimes", "alf_band_practice", "alf_honey_weed", "purrcy_berry_errand", "purrcy_gold_trick", "walter_ground_school", "casey_spare_jug", "ralph_missing_creel", "belton_footwork", "moo_shu_patrol", "pip_rope_practice","rusty_loading", "rocco", "tarot_medusa"]
var main
var _selected := {}
var _pending := {}
var _markers := {}
var _clock := 0.0
var _stocks := {}
# Lifetime purchased credits belong to numbered seats; they never discover story scraps.
const MAX_PURCHASED := 2147483647
var _purchased := {}
var _credited := 0
var _collected := {}
var _pickups := {}
# Guest state is a projection only, never written into saved stock or quest state.
var _remote_view: Dictionary = {}
var _guest_marker: Node3D

func guest_ready() -> bool:
	return not _remote_view.is_empty()

func guest_map_mask() -> int:
	return int(_remote_view.get("mask",0))

func clear_remote_view() -> void:
	_remote_view.clear()
	if is_instance_valid(_guest_marker):_guest_marker.queue_free()
	_guest_marker=null

func apply_remote_view(row: Dictionary) -> void:
	if not is_instance_valid(main) or not main.guest:return
	_remote_view=row.duplicate(true)
	var collected:Array=row.get("collected",[])
	for id in _pickups.keys():
		if id in collected:
			_pickups[id].queue_free()
			_pickups.erase(id)

func projection_for(slot: int) -> Dictionary:
	var options:Array[String]=[]
	for id in IDS:
		if _quest_active(id,slot) and target_position(slot,id).is_finite():options.append(id)
	var chosen := saved_quest(slot)
	var at := target_position(slot,chosen) if not chosen.is_empty() else Vector3.INF
	return {"count":available_fragments(slot),"chosen":chosen,"target":at if at.is_finite() else null,
		"options":options,"mask":main.story.save_map() if is_instance_valid(main.story) else 0,"collected":_collected.keys()}

func _guest_local_slot(slot:int)->bool:
	return is_instance_valid(main) and main.guest and slot==1 and is_instance_valid(main.net) and main.net.is_guest()

func _seat_marker(slot:int)->void:
	var pl=_seat(slot)
	if pl!=null and not pl.remote and not _markers.has(slot):_markers[slot]=_make_marker(slot)

func _update_guest_marker()->void:
	var active:bool=_guest_local_slot(1) and main.is_playing() and _remote_view.get("target") is Vector3 and _remote_view.get("target").is_finite()
	if not active:
		if is_instance_valid(_guest_marker):_guest_marker.hide()
		return
	var pl=main.player(1)
	if pl==null or pl.leaving or not is_instance_valid(pl.pet):return
	if not is_instance_valid(_guest_marker):_guest_marker=_make_marker(1)
	_update_marker(_guest_marker,pl.pet,_remote_view.target,1,true)

# Stable IDs at actual town residents' walkable home positions. Extra slips
# are ordinary travel paper, not the three permanent pieces of the old map.
const PICKUP_ANCHORS := {
	"lantern-market": "Rusty", "lantern-terrace": "Granny Ram",
	"jade-market": "Stallkeeper Lan", "jade-camp": "Dusty the Wanderer",
	"lantern-pass": "Lantern Seller Mei", "lantern-inn": "Innkeeper Bo",
	"monastery": "Sister Dawa", "monastery-abbot": "Abbot Gyal",
	"bear-summit": "Ringside Rocco",
}

func available_fragments(slot: int = 1) -> int:
	return int(_remote_view.get("count",0)) if _guest_local_slot(slot) else (0 if is_instance_valid(main) and main.guest else int(_stocks.get(slot, 0)))

func _owner_slot(body) -> int:
	if not is_instance_valid(main) or not main.is_playing() or main.guest:
		return 0
	for pl in main.players:
		if pl.pet == body and not pl.leaving and body is Pet and body.controlled and not body.puppet:
			return int(pl.slot)
	return 0

func _credit(slot: int) -> void:
	if slot >= 1 and slot <= 5:
		_stocks[slot] = available_fragments(slot) + 1

# Called only by the real vendor transaction, after authenticating its buyer.
func can_buy_fragment(slot: int, customer) -> bool:
	return slot >= 1 and slot <= 5 and _owner_slot(customer) == slot and customer is Pet and Game.wallet_owner(customer) == slot and not customer.fainted and not customer.roster_dormant and customer.bubble_visit == null and int(_purchased.get(slot, 0)) < MAX_PURCHASED

func credit_purchase(slot: int) -> void:
	if not is_instance_valid(main) or main.guest:return
	if slot >= 1 and slot <= 5 and int(_purchased.get(slot, 0)) < MAX_PURCHASED:
		_purchased[slot] = int(_purchased.get(slot, 0)) + 1
		_credit(slot)

func _safe_count(value: Variant, cap: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or value != floor(value):
		return 0
	return int(clampf(float(value), 0.0, float(cap)))

func credit_story(index: int, collector) -> void:
	if not is_instance_valid(main) or main.guest:return
	if index >= 0 and index < 3 and not (_credited & (1 << index)):
		_credited |= 1 << index
		_credit(_owner_slot(collector))

func to_save() -> Dictionary:
	if is_instance_valid(main) and main.guest:return {}
	var tracked := {}
	# Read the reserved paid selection regardless of whether that seat or its
	# target is presently loaded. Quest completion, not absence, ends payment.
	for slot in _pending.keys() + _selected.keys():
		var id := saved_quest(slot)
		if not id.is_empty():
			tracked[str(slot)] = id
	var stocks := {}
	var purchased := {}
	for slot in range(1,6):
		stocks[str(slot)] = available_fragments(slot)
		purchased[str(slot)] = int(_purchased.get(slot, 0))
	return {"stocks": stocks, "purchased": purchased, "credited": _credited, "collected": _collected.keys(), "tracked": tracked}

func restore(data, legacy_mask: int) -> void:
	if is_instance_valid(main) and main.guest:return
	for slot in _selected.keys():
		clear_quest(slot)
	_pending.clear()
	_collected.clear()
	_credited = legacy_mask & 7
	_stocks.clear()
	_purchased.clear()
	if data is Dictionary and (data.has("stock") or data.has("stocks")):
		_credited |= int(data.get("credited", 0)) & 7
		var taken = data.get("collected", [])
		if taken is Array:
			for id in taken:
				if id is String and PICKUP_ANCHORS.has(id):
					_collected[id] = true
		var credits := _collected.size()
		for i in 3:
			if _credited & (1 << i):
				credits += 1
		var stocks = data.get("stocks", {})
		if stocks is Dictionary and data.has("stocks"):
			# Purchased credits are strictly seat-local. Only the finite world
			# pickup allowance is pooled when migrating old saves in seat order.
			var bought = data.get("purchased", {})
			for slot in range(1,6):
				var paid := _safe_count(bought.get(str(slot), bought.get(slot, 0)), MAX_PURCHASED) if bought is Dictionary else 0
				_purchased[slot] = paid
				var amount := _safe_count(stocks.get(str(slot),stocks.get(slot,0)), credits + paid)
				_stocks[slot] = amount
				credits -= maxi(0, amount - paid)
		else:
			# Previous campaign-wide inventory belongs to primary seat only.
			_stocks[1] = clampi(int(data.get("stock", 0)), 0, credits)
		var tracked = data.get("tracked", {})
		if tracked is Dictionary:
			for key in tracked:
				var slot := int(key)
				if slot >= 1 and slot <= 5 and tracked[key] in IDS:
					_pending[slot] = tracked[key]
	else:
		# Existing saves already found story scraps, so grant each once.
		for i in 3:
			if _credited & (1 << i):
				_credit(1)
	_refresh_pickups()

func _refresh_pickups() -> void:
	for id in _pickups.keys():
		if _collected.has(id):
			_pickups[id].queue_free()
			_pickups.erase(id)
	_build_pickups.call_deferred()

func _build_pickups() -> void:
	if not is_instance_valid(main) or not is_instance_valid(main.folk):
		return
	for id in PICKUP_ANCHORS:
		if _collected.has(id) or _pickups.has(id) or (main.guest and id in _remote_view.get("collected",[])):
			continue
		var npc = main.folk.by_name.get(PICKUP_ANCHORS[id])
		if not _live(npc):
			continue
		var a := Area3D.new()
		a.name = "TravelFragment_" + id
		a.collision_layer = 0
		a.collision_mask = 1
		add_child(a)
		a.global_position = npc.home + Vector3(0, .85, 0)
		a.set_meta("home", a.global_position)
		var cs := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = .85
		cs.shape = sphere
		a.add_child(cs)
		var quad := QuadMesh.new()
		quad.size = Vector2(.68, .56)
		var material := StandardMaterial3D.new()
		material.albedo_texture = load("res://assets/textures/map_piece_2.png")
		material.albedo_color = Color(.90,.78,.52)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = .4
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_part(a,quad,material,Vector3.ZERO).name = "TravelPaper"
		a.body_entered.connect(_collect.bind(id))
		_pickups[id] = a

func _collect(body, id: String) -> void:
	if not body is Pet or not main.is_playing() or main.guest or _collected.has(id) or not _pickups.has(id):
		return
	var owner := _owner_slot(body)
	if owner == 0 or body.puppet or body.fainted or body.bubble_visit != null:
		return
	_collected[id] = true
	_credit(owner)
	_pickups[id].queue_free()
	_pickups.erase(id)
	main._flash("Found a travel map fragment! Use it from your inventory.")


func setup(game):
	main = game
	name = "QuestCompass"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_pickups.call_deferred()
	return self

func _seat(slot: int):
	if not is_instance_valid(main) or main.guest or not main.is_playing():
		return null
	var pl = main.player(slot)
	if pl == null or pl.leaving or not is_instance_valid(pl.pet) or not pl.pet.controlled or pl.pet.puppet:
		return null
	return pl

func _live(n) -> bool:
	return is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion()

func _target(slot: int, quest_id: String):
	var pl = _seat(slot)
	if pl == null:return null
	if quest_id=="tarot_medusa":
		if not _quest_active(quest_id,slot) or not is_instance_valid(main.folk) or not is_instance_valid(main.level) or not is_instance_valid(main.level.hollow):return null
		var med=main.folk.by_name.get("Medusa")
		if _live(med) and med is Npc and med.role=="medusa" and med.char_name=="Medusa" and med.home.distance_to(main.level.hollow.home)<.06:return med
		return null
	if quest_id in ["walter_ground_school","casey_spare_jug","ralph_missing_creel","belton_footwork","moo_shu_patrol","pip_rope_practice","rusty_loading"]:
		return main.quests.terrace_jobs.target(quest_id,slot) if is_instance_valid(main.quests) else null
	if quest_id in ["alf_honey_weed","purrcy_berry_errand","purrcy_gold_trick"]:
		return main.quests.anti.target(quest_id,slot) if is_instance_valid(main.quests) else null
	if not is_instance_valid(main.story):return null
	match quest_id:
		"story":
			if main.story.beaten:
				return null
			if main.story.has_map():
				return main.story.bear if _live(main.story.bear) else null
			var closest = null
			var distance := INF
			for piece in main.story.pieces:
				if not _live(piece):
					continue
				var d: float = pl.pet.global_position.distance_squared_to(piece.global_position)
				if d < distance:
					closest = piece
					distance = d
			return closest
		"delivery":
			if main.quests.state.get("delivery") == "on":
				return main.folk.by_name.get("Abbot Gyal")
		"hat":
			if main.quests.state.get("hat") == "on":
				if main.quests.hat_recovered:
					return main.folk.by_name.get("Old Wen")
				return main.quests.props.get("hat")
		"cheeks_drill":
			if main.quests.state.get("cheeks_drill")=="on":return main.quests.trial_target()
		"tiny_snowman":
			if is_instance_valid(main.quests):return main.quests.snowman_target(slot)
		"carl_milk_run":
			if is_instance_valid(main.quests):return main.quests.milk_target(slot)
		"alf_band_practice":
			if is_instance_valid(main.quests):return main.quests.alf_target(slot)
		"granny_chimes":
			if is_instance_valid(main.quests):return main.quests.granny_target(slot)
		"gomez_barrel":
			if is_instance_valid(main.quests):return main.quests.gomez_target(slot)
		"kids_hide_seek":
			if is_instance_valid(main.quests):return main.quests.hide_target(slot)
		"rocco":
			var job = main.quests.rocco_job
			if is_instance_valid(job):
				if job.stage == ROCCO.Stage.FIND:
					return job.cache
				if job.stage == ROCCO.Stage.RETURN:
					return job.referee
	return null

## Opening guidance is an authored coordinate, not an invented invisible
## scene actor. Existing side jobs keep their real live-node targets.
func target_position(slot: int, quest_id: String) -> Vector3:
	if _guest_local_slot(slot):
		var at = _remote_view.get("target")
		return at if quest_id==_remote_view.get("chosen","") and at is Vector3 else Vector3.INF
	if quest_id=="opening":
		return Game.opening_chapter.guide_point(main,Game) if _seat(slot)!=null else Vector3.INF
	var target = _target(slot,quest_id)
	return target.global_position if _live(target) else Vector3.INF

## Paid selection belongs to the numbered local seat until its genuine
## objective ends or the player puts it away. Missing seats and temporarily
## unloaded destinations must not silently consume a second fragment.
func _quest_active(id: String, slot: int) -> bool:
	if not is_instance_valid(main) or main.guest:
		return false
	match id:
		"tarot_medusa":
			var entry:Dictionary=Game.tarot_progression.state(slot)
			return entry.get("phase","")=="found" and int(entry.get("card",0))>1 and int(entry.get("card",0)) in Game.tarot_for(slot)
		"opening":
			return Game.opening_chapter.enrolled() and not Game.opening_chapter.complete()
		"story":
			return is_instance_valid(main.story) and not main.story.beaten
		"delivery", "hat", "cheeks_drill":
			return is_instance_valid(main.quests) and main.quests.state.get(id) == "on" and int(main.quests.carrier_seat.get(id,1))==slot
		"tiny_snowman", "carl_milk_run", "kids_hide_seek", "gomez_barrel", "granny_chimes", "alf_band_practice","alf_honey_weed","purrcy_berry_errand","purrcy_gold_trick","walter_ground_school","casey_spare_jug","ralph_missing_creel","belton_footwork","moo_shu_patrol","pip_rope_practice","rusty_loading":
			return is_instance_valid(main.quests) and main.quests.state.get(id)=="on" and main.quests.carrier_seat.get(id,0)==slot
		"rocco":
			if is_instance_valid(main.quests):
				var job = main.quests.rocco_job
				return is_instance_valid(job) and job.carrier_seat==slot and job.stage in [ROCCO.Stage.FIND, ROCCO.Stage.RETURN]
	return false

func saved_quest(slot: int) -> String:
	if _guest_local_slot(slot):return str(_remote_view.get("chosen",""))
	var id: String = _selected.get(slot, _pending.get(slot, ""))
	return id if _quest_active(id,slot) else ""

func can_track(slot: int, quest_id: String) -> bool:
	if _guest_local_slot(slot):return available_fragments(slot)>0 and quest_id in _remote_view.get("options",[])
	return available_fragments(slot) > 0 and quest_id in IDS and _quest_active(quest_id,slot) and target_position(slot,quest_id).is_finite()

func select_quest(slot: int, quest_id: String) -> bool:
	if _guest_local_slot(slot):
		return main.net.request_map_guide(quest_id) if can_track(slot,quest_id) else false
	if _seat(slot)==null or not _quest_active(quest_id,slot):return false
	if selected_quest(slot) == quest_id and quest_id != "":
		return true
	# Restored guide may become ready before the next process tick.
	# Reattach the same paid selection rather than spend another fragment.
	var already_paid := saved_quest(slot)==quest_id and not quest_id.is_empty()
	if not target_position(slot,quest_id).is_finite() or (not already_paid and not can_track(slot,quest_id)):
		return false
	if not already_paid:
		_stocks[slot] = available_fragments(slot) - 1
	_pending.erase(slot)
	_selected[slot] = quest_id
	_seat_marker(slot)
	_update(slot, 0.0)
	return true

func clear_quest(slot: int) -> void:
	if _guest_local_slot(slot):
		main.net.request_map_guide("");return
	_pending.erase(slot)
	_selected.erase(slot)
	if _markers.has(slot):
		_markers[slot].hide()
		_markers[slot].queue_free()
		_markers.erase(slot)

func selected_quest(slot: int) -> String:
	var id: String = str(_remote_view.get("chosen","")) if _guest_local_slot(slot) else _selected.get(slot, "")
	if id.is_empty() or (not _guest_local_slot(slot) and not _quest_active(id,slot)) or not target_position(slot,id).is_finite():
		return ""
	return id

func _process(dt: float) -> void:
	_clock += dt
	if main.guest:
		_update_guest_marker();return
	if main.is_playing() and not main.guest:
		for id in _pickups:
			var a: Area3D = _pickups[id]
			if _live(a):
				a.position.y = a.get_meta("home").y + sin(_clock * 1.7 + float(id.hash() % 23)) * .12
				a.rotation.y += dt * .65
	if main.is_playing() and not main.guest:
		for slot in _pending.keys():
			var id: String = _pending[slot]
			if not _quest_active(id,slot):
				_pending.erase(slot)
			elif _seat(slot) != null and target_position(slot,id).is_finite():
				_pending.erase(slot)
				_selected[slot] = id
				_seat_marker(slot)
	for slot in _selected.keys():
		_update(slot, dt)

func _update(slot: int, _dt: float) -> void:
	var pl = _seat(slot)
	var id: String = _selected.get(slot,"")
	var at := target_position(slot,id)
	if pl == null or not at.is_finite() or not _quest_active(id,slot):
		clear_quest(slot)
		if _quest_active(id,slot):_pending[slot]=id
		return
	if pl.remote:
		if _markers.has(slot):
			_markers[slot].queue_free();_markers.erase(slot)
		return
	_seat_marker(slot)
	var marker:Node3D=_markers[slot]
	_update_marker(marker,pl.pet,at,slot,false)

func _update_marker(marker:Node3D,p,at:Vector3,slot:int,guest_visual:bool)->void:
	marker.visible = not (p.bubble_visit != null or p.fainted or p.frozen or p.roster_dormant or (not guest_visual and (p.puppet or not p.controlled)) or p.menu_input_blocked or p.has_meta("dev_encounter_practice"))
	if not marker.visible:
		return
	var forward: Vector3 = Vector3.FORWARD.rotated(Vector3.UP,p.net_yaw) if guest_visual else p.facing
	forward.y = 0
	forward = forward.normalized()
	var drift := sin(_clock * 2.1 + slot * 1.37) * .065
	marker.global_position = p.global_position + forward * .48 + Vector3.UP * (p.body_h + .66 + drift)
	var delta: Vector3 = at - marker.global_position
	var needle: Node3D = marker.get_node("Needle")
	needle.visible = delta.length_squared() > .005
	if needle.visible:
		var up := Vector3.RIGHT if absf(delta.normalized().dot(Vector3.UP)) > .98 else Vector3.UP
		needle.look_at(at, up)

func _metal(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = .53
	m.roughness = .44
	if glow > 0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = at
	return mi

func _make_marker(slot: int) -> Node3D:
	var marker := Node3D.new()
	marker.name = "MapCompass%d" % slot
	marker.visible = false
	add_child(marker)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(.60, .56)
	var paper := StandardMaterial3D.new()
	var first := 1
	for i in range(3):
		if (guest_map_mask() if main.guest else main.story.save_map()) & (1 << i):
			first = i + 1
			break
	paper.albedo_texture = load("res://assets/textures/map_piece_%d.png" % first)
	paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paper.alpha_scissor_threshold = .3
	paper.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part(marker, sheet, paper, Vector3(0, -.14, 0)).name = "TornMap"
	var honey := _metal(Color(.96, .62, .16), .5)
	var brass := _metal(Color(.66, .43, .20))
	var ring := TorusMesh.new()
	ring.inner_radius = .20
	ring.outer_radius = .24
	ring.rings = 24
	ring.ring_segments = 12
	_part(marker, ring, brass, Vector3.ZERO)
	var needle := Node3D.new()
	needle.name = "Needle"
	marker.add_child(needle)
	var shaft := CylinderMesh.new()
	shaft.height = .38
	shaft.top_radius = .027
	shaft.bottom_radius = .043
	_part(needle, shaft, brass, Vector3(0, 0, -.12)).rotation.x = -PI / 2.0
	var tip := CylinderMesh.new()
	tip.top_radius = 0
	tip.bottom_radius = .10
	tip.height = .24
	_part(needle, tip, honey, Vector3(0, 0, -.43)).rotation.x = -PI / 2.0
	var tail := SphereMesh.new()
	tail.radius = .055
	tail.height = .11
	_part(needle, tail, brass, Vector3(0,0,.10))
	return marker
