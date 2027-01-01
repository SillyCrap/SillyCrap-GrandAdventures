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
const LOCAL_RADIUS:=22.0
const OFFER_REFRESH:=.15
const SIZE_HINT:=preload("res://scripts/puzzle_size_hint.gd")
const HIDE_SEEK := preload("res://scripts/quest_hide_seek.gd")
const HIDE_JOB := "kids_hide_seek"
const BEAN_TAG := preload("res://scripts/quest_bean_tag.gd")
const ANTI := preload("res://scripts/anti_jobs.gd")
const OFFER_ART := preload("res://scripts/side_job_offer_art.gd")
const ALF_JOB := "alf_band_practice"
const ALF_RESPONSE_WINDOW := .60
const ALF_CUE_GAP := 1.35
const GRANNY_JOB := "granny_chimes"
const GRANNY_BANK_ORDER := [2,1,0]
const GOMEZ_JOB := "gomez_barrel"
const GOMEZ_FUEL := preload("res://scripts/quest_gomez_barrel.gd")
const MILK_JOB := "carl_milk_run"
const SNOWMAN_JOB := "tiny_snowman"
# Three distinct street-facing sides of the real relocated snowman.
# The 0.65m interaction disks do not overlap; the piles sit outside the
# kids' 1m orbit and the stall/retaining fence behind the play spot.
const SNOWMAN_PATS := [Vector2(.75,-1.70),Vector2(1.85,0),Vector2(.75,1.70)]
const SNOWMAN_PAT_REACH := .65
const TERRACE_JOBS:=preload("res://scripts/terrace_jobs.gd")
const JOBS := {
	"ja_wu_perimeter_test":{"giver":"Ja-Wu","to":"Ja-Wu","pay":2,"chance":75,"terrace":true,
		"ask":"*grumpy bleat, shakes stick* Test my berry patrol! Walk out past the bushes, then come back in. Run from my stick and clear the boundary. No stealing, no smacking! Two gold if you make it.",
		"done":"*impressed snort* Hmph. Fast little legs! Berries still here. Two gold.",
		"wait":"Go out, come back in, and escape my actual chase without berry picking or fighting."},
	"croaker_laughing_fit":{"giver":"Old Croaker","to":"Old Croaker","pay":1,"chance":75,"terrace":true,
		"ask":"*ribbit, snicker* This honey haze gives me the giggles. Watch my two hops, then show me two of your own on the dry walk. One gold!",
		"done":"*croaks, tries not to laugh* Not bad. No honey up your nose, either. One gold!",
		"wait":"Watch my laughing hops, then make two clean hops on the dry walk."},
	"tenzo_stillness":{"giver":"Brother Tenzo","to":"Brother Tenzo","pay":2,"chance":75,"terrace":true,
		"ask":"*low calm bleat* Stillness. STILLNESS. Join both of my meditation sits, press Interact to begin each, no moving, jumping, smacking or farting. Two gold if you manage it.",
		"done":"*contented snort* Two moments of peace. A miracle. Two gold.",
		"wait":"Come and meditate beside me at both of my sits."},
	"bean_tag_challenge":{"giver":"Bean","to":"Bean","pay":1,"chance":72,
		"ask":"*mischievous squeaks* Tag! Let me catch you first, then catch me running. Twice for one gold!",
		"done":"*delighted squeak and laugh* You caught me! One gold.",
		"wait":"Let Bean tag you near Mister Carrot, then catch the running child with Interact."},
	"wu_lunch_cover":{"giver":"Dockmaster Wu","to":"Dockmaster Wu","pay":2,"chance":73,"terrace":true,
		"ask":"*grunts from her lunch break, points down the stairs* Can you tally Porter Min’s next crate run? Check the pickup, walk beside him along the lower wharf, then check his unload. Two gold when you report back.",
		"done":"*pleased little ram snort* Pickup, carry, unload. All accounted for. Two gold. Now back to my lunch.",
		"wait":"Check Min’s pickup, walk beside his crate run, check the unload, then report here."},
	"rusty_loading":{"giver":"Rusty","to":"Rusty","pay":1,"chance":75,"terrace":true,"ask":"*squeaks, points at the woodpile* Too much loading! Push the loose crate toward my woodpile from behind. One gold.","done":"*grunts, pleased squeak* Union break! Good work.","wait":"Push the loose crate toward my woodpile from behind."},
	"pip_rope_practice":{"giver":"Pip","to":"Pip","pay":1,"chance":75,"terrace":true,"ask":"*excited squeak* Skip beside us on the square side! Jump at my sparkle three times and land right where you started. One gold!","done":"*cheers, squeaks* Three clean skips!","wait":"Jump beside the rope on the sparkle and land in the same spot."},
	"moo_shu_patrol":{"giver":"Moo Shu","to":"Moo Shu","pay":1,"chance":75,"terrace":true,"ask":"*low warm moo, bell jingle* Walk beside the wagon while I pull. Two little legs, one gold.","done":"*satisfied mrrrooo*","wait":"Stay on foot beside the moving Honey Patrol wagon."},
	"ralph_missing_creel":{"giver":"Ralph","to":"Ralph","pay":1,"chance":72,"terrace":true,"ask":"*croaks, giggles* My fish trap is still by Canal Street. I forgot which end the fish goes in. Bring it back? One gold.","done":"*croaks, laughs* Thanks, pal!","wait":"My bamboo fish trap is beside Canal Street."},
	"belton_footwork":{"giver":"Belton","to":"Belton","pay":2,"chance":75,"terrace":true,"ask":"*gruff snort* Feet first! Stay a few steps back. Dodge on my sparkle three times. Two gold for good footwork.","done":"*proud grunt* That's how you stay standing. Good work!","wait":"Dodge on my sparkle at the training stop."},
	"walter_ground_school":{"giver":"Walter","to":"Walter","pay":2,"chance":68,"terrace":true,"ask":"*penguin squawk* Flight school needs a ground spotter. Watch my flaps, then my landing. Two gold if you stay close for the show.","done":"*proud chirp, brushes off snow* Excellent landing, obviously! Two gold for not laughing.","wait":"Watch the takeoff and landing, then report back."},
	"casey_spare_jug":{"giver":"Casey","to":"Casey","pay":1,"chance":72,"terrace":true,"ask":"*wobbly horse whinny* Spare jug's on the tavern deck. The ground keeps moving. Fetch it for me? One gold.","done":"*relieved snort* There she is! Not the road, the jug. One gold.","wait":"My spare jug's on the tavern deck."},
	"alf_honey_weed":{"giver":"Alf","to":"Alf","pay":1,"chance":45,"anti":true,"ask":"*bleats, casually points at the little honey parcel* Three gold, dude. Meet me at my smoking stop for the change.","done":"*slow approving bleat* One gold change. That's business, man.","wait":"Meet Alf at his actual smoking stop."},
	"purrcy_berry_errand":{"giver":"Chef Purrcy","to":"Chef Purrcy","pay":0,"chance":50,"anti":true,"ask":"*innocent meow* Could you fetch a plain Jui Jui from this grove? Payment? Oh, surely we'll work something out.","done":"*purrs, licks paw* Thank you! Payment? What payment?","wait":"Bring Purrcy a plain Jui Jui from this grove."},
	"purrcy_gold_trick":{"giver":"Chef Purrcy","to":"Chef Purrcy","pay":0,"chance":45,"anti":true,"ask":"*mews sweetly* Fetch me a plain Jui Jui from this grove. I just need a tiny favour.","done":"*gleeful meow, bolts away*","wait":"Bring Purrcy a plain Jui Jui from this grove."},

	"alf_band_practice":{"giver":"Alf","to":"Alf","pay":2,"chance":75,
		"ask":"Wanna help with band practice, man? Stay close and tap along when my guitar sparkles. Three cues, then talk to me. Two gold.",
		"done":"Right on! That was music, man. Two gold for band practice.",
		"wait":"Stay close to my street performance and tap along on three sparkles."},
	"granny_chimes":{"giver":"Granny Ram","to":"Granny Ram","pay":1,"chance":75,
		"ask":"Would you help check the chimes at my lane, dearie? Ring the north end, the middle and then the south end. One gold.",
		"done":"All three ringing beautifully. Thank you, dearie. A gold for your trouble.",
		"wait":"Listen to each of the three chime banks at my lane, then come back."},
	"gomez_barrel": {"giver":"Gomez","to":"Gomez","pay":1,"chance":75,
		"ask":"Fire's running low, pal. Fetch the split logs by the cart and bring them to my barrel. One gold.",
		"done":"Best fire in town again! Here's your gold, pal.",
		"wait":"Logs by the cart, then bring them to the barrel, friend."},
	"kids_hide_seek": {"giver":"Tiny","to":"Tiny","pay":2,"chance":80,
		"ask":"Hide and seek! Count to ten. Find all three of us behind the Canal Street market stalls! Two gold if you can.",
		"done":"You found us all! You win!",
		"wait":"No peeking! Look behind the market stalls."},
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
var remote_claims:Dictionary={} # keep remote owner seat through departure/save
var completed_seats:Dictionary={}
var carrier_seat := {}               # job -> preferred controller slot, not a character model
var hat_recovered := false
var hat_delivered := false  # durable reveal milestone; no replay when returning
var _hat_visual: Node3D
var _milk_anchor:Node3D
var _granny_anchor:Node3D
var _granny_anchor_phase:=-1
var _gomez_anchor:Node3D
var _gomez_anchor_phase:=-1
var _gomez_fuel_fx:Node3D
var size_hint=SIZE_HINT.new()
var bean_tag=BEAN_TAG.new()
var hide_mask:=0
var _hide_routes:Array=[]
var _hide_layout:Array=[]
var _hide_started:=false
var _hide_ready:=false
var _hide_restore:=false
var _hide_plan_retry_ms:=0
var _hide_plan_cycle:=-1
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
var anti:Node
var terrace_jobs:Node
var offer_art:Node3D
var _offer_refresh_left:=0.0
# Only transient rhythm windows. The accepted phase lives in the durable
# side-job ledger; no half-finished timing cue can survive a save/reload.
var _alf_cue_until := -1.0
var _alf_last_cue := -100.0
var _alf_cue_actor: Node3D


func _job_pet(id:String)->Pet:
	var slot:int=carrier_seat.get(id,0)
	if slot<1 or slot>5:return null
	var strict:bool=remote_claims.get(id,false) or id in [SNOWMAN_JOB,MILK_JOB,HIDE_JOB,GOMEZ_JOB,GRANNY_JOB,ALF_JOB,BEAN_TAG.ID] or k_is_anti(id) or k_is_terrace(id)
	return CARRIER_SEATS.pet_for(main,slot,not strict)

func k_is_terrace(id:String)->bool:return JOBS.get(id,{}).get("terrace",false)

func k_is_anti(id:String)->bool:return JOBS.get(id,{}).get("anti",false)

func _fresh(p:Pet)->bool:
	if not CARRIER_SEATS.eligible(main,p,true):return false
	var age:float=p.power_t-p.last_interact_t
	return age>=0. and age<.2 and _seen.get(p,-1.)!=p.last_interact_t

func _configure_schedule() -> void:
	var rows := {}
	for id in JOBS:
		var j: Dictionary = JOBS[id]
		# Existing authored one-time jobs remain reliably available. New
		# approved side jobs can opt into deterministic rotating offers.
		rows[id] = {"giver": j.giver, "pay": j.pay, "chance": j.get("chance", 100), "repeat": true,"anti":j.get("anti",false),"cooldown":600.0}
	schedule.configure(rows, randi_range(1, 2147483647))


func setup(main_) -> Quests:
	main = main_
	name = "Quests"
	_configure_schedule()
	bean_tag.setup(self)
	for k in JOBS:
		state[k] = ""
	_place_hat.call_deferred()
	_connect_trial.call_deferred()
	rocco_job=ROCCO_JOB.new().setup(main_)
	add_child(rocco_job)
	anti=ANTI.new().setup(self);add_child(anti)
	terrace_jobs=TERRACE_JOBS.new().setup(self);add_child(terrace_jobs)
	offer_art=OFFER_ART.new().setup(main_);add_child(offer_art)
	return self


func _exit_tree()->void:
	bean_tag.reset()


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
	var owner=_job_pet("cheeks_drill")
	if p==owner and CARRIER_SEATS.eligible(main,p,true):
		_trial_started_pet=p.get_instance_id()

func _on_trial_finished(p:Pet, _seconds:float) -> void:
	if main.guest or not main.is_playing() or state.get("cheeks_drill")!="on" or trial_done:return
	if p.get_instance_id()!=_trial_started_pet or p!=_job_pet("cheeks_drill") or not CARRIER_SEATS.eligible(main,p,true):return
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
	if state.get(BEAN_TAG.ID)=="on":return false
	var sm = _snowman()
	return is_instance_valid(sm) and sm.progress < .99 and is_instance_valid(giver) and giver.char_name=="Tiny" and giver.role=="ratkid" and not giver.hidden_for_player


func snowman_phase() -> int:
	var claim: Dictionary = schedule.accepted(SNOWMAN_JOB)
	return int(claim.get("phase",-1))


func _snowman_seat_pet()->Pet:
	return _job_pet(SNOWMAN_JOB)

func _snowman_owner(p: Pet) -> bool:
	return is_instance_valid(p) and p==_snowman_seat_pet() and not p.fainted and Game.wallet_owner(p)==carrier_seat.get(SNOWMAN_JOB,0)


func _clear_snowman_anchor() -> void:
	CARRIER_SEATS.free_prop(_snowman_anchor)
	_snowman_anchor=null
	_snowman_anchor_phase=-1


func _sync_snowman_anchor(local_art:=true) -> void:
	if state.get(SNOWMAN_JOB)!="on":
		if is_instance_valid(_snowman_anchor):_clear_snowman_anchor()
		return
	var phase: int = snowman_phase()
	var sm = _snowman() if phase>=0 and phase<SNOWMAN_PATS.size() else null
	if not is_instance_valid(sm):
		if is_instance_valid(_snowman_anchor):_clear_snowman_anchor()
		return
	if is_instance_valid(_snowman_anchor) and _snowman_anchor.get_parent()==sm and _snowman_anchor_phase==phase:
		_snowman_local_art(sm,local_art)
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
	_snowman_local_art(sm,local_art)


func _snowman_local_art(sm,local_art:bool)->void:
	if not is_instance_valid(_snowman_anchor):return
	if not local_art:
		for child in _snowman_anchor.get_children():CARRIER_SEATS.free_prop(child)
		return
	if _snowman_anchor.get_child_count()>0:return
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
	_sync_snowman_anchor(_near_any(_quest_seat_pets(),_snowman(),LOCAL_RADIUS))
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
	_wire_cue(seat,"snow",sm.global_position,phase)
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
	var out := {"_schedule": schedule.to_save(), "_rocco_remote":rocco_job.remote_claim if is_instance_valid(rocco_job) else false}
	for k in JOBS:
		if state[k] != "":
			out[k] = {"stage": state[k], "seat": completed_seats.get(k,1) if state[k]=="done" else carrier_seat.get(k, 1), "remote":remote_claims.get(k,false)}
	if out.has(HIDE_JOB) and state[HIDE_JOB]=="on":
		out[HIDE_JOB]["found_mask"]=hide_mask
		out[HIDE_JOB]["layout"]=_hide_layout.duplicate()
	if out.has("hat") and state["hat"] == "on":
		out["hat"]["recovered"] = hat_recovered
		out["hat"]["delivered"] = hat_delivered
	if out.has("cheeks_drill") and state["cheeks_drill"]=="on":out["cheeks_drill"]["trial_done"]=trial_done
	if out.has(SNOWMAN_JOB) and state[SNOWMAN_JOB]=="on":
		var sm=_snowman()
		if is_instance_valid(sm):out[SNOWMAN_JOB]["snow_progress"]=sm.progress
	if is_instance_valid(anti):out["_anti"]=anti.to_save()
	if is_instance_valid(terrace_jobs):out["_terrace"]=terrace_jobs.to_save()
	return out


func restore(value) -> void:
	var jobs: Dictionary = value if value is Dictionary else {}
	if not schedule.restore(jobs.get("_schedule", {})):
		_configure_schedule()
	_clear_crate()
	_clear_milk()
	_clear_gomez()
	_clear_granny()
	_clear_alf_cue()
	CARRIER_SEATS.free_prop(_gomez_fuel_fx);_gomez_fuel_fx=null
	_hide_reset()
	bean_tag.reset()
	carrier.clear()
	carrier_seat.clear()
	remote_claims.clear();completed_seats.clear()
	if is_instance_valid(rocco_job):rocco_job.remote_claim=jobs.get("_rocco_remote",false)==true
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
			remote_claims[k]=saved.get("remote",false)==true
			if k == "hat":
				var recovered = saved.get("recovered", false)
				hat_recovered = recovered is bool and recovered
				var delivered = saved.get("delivered", false)
				hat_delivered = hat_recovered or (delivered is bool and delivered)
			elif k_is_terrace(k):
				var record:Dictionary=schedule.accepted(k)
				var allowed_phases:Array=[0,1]
				if k==TERRACE_JOBS.RUSTY.ID:allowed_phases=[0,1,2,3,4]
				elif k in ["belton_footwork",TERRACE_JOBS.ROPE.ID,TERRACE_JOBS.DOCK.ID,TERRACE_JOBS.CROAKER.ID]:allowed_phases=[0,1,2,3]
				elif k in [TERRACE_JOBS.WALTER,TERRACE_JOBS.PATROL.ID,TERRACE_JOBS.STILLNESS.ID]:allowed_phases=[0,1,2]
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or int(record.get("phase",-1)) not in allowed_phases:
					state[k]="";carrier_seat.erase(k)
			elif k_is_anti(k):
				var record:Dictionary=schedule.accepted(k)
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or int(record.get("phase",-1)) not in [0,1]:
					state[k]="";carrier_seat.erase(k)
			elif k==BEAN_TAG.ID:
				var record:Dictionary=schedule.accepted(k)
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or int(record.get("phase",-1)) not in [0,1]:
					state[k]="";carrier_seat.erase(k)
			elif k==HIDE_JOB:
				var record:Dictionary=schedule.accepted(HIDE_JOB)
				var mask=int(saved.get("found_mask",0))
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or mask<0 or mask>6 or HIDE_SEEK.count(mask)!=record.get("phase",-1):
					state[k]="";carrier_seat.erase(k)
				else:
					hide_mask=mask;_hide_restore=true
					var layout=saved.get("layout",[])
					if layout is Array and layout.size()==3:_hide_layout=layout.duplicate()
			elif k=="cheeks_drill":
				trial_done=saved.get("trial_done",false)==true and schedule.accepted(k).get("phase",0)==1
			elif k==ALF_JOB:
				var record:Dictionary=schedule.accepted(k)
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or alf_phase()<0 or alf_phase()>3:
					state[k]="";carrier_seat.erase(k)
			elif k==GRANNY_JOB:
				var record:Dictionary=schedule.accepted(k)
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or granny_phase()<0 or granny_phase()>3:
					state[k]="";carrier_seat.erase(k)
			elif k==GOMEZ_JOB:
				var record:Dictionary=schedule.accepted(k)
				if record.is_empty() or record.get("seat",0)!=carrier_seat[k] or gomez_phase()<0 or gomez_phase()>2:
					state[k]="";carrier_seat.erase(k)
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
			completed_seats[k]=CARRIER_SEATS.read_slot(saved.get("seat",1))
			done_count += 1
	_refresh_hat()
	_sync_snowman_anchor(false)
	_sync_gomez(false)
	_sync_granny()
	if is_instance_valid(anti):anti.restore(jobs.get("_anti",{}))
	if is_instance_valid(terrace_jobs):terrace_jobs.restore(jobs.get("_terrace",{}))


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


func _hide_pet()->Pet:
	return _job_pet(HIDE_JOB)

func _hide_offer_ready()->bool:
	if state.get(BEAN_TAG.ID)=="on":return false
	var sm=_snowman()
	if not is_instance_valid(sm):return false
	for i in 3:
		var kid=HIDE_SEEK.kid(main,i)
		if not is_instance_valid(kid) or kid.hidden_for_player or kid.extra.has("hide_seek_mode") or kid.global_position.distance_to(sm.global_position)>3.5:return false
	if _hide_routes.size()==3 and _hide_plan_cycle==schedule.cycle():return true
	if Time.get_ticks_msec()<_hide_plan_retry_ms:return false
	_hide_plan_retry_ms=Time.get_ticks_msec()+1000
	_hide_plan_cycle=schedule.cycle()
	var plan:Dictionary=HIDE_SEEK.choose(main,schedule._seed+schedule.cycle())
	_hide_routes=plan.get("routes",[]);_hide_layout=plan.get("layout",[])
	return _hide_routes.size()==3

func _hide_reset()->void:
	hide_mask=0;_hide_routes=[];_hide_layout=[];_hide_started=false;_hide_ready=false;_hide_restore=false
	_hide_plan_retry_ms=0;_hide_plan_cycle=-1
	if not is_instance_valid(main) or not is_instance_valid(main.folk):return
	for i in 3:
		var kid=HIDE_SEEK.kid(main,i)
		if is_instance_valid(kid) and kid.extra.has("hide_seek_mode"):
			# A real save load can reuse Main. Restore the real NPC home
			# first, then admit only the saved un-found hiding children.
			HIDE_SEEK.clear_actor(kid)
			kid.global_position=kid.home+Vector3.UP*.05
			kid.velocity=Vector3.ZERO;kid.state="idle"

func _hide_begin(restored:bool)->void:
	if _hide_routes.size()!=3:return
	for i in 3:
		var kid=HIDE_SEEK.kid(main,i)
		if not is_instance_valid(kid):return
		if hide_mask&(1<<i):continue
		var way:Array=_hide_routes[i].duplicate()
		if restored:
			# Scene admission after loading a saved game: reconstitute the
			# exact logical hiding position, not a second copy of the child.
			kid.global_position=way[-1]+Vector3.UP*.035
			HIDE_SEEK.assign(kid,[],"hidden")
			kid.extra["hide_seek_spot"]=way[-1]
		else:
			# Actual children run along the public street and behind the stall.
			HIDE_SEEK.assign(kid,HIDE_SEEK.leave_snowman(kid,_snowman().global_position,way),"hiding")
	_hide_started=true
	_hide_actor_clearance()

func _hide_actor_clearance()->void:
	# Only the three playing children get these body-to-body exceptions;
	# no terrain or prop collisions are disabled. Recheck real local seats
	# after a join or character switch, and preserve prior exceptions.
	for i in 3:
		var kid=HIDE_SEEK.kid(main,i)
		if not is_instance_valid(kid) or not kid.extra.has("hide_seek_mode"):continue
		for j in 3:
			var other=HIDE_SEEK.kid(main,j)
			if is_instance_valid(other) and other!=kid:kid.hide_seek_ignore(other)
		for pet in main.all_pets():
			if is_instance_valid(pet):kid.hide_seek_ignore(pet)

func _hide_tick(local_pets=null)->void:
	if state.get(HIDE_JOB)!="on":return
	if local_pets==null:local_pets=_quest_seat_pets()
	var local:=_hide_area(local_pets)
	if not _hide_started:
		if not local:return
		if not is_instance_valid(_snowman()):return
		if Time.get_ticks_msec()<_hide_plan_retry_ms:return
		_hide_plan_retry_ms=Time.get_ticks_msec()+1000
		var claim:Dictionary=schedule.accepted(HIDE_JOB)
		var plan:Dictionary=HIDE_SEEK.choose(main,schedule._seed+int(claim.get("cycle",0)),_hide_layout)
		_hide_routes=plan.get("routes",[]);_hide_layout=plan.get("layout",[])
		if _hide_routes.size()!=3:return
		_hide_begin(_hide_restore)
	if _hide_ready:return
	if local:_hide_actor_clearance()
	for i in 3:
		if hide_mask&(1<<i):continue
		var kid=HIDE_SEEK.kid(main,i)
		if not is_instance_valid(kid):return
		# No model or collision is resident after everyone leaves town.
		# The logical schedule can reach its destination while unloaded.
		if kid.extra.get("hide_seek_mode","")=="hiding" and not kid.has_visual():
			var nearby:=false
			for p in local_pets:
				if _near_node(p,kid,40.0):nearby=true
			if not nearby:
				kid.global_position=_hide_routes[i][-1]
				HIDE_SEEK.assign(kid,[],"hidden")
				kid.extra["hide_seek_spot"]=_hide_routes[i][-1]
		if kid.extra.get("hide_seek_mode","")!="hidden":return
	_hide_ready=true
	var p=_hide_pet()
	if is_instance_valid(p):_note("Ready or not! Find the three hidden kids.",p)

func _hide_size_context(p:Pet)->Dictionary:
	var starter_sizes:Array=[]
	var exclude:Array[RID]=[]
	var gates:Array=[]
	if is_instance_valid(p):
		for starter in [main.stiffles,main.larry]:
			if is_instance_valid(starter) and is_instance_valid(starter.col) and starter.col.shape is BoxShape3D:starter_sizes.append(starter.col.shape.size)
		# This survey runs only after sustained actual wall contact, at a
		# bounded interval. Never scan the roster during ordinary walking.
		for actor in main.folk.all:
			if is_instance_valid(actor) and actor.global_position.distance_to(p.global_position)<3.:exclude.append(actor.get_rid())
		for pet in main.all_pets():
			if pet!=p and is_instance_valid(pet) and pet.global_position.distance_to(p.global_position)<3.:exclude.append(pet.get_rid())
			# Nearby samples of the actual selected hiding approach, not a
		# map-wide guess. The helper verifies world collision for both
		# actual starter sizes before accepting any sample.
		for i in _hide_routes.size():
			if hide_mask&(1<<i):continue
			var route:Array=_hide_routes[i]
			for j in range(1,route.size()):
				var a:Vector3=route[j-1];var b:Vector3=route[j]
				var along:Vector3=(b-a).slide(Vector3.UP)
				var length:=along.length()
				if length<.05:continue
				var direction:=along/length
				var t:=clampf((p.global_position-a).dot(direction)/length,0.,1.)
				for offset:float in [-.25,0.,.25,.50]:
					var pt:Vector3=a.lerp(b,clampf(t+offset/length,0.,1.))
					if (pt-p.global_position).slide(Vector3.UP).length()<.83:gates.append({"at":pt,"dir":direction})
	return {"starters":starter_sizes,"exclude":exclude,"gates":gates}

func _hide_puzzle_size_hint(dt:float)->void:
	# Only an active owner, after the children hid, near an unfound
	# actual target. No quip about random walls elsewhere in town.
	if state.get(HIDE_JOB)!="on":return
	var p=_hide_pet()
	var slot:int=carrier_seat.get(HIDE_JOB,0)
	var nearby:=false
	if is_instance_valid(p) and _hide_ready:
		for i in 3:
			var kid=HIDE_SEEK.kid(main,i)
			if (hide_mask&(1<<i))==0 and is_instance_valid(kid) and p.global_position.distance_to(kid.global_position)<7.5:nearby=true
	size_hint.observe(p,slot,HIDE_JOB,nearby,dt,_hide_size_context.bind(p),Narrator.hint_puzzle_size)


func hide_objective()->String:
	return "Search behind the Canal Street market stalls. Find Tiny, Bean and Dot (%d/3)."%HIDE_SEEK.count(hide_mask)

func hide_target(slot:int):
	# Compass guides to the search neighborhood, never a hiding child.
	if state.get(HIDE_JOB)=="on" and carrier_seat.get(HIDE_JOB,0)==slot:return _snowman()
	return null

func _hide_find(p:Pet)->bool:
	if not _hide_ready or p!=_hide_pet() or Game.wallet_owner(p)!=carrier_seat.get(HIDE_JOB,0):return false
	for i in 3:
		if hide_mask&(1<<i):continue
		var kid=HIDE_SEEK.kid(main,i)
		if not HIDE_SEEK.can_find(p,kid):continue
		var phase:int=HIDE_SEEK.count(hide_mask)
		var seat:int=carrier_seat[HIDE_JOB]
		if not schedule.set_phase(HIDE_JOB,seat,phase,phase+1,not main.guest):return false
		hide_mask|=1<<i
		kid.ensure_visual()
		kid.say(["Oh, you got me!","I thought I was invisible!","Found me! Good spotting!"][i])
		kid.play_act()
		Anime.emote(kid,"shock",1.1)
		var path:Array=_hide_routes[i].duplicate();path.reverse()
		HIDE_SEEK.assign(kid,path,"return")
		kid.extra["hide_seek_return_after"]=kid.clock+.95
		_hide_actor_clearance()
		_note("Found %s! %d/3."%[HIDE_SEEK.KIDS[i],phase+1],p)
		if phase==2:
			# Claim closed before reward; no remote or repeated input payout.
			if schedule.complete(HIDE_JOB,seat,true,not main.guest)!=2:return false
			state[HIDE_JOB]="done";done_count+=1;completed_seats[HIDE_JOB]=seat
			carrier.erase(HIDE_JOB);carrier_seat.erase(HIDE_JOB)
			Game.add_gold(2,seat)
			Anime.emote(p,"sparkle",1.1)
			_note("Hide and seek: all three found! +2 gold.",p)
			Sfx.play("bell",p.global_position,-4.0,1.6,0.0)
		return true
	return false


# Granny's original role, her actual 11-bell chime lane, and its three
# distinct surveyed approach points. No stolen clapper or new NPC.
# Alf's existing street performance (never the farm double or paid song
# merchant). Respond to real strums; no new instrument, notes or music asset.
func _alf_actor():
	if not is_instance_valid(main) or not is_instance_valid(main.folk):return null
	var actor=main.folk.by_name.get("Alf")
	return actor if is_instance_valid(actor) and actor.role=="alf" and actor!=main.folk.get("farm_alf") and not actor.hidden_for_player else null

func _alf_busk_ready(actor)->bool:
	if not is_instance_valid(actor) or actor!=_alf_actor() or actor.state!="play" or actor.extra.get("guitar_override",false) or not actor.extra.get("at_stop",false):return false
	if actor.routine.is_empty():return false
	var stop:Array=actor.routine[actor.routine_i % actor.routine.size()]
	if stop.size()<3 or stop[1]!="busk" or actor.global_position.distance_to(stop[0])>2.2:return false
	return is_instance_valid(actor.guitar_visual) and is_instance_valid(actor.guitar_visual.prop)

func _alf_pet()->Pet:
	return _job_pet(ALF_JOB)

func alf_phase()->int:
	return int(schedule.accepted(ALF_JOB).get("phase",-1))

func _clear_alf_cue()->void:
	_alf_cue_until=-1.0
	_alf_last_cue=-100.0
	_alf_cue_actor=null

func alf_target(slot:int):
	if state.get(ALF_JOB)!="on" or carrier_seat.get(ALF_JOB,0)!=slot:return null
	return _alf_actor()

func alf_objective()->String:
	if alf_phase()==3:return "Report back to Alf at his Lantern Town busking spot."
	return "At Alf’s street performance, press Interact on three guitar sparkles (%d/3)." % maxi(0,alf_phase())

func _alf_contact(p:Pet,actor)->bool:
	if not is_instance_valid(actor) or p.global_position.distance_to(actor.global_position)>REACH:return false
	var exclude:Array[RID]=[p.get_rid()]
	if actor is CollisionObject3D:exclude.append(actor.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.64,actor.global_position+Vector3.UP*.64,1,exclude)
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# Invoked only after Alf's original Tune.cue() produces an actual note
# and drives his existing inverted guitar-animation beat.
func alf_rehearsal_note(actor)->void:
	if main.guest or not main.is_playing() or state.get(ALF_JOB)!="on" or alf_phase()<0 or alf_phase()>=3 or not _alf_busk_ready(actor):return
	var p:=_alf_pet()
	if not is_instance_valid(p) or not _alf_contact(p,actor):return
	if actor.clock<_alf_last_cue+ALF_CUE_GAP:return
	_alf_last_cue=actor.clock
	var seat:int=carrier_seat.get(ALF_JOB,0)
	var pl=main.player(seat)
	_alf_cue_until=actor.clock+(ALF_RESPONSE_WINDOW+.35 if pl and pl.remote else ALF_RESPONSE_WINDOW)
	_alf_cue_actor=actor
	Anime.emote(actor,"sparkle",ALF_RESPONSE_WINDOW)
	_wire_cue(seat,"alf",actor.global_position,0)

func _alf_consume_press(p:Pet)->void:
	# Quest runs only during public busking, never at the merchant stand.
	# Do not poison the merchant's own per-customer purchase debounce.
	_seen[p]=p.last_interact_t

func alf_band_press(p:Pet,actor)->bool:
	if main.guest or not main.is_playing() or not is_instance_valid(p) or p.fainted or p.death_active or p.roster_dormant or p.bubble_visit!=null:return false
	if not _fresh(p):return false
	var seat:int=Game.wallet_owner(p)
	var pl=main.player(seat) if seat>=1 and seat<=5 else null
	if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true) or not _alf_busk_ready(actor) or not _alf_contact(p,actor):return false
	if _can_offer(ALF_JOB):
		if schedule.offer("Alf",true,true)!=ALF_JOB:return false
		_take(ALF_JOB,p,actor)
		if state.get(ALF_JOB)!="on":return false
		_alf_consume_press(p)
		return true
	if state.get(ALF_JOB)!="on" or _alf_pet()!=p:return false
	_alf_consume_press(p)
	var phase:=alf_phase()
	if phase==3:
		_finish(ALF_JOB,p,actor)
		return true
	# Presses outside the current real visual beat cannot auto-complete
	# when the next cue arrives, and one cue can advance only one phase.
	if phase<0 or _alf_cue_actor!=actor or actor.clock>_alf_cue_until:return true
	if not schedule.set_phase(ALF_JOB,seat,phase,phase+1,true):return true
	_alf_cue_until=-1.0
	_alf_cue_actor=null
	p.play_sound("tap")
	Anime.emote(p,"sparkle",.65)
	_note(alf_objective(),p)
	return true


func _granny_actor():
	if not is_instance_valid(main) or not is_instance_valid(main.folk):return null
	var granny=main.folk.by_name.get("Granny Ram")
	return granny if is_instance_valid(granny) and granny.role=="ram" and granny.extra.get("sells","")=="charms" and not granny.hidden_for_player else null

func _granny_lane():
	if not is_instance_valid(main) or not is_instance_valid(main.level):return null
	var lane=main.level.get_node_or_null("GrannyRamCharmLane")
	return lane if is_instance_valid(lane) and lane.get_node_or_null("LintelChimes")!=null and lane.chime_banks.size()==3 else null

func granny_phase()->int:
	return int(schedule.accepted(GRANNY_JOB).get("phase",-1))

func _granny_pet()->Pet:
	return _job_pet(GRANNY_JOB)

func _clear_granny()->void:
	CARRIER_SEATS.free_prop(_granny_anchor);_granny_anchor=null;_granny_anchor_phase=-1

func _sync_granny()->void:
	var phase:=granny_phase()
	if state.get(GRANNY_JOB)!="on" or phase<0 or phase>=3:
		_clear_granny();return
	var lane=_granny_lane()
	if not is_instance_valid(lane):_clear_granny();return
	if _granny_anchor_phase==phase and is_instance_valid(_granny_anchor):return
	_clear_granny()
	var at:Vector3=lane.chime_job_point(GRANNY_BANK_ORDER[phase])
	if not at.is_finite():return
	_granny_anchor=Node3D.new()
	_granny_anchor.name="GrannyChimeCheck%d"%phase
	lane.add_child(_granny_anchor)
	_granny_anchor.global_position=at
	_granny_anchor_phase=phase

func granny_target(slot:int):
	if state.get(GRANNY_JOB)!="on" or carrier_seat.get(GRANNY_JOB,0)!=slot:return null
	if granny_phase()==3:return _granny_actor()
	return _granny_anchor if is_instance_valid(_granny_anchor) else null

func granny_objective()->String:
	var phase:=granny_phase()
	if phase==3:return "Return to Granny Ram for your one gold."
	if phase>=0 and phase<3:return "Test the %s chimes at Granny’s lane (%d/3)." % [["north end","middle","south end"][phase],phase]
	return "Help Granny check her wind chimes."

func _granny_contact(p:Pet,target:Node3D,reach:float)->bool:
	if not is_instance_valid(target) or p.global_position.distance_to(target.global_position)>reach:return false
	var exclude:Array[RID]=[p.get_rid()]
	if target is CollisionObject3D:exclude.append(target.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.64,target.global_position+Vector3.UP*.64,1,exclude)
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _granny_gesture(granny)->void:
	if not is_instance_valid(granny):return
	granny.ensure_visual()
	# Her gentle original fidget is appropriate here, not her strong hit.
	if is_instance_valid(granny.anim) and granny.anim.has_animation("fidget"):
		granny.hold("fidget",granny.anim.get_animation("fidget").length)

func _granny_consume(p:Pet,granny)->void:
	_seen[p]=p.last_interact_t
	if is_instance_valid(granny):granny.extra["paid_at_"+str(Game.wallet_owner(p))]=p.last_interact_t

func granny_stall_press(p:Pet,giver)->bool:
	if main.guest or not main.is_playing() or not is_instance_valid(p) or p.fainted or p.roster_dormant or p.bubble_visit!=null:return false
	if not _fresh(p):return false
	var seat:int=Game.wallet_owner(p)
	var pl=main.player(seat) if seat>=1 and seat<=5 else null
	if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true):return false
	var actual=_granny_actor()
	var lane=_granny_lane()
	if _can_offer(GRANNY_JOB):
		if giver!=actual or not is_instance_valid(actual) or not is_instance_valid(lane) or not _granny_contact(p,actual,REACH) or schedule.offer("Granny Ram",true,true)!=GRANNY_JOB:return false
		_take(GRANNY_JOB,p,actual)
		if state.get(GRANNY_JOB)!="on":return false
		_granny_consume(p,actual);return true
	if state.get(GRANNY_JOB)!="on" or _granny_pet()!=p or not is_instance_valid(lane):return false
	var phase:=granny_phase()
	_sync_granny()
	if phase>=0 and phase<3 and _granny_contact(p,_granny_anchor,.67):
		# Progress depends on the authentic bank actually ringing. The
		# ambient whole-lintel sway remains independent of these checks.
		if not lane.ring_job_bank(GRANNY_BANK_ORDER[phase]):return false
		_wire_cue(seat,"granny",_granny_anchor.global_position,GRANNY_BANK_ORDER[phase])
		if not schedule.set_phase(GRANNY_JOB,seat,phase,phase+1,true):return false
		_granny_consume(p,actual)
		p.play_sound("tap")
		Anime.emote(p,"sparkle",.65)
		if is_instance_valid(actual) and actual.global_position.distance_to(p.global_position)<6.0:_granny_gesture(actual)
		_sync_granny();_note(granny_objective(),p)
		return true
	if is_instance_valid(actual) and _granny_contact(p,actual,REACH):
		_granny_consume(p,actual)
		if phase==3:_finish(GRANNY_JOB,p,actual)
		else:actual.say(JOBS[GRANNY_JOB].wait)
		return true
	return false


# Original Gomez, actual chestnut-stall cart and the existing barrel are
# required. A selected playable Gomez never duplicates the NPC or claims himself.
func _gomez_actor():
	if not is_instance_valid(main) or not is_instance_valid(main.folk):return null
	var g=main.folk.by_name.get("Gomez")
	return g if is_instance_valid(g) and g.role=="gomez" and g.extra.get("sells","")=="chestnuts" and not g.hidden_for_player else null

func _gomez_ready()->bool:
	return ResourceLoader.exists(GOMEZ_FUEL.WOOD) and is_instance_valid(_gomez_actor()) and is_instance_valid(main.folk.gomez_barrel) and is_instance_valid(main.level) and is_instance_valid(main.level.town) and main.level.town.has_node(GOMEZ_FUEL.CART)

func gomez_phase()->int:
	return int(schedule.accepted(GOMEZ_JOB).get("phase",-1))

func _gomez_pet()->Pet:
	return _job_pet(GOMEZ_JOB)

func _clear_gomez()->void:
	CARRIER_SEATS.free_prop(props.get(GOMEZ_JOB));props.erase(GOMEZ_JOB)
	CARRIER_SEATS.free_prop(_gomez_anchor);_gomez_anchor=null;_gomez_anchor_phase=-1

func _sync_gomez(local_art:=true)->void:
	var phase:=gomez_phase()
	if state.get(GOMEZ_JOB)!="on" or phase<0 or phase>2:
		_clear_gomez();return
	var p:=_gomez_pet()
	var cargo=props.get(GOMEZ_JOB)
	if is_instance_valid(cargo) and (phase!=1 or p==null or cargo.get_parent()!=p.model_root):
		CARRIER_SEATS.free_prop(cargo);props.erase(GOMEZ_JOB);cargo=null
	if phase==1 and p!=null and not is_instance_valid(cargo):
		cargo=GOMEZ_FUEL.firewood()
		cargo.position=Vector3(.0,p.body_h*.84,-.22)
		p.model_root.add_child(cargo);props[GOMEZ_JOB]=cargo
	if _gomez_anchor_phase==phase and is_instance_valid(_gomez_anchor):
		_gomez_local_art(phase,local_art);return
	CARRIER_SEATS.free_prop(_gomez_anchor);_gomez_anchor=null;_gomez_anchor_phase=-1
	if phase==2 or not is_instance_valid(main.level):return
	_gomez_anchor=Node3D.new()
	_gomez_anchor.name="GomezFirewoodPickup" if phase==0 else "GomezBarrelApproach"
	main.level.add_child(_gomez_anchor)
	_gomez_anchor.global_position=GOMEZ_FUEL.point(GOMEZ_FUEL.SUPPLY if phase==0 else GOMEZ_FUEL.DELIVERY)
	_gomez_anchor_phase=phase
	_gomez_local_art(phase,local_art)

func _gomez_local_art(phase:int,local_art:bool)->void:
	if not is_instance_valid(_gomez_anchor) or phase!=0:return
	if local_art and _gomez_anchor.get_child_count()==0:_gomez_anchor.add_child(GOMEZ_FUEL.firewood(.64))
	elif not local_art:
		for child in _gomez_anchor.get_children():CARRIER_SEATS.free_prop(child)

func gomez_target(slot:int):
	if state.get(GOMEZ_JOB)!="on" or carrier_seat.get(GOMEZ_JOB,0)!=slot:return null
	if gomez_phase()==2:return _gomez_actor()
	return _gomez_anchor if is_instance_valid(_gomez_anchor) else null

func gomez_objective()->String:
	match gomez_phase():
		0:return "Collect split logs beside the cart near Gomez’s chestnut stall."
		1:return "Deliver the fuel beside Gomez’s warm barrel."
		2:return "Report to Gomez for your one gold."
	return "Help refill Gomez’s barrel fire."

func _gomez_contact(p:Pet,at:Node3D,reach:float)->bool:
	if not is_instance_valid(at) or p.global_position.distance_to(at.global_position)>reach:return false
	var exclude:Array[RID]=[p.get_rid()]
	if at is CollisionObject3D:exclude.append(at.get_rid())
	var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.64,at.global_position+Vector3.UP*.64,1,exclude)
	return p.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _gomez_consume(p:Pet,giver)->void:
	_seen[p]=p.last_interact_t
	# Share the shop's per-seat debounce even when Quests handled B first.
	if is_instance_valid(giver):
		giver.extra["paid_at_"+str(Game.wallet_owner(p))]=p.last_interact_t

# Called from both the real NPC shop and quest update, with a single
# shared input stamp. A successful quest interaction never buys chestnuts.
func gomez_stall_press(p:Pet,giver)->bool:
	if main.guest or not main.is_playing() or not is_instance_valid(p) or p.fainted or p.roster_dormant or p.bubble_visit!=null:return false
	if not _fresh(p):return false
	var seat:int=Game.wallet_owner(p)
	var pl=main.player(seat) if seat>=1 and seat<=5 else null
	if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true):return false
	var actual=_gomez_actor()
	if _can_offer(GOMEZ_JOB):
		if giver!=actual or not _gomez_ready() or not _gomez_contact(p,actual,REACH) or schedule.offer("Gomez",true,true)!=GOMEZ_JOB:return false
		_take(GOMEZ_JOB,p,actual)
		if state.get(GOMEZ_JOB)!="on":return false
		_gomez_consume(p,actual);return true
	if state.get(GOMEZ_JOB)!="on" or _gomez_pet()!=p or not is_instance_valid(main.folk.gomez_barrel):return false
	var phase:=gomez_phase()
	_sync_gomez()
	if phase in [0,1] and _gomez_contact(p,_gomez_anchor,1.1):
		if phase==0 and (_gomez_anchor.get_child_count()!=1 or _gomez_anchor.get_child(0).get_meta("fuel_source","")!=GOMEZ_FUEL.WOOD):return false
		if phase==1 and (not is_instance_valid(props.get(GOMEZ_JOB)) or _gomez_anchor.global_position.distance_to(main.folk.gomez_barrel.global_position)>3.1):return false
		if not schedule.set_phase(GOMEZ_JOB,seat,phase,phase+1,true):return false
		_gomez_consume(p,actual)
		p.play_sound("tap")
		if phase==1:
			_gomez_fuel_fx=props.get(GOMEZ_JOB)
			props.erase(GOMEZ_JOB)
			GOMEZ_FUEL.fuel_throw(_gomez_fuel_fx,main.level,main.folk.gomez_barrel)
			_wire_cue(seat,"gomez",_gomez_anchor.global_position,0)
			Anime.emote(p,"sparkle",1.1)
			if is_instance_valid(actual):
				actual.ensure_visual();actual.play_act()
		_sync_gomez()
		_note(gomez_objective(),p)
		return true
	if is_instance_valid(actual) and _gomez_contact(p,actual,REACH):
		_gomez_consume(p,actual)
		if phase==2:_finish(GOMEZ_JOB,p,actual)
		else:actual.say(JOBS[GOMEZ_JOB].wait)
		return true
	return false


func _milk_seat_pet()->Pet:
	return _job_pet(MILK_JOB)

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
		var p: Pet = _job_pet(k)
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


## Seat interest comes exclusively from genuine controlled local seats
## and host-authenticated remote owners. No camera, guest puppet or wandering
## unselected companion can activate a physical quest.
func _quest_seat_pets()->Array:
	var pets:Array=[]
	for pl in main.players:
		if CARRIER_SEATS.eligible(main,pl.pet):pets.append(pl.pet)
	return pets

static func _near_node(p:Node3D,n,reach:float)->bool:
	return is_instance_valid(p) and is_instance_valid(n) and p.global_position.distance_squared_to(n.global_position)<=reach*reach

static func _near_any(pets:Array,n,reach:float)->bool:
	for p in pets:
		if _near_node(p,n,reach):return true
	return false

func _hide_area(pets:Array)->bool:
	if _near_any(pets,_snowman(),40.0):return true
	for i in 3:
		if _near_any(pets,HIDE_SEEK.kid(main,i),40.0):return true
	return false

func _gomez_area(pets:Array)->bool:
	if _near_any(pets,_gomez_actor(),LOCAL_RADIUS):return true
	if is_instance_valid(_gomez_anchor):return _near_any(pets,_gomez_anchor,LOCAL_RADIUS)
	var phase:=gomez_phase()
	if phase==0:
		var at:=GOMEZ_FUEL.point(GOMEZ_FUEL.SUPPLY)
		for p in pets:
			if p.global_position.distance_squared_to(at)<=LOCAL_RADIUS*LOCAL_RADIUS:return true
	return false

func _hat_contact(p:Pet)->void:
	var anchor=props.get("hat")
	if state.get("hat")=="on" and carrier.get("hat")==p and is_instance_valid(anchor) and anchor.visible and hat_delivered and is_instance_valid(_hat_visual) and _hat_visual.can_pick_up() and _near_node(p,anchor,1.6):
		_pick_up_hat(p)

# One physical press may be consumed only once; gate each actual action
# by its giver or current real objective before invoking specialized logic.
func _local_press(p:Pet)->void:
	for k in JOBS:
		if not _fresh(p):return
		var j:Dictionary=JOBS[k]
		var giver=main.folk.by_name.get(j.giver)
		var local_giver:=_near_node(p,giver,REACH)
		if k_is_terrace(k):
			if local_giver or (terrace_jobs.rusty_job.near_action(p) if k=="rusty_loading" else state[k]=="on"):terrace_jobs.press(k,p)
			continue
		if k_is_anti(k):
			if local_giver:anti.press(k,p)
			continue
		if k==ALF_JOB:
			if local_giver:alf_band_press(p,_alf_actor())
			continue
		if k==GRANNY_JOB:
			if local_giver or (state[k]=="on" and _near_node(p,_granny_anchor,REACH)):granny_stall_press(p,_granny_actor())
			continue
		if k==GOMEZ_JOB:
			if local_giver or (state[k]=="on" and _near_node(p,_gomez_anchor,REACH)):gomez_stall_press(p,_gomez_actor())
			continue
		if local_giver and _can_offer(k) and not giver.hidden_for_player and _offer_ready(k,p,giver):
			_seen[p]=p.last_interact_t
			_take(k,p,giver)
			continue
		if state[k]!="on":continue
		var to=main.folk.by_name.get(j.to)
		if k==BEAN_TAG.ID:
			if bean_tag.press(p):_seen[p]=p.last_interact_t
			continue
		if k==HIDE_JOB:
			if p==_hide_pet() and _hide_area([p]) and _hide_find(p):_seen[p]=p.last_interact_t
			continue
		if k==MILK_JOB:
			if _milk_owner(p) and _near_node(p,_milk_counter(),1.8) and _milk_can_deliver(p):
				_seen[p]=p.last_interact_t
				_finish(k,p,to)
			continue
		if k==SNOWMAN_JOB:
			if not _snowman_owner(p):continue
			if _near_node(p,_snowman_anchor,REACH) and _snowman_pat(p):
				_seen[p]=p.last_interact_t
			elif _near_node(p,to,REACH):
				_seen[p]=p.last_interact_t
				if snowman_phase()==SNOWMAN_PATS.size():_finish(k,p,to)
				else:to.say(j.wait)
			continue
		if not _near_node(p,to,REACH):continue
		_seen[p]=p.last_interact_t
		if carrier.get(k)==p and (not j.get("find",false) or hat_recovered) and (not j.get("trial",false) or trial_done):
			_finish(k,p,to)
		elif giver and to==giver: giver.say(j.wait)


func _process(dt: float) -> void:
	if main == null or main.folk == null or not main.is_playing() or main.guest or main.get("in_cutscene")==true:
		bean_tag.reset()
		if is_instance_valid(terrace_jobs):terrace_jobs.market.suspend();terrace_jobs.patrol_job.suspend();terrace_jobs.rope_job.suspend();terrace_jobs.rusty_job.suspend();terrace_jobs.stillness.suspend();terrace_jobs.croaker.suspend();terrace_jobs.perimeter.suspend()
		if is_instance_valid(offer_art) and not (is_instance_valid(main) and main.guest):offer_art.clear()
		_offer_refresh_left=0.
		return
	var pets:=_quest_seat_pets()
	# Lightweight durable clock, expiry and cargo ownership continue even
	# away from objectives. Only local presentation/interaction is leased.
	_queen_clock += dt
	schedule.advance(dt,true,true)
	var active_seats:Array=[]
	for pl in main.players:
		if pl.pet in pets and not pl.pet.menu_input_blocked:active_seats.append(pl.slot)
	for id in schedule.expire(dt,active_seats):
		_reset_job(id,true)
	_sync_carriers()
	if state.get(GOMEZ_JOB)=="on" or is_instance_valid(_gomez_anchor) or props.has(GOMEZ_JOB):_sync_gomez(_gomez_area(pets))
	if state.get(GRANNY_JOB)=="on" or is_instance_valid(_granny_anchor):_sync_granny()
	if state.get("hat")=="on" or is_instance_valid(_hat_visual):_sync_hat_visual(dt)
	if state.get(SNOWMAN_JOB)=="on" or is_instance_valid(_snowman_anchor):_sync_snowman_anchor(_near_any(pets,_snowman(),LOCAL_RADIUS))
	anti.step(dt)
	terrace_jobs.step(dt)
	_queen_conversation(pets)
	rocco_job.step(dt,_seen,pets)
	if state.get(HIDE_JOB)=="on":
		_hide_tick(pets)
		_hide_puzzle_size_hint(dt)
	if state.get(BEAN_TAG.ID)=="on":bean_tag.step(dt)
	for p in pets:
		if not CARRIER_SEATS.eligible(main,p,true):continue
		# Automatic hat pickup remains a real local contact, not a press.
		if state.get("hat")=="on":_hat_contact(p)
		if _fresh(p):_local_press(p)
	_offer_refresh_left-=dt
	if _offer_refresh_left<=0.:
		_offer_refresh_left=OFFER_REFRESH
		_update_offer_art()


func _queen_conversation(local_pets=null) -> void:
	var valley: Valley = main.level.valley if main.level else null
	if valley == null or not is_instance_valid(valley.queen_prompt):
		return
	var queen: Npc = main.folk.by_name.get("Queen Bee")
	var prompt := valley.queen_prompt
	prompt.hide()
	if queen == null or queen.hidden_for_player or queen.global_position.distance_to(valley.nest) > 4.6:
		return
	if local_pets==null:local_pets=_quest_seat_pets()
	if not _near_any(local_pets,queen,8.0):return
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
		if ready and not queen.speech.speaking():
			preload("res://scripts/ui/context_interaction_offers.gd").publish(p,queen,"Talk to the Queen" if queen_line==0 else "Continue talking to the Queen")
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
	var seat := CARRIER_SEATS.owner(main,p)
	if seat<=0 or not CARRIER_SEATS.eligible(main,p,true) or not _can_offer(k):return
	if k==ALF_JOB:
		var pl=main.player(seat) if seat>=1 and seat<=5 else null
		if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true) or not _alf_busk_ready(giver) or not _alf_contact(p,giver):return
	if k==GRANNY_JOB:
		var pl=main.player(seat) if seat>=1 and seat<=5 else null
		if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true) or giver!=_granny_actor() or not is_instance_valid(_granny_lane()):return
	if k==GOMEZ_JOB:
		var pl=main.player(seat) if seat>=1 and seat<=5 else null
		if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true) or giver!=_gomez_actor() or not _gomez_ready():return
	if k==BEAN_TAG.ID and not bean_tag.can_accept(p,giver):return
	if k==HIDE_JOB:
		var pl=main.player(seat)
		if state.get(BEAN_TAG.ID)=="on" or pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true) or _hide_routes.size()!=3:return
	if k==MILK_JOB:
		var pl=main.player(seat)
		if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true):return
	if k==SNOWMAN_JOB:
		var pl=main.player(seat)
		if pl==null or pl.leaving or pl.pet!=p or not CARRIER_SEATS.eligible(main,p,true) or not _snowman_offer_ready(giver):return
	if not schedule.accept(k,seat,true,not main.guest):
		return
	if state.get(k)=="done":_reset_job(k,false)
	state[k] = "on"
	carrier_seat[k] = seat
	remote_claims[k]=main.player(seat).remote
	_sync_carriers()
	if k in [SNOWMAN_JOB,MILK_JOB,HIDE_JOB,GOMEZ_JOB,GRANNY_JOB,ALF_JOB,BEAN_TAG.ID]:giver.ensure_visual()
	giver.say(j.ask)
	if k==BEAN_TAG.ID:
		bean_tag.begin();giver.play_act()
		_note("Bean’s tag challenge: catch him running twice (1 gold)",p)
		return
	if k==ALF_JOB:
		_clear_alf_cue()
		_note("New job: Alf’s band practice (2 gold)",p)
		return
	if k==GRANNY_JOB:
		_sync_granny();_granny_gesture(giver)
		_note("New job: check Granny’s three chime banks (1 gold)",p)
		return
	if k==GOMEZ_JOB:
		_sync_gomez();giver.play_act()
		_note("New job: bring split logs to Gomez’s barrel (1 gold)",p)
		return
	if k==HIDE_JOB:
		hide_mask=0
		_hide_started=false
		_hide_ready=false
		giver.play_act()
		_hide_begin(false)
		_note("Hide and seek: find Tiny, Bean and Dot (2 gold)",p)
		return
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
	if main.guest or state.get(k)!="on" or not CARRIER_SEATS.eligible(main,p,true) or _job_pet(k)!=p:return
	if k=="cheeks_drill" and (not trial_done or schedule.accepted(k).get("phase",0)!=1):return
	if k==SNOWMAN_JOB and (state.get(k)!="on" or not _snowman_owner(p) or snowman_phase()!=SNOWMAN_PATS.size() or not is_instance_valid(to) or to!=main.folk.by_name.get("Tiny") or p.global_position.distance_to(to.global_position)>=REACH):return
	if k==MILK_JOB and (state.get(k)!="on" or not _milk_can_deliver(p)):return
	if k==ALF_JOB and (state.get(k)!="on" or _alf_pet()!=p or alf_phase()!=3 or not _alf_busk_ready(to) or not _alf_contact(p,to)):return
	if k==GRANNY_JOB and (state.get(k)!="on" or _granny_pet()!=p or granny_phase()!=3 or to!=_granny_actor() or not _granny_contact(p,to,REACH)):return
	if k==GOMEZ_JOB and (state.get(k)!="on" or _gomez_pet()!=p or gomez_phase()!=2 or to!=_gomez_actor() or not _gomez_contact(p,to,REACH)):return
	if k==BEAN_TAG.ID and not bean_tag.can_finish(p,to):return
	if k in ["cheeks_drill",SNOWMAN_JOB,MILK_JOB,GOMEZ_JOB,GRANNY_JOB,ALF_JOB,BEAN_TAG.ID] and schedule.complete(k,carrier_seat.get(k,1),true,not main.guest)!=j.pay:return
	state[k] = "done"
	completed_seats[k]=Game.wallet_owner(p)
	# Close the original offer claim before credit. Legacy accepted jobs
	# intentionally retain their existing carrier-seat fallback on reload.
	if k not in ["cheeks_drill",SNOWMAN_JOB,MILK_JOB,GOMEZ_JOB,GRANNY_JOB,ALF_JOB,BEAN_TAG.ID]:schedule.complete(k,carrier_seat.get(k,1),true,not main.guest)
	done_count += 1
	if k==MILK_JOB:
		# Carl's NPC never duplicates a selected hero. The real counter
		# accepts the pail when he is away or the player is Carl.
		if is_instance_valid(to) and not to.hidden_for_player and to.global_position.distance_to(p.global_position)<4.:
			to.ensure_visual();to.say(j.done);to.play_act()
		Anime.emote(p,"sparkle",1.1)
	else:
		if k in [SNOWMAN_JOB,GOMEZ_JOB,GRANNY_JOB,ALF_JOB,BEAN_TAG.ID]:to.ensure_visual()
		to.say(j.done)
		if k in ["cheeks_drill",SNOWMAN_JOB,GOMEZ_JOB,BEAN_TAG.ID]:to.play_act()
		elif k==GRANNY_JOB:_granny_gesture(to)
		elif k==ALF_JOB:Anime.emote(to,"hearts",1.0)
		else:Narrator.tell(p, "job_%s_done" % k, p)
	if k==SNOWMAN_JOB:_clear_snowman_anchor()
	if k==MILK_JOB:_clear_milk()
	if k==GOMEZ_JOB:_clear_gomez()
	if k==GRANNY_JOB:_clear_granny()
	if k==ALF_JOB:_clear_alf_cue()
	if k==BEAN_TAG.ID:bean_tag.reset()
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


func _wire_cue(slot:int,kind:String,at:Vector3,index:int)->void:
	var net=main.get("net")
	if is_instance_valid(net) and net.has_method("side_job_cue"):net.side_job_cue(slot,kind,at,index)

func _note(text: String, p) -> void:
	var net=main.get("net")
	var slot:int=Game.wallet_owner(p)
	if is_instance_valid(net) and net.has_method("side_job_note"):net.side_job_note(slot,text)
	if main.has_method("folk_note"):
		main.folk_note(text, p.global_position)

## Guest journal/cargo is a projection of the actual host claim ledger,
## never a second quest state machine or an automatically chosen compass.
func network_private(slot:int)->Array:
	var pl=main.player(slot)
	if pl==null or pl.leaving:return [[],[]]
	var view:Dictionary=load("res://scripts/pause_adventure.gd").ordinary_jobs_projection(main,slot)
	var jobs:Array=[]
	for row in view.jobs:
		var id:String=row.id
		if id=="rocco":
			if is_instance_valid(rocco_job) and rocco_job.carrier_seat==slot:jobs.append(row)
		elif JOBS.has(id):
			if (state.get(id)=="done" and completed_seats.get(id,1)==slot) or (state.get(id)=="on" and (carrier_seat.get(id)==slot or _job_pet(id)==pl.pet)):jobs.append(row)
	return [jobs,view.cargo]

func _wire_prop(rows:Array,id:String,kind:String,n:Node3D,viewer:Pet,actor:Pet=null,extra=null)->void:
	if not is_instance_valid(n) or not is_instance_valid(viewer) or n.global_position.distance_to(viewer.global_position)>30.:return
	rows.append([id,kind,n.position if is_instance_valid(actor) else n.global_position,actor.char_name if is_instance_valid(actor) else "",extra])

func _wire_drop(rows:Array,id:String,kind:String,drop:Node3D,viewer:Pet)->void:
	if not is_instance_valid(drop):return
	if is_instance_valid(drop.art):_wire_prop(rows,id,kind,drop.art,viewer)
	if is_instance_valid(drop.cat):
		var clip:String=str(drop.anim.assigned_animation) if is_instance_valid(drop.anim) else "idle"
		_wire_prop(rows,id+":cat","thief",drop.cat,viewer,null,[drop.cat.global_rotation.y,clip])

## Nearby authored art/pose leases. No quest target markers and no hidden
## kid locations; the ordinary NPC snapshot moves the real children.
func network_visual_rows(viewer:Pet,slot:int)->Array:
	var rows:Array=[]
	for row in _offer_rows(viewer,slot):rows.append(row)
	for item in [["delivery","crate"],[MILK_JOB,"milk"],[GOMEZ_JOB,"logs"]]:
		var p:Pet=carrier.get(item[0])
		if is_instance_valid(p) and state.get(item[0])=="on":_wire_prop(rows,"cargo:"+item[0],item[1],props.get(item[0]),viewer,p)
	if is_instance_valid(rocco_job):
		if rocco_job.stage==2 and is_instance_valid(rocco_job.carrier):_wire_prop(rows,"cargo:rocco","clapper_carry",rocco_job.carried_prop,viewer,rocco_job.carrier)
		if rocco_job.carrier_seat==slot and rocco_job.stage==1:_wire_drop(rows,"drop:rocco","clapper_drop",rocco_job._cache_drop,viewer)
		if rocco_job.stage==3 and is_instance_valid(rocco_job.clapper) and rocco_job.clapper.global_position.distance_to(viewer.global_position)<30.:
			rows.append(["rocco:bell","rocco_restored",Vector3(0,-.40,0),"",null])
	if carrier_seat.get("hat",0)==slot and state.get("hat")=="on":_wire_drop(rows,"drop:hat","hat",_hat_visual,viewer)
	if carrier_seat.get(SNOWMAN_JOB,0)==slot and state.get(SNOWMAN_JOB)=="on" and is_instance_valid(_snowman_anchor) and _snowman_anchor.get_child_count()>0:_wire_prop(rows,"snowman:pat","snow_pat",_snowman_anchor,viewer)
	if carrier_seat.get(GOMEZ_JOB,0)==slot and state.get(GOMEZ_JOB)=="on" and gomez_phase()==0 and is_instance_valid(_gomez_anchor) and _gomez_anchor.get_child_count()>0:
		_wire_prop(rows,"gomez:pickup","logs_pickup",_gomez_anchor,viewer)
	var sm=_snowman()
	if is_instance_valid(sm) and sm.global_position.distance_to(viewer.global_position)<30.:
		rows.append(["snowman:progress","snow_progress",sm.global_position,"",sm.progress])
	anti.wire(rows,viewer,slot)
	terrace_jobs.wire(rows,viewer,slot)
	return rows


# Single authoritative eligibility predicate used by the real offer marker.
func _can_offer(id:String)->bool:return state.get(id)=="" or (state.get(id)=="done" and schedule.ready_again(id))

func _offer_ready(id:String,p:Pet,giver)->bool:
	if not CARRIER_SEATS.eligible(main,p,true) or not is_instance_valid(giver) or giver.hidden_for_player or not giver.has_visual() or not giver.is_visible_in_tree() or giver.state in ["flung","down"]:return false
	if not _can_offer(id) or schedule.offer(JOBS[id].giver,true,true)!=id:return false
	if k_is_anti(id):return anti.offer_ready(id,p,giver)
	if k_is_terrace(id):return terrace_jobs.offer_ready(id,p,giver)
	match id:
		ALF_JOB:return _alf_busk_ready(giver)
		GRANNY_JOB:return giver==_granny_actor() and is_instance_valid(_granny_lane())
		GOMEZ_JOB:return _gomez_ready() and giver==_gomez_actor()
		SNOWMAN_JOB:return _snowman_offer_ready(giver)
		BEAN_TAG.ID:return bean_tag.offer_ready(p,giver)
		HIDE_JOB:return _hide_offer_ready()
		"cheeks_drill":return is_instance_valid(_trial_course)
		"hat":return is_instance_valid(props.get("hat"))
		"delivery":return is_instance_valid(main.folk.by_name.get("Abbot Gyal"))
		MILK_JOB:return is_instance_valid(main.level) and is_instance_valid(main.level.town) and is_instance_valid(main.level.town.made.get("Stall_milk"))
	return true

func _offer_rows(p:Pet,slot:int)->Array:
	var rows:Array=[]
	if not is_instance_valid(p) or not CARRIER_SEATS.eligible(main,p,true) or main.get("in_cutscene")==true:return rows
	for id in JOBS:
		var giver=main.folk.by_name.get(JOBS[id].giver)
		if not is_instance_valid(giver) or p.global_position.distance_to(giver.global_position)>18.0:continue
		if _offer_ready(id,p,giver):rows.append(["offer:"+id,"offer",giver.global_position,"",JOBS[id].giver])
	if is_instance_valid(rocco_job) and rocco_job.offer_available() and rocco_job.referee.has_visual() and p.global_position.distance_to(rocco_job.referee.global_position)<18.0:
		rows.append(["offer:rocco","offer",rocco_job.referee.global_position,"","Ringside Rocco"])
	return rows

func _update_offer_art()->void:
	var rows:Array=[]
	for pl in main.players:
		if not pl.remote and not pl.leaving and is_instance_valid(pl.pet):
			for row in _offer_rows(pl.pet,pl.slot):
				rows.append([row[4],pl.slot])
				var id:String=str(row[0]).trim_prefix("offer:")
				if not JOBS.has(id) or k_is_terrace(id):continue # specialized paths have additional contact gates
				var giver=main.folk.by_name.get(JOBS[id].giver)
				if not _near_node(pl.pet,giver,REACH):continue
				if (k_is_anti(id) or id==ALF_JOB) and not _alf_contact(pl.pet,giver):continue
				if id==GRANNY_JOB and not _granny_contact(pl.pet,giver,REACH):continue
				if id==GOMEZ_JOB and not _gomez_contact(pl.pet,giver,REACH):continue
				preload("res://scripts/ui/context_interaction_offers.gd").publish(pl.pet,giver,"Ask about a quest: "+JOBS[id].giver,"interact",REACH)
			if CARRIER_SEATS.eligible(main,pl.pet,true):
				for id in ["delivery","hat","cheeks_drill"]:
					if not JOBS.has(id) or state.get(id)!="on" or carrier.get(id)!=pl.pet:continue
					var job:Dictionary=JOBS[id]
					if (job.get("find",false) and not hat_recovered) or (job.get("trial",false) and not trial_done):continue
					var receiver=main.folk.by_name.get(job.to)
					if _near_node(pl.pet,receiver,REACH):
						preload("res://scripts/ui/context_interaction_offers.gd").publish(pl.pet,receiver,"Finish quest: "+job.to,"interact",REACH)
	offer_art.apply(rows)


# Timeout and repeat cooldown both clear only this job's owned transient
# objects. No wallet refund, no second award, no global actor replacement.
func _reset_job(id:String,expired:bool)->void:
	var p:Pet=_job_pet(id) if expired else null
	state[id]="";carrier.erase(id);carrier_seat.erase(id);remote_claims.erase(id);completed_seats.erase(id)
	match id:
		"delivery":_clear_crate()
		"hat":hat_recovered=false;hat_delivered=false;_refresh_hat()
		"cheeks_drill":trial_done=false;_trial_started_pet=0
		SNOWMAN_JOB:_clear_snowman_anchor()
		MILK_JOB:_clear_milk()
		HIDE_JOB:
			# A repeat has already surveyed a fresh three-child route in
			# _hide_offer_ready; preserve it rather than discarding it.
			if expired:_hide_reset()
		GOMEZ_JOB:_clear_gomez();CARRIER_SEATS.free_prop(_gomez_fuel_fx);_gomez_fuel_fx=null
		GRANNY_JOB:_clear_granny()
		ALF_JOB:_clear_alf_cue()
		BEAN_TAG.ID:bean_tag.reset()
		_:
			if k_is_anti(id):anti.reset_job(id)
			elif k_is_terrace(id):terrace_jobs.reset_job(id)
	if expired and is_instance_valid(p):_note("Side job expired. No reward or refund.",p)

func remaining_minutes(id:String)->int:
	return ceili(schedule.remaining(id)/60.0)
