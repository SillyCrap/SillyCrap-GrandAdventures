extends RefCounted
## Bean's real native ratkid chase/flee game, with a seat-owned two-catch
## challenge. Never clone the child, move his home, or grant touch-only points.
const ID := "bean_tag_challenge"
const CARRIER := preload("res://scripts/quest_carrier_seats.gd")
const AREA := 9.0
const CATCH_REACH := 1.65
const RUN_DISTANCE := .42
const ROUNDS := 2

var q
var main
var _kid: Npc
var _pet: Pet
var _turn := ""
var _delay := 0.
var _tag_at := Vector3.ZERO
var _ran := false

func setup(owner):
	q = owner
	main = q.main
	return self

func actor():
	if not is_instance_valid(main) or not is_instance_valid(main.get("folk")):return null
	var kid = main.folk.by_name.get("Bean")
	if not is_instance_valid(kid) or not kid is Npc or kid.char_name!="Bean" or kid.role!="ratkid" or kid.extra.get("job","")!="snowman":return null
	return kid

func phase()->int:
	return int(q.schedule.accepted(ID).get("phase",-1))

func objective()->String:
	return "Play by Mister Carrot. Let Bean tag you, then catch the running child with Interact (%d/%d)."%[clampi(phase(),0,ROUNDS),ROUNDS]

func target(slot:int):
	# A purchased compass points to the real rendezvous, never the fleeing
	# actor's exact location or an invented quest marker.
	if q.state.get(ID)!="on" or q.carrier_seat.get(ID,0)!=slot:return null
	return q._snowman()

func _actor_ready(kid:Npc)->bool:
	return is_instance_valid(kid) and kid.is_inside_tree() and kid.has_visual() and not kid.hidden_for_player and not kid.puppet and kid.state not in ["flung","down","listen"] and kid.power=="" and not kid.extra.has("grudge") and not kid.extra.has("hide_seek_mode") and not is_instance_valid(kid.riding) and not is_instance_valid(kid.listening_to)

func _quiet(kid:Npc)->bool:
	return not is_instance_valid(kid.extra.get("mark")) and not (is_instance_valid(kid.extra.get("chaser")) and kid.clock<float(kid.extra.get("flee_until",0.))) and not kid.mischief() and not kid.extra.has("bean_tag_token")

func _in_area(p:Pet,kid:Npc)->bool:
	var sm=q._snowman()
	return is_instance_valid(sm) and is_instance_valid(p) and p.is_inside_tree() and not p.is_queued_for_deletion() and p.global_position.distance_to(sm.global_position)<=AREA and kid.global_position.distance_to(sm.global_position)<=AREA

func offer_ready(p:Pet,giver)->bool:
	var kid=actor()
	if not CARRIER.eligible(main,p,true) or not _actor_ready(kid) or giver!=kid:return false
	if q.state.get("kids_hide_seek")=="on" or q.state.get("tiny_snowman")=="on":return false
	var sm=q._snowman()
	return is_instance_valid(sm) and kid.global_position.distance_to(sm.global_position)<=3.5 and _quiet(kid)

func can_accept(p:Pet,giver)->bool:
	return offer_ready(p,giver) and _clear_contact(p,giver,3.0)

func begin()->void:
	reset()
	_delay=.7

func reset()->void:
	# Only remove the transient references which belong to this challenge.
	# Ordinary playground mischief, other children's tags and NPC cooldowns
	# remain untouched; no teleport, route replacement, or clock rewind.
	if is_instance_valid(_kid) and _kid.extra.get("bean_tag_token",0)==get_instance_id():
		if _kid.extra.get("mark")==_pet:
			_kid.extra.erase("mark")
		if _kid.extra.get("chaser")==_pet:
			_kid.extra.erase("chaser")
			_kid.extra.erase("flee_until")
		_kid.extra.erase("bean_tag_token")
	_kid=null;_pet=null;_turn="";_ran=false;_delay=0.

func _retry(seconds:float)->void:
	reset()
	_delay=seconds

func step(dt:float)->void:
	if q.state.get(ID)!="on" or q.state.get("kids_hide_seek")=="on" or q.state.get("tiny_snowman")=="on" or not is_instance_valid(main) or main.guest or main.get("in_cutscene")==true or not main.is_playing():
		reset();return
	var kid:Npc=actor()
	var p:Pet=q._job_pet(ID)
	if not CARRIER.eligible(main,p,true) or not _actor_ready(kid) or not _in_area(p,kid) or (is_instance_valid(_pet) and _pet!=p):
		reset();return
	if _turn.is_empty():
		_delay=maxf(0.,_delay-maxf(dt,0.))
		# A new round never steals an existing ordinary tag chase.
		if _delay>0. or not _quiet(kid) or p.global_position.distance_to(kid.global_position)>6.:return
		_kid=kid;_pet=p;_turn="chase"
		kid.extra["bean_tag_token"]=get_instance_id()
		kid.extra["mark"]=p
		kid.state_until=kid.clock+8.
		return
	if _kid!=kid or _pet!=p or kid.extra.get("bean_tag_token",0)!=get_instance_id():
		reset();return
	if _turn=="chase":
		# A real _play_tag contact erased the assigned mark and called
		# _tagged_by on that same actor. A nearby player alone is not proof.
		if kid.extra.get("mark")==p and kid.clock<=kid.state_until:return
		if not is_instance_valid(kid.extra.get("mark")) and kid.extra.get("chaser")==p and kid.clock<float(kid.extra.get("flee_until",0.)):
			_turn="flee";_tag_at=kid.global_position;_ran=false
			q._note("Bean tagged you! Catch him while he runs.",p)
		else:_retry(1.)
	elif _turn=="flee":
		if kid.extra.get("chaser")!=p or kid.clock>=float(kid.extra.get("flee_until",0.)) or is_instance_valid(kid.extra.get("mark")):
			_retry(1.);return
		_ran=_ran or (kid.global_position-_tag_at).slide(Vector3.UP).length()>=RUN_DISTANCE

func _clear_contact(p:Pet,kid:Npc,reach:float=CATCH_REACH)->bool:
	if p.global_position.distance_to(kid.global_position)>reach:return false
	var aim:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*maxf(.24,p.body_h*.39),kid.global_position+Vector3.UP*(kid.height*.52),1,[p.get_rid(),kid.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(aim).is_empty()

func press(p:Pet)->bool:
	if q.state.get(ID)!="on" or q.state.get("kids_hide_seek")=="on" or q.state.get("tiny_snowman")=="on" or not is_instance_valid(main) or main.guest or main.get("in_cutscene")==true:return false
	var kid:Npc=actor()
	var seat:int=q.carrier_seat.get(ID,0)
	var at:=phase()
	if p!=q._job_pet(ID) or CARRIER.owner(main,p)!=seat or not q._fresh(p) or not _actor_ready(kid) or not _in_area(p,kid):return false
	if _pet!=p or _kid!=kid or _turn!="flee" or not _ran or kid.extra.get("bean_tag_token",0)!=get_instance_id() or kid.extra.get("chaser")!=p or kid.clock>=float(kid.extra.get("flee_until",0.)):return false
	if at<0 or at>=ROUNDS or not _clear_contact(p,kid):return false
	if not q.schedule.set_phase(ID,seat,at,at+1,true):return false
	_retry(.7)
	kid.play_act()
	Anime.emote(kid,"sparkle",.65)
	if at+1==ROUNDS:
		q._finish(ID,p,kid)
	else:
		kid.say("*gleeful squeak* Again!")
		q._note("Bean's tag: one more catch!",p)
	return true

func can_finish(p:Pet,kid)->bool:
	return p==q._job_pet(ID) and phase()==ROUNDS and kid==actor() and _actor_ready(kid) and _in_area(p,kid) and _clear_contact(p,kid)
