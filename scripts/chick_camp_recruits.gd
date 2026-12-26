extends Node
## Two full extra imported chick squads follow real instructors. Only local
## campus activity wakes their animation and physics; original Cheeks and
## his unique commanded ten never enter this controller.
const CAMP:=preload("res://scripts/chick_camp_landform.gd")
const COURSE:=preload("res://scripts/chick_camp_training_landform.gd")
const WAKE_RADIUS:=125.0
const SLEEP_RADIUS:=145.0
var host:Node
var groups:Array=[]
var recruits:Array=[]
var awake:=false
var _poll:=0.
var _drill_elapsed:=[0.,0.]
var _drill_beat:=[-1,-1]
var salute_counts:Dictionary={}

func setup(main_:Node,platoons:Array)->Node:
	name="CampusRecruitBudget"
	host=main_
	groups=platoons
	for gi in groups.size():
		var group:Dictionary=groups[gi]
		var leader=group["leader"]
		leader.squad_formation=_formation.bind(gi)
		leader.collision_layer=0
		for recruit in group["members"]:
			recruits.append(recruit)
			recruit.collision_layer=0
			recruit.on_visual_ready(func(model):
				for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
					mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_set_awake(false)
	return self

func _formation(chick:Node,boss:Node,normal:Vector3,gi:int)->Vector3:
	var slot:int=chick.extra.get("drill_slot",0)
	var station:int=boss.routine_i
	if boss.extra.get("at_stop",false) and COURSE.SQUADS[gi]["marks"].has(station):
		return COURSE.mark(gi,station,slot)
	# March in two narrow files, trailing the instructor, instead of
	# ten bodies huddled in a circle. The field paths are broad enough
	# for players to pass on either side and squad collisions are off.
	var target:Vector3=boss.routine[station][0]
	var direction:Vector3=(target-boss.global_position).slide(Vector3.UP).normalized()
	if direction.length_squared()<.10:
		direction=Vector3(sin(boss.facing),0,cos(boss.facing))
	var side:=Vector3(-direction.z,0,direction.x)
	var lane:float=-.33 if slot%2==0 else .33
	var row:float=floori(slot/2.)
	return boss.global_position-direction*(.92+row*.69)+side*lane

func _process(delta:float)->void:
	_poll-=delta
	if _poll<=0.:
		_poll=.42
		var seats:Array=host.players if is_instance_valid(host) and host.is_playing() else []
		_update(seats)
	if not awake:return
	for gi in groups.size():
		var group:Dictionary=groups[gi]
		var leader=group["leader"]
		var slot:int=leader.routine_i
		if not leader.extra.get("at_stop",false) or not COURSE.SQUADS[gi]["marks"].has(slot):
			_drill_elapsed[gi]=0.
			_drill_beat[gi]=-1
			continue
		# The ranks salute in staggered waves, not identical ten-rig play.
		_drill_elapsed[gi]+=delta
		var beat:=floori(_drill_elapsed[gi]/(.40+gi*.05))
		if beat==_drill_beat[gi]:continue
		_drill_beat[gi]=beat
		var n:int=posmod(beat+gi*3,group["members"].size())
		var chick=group["members"][n]
		if chick.global_position.distance_to(COURSE.mark(gi,slot,n))<.55:
			chick.play_act()
			salute_counts[chick.get_instance_id()]=int(salute_counts.get(chick.get_instance_id(),0))+1

func _update(seats:Array)->void:
	var radius:=SLEEP_RADIUS if awake else WAKE_RADIUS
	var trigger:=false
	for seat in seats:
		if seat==null or seat.leaving or not is_instance_valid(seat.pet):continue
		var pet:Node3D=seat.pet
		if pet.roster_dormant or not pet.global_position.is_finite():continue
		if pet.global_position.distance_squared_to(CAMP.ORIGIN)<=radius*radius:
			trigger=true;break
	if trigger!=awake:_set_awake(trigger)

func _set_awake(on:bool)->void:
	awake=on
	for group:Dictionary in groups:
		_set_actor(group["leader"],on)
		for recruit in group["members"]:_set_actor(recruit,on)

func _set_actor(actor:Node,on:bool)->void:
	if not is_instance_valid(actor):return
	actor.visible=on
	actor.process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if actor.anim:actor.anim.active=on
