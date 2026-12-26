extends Node
class_name Quests
## Odd jobs: little stories with a beginning, a middle and a payoff, and real ways to earn gold that aren't
## beating up the thief cats. Walk up to whoever's asking and press B (interact) to take the job; do it; come
## back (or go on) and press B again to be paid.
##  - Honey for the monks: Innkeeper Bo (Lantern Pass) needs a crate of honey carried up to Abbot Gyal at the
##    monastery. You carry it on your back the whole way.
##  - Old Wen's hat: he's lost it at the Spires (the wind took it). Find it, bring it back.

const PROP_ART := preload("res://scripts/quest_prop_art.gd")
const THIEF_DROP := preload("res://scripts/quest_thief_drop.gd")
const SIDE_JOB_SCHEDULE := preload("res://scripts/side_job_schedule.gd")
const ROCCO_JOB := preload("res://scripts/rocco_bell_quest.gd")
const CARRIER_SEATS := preload("res://scripts/quest_carrier_seats.gd")
const REACH := 3.0
const MILK_JOB := "carl_milk_run"
const SNOWMAN_JOB := "tiny_snowman"
# Three distinct street-facing sides of the real relocated snowman.
# The 0.65m interaction disks do not overlap; the piles sit outside the
# kids' 1m orbit and the stall/retaining fence behind the play spot.
const SNOWMAN_PATS := [Vector2(.75,-1.70),Vector2(1.85,0),Vector2(.75,1.70)]
const SNOWMAN_PAT_REACH := .65
const JOBS := {
	"carl_milk_run": {"giver":"Auntie Clover","to":"Carl","pay":2,"chance":70,"carry":"milk_pail",
		"ask":"Carl's warm milk stall is running low. Take this sealed pail to his counter in Lantern Town, please. Two gold.",
		"done":"Milk delivered! Two gold for the trip.",
		"wait":"Take the sealed pail to Carl's warm milk stall in Lantern Town."},
	"delivery": {"giver": "Innkeeper Bo", "to": "Abbot Gyal", "pay": 4,
		"ask": "The monks are out of honey again. Carry a crate up to the Abbot? Four gold, and don't eat it.",
		"carry": "crate", "done": "Honey! The Abbot thanks you. The Abbot also counts it. ...All there. Here.",
		"wait": "The monastery's up past the Spires. Mind the crate."},
	"hat": {"giver": "Old Wen", "to": "Old Wen", "pay": 2,
		"ask": "Wind took my hat. Last I saw, it was going over the Spires. Find it? Two gold.",
		"find": true, "done": "My hat! Smells of gorge. Lovely. Two gold, as promised.",
		"wait": "Over the Spires, it went. Up past the rope bridges."},
	"tiny_snowman": {"giver":"Tiny","to":"Tiny","pay":1,"chance":72,"snowman":true,
		"ask":"Help us pack Mister Carrot! Pat the loose snow on all three sides, then come back to me. One gold!",
		"done":"Mister Carrot looks brilliant! One gold, like we promised. Bean, DON'T touch him!",
		"wait":"Pack the three little piles of snow around Mister Carrot, then come and see me."},
	"cheeks_drill": {"giver":"Cheeks","to":"Cheeks","pay":2,"chance":65,"trial":true,
		"ask":"Cadet! Cross all three training hurdles in order, then report back. Two gold if you finish the drill!",
		"done":"Not completely hopeless! Squad, salute. Two gold for finishing the drill.",
		"wait":"Start at the hurdle trial board, cross all three logs, then back to me."},
}

# The Queen is a conversation, not a new requirement for reaching the summit.
const QUEEN_LINES := [
	"Finally! The bear raided my stores. Look what he left me: one sleepy turtle and a very sticky floor.",
	"If you're following him, piece together the torn map. It opens the way to his den at the summit.",
	"Bring honey when you find him. A full bear is a sleepy bear. And mind the turtle on your way out: he's had a lot.",
]
const QUEEN_RETURN := "Still sticky down here, I know. The way out is over the long bridge, past the lamps."

var main
var state := {}                      # job -> "" (not taken), "on", "done"
var carrier_seat := {}               # job -> preferred controller slot, not a character model
var hat_recovered := false
var hat_delivered := false  # durable reveal milestone; no replay when returning
var _hat_visual: Node3D
var _milk_anchor:Node3D
var trial_done := false
var _trial_course: Node3D
var _trial_started_pet := 0
var _snowman_anchor: Node3D
var _snowman_anchor_phase := -1
const HAT_LOAD_RADIUS := 12.0
const HAT_KEEP_RADIUS := 22.0
var carrier := {}                    # job -> the pet doing it
var props := {}                      # job -> what's on their back / the thing to find
var done_count := 0                  # (tests)
var _seen := {}                      # pet -> the last interact press we answered
var queen_line := 0
var queen_turns := 0
var _queen_press_time := -10.0
var _queen_clock := 0.0
var rocco_job: Node
var schedule = SIDE_JOB_SCHEDULE.new()


func _configure_schedule() -> void:
	var rows := {}
	for id in JOBS:
		var j: Dictionary = JOBS[id]
		# Existing authored one-time jobs remain reliably available. New
		# approved side jobs can opt into deterministic rotating offers.
		rows[id] = {"giver": j.giver, "pay": j.pay, "chance": j.get("chance", 100), "repeat": false}
	schedule.configure(rows, randi_range(1, 2147483647))


func setup(main_) -> Quests:
	main = main_
	name = "Quests"
	_configure_schedule()
	for k in JOBS:
		state[k] = ""
	_place_hat.call_deferred()
	_connect_trial.call_deferred()
	rocco_job=ROCCO_JOB.new().setup(main_)
	add_child(rocco_job)
	return self


func _place_hat() -> void:
	var tw = main.level.high.towns if main.level and main.level.high else null
	if tw == null:
		return
	var at: Vector3 = tw._pad("spire_c")[0] + Vector3(2.5, 0.35, 1.5)    # the far spire, by the edge
	var hat := Node3D.new(); hat.name = "WensHat"; hat.position = at
	# A transform-only logical anchor supports the compass even while no visual exists.
	hat.visible = state.get("hat") == "on" and not hat_recovered      # saved state can load before placement
	main.level.add_child(hat)
	props["hat"] = hat


func _connect_trial() -> void:
	if not is_instance_valid(main) or not is_instance_valid(main.level):return
	var course=main.level.get_node_or_null("CheeksChickCamp/CheeksTrainingTerraces")
	if not is_instance_valid(course) or _trial_course==course:return
	_trial_course=course
	_trial_course.trial_started.connect(_on_trial_started)
	_trial_course.trial_finished.connect(_on_trial_finished)

func _on_trial_started(p:Pet) -> void:
	if main.guest or not main.is_playing() or state.get("cheeks_drill")!="on" or trial_done:return
	var owner=CARRIER_SEATS.pet_for(main,carrier_seat.get("cheeks_drill",1))
	if p==owner and p.controlled and not p.puppet:
		_trial_started_pet=p.get_instance_id()

func _on_trial_finished(p:Pet, _seconds:float) -> void:
	if main.guest or not main.is_playing() or state.get("cheeks_drill")!="on" or trial_done:return
	if p.get_instance_id()!=_trial_started_pet or p!=CARRIER_SEATS.pet_for(main,carrier_seat.get("cheeks_drill",1)):return
	if not schedule.set_phase("cheeks_drill",carrier_seat.get("cheeks_drill",1),0,1,true):return
	trial_done=true
	_trial_started_pet=0
	_note("Training complete: report back to Cheeks.",p)

func trial_target():
	if trial_done:return main.folk.by_name.get("Cheeks")
	if is_instance_valid(_trial_course):return _trial_course.get_node_or_null("HurdleGate0")
	return null

## The original three rat kids still build and periodically knock down this
## exact snowman. A job never replaces, resets or takes control of their prop.
func _snowman():
	if is_instance_valid(main) and is_instance_valid(main.level) and is_instance_valid(main.level.town):
		var sm = main.level.town.snowman
		if is_instance_valid(sm) and sm.is_inside_tree():
			return sm
	return null


func _snowman_offer_ready(giver) -> bool:
	var sm = _snowman()
	return is_instance_valid(sm) and sm.progress < .99 and is_instance_valid(giver) and giver.char_name=="Tiny" and giver.role=="ratkid" and not giver.hidden_for_player


func snowman_phase() -> int:
	var claim: Dictionary = schedule.accepted(SNOWMAN_JOB)
	return int(claim.get("phase",-1))


func _snowman_seat_pet() -> Pet:
	var seat: int = int(carrier_seat.get(SNOWMAN_JOB,0))
	if seat<1 or seat>5:return null
	var pl=main.player(seat)
	if pl==null or pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not pl.pet.controlled or pl.pet.puppet:
		return null
	return pl.pet


func _snowman_owner(p: Pet) -> bool:
	return is_instance_valid(p) and p==_snowman_seat_pet() and not p.fainted and Game.wallet_owner(p)==carrier_seat.get(SNOWMAN_JOB,0)


func _clear_snowman_anchor() -> void:
	CARRIER_SEATS.free_prop(_snowman_anchor)
	_snowman_anchor=null
	_snowman_anchor_phase=-1


func _sync_snowman_anchor() -> void:
	if state.get(SNOWMAN_JOB)!="on":
		if is_instance_valid(_snowman_anchor):_clear_snowman_anchor()
		return
	var phase: int = snowman_phase()
	var sm = _snowman() if phase>=0 and phase<SNOWMAN_PATS.size() else null
	if not is_instance_valid(sm):
		if is_instance_valid(_snowman_anchor):_clear_snowman_anchor()
		return
	if is_instance_valid(_snowman_anchor) and _snowman_anchor.get_parent()==sm and _snowman_anchor_phase==phase:
		return
	_clear_snowman_anchor()
	_snowman_anchor=Node3D.new()
	_snowman_anchor.name="TinySnowmanPat"
	sm.add_child(_snowman_anchor)
	var xz: Vector2=SNOWMAN_PATS[phase]
	var spot: Vector3=sm.global_position+Vector3(xz.x,0,xz.y)
	spot.y=main.level.terrain.ground_y(spot.x,spot.z)+.02
	_snowman_anchor.global_position=spot
	_snowman_anchor_phase=phase
	# A small loose pile using the exact snowman's native snow material
	# marks the next physical pat. No extra snowman or collision volume.
	for item in [[Vector3(-.15,.055,0),Vector3(.32,.20,.34)],[Vector3(.09,.075,.055),Vector3(.45,.24,.37)],[Vector3(.05,.042,-.14),Vector3(.23,.15,.27)]]:
		var clump:=MeshInstance3D.new()
		clump.mesh=sm.balls[0].mesh
		clump.position=item[0];clump.scale=item[1]
		clump.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clump.visibility_range_end=18.0
		_snowman_anchor.add_child(clump)


func snowman_target(slot: int):
	if state.get(SNOWMAN_JOB)!="on" or carrier_seat.get(SNOWMAN_JOB,0)!=slot:return null
	if snowman_phase()==SNOWMAN_PATS.size():return main.folk.by_name.get("Tiny")
	_sync_snowman_anchor()
	return _snowman_anchor


func snowman_objective() -> String:
	var phase:=snowman_phase()
	if phase==SNOWMAN_PATS.size():return "Report back to Tiny by Mister Carrot."
	return "Pat the next loose snow pile beside Mister Carrot (%d/3)." % maxi(0,phase)


## The ledger is the single authority. Each pat changes exactly one phase,
## belongs to the original seat even after character switches, and requires
## a fresh local interact at the distinct physical pile (not just at Tiny).
func _snowman_pat(p: Pet) -> bool:
	if not _snowman_owner(p):return false
	var phase:=snowman_phase()
	if phase<0 or phase>=SNOWMAN_PATS.size():return false
	var sm=_snowman()
	_sync_snowman_anchor()
	if not is_instance_valid(sm) or not is_instance_valid(_snowman_anchor):return false
	var delta:=p.global_position-_snowman_anchor.global_position
	if Vector2(delta.x,delta.z).length()>SNOWMAN_PAT_REACH or absf(delta.y)>.85:return false
	var seat: int=carrier_seat[SNOWMAN_JOB]
	if not schedule.set_phase(SNOWMAN_JOB,seat,phase,phase+1,not main.guest):return false
	# Shared live construction: each contribution packs one third, and the
	# last pat completes even if Bean knocked it down between visits.
	sm.work(maxf(.34,1.0-sm.progress) if phase==SNOWMAN_PATS.size()-1 else .34)
	var fx=get_tree().get_first_node_in_group("snowfx")
	if fx:fx.puff(sm.global_position+Vector3.UP*(.28+.3*phase),.68)
	p.play_sound("tap")
	var kid=main.folk.by_name.get(["Tiny","Bean","Dot"][phase])
	if is_instance_valid(kid) and kid.global_position.distance_to(sm.global_position)<4.0:
		kid.ensure_visual()
		kid.play_act()
		kid.say(["Pack it tight!","That one sticks!","Mister Carrot!"][phase])
	_sync_snowman_anchor()
	_note("Snowman: %s" % snowman_objective(),p)
	return true


func to_save() -> Dictionary:
	var out := {"_schedule": schedule.to_save()}
	for k in JOBS:
		if state[k] != "":
			out[k] = {"stage": state[k], "seat": carrier_seat.get(k, 1)}
	if out.has("hat") and state["hat"] == "on":
		out["hat"]["recovered"] = hat_recovered
		out["hat"]["delivered"] = hat_delivered
	if out.has("cheeks_drill") and state["cheeks_drill"]=="on":out["cheeks_drill"]["trial_done"]=trial_done
	if out.has(SNOWMAN_JOB) and state[SNOWMAN_JOB]=="on":
		var sm=_snowman()
		if is_instance_valid(sm):out[SNOWMAN_JOB]["snow_progress"]=sm.progress
	return out


func restore(value) -> void:
	var jobs: Dictionary = value if value is Dictionary else {}
	if not schedule.restore(jobs.get("_schedule", {})):
		_configure_schedule()
	_clear_crate()
	_clear_milk()
	carrier.clear()
	carrier_seat.clear()
	hat_recovered = false
	hat_delivered = false
	trial_done=false
	_trial_started_pet=0
	_clear_hat_visual()
	_clear_snowman_anchor()
	done_count = 0
	for k in JOBS:
		var saved = jobs.get(k)
		var stage = saved.get("stage", "") if saved is Dictionary else ""
		state[k] = stage if stage is String and stage in ["on", "done"] else ""
		if state[k] == "on":
			carrier_seat[k] = CARRIER_SEATS.read_slot(saved.get("seat", 1))
			if k == "hat":
				var recovered = saved.get("recovered", false)
				hat_recovered = recovered is bool and recovered
				var delivered = saved.get("delivered", false)
				hat_delivered = hat_recovered or (delivered is bool and delivered)
			elif k=="cheeks_drill":
				trial_done=saved.get("trial_done",false)==true and schedule.accepted(k).get("phase",0)==1
			elif k==SNOWMAN_JOB:
				var record: Dictionary=schedule.accepted(k)
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or snowman_phase()<0 or snowman_phase()>SNOWMAN_PATS.size():
					state[k]="";carrier_seat.erase(k) # fail closed, never mint a claim on load
				else:
					var sm=_snowman()
					var growth=saved.get("snow_progress",0.0)
					if is_instance_valid(sm) and (growth is float or growth is int) and is_finite(float(growth)):
						sm.work(maxf(0.0,clampf(float(growth),0.0,1.0)-sm.progress))

		elif state[k] == "done":
			done_count += 1
	_refresh_hat()
	_sync_snowman_anchor()


func _refresh_hat() -> void:
	var hat = props.get("hat")
	if is_instance_valid(hat):
		hat.visible = state["hat"] == "on" and not hat_recovered
		if not hat.visible:
			_clear_hat_visual()


func _clear_hat_visual() -> void:
	if is_instance_valid(_hat_visual):
		CARRIER_SEATS.free_prop(_hat_visual)
	_hat_visual = null


func _sync_hat_visual(dt: float) -> void:
	var anchor = props.get("hat")
	var p = carrier.get("hat")
	if main.guest or not is_instance_valid(anchor) or not anchor.visible or not is_instance_valid(p):
		_clear_hat_visual()
		return
	var radius := HAT_KEEP_RADIUS if is_instance_valid(_hat_visual) else HAT_LOAD_RADIUS
	if p.global_position.distance_squared_to(anchor.global_position) > radius*radius:
		_clear_hat_visual()
		return
	if not is_instance_valid(_hat_visual):
		_hat_visual = THIEF_DROP.new()
		_hat_visual.name = "NearbyHatDrop"
		anchor.add_child(_hat_visual)
		_hat_visual.setup(PROP_ART.hat(),p.global_position,hat_delivered)
	# Only the reveal's completed drop is persisted. Leaving early unloads
	# the whole presentation; returning after completion just finds the item.
	if _hat_visual.step(dt):
		hat_delivered = true


func _milk_seat_pet()->Pet:
	var slot:int=carrier_seat.get(MILK_JOB,0)
	if slot<1 or slot>5:return null
	var pl=main.player(slot)
	if pl==null or pl.remote or pl.leaving or not is_instance_valid(pl.pet) or not pl.pet.controlled or pl.pet.puppet or pl.pet.fainted:return null
	return pl.pet

func _milk_owner(p:Pet)->bool:
	return is_instance_valid(p) and p==_milk_seat_pet() and Game.wallet_owner(p)==carrier_seat.get(MILK_JOB,0)

func _clear_milk()->void:
	CARRIER_SEATS.free_prop(props.get(MILK_JOB))
	props.erase(MILK_JOB)
	CARRIER_SEATS.free_prop(_milk_anchor)
	_milk_anchor=null

func _milk_counter():
	if state.get(MILK_JOB)!="on" or not is_instance_valid(main.level) or not is_instance_valid(main.level.town):return null
	var stand=main.level.town.made.get("Stall_milk")
	if not is_instance_valid(stand):return null
	if not is_instance_valid(_milk_anchor):
		_milk_anchor=Node3D.new()
		_milk_anchor.name="CarlMilkDeliveryCounter"
		main.level.add_child(_milk_anchor)
	# Customer-facing front of the existing stall, on the street.
	var at:Vector3=stand.to_global(Vector3(0.,0.,2.5))
	at.y=load("res://scripts/world/lantern_land.gd").ground_y(at.x,at.z)+.05
	_milk_anchor.global_position=at
	return _milk_anchor

func milk_target(slot:int):
	if slot!=carrier_seat.get(MILK_JOB,0):return null
	return _milk_counter()

func _milk_can_deliver(p:Pet)->bool:
	if not _milk_owner(p) or not is_instance_valid(props.get(MILK_JOB)):return false
	var target=_milk_counter()
	if not is_instance_valid(target) or p.global_position.distance_to(target.global_position)>1.8:return false
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.7,target.global_position+Vector3.UP*.7,1,[p.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _clear_crate() -> void:
	CARRIER_SEATS.free_prop(props.get("delivery"))
	props.erase("delivery")


func _sync_carriers() -> void:
	for k in JOBS:
		if state[k] != "on":
			continue
		var p: Pet = _snowman_seat_pet() if k==SNOWMAN_JOB else (_milk_seat_pet() if k==MILK_JOB else CARRIER_SEATS.pet_for(main, carrier_seat.get(k, 1)))
		carrier[k] = p
		if k==MILK_JOB:
			var pail=props.get(k)
			if is_instance_valid(pail) and p!=null and pail.get_parent()==p.model_root:continue
			CARRIER_SEATS.free_prop(pail);props.erase(k)
			if p!=null:
				pail=PROP_ART.milk_pail()
				pail.position=Vector3(.42,p.body_h*.82,-.12)
				p.model_root.add_child(pail);props[k]=pail
			continue
		if k != "delivery":
			continue
		var crate = props.get(k)
		if is_instance_valid(crate) and p != null and crate.get_parent() == p.model_root:
			continue
		_clear_crate()
		if p != null:
			_make_crate(p)


func _process(dt: float) -> void:
	if main == null or main.folk == null or not main.is_playing():
		return
	_sync_carriers()
	_sync_hat_visual(dt)
	_queen_clock += dt
	_queen_conversation()
	# Ordinary side-job offers and gold are owned by offline play or host.
	if main.guest:
		return
	schedule.advance(dt,true,true)
	_sync_snowman_anchor()
	rocco_job.step(dt,_seen)
	for p in main.all_pets():
		if not is_instance_valid(p) or not p.controlled or p.puppet or p.fainted:
			continue
		var pressed: bool = p.power_t - p.last_interact_t < 0.2 and _seen.get(p, -1.0) != p.last_interact_t
		for k in JOBS:
			var j: Dictionary = JOBS[k]
			var giver = main.folk.by_name.get(j.giver)
			var to = main.folk.by_name.get(j.to)
			if state[k] == "" and pressed and is_instance_valid(giver) and not giver.hidden_for_player and p.global_position.distance_to(giver.global_position) < REACH \
					and schedule.offer(j.giver, true, true) == k and (k!=SNOWMAN_JOB or _snowman_offer_ready(giver)):
				_seen[p] = p.last_interact_t
				_take(k, p, giver)
			elif state[k] == "on":
				if k==MILK_JOB:
					if not pressed or _seen.get(p,-1.0)==p.last_interact_t or not _milk_can_deliver(p):continue
					_seen[p]=p.last_interact_t
					_finish(k,p,to)
					continue
				if k==SNOWMAN_JOB:
					if not pressed or _seen.get(p,-1.0)==p.last_interact_t or not _snowman_owner(p):continue
					if _snowman_pat(p):
						_seen[p]=p.last_interact_t
					elif is_instance_valid(to) and p.global_position.distance_to(to.global_position)<REACH:
						_seen[p]=p.last_interact_t
						if snowman_phase()==SNOWMAN_PATS.size():_finish(k,p,to)
						else:to.say(j.wait)
					continue
				if j.get("find", false) and carrier.get(k) == p and props.has(k) and props[k].visible and hat_delivered and is_instance_valid(_hat_visual) and _hat_visual.can_pick_up() \
						and p.global_position.distance_to(props[k].global_position) < 1.6:
					_pick_up_hat(p)
				elif pressed and to and p.global_position.distance_to(to.global_position) < REACH:
					_seen[p] = p.last_interact_t
					if carrier.get(k) == p and (not j.get("find", false) or hat_recovered) and (not j.get("trial",false) or trial_done):
						_finish(k, p, to)
					elif giver and to == giver:
						giver.say(j.wait)


func _queen_conversation() -> void:
	var valley: Valley = main.level.valley if main.level else null
	if valley == null or not is_instance_valid(valley.queen_prompt):
		return
	var queen: Npc = main.folk.by_name.get("Queen Bee")
	var prompt := valley.queen_prompt
	prompt.hide()
	if queen == null or queen.hidden_for_player or queen.global_position.distance_to(valley.nest) > 4.6:
		return
	var ready := _queen_clock - _queen_press_time > 0.52
	for pl in main.players:
		var p: Pet = pl.pet
		if not is_instance_valid(p) or p.puppet or p.fainted or not p.controlled:
			continue
		var delta := p.global_position - queen.global_position
		var on_court := p.global_position.y >= Valley.CAVE.y + Valley.QUEEN_CAVE.COURT_HEIGHT
		if not on_court or Vector2(delta.x,delta.z).length() > 4.0 or absf(delta.y) > 2.1:
			continue
		var label_hint := "B" if pl.device >= 0 or DisplayServer.is_touchscreen_available() else "G"
		if pl.slot != 1 and pl.device < 0 and not DisplayServer.is_touchscreen_available():
			label_hint = ","
		if not queen.speech.speaking():
			prompt.text = "%s   %s" % [label_hint,"Talk to the Queen" if queen_line == 0 else "Continue talking"]
			prompt.show()
		if not ready or p.power_t-p.last_interact_t > 0.20 or _seen.get(p,-1.0) == p.last_interact_t:
			continue
		_seen[p] = p.last_interact_t
		_queen_press_time = _queen_clock
		var line: String
		if main.story and main.story.beaten:
			line = "My stores are safe again. The mountain owes you a bowl of its very best honey!"
		else:
			line = QUEEN_LINES[queen_line] if queen_line < QUEEN_LINES.size() else QUEEN_RETURN
			queen_line = mini(QUEEN_LINES.size(),queen_line+1)
		queen_turns += 1
		queen.facing = atan2(delta.x,delta.z)
		queen.say(line)
		prompt.hide()
		break


func _take(k: String, p, giver) -> void:
	var j: Dictionary = JOBS[k]
	var seat := CARRIER_SEATS.owner(main, p)
	if k==MILK_JOB:
		var pl=main.player(seat)
		if pl==null or pl.remote or pl.leaving or pl.pet!=p:return
	if k==SNOWMAN_JOB:
		var pl=main.player(seat)
		if pl==null or pl.remote or pl.leaving or pl.pet!=p or not _snowman_offer_ready(giver):return
	if not schedule.accept(k,seat,true,not main.guest):
		return
	state[k] = "on"
	carrier_seat[k] = seat
	_sync_carriers()
	if k in [SNOWMAN_JOB,MILK_JOB]:giver.ensure_visual()
	giver.say(j.ask)
	if k==MILK_JOB:
		_milk_counter()
		giver.play_act()
		_note("New job: deliver the sealed pail to Carl’s milk stall (2 gold)",p)
		return
	if k==SNOWMAN_JOB:
		_sync_snowman_anchor()
		giver.play_act()
		_note("New job: pack snow on Mister Carrot with Tiny (1 gold)",p)
		return
	if k=="cheeks_drill":
		_connect_trial()
		_trial_started_pet=0
		giver.play_act()
		_note("New job: finish Cheeks’ hurdle drill (2 gold)",p)
		return
	Narrator.tell(p, "job_" + k, p)
	_refresh_hat()
	_note("New job: " + ("carry the honey to Abbot Gyal (%d gold)" if k == "delivery" else "find Old Wen's hat at the Spires (%d gold)") % j.pay, p)


func _make_crate(p: Pet) -> void:
	var crate := PROP_ART.crate()
	crate.position = Vector3(0, p.body_h, 0)
	p.model_root.add_child(crate)
	props["delivery"] = crate


func _pick_up_hat(p) -> void:
	hat_recovered = true
	_refresh_hat()
	if p.speech:
		p.speech.say("Found it! ...It's a bit chewed.")
	Narrator.tell(p, "job_hat_found", p)
	_note("You found Old Wen's hat: take it back to Lantern Pass", p)


func _finish(k: String, p, to) -> void:
	var j: Dictionary = JOBS[k]
	if k=="cheeks_drill" and (not trial_done or schedule.accepted(k).get("phase",0)!=1):return
	if k==SNOWMAN_JOB and (state.get(k)!="on" or not _snowman_owner(p) or snowman_phase()!=SNOWMAN_PATS.size() or not is_instance_valid(to) or to!=main.folk.by_name.get("Tiny") or p.global_position.distance_to(to.global_position)>=REACH):return
	if k==MILK_JOB and (state.get(k)!="on" or not _milk_can_deliver(p)):return
	if k in ["cheeks_drill",SNOWMAN_JOB,MILK_JOB] and schedule.complete(k,carrier_seat.get(k,1),true,not main.guest)!=j.pay:return
	state[k] = "done"
	# Close the original offer claim before credit. Legacy accepted jobs
	# intentionally retain their existing carrier-seat fallback on reload.
	if k not in ["cheeks_drill",SNOWMAN_JOB,MILK_JOB]:schedule.complete(k,carrier_seat.get(k,1),true,not main.guest)
	done_count += 1
	if k==MILK_JOB:
		# Carl's NPC never duplicates a selected hero. The real counter
		# accepts the pail when he is away or the player is Carl.
		if is_instance_valid(to) and not to.hidden_for_player and to.global_position.distance_to(p.global_position)<4.:
			to.ensure_visual();to.say(j.done);to.play_act()
		Anime.emote(p,"sparkle",1.1)
	else:
		if k==SNOWMAN_JOB:to.ensure_visual()
		to.say(j.done)
		if k in ["cheeks_drill",SNOWMAN_JOB]:to.play_act()
		else:Narrator.tell(p, "job_%s_done" % k, p)
	if k==SNOWMAN_JOB:_clear_snowman_anchor()
	if k==MILK_JOB:_clear_milk()
	carrier.erase(k)
	carrier_seat.erase(k)
	if k == "delivery":
		_clear_crate()
	else:
		_refresh_hat()
	var g = get_node_or_null("/root/Game")
	if g:
		g.add_gold(j.pay,g.wallet_owner(p))
	_note("Job done: +%d gold" % j.pay, p)
	var s = get_node_or_null("/root/Sfx")
	if s:
		s.play("bell", p.global_position, -4.0, 1.6, 0.0)


func _note(text: String, p) -> void:
	if main.has_method("folk_note"):
		main.folk_note(text, p.global_position)
