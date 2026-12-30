extends SkeletonModifier3D
## Environment-sourced visual reaction on exact imported anatomy. No root,
## body velocity, foot, hand, collider or animation-track rewrites.
const STATE:=preload("res://scripts/visual/water_shake_state.gd")
const CONTACT:=preload("res://scripts/visual/water_shake_contact.gd")
# Exact source bone counts plus distinct animated landmarks. Rows are
# [bone, yaw radians, roll radians, head-to-tail delay, torso-only-at-idle].
# Rotations are composed in bind-relative anatomical axes, not global Euler.
const COUNTS:={"stiffles":31,"larry":32,"carl":45,"casey":78,"casey_npc":25,"belton":26,"alf":22,"walter":24,"cheeks":18,"ram":25,"ralph":25,"gomez":27,"cat_frantic":29,"super_slug":42}
const PROFILE:={
	"stiffles":[["neck",.13,.09,.07,false],["head",.23,.15,0.,false],["ear.L",.07,.12,.05,false],["ear.R",-.07,-.12,.05,false],["tail",.21,.06,.22,false]],
	"larry":[["neck",.15,.12,.09,false],["head",.19,.10,0.,false],["ear.L",.04,.14,.05,false],["ear.R",-.04,-.14,.05,false],["ear_tip.L",.04,.06,.10,false],["ear_tip.R",-.04,-.06,.10,false],["tail",.16,.07,.25,false]],
	"carl":[["neck",.13,.08,.09,false],["head",.20,.11,0.,false],["carl_ear.L",.03,.10,.08,false],["carl_ear.R",-.03,-.10,.08,false],["carl_tail_mid",.17,.06,.24,false],["carl_tail_tip",.19,.05,.32,false]],
	"casey":[["neck",.10,.07,.10,false],["casey_upper_neck",.12,.05,.05,false],["head",.16,.09,0.,false],["casey_ear.L",.04,.11,.08,false],["casey_ear.R",-.04,-.11,.08,false],["casey_tail_mid",.16,.04,.23,false],["casey_tail_tip",.20,.07,.32,false]],
	"casey_npc":[["neck",.14,.08,.09,false],["head",.19,.12,0.,false],["casey_npc_tail_mid",.17,.05,.20,false]],
	"alf":[["neck",.11,.10,.08,false],["head",.20,.13,0.,false],["alf_ear.L",.04,.11,.04,false],["alf_ear.R",-.04,-.11,.04,false],["alf_tail_tuft",.21,.08,.20,false]],
	"belton":[["chest",.10,.075,.14,true],["head",.24,.13,0.,false],["ear.L",.045,.12,.06,false],["ear.R",-.045,-.12,.06,false],["tail.mid",.19,.05,.24,false],["tail.tip",.18,.06,.32,false]],
	"walter":[["chest",.08,.10,.12,true],["head",.15,.12,0.,false],["tail",.11,.11,.25,false]],
	"cheeks":[["chest",.09,.10,.12,true],["head",.23,.13,0.,false],["tail",.17,.11,.18,false]],
	# Granny's planted cane, Alf's guitar and Ralph's pocket hand are
	# never directly animated here; the voice/prop, feet and facial tracks stay.
	"ram":[["head",.16,.09,0.,false],["ear.L",.05,.13,.07,false],["ear.R",-.05,-.13,.07,false]],
	"ralph":[["chest",.065,.045,.15,true],["head",.13,.075,0.,false]],
	"gomez":[["chest",.10,.07,.12,true],["head",.25,.13,0.,false],["ear.L",.06,.12,.04,false],["ear.R",-.06,-.12,.04,false],["tail.mid",.20,.06,.23,false],["tail.tip",.21,.07,.32,false]],
	"cat_frantic":[["chest",.10,.08,.12,true],["head",.25,.14,0.,false],["ear.L",.06,.12,.06,false],["ear.R",-.06,-.12,.06,false],["tail.mid",.20,.07,.22,false],["tail.tip",.22,.06,.32,false]],
	"super_slug":[["chest",.065,.05,.11,true],["neck",.09,.065,.06,false],["head",.19,.10,0.,false],["stalk.L",.045,.15,.05,false],["stalk.R",-.045,-.15,.05,false],["tailMid",.14,.05,.22,false],["tailTip",.18,.06,.32,false]]
}
const LEGS:=["FL_upper","FR_upper","BL_upper","BR_upper","frontupper.L","frontupper.R","backupper.L","backupper.R","thigh.L","thigh.R"]
static var _bead:SphereMesh
var owner_actor:CharacterBody3D
var animator:AnimationPlayer
var profile:=""
var uses_authored:=false
var state=STATE.new()
var _rows:Array=[]
var _poll:=0.0
var _wet:=false
var _mist:=false
var _last_frame:=-1
var _last_at:=Vector3.ZERO
var _remote_source: int = 0
var _remote_retired: Array[int] = []
var _remote_serial:=-1
var _remote_mode:=STATE.NONE
var _remote_age:=0.0
var _remote_received_ms:=0
var _remote_received_age:=0.0
var _remote_closed:=false
var _shed:CPUParticles3D
var droplet_events:=0

static func attach(sk:Skeleton3D,actor:CharacterBody3D,key:String,ap:AnimationPlayer)->SkeletonModifier3D:
	if not is_instance_valid(sk) or not is_instance_valid(actor):return null
	if sk.has_node("WaterShakeMotion"):return sk.get_node("WaterShakeMotion") as SkeletonModifier3D
	var motion:SkeletonModifier3D=load("res://scripts/visual/water_shake_motion.gd").new()
	motion.owner_actor=actor
	motion.animator=ap
	if not motion.bind_profile(sk,key):
		motion.free()
		return null
	motion.name="WaterShakeMotion"
	sk.add_child(motion)
	return motion

func bind_profile(sk:Skeleton3D,key:String)->bool:
	if key=="casey" and sk.get_bone_count()==COUNTS.casey_npc:key="casey_npc"
	if not PROFILE.has(key) or sk.get_bone_count()!=COUNTS[key]:return false
	var rows:Array=[]
	for item:Array in PROFILE[key]:
		var i:=sk.find_bone(item[0])
		if i<0:return false
		# Never twist a support-chain ancestor. In particular quadruped
		# chests own two hooves; this is why they use neck and tail waves.
		for name_:String in LEGS:
			var child:=sk.find_bone(name_)
			while child>=0:
				if child==i:return false
				child=sk.get_bone_parent(child)
		var axes:=sk.get_bone_global_rest(i).basis.orthonormalized()
		rows.append([i,axes,item[1],item[2],item[3],item[4]])
	_rows=rows
	profile=key
	uses_authored=key in ["stiffles","larry"] and is_instance_valid(animator) and animator.has_animation("shake")
	if uses_authored:
		state.full_time=clampf(animator.get_animation("shake").length,.75,1.4)
	return true

func _fresh()->bool:
	return _last_frame>=0 and Engine.get_physics_frames()-_last_frame<=1

func is_full()->bool:
	return _fresh() and state.mode==STATE.FULL

func wants_authored()->bool:
	return uses_authored and is_full()

## Called inside ordinary authoritative actor presentation after native
## movement. Never called by an ordinary guest or streamed puppet.
func tick(dt:float,permit:bool,idle_ok:bool,mist_ok:bool)->void:
	if not is_instance_valid(owner_actor) or owner_actor.get("puppet"):return
	var frame:=Engine.get_physics_frames()
	if frame==_last_frame:return
	var at:=owner_actor.global_position
	if _last_frame<0 or frame-_last_frame>2 or at.distance_squared_to(_last_at)>6.25:
		# No wet lease across teleports, streaming replacement or omitted
		# actor updates (rides, respawns, cutscenes).
		state.clear()
		_poll=0.0
		_wet=false
		_mist=false
	_last_frame=frame
	_last_at=at
	if not permit or not owner_actor.is_visible_in_tree():
		_poll=0.0
		_wet=false
		_mist=false
		state.step(dt,false,false,false,false,false)
		return
	_poll-=dt
	if _poll<=0.0:
		_poll=.083
		_wet=CONTACT.water_at(owner_actor)
		var tall:float=float(owner_actor.get("body_h")) if "body_h" in owner_actor else float(owner_actor.get("height"))
		_mist=not _wet and (mist_ok or state.mist_latched) and CONTACT.mist_at(owner_actor,tall)
	var event:int=state.step(dt,_wet,_mist,true,idle_ok,mist_ok)
	if event!=STATE.NONE:_droplets(event)

## Narrow owner/guest presentation state. No guest wet queries, contacts or
## gameplay authority; transport is supplied by the authenticated ordinary
## LAN snapshot caller. A late/duplicate event cannot burst a second time.
func visual_row()->Array:
	return [state.serial,state.mode,state.age] if _fresh() else [state.serial,STATE.NONE,0.0]

func clear_network_visual()->void:
	_remote_mode=STATE.NONE
	_remote_closed=true
	if is_instance_valid(_shed):_shed.emitting=false

func reset_network_visual_session()->void:
	clear_network_visual()
	_remote_source=0
	_remote_serial=-1
	_remote_retired.clear()

func apply_network_visual(row:Variant,rebase:bool)->bool:
	if not row is Array or row.size()!=4 or not row[0] is int or row[0]<=0 or not row[1] is int or not row[2] is int or (not row[3] is int and not row[3] is float):
		clear_network_visual()
		return false
	var source:int=row[0]
	var serial:int=row[1]
	var mode:int=row[2]
	var age:float=float(row[3])
	if serial<0 or serial>2147483647 or mode not in [STATE.NONE,STATE.FULL,STATE.MIST] or not is_finite(age) or age<0.0 or (mode==STATE.NONE and age!=0.0) or (mode!=STATE.NONE and (serial==0 or age>=state.duration(mode))):
		clear_network_visual()
		return false
	var changed:bool=source!=_remote_source
	if changed:
		if source in _remote_retired:return false
		if _remote_source>0:
			_remote_retired.append(_remote_source)
			if _remote_retired.size()>8:_remote_retired.pop_front()
		_remote_source=source
		_remote_serial=-1
	if rebase or changed:
		clear_network_visual()
		return apply_visual_row([serial,STATE.NONE,0.0])
	return apply_visual_row([serial,mode,age])

func apply_visual_row(row:Array)->bool:
	if not is_instance_valid(owner_actor) or not owner_actor.get("puppet") or row.size()!=3:return false
	if not row[0] is int or not row[1] is int or (not row[2] is int and not row[2] is float):return false
	var serial:int=row[0]
	var mode:int=row[1]
	var age:float=row[2]
	if serial<0 or serial>2147483647 or mode not in [STATE.NONE,STATE.FULL,STATE.MIST] or not is_finite(age) or age<0.0:return false
	if (mode==STATE.NONE and age!=0.0) or (mode!=STATE.NONE and (serial==0 or age>=state.duration(mode))):return false
	if serial<_remote_serial:return false
	if serial==_remote_serial:
		if _remote_closed:return mode==STATE.NONE
		if mode==STATE.NONE:
			_remote_mode=STATE.NONE
			_remote_closed=true
			return true
		if mode!=_remote_mode:return false
		if age>_remote_received_age:
			_remote_received_ms=Time.get_ticks_msec()
			_remote_received_age=age
		_remote_age=maxf(_remote_age,age)
		return true
	_remote_serial=serial
	_remote_mode=mode
	_remote_age=age
	_remote_received_ms=Time.get_ticks_msec()
	_remote_received_age=age
	_remote_closed=mode==STATE.NONE
	if mode!=STATE.NONE and age<=.18:_droplets(mode)
	return true

func _droplets(which:int)->void:
	droplet_events+=1
	if DisplayServer.get_name()=="headless" or not is_instance_valid(owner_actor) or not owner_actor.is_inside_tree():return
	# A single bounded local, world-space burst per admitted serial.
	if not is_instance_valid(_shed):
		_shed=CPUParticles3D.new()
		_shed.name="WaterShakeDroplets"
		_shed.emitting=false
		_shed.one_shot=true
		_shed.local_coords=false
		_shed.explosiveness=.96
		_shed.lifetime=.48
		_shed.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		_shed.direction=Vector3.UP
		_shed.spread=86.0
		_shed.gravity=Vector3.DOWN*9.8
		_shed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _bead==null:
			_bead=SphereMesh.new()
			_bead.radius=.024
			_bead.height=.048
			_bead.radial_segments=5
			_bead.rings=2
			_bead.material=Liquid.drop_paint("water")
		_shed.mesh=_bead
		owner_actor.add_child(_shed)
	var tall:float=float(owner_actor.get("body_h")) if "body_h" in owner_actor else float(owner_actor.get("height"))
	_shed.position=Vector3.UP*tall*.61
	_shed.emission_box_extents=Vector3(.21,.21,.26)*clampf(tall,.6,2.1)
	_shed.amount=14 if which==STATE.FULL else 6
	_shed.initial_velocity_min=.95 if which==STATE.FULL else .6
	_shed.initial_velocity_max=2.15 if which==STATE.FULL else 1.3
	_shed.scale_amount_min=.55
	_shed.scale_amount_max=1.1
	_shed.restart()

func _exit_tree()->void:
	if is_instance_valid(_shed) and not _shed.is_queued_for_deletion():_shed.queue_free()

func _process_modification_with_delta(dt:float)->void:
	if dt<=0.0 or not is_instance_valid(owner_actor) or not owner_actor.is_visible_in_tree() or _rows.is_empty():return
	var mode:int=state.mode
	var age:float=state.age
	if owner_actor.get("puppet"):
		mode=_remote_mode
		if mode==STATE.NONE:return
		_remote_age=maxf(_remote_age+minf(dt,.2),_remote_received_age+(Time.get_ticks_msec()-_remote_received_ms)*.001)
		age=_remote_age
		if age>=state.duration(mode):
			_remote_mode=STATE.NONE
			_remote_closed=true
			return
	elif not _fresh():return
	if mode==STATE.NONE:return
	# The original native idle shake owns all of its channels for the two
	# starter heroes. We never layer a second body shake onto that clip.
	if mode==STATE.FULL and uses_authored:return
	var sk:=get_skeleton()
	var u:=clampf(age/state.duration(mode),0.0,1.0)
	var strength:=.29 if mode==STATE.MIST else 1.0
	for r:Array in _rows:
		if mode==STATE.MIST and r[5]:continue
		var phase:=clampf((u-float(r[4]))/(1.0-float(r[4])),0.0,1.0)
		var s:=strength*sin(phase*PI)
		s*=sin(phase*TAU*(1.45 if mode==STATE.MIST else 2.75))
		var axes:Basis=r[1]
		var local:=axes.transposed()*Basis.from_euler(Vector3(0.0,float(r[2])*s,float(r[3])*s))*axes
		var index:int=r[0]
		sk.set_bone_pose_rotation(index,(sk.get_bone_pose_rotation(index)*local.get_rotation_quaternion()).normalized())
