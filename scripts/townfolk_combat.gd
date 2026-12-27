extends RefCounted
## Town retaliation runs only on actual host-owned contact. Keep its three-hit
## injury source separate from authored bosses and route encounters.
const SOURCE := &"townfolk"
const DATA := &"town_combat_health"
const COOLDOWN := 1.6
const RECOVERY := 20.0
const TICK := .2
const PROTECTED := ["bear","queenbee","ram","ratkid","chick","camp_chick","dimension_guide","mayor_chuanshan","medusa","keeper","gomez","farm_cat"]

static func contact(actor, mark, aim:Vector3, reach:float, cone:float=.55)->bool:
	if not is_instance_valid(actor) or not is_instance_valid(mark) or not actor.is_inside_tree() or not mark.is_inside_tree():return false
	if actor.puppet or actor.hidden_for_player or not actor.visible or (actor.stream_visual and not actor.has_visual()) or actor.state in ["flung","down","listen"] or is_instance_valid(actor.listening_to) or is_instance_valid(actor.riding):return false
	if not mark.visible:return false
	var d:Vector3=mark.global_position-actor.global_position
	if absf(d.y)>.7:return false
	d.y=0.
	if d.length()>reach:return false
	if cone>=0. and d.length()>.05 and (aim.slide(Vector3.UP).length()<.05 or d.normalized().dot(aim.slide(Vector3.UP).normalized())<cone):return false
	var eye:Vector3=actor.global_position+Vector3.UP*clampf(actor.height*.55,.3,.65)
	var end:Vector3=mark.global_position+Vector3.UP*.45
	var query:=PhysicsRayQueryParameters3D.create(eye,end,1,[actor.get_rid(),mark.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

static func _seat(main, pet):
	for seat in main.players:
		if seat.pet==pet and not seat.leaving:return seat
	return null

static func _protected_encounter(main, pet)->bool:
	if pet.has_meta("dev_encounter_practice") or pet.has_meta("dev_tarot_practice"):return true
	for node_name in ["SnowEnemyEncounters","OpeningStoryAmbush"]:
		var director=main.get_node_or_null(node_name)
		if is_instance_valid(director) and director.has_method("can_body_check") and director.can_body_check(pet):return true
	if "story" in main and is_instance_valid(main.story) and "checkpoint_bear" in main.story:
		var bear=main.story.checkpoint_bear
		if is_instance_valid(bear) and not bear.site.is_empty() and pet.global_position.distance_to(bear.anchor)<bear.RANGE:return true
	# Tarot encounters reside under the manor, not a town combat controller.
	# A nearby owner with a live boss has exclusive combat/death handling.
	if "level" in main and is_instance_valid(main.level):
		var tarot=main.level.get_node_or_null("ScaryMansion/MoldfangMansionBoss")
		if is_instance_valid(tarot) and not tarot.defeated and tarot.player==pet:return true
	return false

static func _aggressive(actor,mark,kind:String)->bool:
	if actor.role in PROTECTED or actor.extra.has("checkpoint_bear_controller") or actor.extra.has("opening_story_target") or actor.is_in_group("pit_sparrer"):return false
	match kind:
		"grudge":
			return actor.state=="fight" and actor.power=="" and actor.extra.get("grudge")==mark and actor.clock<=float(actor.extra.get("grudge_until",0.))
		"gloves":
			return actor.state=="fight" and actor.power=="gloves" and actor.power_t<=actor.power_until and (actor.extra.get("grudge")==mark or actor.extra.get("foe")==mark)
		"giant":
			return actor.power=="giant" and actor.power_t<=actor.power_until and Vector2(actor.velocity.x,actor.velocity.z).length()>.5
		"honey":
			return actor.power=="honey" and actor.power_t<=actor.power_until and Vector2(actor.velocity.x,actor.velocity.z).length()>1.2
		"herder":
			return actor.role=="herder" and actor.extra.get("foe")==mark
	return false

static func damage(actor,mark,aim:Vector3,force:float,kind:String)->bool:
	if not is_instance_valid(mark) or not mark.has_method("set_injury_health") or not mark.has_method("get_injury_health"):return false
	if not _aggressive(actor,mark,kind):return false
	var reach:=2.3 if kind=="herder" else 1.3 if kind in ["grudge","gloves","giant"] else 1.0
	var cone:=-1.0 if kind=="giant" else .55
	if not contact(actor,mark,aim,reach,cone):return false
	var main=actor.get_tree().root.get_node_or_null("Main")
	if not Specials.authoritative_player(mark,main) or not mark.can_return_to_checkpoint() or mark.menu_input_blocked or main.get("in_cutscene")==true:return false
	if mark.rig and mark.rig.ragdolling:return false
	var seat=_seat(main,mark)
	if seat==null or (main.has_method("menu_for") and main.menu_for(seat.slot)):return false
	if seat.remote and (not is_instance_valid(main.net) or not main.net.snow_remote_ready(seat.slot)):return false
	if mark.global_position.distance_to(Game.checkpoint_spawn_for(seat.slot))<3.0 or _protected_encounter(main,mark):return false
	var cp:Vector3=Game.checkpoint_for(seat.slot)
	var hp:int=mark.get_injury_health(SOURCE)
	var rec:Dictionary=seat.get_meta(DATA,{})
	if rec.get("checkpoint",Vector3.INF)!=cp or hp>=3:
		mark.clear_injury_health(SOURCE)
		hp=3
		rec={}
	if float(rec.get("age",RECOVERY))+.001<COOLDOWN:return false
	hp-=1
	var heavy:=kind=="gloves" or kind=="giant"
	if hp<=0:
		if not mark.die(aim.slide(Vector3.UP).normalized()*force,heavy,"town_retaliation"):return false
		mark.clear_injury_health(SOURCE)
		seat.remove_meta(DATA)
		return true
	mark.set_injury_health(hp,SOURCE)
	seat.set_meta(DATA,{"checkpoint":cp,"age":0.})
	_recovery_watch(main,seat)
	# Native hit response; retain power-up knockback, ordinary topple.
	mark.knocked(aim.slide(Vector3.UP).normalized()*force,heavy)
	return true

static func _recovery_watch(main,seat)->void:
	var name_ := "TownfolkRecoveryP%d"%seat.slot
	var timer:=main.get_node_or_null(name_) as Timer
	if timer!=null and not timer.is_queued_for_deletion():return
	if timer!=null:timer.name=name_+"_old"
	timer=Timer.new()
	timer.name=name_
	timer.wait_time=TICK
	timer.process_callback=Timer.TIMER_PROCESS_PHYSICS
	main.add_child(timer)
	timer.timeout.connect(func():_recover(main,seat,timer))
	timer.start()

static func _recover(main,seat,timer:Timer)->void:
	if not is_instance_valid(main) or not seat in main.players or seat.leaving or not is_instance_valid(seat.pet):
		if is_instance_valid(timer):timer.queue_free()
		return
	var rec:Dictionary=seat.get_meta(DATA,{})
	var pet=seat.pet
	if rec.is_empty() or pet.get_injury_health(SOURCE)>=3 or rec.get("checkpoint",Vector3.INF)!=Game.checkpoint_for(seat.slot):
		pet.clear_injury_health(SOURCE)
		seat.remove_meta(DATA)
		timer.queue_free()
		return
	# Never charge the cooldown during the player's pause/cutscene.
	if pet.menu_input_blocked or main.get("in_cutscene")==true or (main.has_method("menu_for") and main.menu_for(seat.slot)):return
	rec.age=float(rec.age)+TICK
	if float(rec.age)+.001>=RECOVERY:
		pet.clear_injury_health(SOURCE)
		seat.remove_meta(DATA)
		timer.queue_free()
	else:
		seat.set_meta(DATA,rec)
