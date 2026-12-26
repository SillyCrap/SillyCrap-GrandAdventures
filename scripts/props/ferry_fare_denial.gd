extends Node3D
## Comic, non-damaging one-off fare denial. The real ferry is still at its
## authored berth; only the dolphin's imported body shakes, not the saddle.
## A visual-only authenticated mayor cameo never alters the normal story NPC.
## Victims have a short exclusive cinematic movement lease and a surveyed
## arc to the original safe landing. No combat or wallet mutation here.
const REVEAL:=.86
const BEAT:=.80
const STRIKE:=.37
const RETURN:=.43
const META:=&"ferry_fare_denial"
const MASK:=1|8
var ferry
var performer:Node3D
var model:Node3D
var anim:AnimationPlayer
var height:=1.15
var _attack:=""
var _walk:=""
var _idle:=""
var _turn:=0.
var _actor_shape:BoxShape3D
var _stage:=Vector3.ZERO
var _under:=Vector3.ZERO
var _jump_apex:=Vector3.ZERO
var _rows:Array=[]
var _clock:=0.
var _end:=0.
var _last_slot:=-1
var _attack_slot:=-1
var _air_started:=false
var _return_started:=false
var _bubble:Sprite3D
var _origin_roll:=0.
var _origin_pitch:=0.
var _finished:=false
var _started:=false
var strikes:=0
var actor_identity:=""

func remaining()->float:return maxf(0.,_end-_clock)
func finished()->bool:return _finished

func begin(boat,spec:Dictionary,denied:Array)->bool:
	ferry=boat
	if denied.is_empty() or not is_instance_valid(boat) or spec.is_empty():return false
	var path:String=spec.get("path","")
	if path.is_empty() or not ResourceLoader.exists(path) or "tarot" in path.to_lower():return false
	var packed:=load(path) as PackedScene
	if packed==null:return false
	performer=Node3D.new();performer.name="FareMayorCameo";add_child(performer)
	model=packed.instantiate() as Node3D
	if model==null:return false
	performer.add_child(model)
	actor_identity=spec.get("identity","")
	performer.set_meta("source_identity",actor_identity)
	anim=_find_animation(model)
	if anim==null:return false
	for clip:String in ["whack","staff_swing","swing","attack","act"]:
		if anim.has_animation(clip) and anim.get_animation(clip).length>=.15:
			_attack=clip;break
	# Never conjure a puppet or pretend an unrigged mesh has a strike.
	if _attack.is_empty():return false
	_idle="idle" if anim.has_animation("idle") else _attack
	_walk="walk" if anim.has_animation("walk") else _idle
	height=clampf(float(spec.get("height",1.15)),.75,1.6)
	_turn=float(spec.get("turn",0.))
	var bounds:=AABB()
	for mi:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mi.mesh==null:continue
		var merged: AABB=performer.global_transform.affine_inverse()*mi.global_transform*mi.get_aabb()
		bounds=bounds.merge(merged) if bounds.has_volume() else merged
	if not bounds.has_volume() or bounds.size.y<.1:return false
	var scale_ := height/bounds.size.y
	var width:=maxf(bounds.size.x,bounds.size.z)*scale_
	if width>2.:return false
	model.scale*=scale_
	model.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*scale_
	model.rotation.y+=_turn
	Anime.toonify(model)
	_actor_shape=BoxShape3D.new();_actor_shape.size=Vector3(maxf(.48,width)+.08,height,maxf(.48,width)+.08)
	# Native dolphin hull has its dorsal top below -5 m just seaward
	# of z+3.5. Start beneath the saddle at the open end, rise outboard
	# first, then hop over the deck edge; never through the deck or hull.
	# Test all authored static obstacles (and the actual actor envelope).
	var samples:Array=[]
	for x:float in [0.,-1.25,1.25,-1.75,1.75]:
		var stage:=Vector3(x,.18,1.35)
		var under:=Vector3(x,-2.1,3.45)
		var apex:=Vector3(x,1.24,3.45)
		if not _actor_clear(stage) or not _actor_clear(under) or not _actor_clear(apex):continue
		if not _actor_leg(under,apex,0.) or not _actor_leg(apex,stage,.38):continue
		if _occupied(stage,null,.65):continue
		samples.append([stage,under,apex]);break
	if samples.is_empty():return false
	_stage=samples[0][0];_under=samples[0][1];_jump_apex=samples[0][2]
	var last:=_stage
	# Admitted player positions do not move in this cut-in. Never whack
	# a paid passenger, and never cut through solid stairs/crates/rails.
	for row:Array in denied:
		var p=row[0]
		var seat:int=row[1]
		if not is_instance_valid(p) or not p.can_return_to_checkpoint():continue
		var start:Vector3=boat.to_local(p.global_position)
		var offset:Vector3=boat.SEATS_COOP[clampi(seat-1,0,4)]
		var end:Vector3=_landing_local(offset)
		var lift:=_launch_lift(p,start,end)
		if lift<0.:return false # whole show safely falls back to ordinary denial
		var toward:Vector3=(end-start).slide(Vector3.UP).normalized()
		if toward.length_squared()<.01:toward=Vector3.FORWARD
		var lateral:=toward.cross(Vector3.UP).normalized()
		var best:=Vector3.INF
		for sid:float in [0.,.6,-.6,1.0,-1.0]:
			var mark:=start-toward*1.05+lateral*sid
			mark.x=clampf(mark.x,-2.10,2.10);mark.z=clampf(mark.z,-2.0,2.0);mark.y=.18
			var delta:Vector3=(mark-start).slide(Vector3.UP)
			if delta.length()<.65 or delta.length()>1.75:continue
			if _occupied(mark,p,.65) or not _actor_clear(mark) or not _actor_leg(last,mark,.42):continue
			best=mark;break
		if not best.is_finite():return false
		_rows.append({"pet":p,"seat":seat,"start":start,"end":end,"offset":offset,"lift":lift,"mark":best,"previous":last,"hit":false,"released":false})
		last=best
	if _rows.is_empty():return false
	if not _actor_leg(last,_jump_apex,.40):return false
	_end=REVEAL+BEAT*_rows.size()+RETURN
	_started=true
	performer.position=_under;performer.visible=false
	_play(_idle,1.)
	if is_instance_valid(boat.body):
		_origin_roll=boat.body.rotation.z;_origin_pitch=boat.body.rotation.x
	for row:Dictionary in _rows:
		var p=row.pet
		if p.rig:p.rig.stop_now()
		p.set_meta(META,self);p.frozen=true;p.velocity=Vector3.ZERO
	var s=get_node_or_null("/root/Sfx")
	if s:s.play_near("whoosh",boat.global_position,24.,-12.,.7)
	return true

func _landing_local(offset:Vector3)->Vector3:
	var parent=ferry.get_parent_node_3d()
	var landing:Vector3=ferry.dock_landing(ferry.at_stop)
	var base:Vector3=parent.to_global(landing) if parent else landing
	var foot:Vector3=ferry.global_basis.x*(offset.x*(1.33 if ferry._circuit else .73))+ferry.global_basis.z*(offset.z*(1.33 if ferry._circuit else .76))
	return ferry.to_local(base+foot+Vector3.UP*.6)

func _occupied(mark:Vector3,except,reach:float)->bool:
	for p in ferry.main.all_pets():
		if p==except or not is_instance_valid(p) or p.roster_dormant:continue
		var at:Vector3=ferry.to_local(p.global_position)
		if absf(at.y-mark.y)<1.3 and Vector2(at.x-mark.x,at.z-mark.z).length()<reach:return true
	return false

func _shape_clear(shape:Shape3D,xf:Transform3D,exclude:Array[RID]=[])->bool:
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=xf;q.exclude=exclude;q.collision_mask=MASK
	for hit:Dictionary in ferry.get_world_3d().direct_space_state.intersect_shape(q,32):
		if not hit.collider is CharacterBody3D:return false
	return true

func _actor_clear(at:Vector3)->bool:
	return _shape_clear(_actor_shape,Transform3D(ferry.global_basis,ferry.to_global(at+Vector3.UP*(height*.5+.025))))

func _actor_leg(a:Vector3,b:Vector3,arc:float)->bool:
	for i in range(1,13):
		var u:=float(i)/12.
		if not _actor_clear(a.lerp(b,u)+Vector3.UP*(sin(PI*u)*arc)):return false
	return true

static func launch_point(a:Vector3,b:Vector3,lift:float,t:float)->Vector3:
	return a.lerp(b,t)+Vector3.UP*(sin(PI*t)*lift)

func _launch_lift(p:Pet,start:Vector3,end:Vector3)->float:
	if not is_instance_valid(p.col) or p.col.shape==null:return -1.
	var exclude:Array[RID]=[p.get_rid()]
	# Same real player collision shape, not a blind center ray.
	for lift:float in [1.55,2.,2.6,3.1]:
		var safe:=true
		for i in range(1,25):
			var u:=float(i)/24.
			var at:Vector3=ferry.to_global(launch_point(start,end,lift,u))
			var xf:=Transform3D(p.global_basis*p.col.basis,at+p.global_basis*p.col.position)
			if not _shape_clear(p.col.shape,xf,exclude):safe=false;break
		if safe:return lift
	return -1.

func _find_animation(node:Node)->AnimationPlayer:
	if node is AnimationPlayer:return node
	for child:Node in node.get_children():
		var found:=_find_animation(child)
		if found:return found
	return null

func _play(clip:String,speed:float=1.)->void:
	if anim and anim.has_animation(clip):anim.play(clip,.04,speed)

func _face(mark:Vector3,target:Vector3)->void:
	var d:=target-mark;d.y=0.
	if d.length_squared()>.01:performer.rotation.y=atan2(d.x,d.z)

func _owned(p)->bool:
	return is_instance_valid(p) and p.is_inside_tree() and p.has_meta(META) and p.get_meta(META)==self

func _active(p)->bool:
	return _owned(p) and p.frozen and p.controlled and not p.fainted and not p.death_active and not p.roster_dormant and not p.puppet

func _strike(row:Dictionary)->void:
	if row.hit:return
	row.hit=true
	var p=row.pet
	if not _active(p):return
	strikes+=1
	var s=get_node_or_null("/root/Sfx")
	if s:s.play_near("punch",p.global_position,22.,-9.,1.15)
	Anime.emote(p,"shock",.55)

func _release(row:Dictionary,land:bool)->void:
	if row.released:return
	row.released=true
	var p=row.pet
	if not _owned(p):return
	p.remove_meta(META)
	if p.fainted or p.death_active:return # independent death/respawn owns recovery
	p.frozen=false;p.velocity=Vector3.ZERO
	if land and p.controlled and not p.fainted and not p.death_active and not p.roster_dormant and is_instance_valid(ferry) and ferry.is_inside_tree():
		ferry._set_on_dock(p,row.offset)

func advance(dt:float)->bool:
	if _finished:return true
	_clock=minf(_end,_clock+maxf(0.,dt))
	for row:Dictionary in _rows:
		if not row.released and not _active(row.pet):_release(row,false)
	if is_instance_valid(ferry.body):
		var k:=clampf(_clock/.24,0.,1.)
		ferry.body.rotation.z=_origin_roll+.027*sin(TAU*2.*k)*sin(PI*k)
		ferry.body.rotation.x=_origin_pitch+.017*sin(TAU*2.*k)*sin(PI*k)
	# Moving Cloud berth: all victim and actor paths follow its real
	# bobbing local frame. The paid players' footing isn't perturbed.
	if _clock<REVEAL:
		performer.visible=_clock>=.18
		if performer.visible and not _air_started:
			_air_started=true
			if anim.has_animation("air"):_play("air",anim.get_animation("air").length/(REVEAL-.18))
		if _clock<.54:
			var u:=smoothstep(.18,.54,_clock)
			performer.position=_under.lerp(_jump_apex,u)
		else:
			var u:=smoothstep(.54,REVEAL,_clock)
			performer.position=_jump_apex.lerp(_stage,u)+Vector3.UP*(sin(PI*u)*.38)
		_face(performer.position,_rows[0].start)
	else:
		var t:=_clock-REVEAL
		var index:=floori(t/BEAT)
		if index<_rows.size():
			var row:Dictionary=_rows[index]
			var k:=fposmod(t,BEAT)
			if _last_slot!=index:
				_last_slot=index;_play(_walk,2.)
				if not is_instance_valid(_bubble):
					_bubble=Anime.emote(self,"cop_tsk",1.4)
					if is_instance_valid(_bubble):_bubble.reparent(performer,false);_bubble.position=Vector3(height*.67,height*1.05,0)
			if k<.16:
				var u:=clampf(k/.16,0.,1.)
				performer.position=row.previous.lerp(row.mark,u)+Vector3.UP*(sin(PI*u)*.42)
			else:
				performer.position=row.mark
				if _attack_slot!=index:
					_attack_slot=index
					# Time the clip's central contact to the actual strike.
					# Do not restart a completed action each frame.
					_play(_attack,anim.get_animation(_attack).length/(2.*(STRIKE-.16)))
				if k>=STRIKE:
					_strike(row)
					var u:=clampf((k-STRIKE)/(BEAT-STRIKE),0.,1.)
					var p=row.pet
					if _active(p):
						p.global_position=ferry.to_global(launch_point(row.start,row.end,row.lift,u))
						p.velocity=Vector3.ZERO
			_face(performer.position,row.start)
		else:
			if not _return_started:
				_return_started=true
				if anim.has_animation("air"):_play("air",anim.get_animation("air").length/RETURN)
			var u:=clampf((t-BEAT*_rows.size())/RETURN,0.,1.)
			if u<.63:
				var k:=u/.63
				performer.position=_rows[-1].mark.lerp(_jump_apex,k)+Vector3.UP*(sin(PI*k)*.40)
			else:
				performer.position=_jump_apex.lerp(_under,(u-.63)/.37)
			performer.visible=u<.99
	# Handles skipped frames/large dt deterministically: never omit a
	# queued strike or strand a frozen denied passenger after the show.
	for i in _rows.size():
		var row:Dictionary=_rows[i]
		var elapsed:=_clock-REVEAL-BEAT*i
		if elapsed>=BEAT:
			_strike(row);_release(row,true)
		elif elapsed<STRIKE and _active(row.pet):
			row.pet.global_position=ferry.to_global(row.start);row.pet.velocity=Vector3.ZERO
	if _clock>=_end:
		cancel(true);return true
	return false

func cancel(land:bool=true)->void:
	if _finished:return
	_finished=true
	for row:Dictionary in _rows:_release(row,land)
	if _started and is_instance_valid(ferry) and is_instance_valid(ferry.body):
		ferry.body.rotation.z=_origin_roll;ferry.body.rotation.x=_origin_pitch
	if is_instance_valid(performer):performer.visible=false

func _exit_tree()->void:
	cancel(is_instance_valid(ferry) and ferry.is_inside_tree())
