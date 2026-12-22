extends Node3D
## Local seated/standing spectators on actual stone treads, plus one goofy
## honey-ring announcer. Scenic only, never global Folk/network actors or
## collision obstacles. Imported motion actually loops; gestures play once.
const PLAN:=preload("res://scripts/pit_coliseum_plan.gd")
const WALK:=preload("res://scripts/character_walk.gd")
const SPECIES:=["rat","ram","gomez","walter","cat_honey","badger","cat_frantic"]
const IDLE_LINES:=["Six clean bonks! No sour honey.","Ring the gong if your hooves feel lucky.",
	"Please keep all hooves inside the pit.","Winner gets bragging rights. NOT my honey pot."]
const BOUT_LINES:=["HOOF! That's a sticky situation!","Boxing gloves! Free with your bad decisions!",
	"The honey rush has entered the chat!","Somebody get that llama a towel!","Oi! No licking the referee!"]
const WIN_LINES:=["SIX BONKS! That's sweet as honey!","Congratulations! You win absolutely no sticky paperwork!"]
var arena:Node3D
var terrain:Node
var preview:=false
var cast:Array[Dictionary]=[]
var _seated:=false
var _awake:=false
var _sleep_time:=0.
var _poll:=0.
var _local_time:=0.
var _line_clock:=0.
var _line_index:=0
var _last_bout:=false
var _last_win:=0
var announcer:Node3D
var announcer_anim:AnimationPlayer
var announcer_speech:Speech
var awake_count:=0
var gestures:=0

func build(owner_:Node3D,ground:Node)->Node3D:
	name="HoneyPitSpectators";arena=owner_;terrain=ground
	return self

func _ring(r:float,a:float,y:float)->Vector3:
	return Vector3(PLAN.CENTER.x+sin(a)*r,y,PLAN.CENTER.z+cos(a)*r)

## Find actual stone seating in each row. A candidate that collides with a
## bench, protruding mountain or the route's cutout never spawns a model.
func _survey()->void:
	_seated=true
	var space:=get_world_3d().direct_space_state
	for row in range(1,6):
		var inner:=18.+2.76*row;var y:=111.8+row*2.76
		var candidates:Array[Vector3]=[]
		for i in range(row%3,112,3):
			var a:=TAU*(float(i)+.5)/112.
			var p:=_ring(inner+.48,a,y)
			if not PLAN.seating_clear(Vector2(p.x,p.z)):continue
			var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.3,p-Vector3.UP*.9,1)
			var hit:=space.intersect_ray(q)
			if hit.is_empty() or not String(hit.collider.name).begins_with("TierStoneSeatingContact") or hit.normal.y<.92:continue
			if absf(hit.position.y-y)>.18:continue
			var cap:=BoxShape3D.new();cap.size=Vector3(.5,1.20,.5)
			var query:=PhysicsShapeQueryParameters3D.new();query.shape=cap;query.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*.78);query.collision_mask=1
			if not space.intersect_shape(query,4).is_empty():continue
			candidates.append(hit.position+Vector3.UP*.018)
		# Choose across the entire eligible arc, not all in one corner.
		var amount:=mini(4,candidates.size())
		for k in amount:
			var i:=mini(candidates.size()-1,floori((float(k)+.5)*candidates.size()/float(amount)))
			var at:=candidates[i]
			var n:=cast.size()
			cast.append({"at":at,"kind":SPECIES[(n*3+row)%SPECIES.size()],
				"height":.86+.09*float((n*7+row)%5),"node":null,"clip":null,
				"next":1.6+fposmod(float(n)*1.71,5.0),"gesture_until":0.})
	set_meta("surveyed_spectators",cast.size())

func _fit_actor(parent:Node3D,kind:String,height:float)->AnimationPlayer:
	var pack:=load("res://assets/models/folk/%s.glb"%kind) as PackedScene
	if not pack:return null
	var actor:=pack.instantiate() as Node3D;parent.add_child(actor)
	var bounds:=Kit._bounds(actor)
	var s:=height/maxf(bounds.size.y,.2)
	actor.scale=Vector3.ONE*s;actor.position.y=-bounds.position.y*s
	for mesh:GeometryInstance3D in actor.find_children("*","GeometryInstance3D",true,false):
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for item in actor.find_children("*","AnimationPlayer",true,false):
		var ap:AnimationPlayer=item
		if not ap.has_animation("idle"):continue
		WALK.apply(ap,kind)
		var own:=ap.get_animation_library(&"").duplicate() as AnimationLibrary
		for key:String in ["idle","walk"]:
			if own.has_animation(key):
				var cycle:=own.get_animation(key).duplicate() as Animation;cycle.loop_mode=Animation.LOOP_LINEAR
				own.remove_animation(key);own.add_animation(key,cycle)
		ap.remove_animation_library(&"");ap.add_animation_library(&"",own)
		ap.play("idle")
		ap.seek(ap.get_animation("idle").length*fposmod(float(kind.hash())*.137+parent.position.x*.23,.98),true)
		return ap
	return null

func _wake()->void:
	if not _seated:_survey()
	for i in cast.size():
		var data:Dictionary=cast[i]
		if is_instance_valid(data.node):
			data.node.visible=true;data.clip.active=true;continue
		var actor:=Node3D.new();actor.name="HoneyFan%d"%i;actor.position=data.at
		actor.rotation.y=atan2(PLAN.CENTER.x-actor.position.x,PLAN.CENTER.z-actor.position.z)
		actor.set_meta("spectator_species",data.kind);add_child(actor)
		var clip:=_fit_actor(actor,data.kind,data.height)
		if not is_instance_valid(clip):actor.queue_free();continue
		data.node=actor;data.clip=clip;data.next=_local_time+1.0+fposmod(float(i)*1.43,4.7)
		data.gesture_until=0.
	if not is_instance_valid(announcer):
		announcer=Node3D.new();announcer.name="HoneyhornAnnouncer"
		var p:=PLAN.GONG+Vector3(4.1,0.,.65)
		announcer.position=Vector3(p.x,terrain.land_face_y(p.x,p.z)+.018,p.z)
		announcer.rotation.y=atan2(PLAN.CENTER.x-p.x,PLAN.CENTER.z-p.z)
		add_child(announcer)
		announcer_anim=_fit_actor(announcer,"rat",1.11)
		announcer_speech=Speech.new().setup(1.11,Folk.voice("rat"),1.16);announcer_speech.whole=true;announcer.add_child(announcer_speech)
		var l:=Label3D.new();l.text="Honeyhorn • Bell Official";l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.font_size=26;l.outline_size=6;l.pixel_size=.008
		l.position.y=1.39;announcer.add_child(l)
	announcer.visible=true
	if is_instance_valid(announcer_anim):announcer_anim.active=true
	awake_count=cast.filter(func(data):return is_instance_valid(data.node)).size()+1
	_line_clock=_local_time
	_awake=true;_sleep_time=0.

func _sleep(dt:float)->void:
	if _awake:
		for data:Dictionary in cast:
			if is_instance_valid(data.node):data.node.visible=false;data.clip.active=false
		if is_instance_valid(announcer):
			announcer.visible=false
			if is_instance_valid(announcer_anim):announcer_anim.active=false
			if is_instance_valid(announcer_speech):announcer_speech.visible=false;announcer_speech.voice.stop()
		_awake=false;awake_count=0
	_sleep_time+=dt
	if _sleep_time<12.:return
	for data:Dictionary in cast:
		if is_instance_valid(data.node):data.node.queue_free();data.node=null;data.clip=null
	if is_instance_valid(announcer):announcer.queue_free();announcer=null;announcer_anim=null;announcer_speech=null

func _nearest_local(center:Vector3,radius:float)->bool:
	if preview:return true
	var host:=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if not is_instance_valid(host):return false
	for slot in host.players:
		if not slot.remote and not slot.leaving and is_instance_valid(slot.pet) and slot.pet.global_position.distance_to(center)<radius:return true
	return false

func _process(dt:float)->void:
	_poll-=dt
	if _poll<=0.:
		_poll=.38
		var close:=_nearest_local(PLAN.CENTER,61.)
		if close and not _awake:_wake()
		elif not close:_sleep(.38)
	if not _awake:return
	_local_time+=dt
	var bout:bool=arena.active_bout
	var cheer_now:bool=bout!=_last_bout or arena.bouts_finished!=_last_win
	for i in cast.size():
		var data:Dictionary=cast[i]
		if not is_instance_valid(data.clip):continue
		var ap:AnimationPlayer=data.clip
		if cheer_now:data.next=minf(data.next,_local_time+.25+fposmod(float(i)*.27,2.2))
		if _local_time>=data.next and _local_time>=data.gesture_until:
			var clip:="fidget" if bout or i%3!=0 else "crouch"
			if ap.has_animation(clip):
				ap.play(clip,.17,1.0+.08*float(i%3))
				data.gesture_until=_local_time+ap.get_animation(clip).length+(.85 if clip=="crouch" else .02)
				data.next=data.gesture_until+(2.8 if bout else 5.7)+fposmod(float(i)*1.17,3.0)
				gestures+=1
		elif _local_time>data.gesture_until and (ap.current_animation!="idle" or not ap.is_playing()):
			ap.play("idle",.2)
	if is_instance_valid(announcer_speech) and _nearest_local(announcer.global_position,26.):
		var won:bool=arena.bouts_finished!=_last_win
		if (cheer_now or _local_time>=_line_clock) and not announcer_speech.speaking():
			var lines:Array=WIN_LINES if won else (BOUT_LINES if bout else IDLE_LINES)
			var message:String=lines[_line_index%lines.size()]
			_line_index+=1;_line_clock=_local_time+7.8
			announcer_speech.say(message,true)
			if is_instance_valid(announcer_anim) and announcer_anim.has_animation("fidget"):announcer_anim.play("fidget",.17)
		elif is_instance_valid(announcer_anim) and not announcer_anim.is_playing():announcer_anim.play("idle",.2)
	_last_bout=bout
	_last_win=arena.bouts_finished
