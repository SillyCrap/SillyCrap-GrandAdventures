extends RefCounted
## Local clips on the three imported Tarot skeletons only. Work in model
## coordinates, then convert through each bone's actual Blender rest axes.
## No shared scene, source clip or skeleton rest transform is edited.
const LIB := &"Duel"
const FPS := 30.
var _sk: Skeleton3D
var _idle: Animation
var _path: NodePath
var _indices := {}
var _rest := {}
var _tracks := {}
var _clip: Animation
var _at := 0.
var _rot := {}
var _shift := Vector3.ZERO

static func install(root: Node3D, player: AnimationPlayer, card: int, attacks:Array=[], cues:Dictionary={}) -> void:
	if player.has_animation_library(LIB) or not player.has_animation(&"Idle"):return
	var skeletons := root.find_children("*","Skeleton3D",true,false)
	if skeletons.size()!=1:return
	var builder = new()
	builder._sk = skeletons[0]
	builder._idle = player.get_animation(&"Idle")
	builder._path = player.get_node(player.root_node).get_path_to(builder._sk)
	var library := AnimationLibrary.new()
	builder._build(library,card)
	preload("res://scripts/visual/tarot_attacks.gd").install(builder._sk,builder._path,player,library,attacks,cues)
	if card==3 and player.has_animation(&"Flight_Advance_Preview"):
		# Only the instance copy loops. Avoid replaying a one-shot every
		# 21 source frames and blending the wings back into themselves.
		var flight:=player.get_animation(&"Flight_Advance_Preview").duplicate() as Animation
		flight.loop_mode=Animation.LOOP_LINEAR
		library.add_animation("Advance",flight)
	var fall:=player.get_animation("Defeat_Preview") if card==3 else library.get_animation("Defeat_Preview")
	var ragdoll:=preload("res://scripts/visual/tarot_ragdoll.gd").bake(builder._sk,builder._path,fall)
	library.add_animation("Ascension",ragdoll)
	if not attacks.is_empty():
		var idle:=player.get_animation("Idle").duplicate() as Animation
		idle.loop_mode=Animation.LOOP_LINEAR
		library.add_animation("Idle",idle)
		if card==3 and player.has_animation("Stagger_Preview"):
			library.add_animation("Stagger_Preview",player.get_animation("Stagger_Preview").duplicate())
		builder._complete_tracks(library)
	player.add_animation_library(LIB,library)

# A sparse import can leave a hand or knee in its last pose when a
# different move starts midway through recovery. Supply a single bind
# key for each missing channel on the private takes only.
func _complete_tracks(library:AnimationLibrary) -> void:
	for name_ in library.get_animation_list():
		var clip:=library.get_animation(name_)
		for key:String in _indices:
			var path:=NodePath(str(_path)+":"+key)
			var local:=_sk.get_bone_rest(_indices[key])
			if clip.find_track(path,Animation.TYPE_ROTATION_3D)<0:
				var rot:=clip.add_track(Animation.TYPE_ROTATION_3D)
				clip.track_set_path(rot,path)
				clip.rotation_track_insert_key(rot,0.,local.basis.get_rotation_quaternion())
			if key in ["Root","Pelvis"] and clip.find_track(path,Animation.TYPE_POSITION_3D)<0:
				var pos:=clip.add_track(Animation.TYPE_POSITION_3D)
				clip.track_set_path(pos,path)
				clip.position_track_insert_key(pos,0.,local.origin)

func _build(library: AnimationLibrary, card: int) -> void:
	for i in _sk.get_bone_count():
		var bone := String(_sk.get_bone_name(i))
		_indices[bone]=i
		_rest[bone]=_sk.get_bone_global_rest(i)
	_add(library,card,"Rally",.84)
	_add(library,card,"LastStand",.84)
	if card==1:
		_add(library,card,"Brace",1.49)
		_add(library,card,"Emerge",1.25)
	if card!=3: # Wasp has an original six-wing stagger and held defeat.
		_add(library,card,"Stagger_Preview",.34)
		_add(library,card,"Defeat_Preview",1.20)

func _add(library: AnimationLibrary, card: int, key: String, length: float) -> void:
	_clip=Animation.new()
	_clip.length=length
	_clip.resource_name=key
	_tracks.clear()
	# Start with the original breathing or wing cycle. Every new curve
	# has a neutral first frame and all non-terminal curves settle back.
	var steps:=ceili(length*FPS)
	for frame in steps+1:
		var t:=float(frame)/steps
		_at=t*length
		_rot.clear()
		_shift=Vector3.ZERO
		var recoil:=_beat(t,.0,.22,.94) if key=="Stagger_Preview" else 0.
		var fallen:=key=="Defeat_Preview"
		var rally:=key in ["Rally","LastStand"]
		var force:=1.25 if key=="LastStand" else 1.
		var gather:=_beat(t,.0,.19,.40) if rally else 0.
		var roar:=_beat(t,.17,.43,.99)*force if rally else 0.
		var fold:=smoothstep(.17,.67,t) if fallen else 0.
		if fallen:recoil=_beat(t,0.,.135,.34)
		match card:
			1:
				if key=="Emerge":_emerge(t)
				else:_moldfang(t,gather,roar,recoil,fold,key=="Brace")
			2:_serpent(t,gather,roar,recoil,fold)
			3:_wasp(t,gather,roar)
		_write_pose(t,card)
	library.add_animation(key,_clip)

func _beat(t:float, start:float, peak:float, end:float) -> float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t))

func _turn(name_:String,x:float,y:=0.,z:=0.) -> void:
	_rot[name_]=Quaternion.from_euler(Vector3(x,y,z))

func _moldfang(t:float, gather:float, roar:float, recoil:float, fold:float, guarding:bool) -> void:
	# Buckle at the knees, then the pack drags the chest over. The tail
	# follows later, with a small overshoot on the first floor contact.
	var guard:=smoothstep(0.,.32,_at)*(1.-smoothstep(1.07,1.49,_at)) if guarding else 0.
	var impact:=fold*_beat(t,.52,.68,.84)
	var slump:=fold*smoothstep(.42,.83,t)
	# The rear hem is weighted across both legs. Drive the collapse through
	# the spine and shoulders once the cloth reaches the floor.
	var heave:=_beat(t,.58,.73,.96)*fold
	var drop:=.033*fold+.007*impact+.035*gather+.029*guard
	_shift=Vector3(-.033*fold,-drop,-.65*drop)
	_feet()
	_turn("Spine",.20*gather-.16*roar-.21*recoil+.13*guard+.64*fold,.12*roar,-.15*fold)
	_turn("Chest",.19*gather-.16*roar+.29*slump+.13*impact,-.24*recoil-.17*fold)
	_turn("Neck",.17*slump-.12*recoil-.08*guard)
	_turn("Head",.27*slump-.12*roar+.14*impact,.20*recoil,.13*roar)
	_turn("Jaw",.44*roar+.30*recoil+.11*fold)
	_turn("SporePack",.24*impact-.12*roar-.23*heave,.15*sin(9.*t)*roar,-.20*recoil+.26*heave)
	for sign_:float in [-1.,1.]:
		var side:=".L" if sign_>0. else ".R"
		var flop:=_beat(t,.45,.66+sign_*.05,.96)*fold
		_turn("Ear"+side,.32*recoil+.24*slump+.26*flop,0.,-sign_*(.38*roar+.19*flop))
		_turn("UpperArm"+side,-.32*guard-.23*roar+.21*fold,-sign_*.18*guard,sign_*(.12*roar+.12*recoil))
		_turn("Forearm"+side,-.50*guard-.25*gather-.49*slump,-sign_*.20*guard,sign_*.16*fold)
		_turn("Hand"+side,.22*guard+.33*slump)
	var tail:=["TailBase","TailMid1","TailMid2","TailMid3","TailTip"]
	for j in tail.size():
		var swing:=sin(9.*t-.68*j)*(.16*roar+.11*recoil+.18*fold*(1.-smoothstep(.68,1.,t)))
		_turn(tail[j],.33*fold if j==0 else -.06*slump,swing,.055*guard)

# Crawl through the mansion rift under the pack, sniff twice, then throw
# the head up and spread the arms. The feet stay planted as the knees flex.
func _emerge(t:float) -> void:
	var crouch:=_beat(t,.0,.32,.71)
	var spring:=_beat(t,.34,.62,.94)
	var load:=_beat(t,.68,.81,1.)
	var sniff:=_beat(t,.31,.43,.53)+.80*_beat(t,.50,.58,.68)
	_shift=Vector3(0.,-.038*crouch-.022*load,-.024*crouch)
	_feet()
	_turn("Spine",.44*crouch-.15*spring+.11*load,-.24*crouch)
	_turn("Chest",.27*crouch-.17*spring,.21*spring,.09*load)
	_turn("Head",-.30*crouch-.17*sniff+.13*load,.23*crouch-.16*spring,-.12*sniff)
	_turn("Jaw",.32*spring+.20*sniff)
	_turn("SporePack",.28*crouch-.24*load,.16*spring,-.15*load)
	for sign_:float in [-1.,1.]:
		var side:=".L" if sign_>0. else ".R"
		var spread:=_beat(t,.39,.66+.045*sign_,.99)
		_turn("Ear"+side,.22*sniff,0.,sign_*(.43*crouch-.25*spread))
		_turn("UpperArm"+side,-.24*spread+.17*crouch,sign_*.17*crouch,sign_*.15*spread)
		_turn("Forearm"+side,-.30*crouch+.11*load,0.,sign_*.13*sniff)
		_turn("Hand"+side,.22*sniff,-sign_*.24*spread)
	for j in 5:
		var curl:=sin(TAU*t-.62*j)*sin(PI*t)
		_turn(["TailBase","TailMid1","TailMid2","TailMid3","TailTip"][j],-.11*curl,.19*curl,0.)

func _feet() -> void:
	# Two rigid links per leg. Keep the ankle and foot orientation planted
	# through the drop using the source knee as the bend pole.
	for side in [".L",".R"]:
		var hip:Vector3=_rest["Thigh"+side].origin
		var knee:Vector3=_rest["Shin"+side].origin
		var ankle:Vector3=_rest["Foot"+side].origin
		var a:=hip+_shift
		var reach:=a.distance_to(ankle)
		var axis:=a.direction_to(ankle)
		var initial:=hip.direction_to(ankle)
		var pole:=Quaternion(initial,axis)*(knee-hip).slide(initial).normalized()
		var upper:=hip.distance_squared_to(knee)
		var along:=(upper-knee.distance_squared_to(ankle)+reach*reach)/(2.*reach)
		var bend:=a+axis*along+pole*sqrt(maxf(0.,upper-along*along))
		var first:=Quaternion(hip.direction_to(knee),a.direction_to(bend))
		var second:=Quaternion(knee.direction_to(ankle),bend.direction_to(ankle))
		_rot["Thigh"+side]=first
		_rot["Shin"+side]=first.inverse()*second
		_rot["Foot"+side]=second.inverse()

func _serpent(t:float, gather:float, roar:float, recoil:float, fold:float) -> void:
	# Keep the lower coil grounded. The crown opens from the centre out,
	# with a travelling jaw snap down each side of the fan.
	_turn("Abdomen",.18*gather-.12*roar+.34*fold,.22*roar,-.23*fold)
	_turn("Waist",.33*fold-.18*recoil,-.29*roar)
	_turn("Chest",.22*gather-.17*roar+.35*fold,.24*recoil)
	_turn("Head",-.12*roar+.23*fold,-.12*recoil,.17*roar)
	var gasp:=_beat(t,.18,.40,.83)*fold
	_turn("Jaw",.20*roar+.12*recoil+.22*gasp)
	_turn("Tongue",-.26*roar-.25*gasp,.27*(roar+gasp)*sin(22.*t))
	for sign_:float in [-1.,1.]:
		var side:=".L" if sign_>0. else ".R"
		# Both sets of claws meet over one continuous piece of cloth.
		# Keep the clasp together, and let the crown carry the wide fan.
		_turn("UpperArm"+side,.065*fold-.05*roar,0.,sign_*.028*roar)
		_turn("Forearm"+side,-.08*roar+.06*fold)
		_turn("CrownCurl"+side,.48*fold,0.,-sign_*.35*roar)
		for n in range(1,5):
			var tag:="Serpent%d"%n+side
			var ripple:=sin(t*TAU*1.6-.8*n+sign_*.25)
			_turn(tag,.29*fold+.17*ripple*roar,sign_*.23*roar,-sign_*(.33*roar-.22*fold))
			_turn(tag+"Head",.38*fold-.12*ripple*roar,-sign_*.18*roar)
			if n<=3:
				# The outer snakes clutch last. Let their jaws close one by
				# one as the queen goes limp, with the two sides out of time.
				var delay:=.32+.085*n+.045*sign_
				var snap:=_beat(t,delay-.16,delay,delay+.24)*fold
				_turn(tag+"Jaw",(.28+.22*ripple)*roar+.22*recoil+.43*snap)

func _wasp(t:float, gather:float, roar:float) -> void:
	# Wind all four arms in, then open in opposing pairs. The abdomen
	# curls underneath as each wing pair accelerates in sequence.
	_turn("Thorax",.23*gather-.18*roar,.19*roar)
	_turn("Head",-.12*roar)
	for n in ["AbdomenBase","Abdomen2","Abdomen3","Abdomen4"]:
		_turn(n,-.18*roar)
	_turn("Stinger",.26*roar)
	for sign_:float in [-1.,1.]:
		var side:=".L" if sign_>0. else ".R"
		_turn("UpperArm"+side,.13*roar,-sign_*.46*gather,sign_*.68*roar)
		_turn("LowerArm"+side,-.48*roar,-sign_*.52*gather,-sign_*.24*roar)
		_turn("Mandible"+side,0.,sign_*.24*roar)
		_turn("AntennaMid"+side,.32*roar*sin(t*TAU*2.))
		for j in range(1,4):
			var beat:=sin(t*TAU*5.-j*.69)*roar
			_turn("Wing%dRoot"%j+side,0.,sign_*.13*roar,sign_*.32*beat)
			_turn("Wing%dTip"%j+side,0.,0.,-sign_*.18*beat)

func _write_pose(t:float, card:int) -> void:
	for key:String in _rot:
		if not _tracks.has(key):
			var path:=NodePath(str(_path)+":"+key)
			var tr:=_clip.add_track(Animation.TYPE_ROTATION_3D)
			_clip.track_set_path(tr,path)
			var axes:Quaternion=_rest[key].basis.get_rotation_quaternion()
			_tracks[key]=[tr,_idle.find_track(path,Animation.TYPE_ROTATION_3D),axes,_sk.get_bone_rest(_indices[key]).basis.get_rotation_quaternion()]
		var info:Array=_tracks[key]
		var rest:Quaternion=info[3]
		if info[1]>=0:
			rest=_idle.rotation_track_interpolate(info[1],t*_idle.length)
		var frame:Quaternion=info[2]
		var local:Quaternion=rest*frame.inverse()*_rot[key]*frame
		_clip.rotation_track_insert_key(info[0],_at,local.normalized())
	if card==1:
		if not _tracks.has("shift"):
			var tr:=_clip.add_track(Animation.TYPE_POSITION_3D)
			_clip.track_set_path(tr,NodePath(str(_path)+":Pelvis"))
			_tracks["shift"]=tr
		var base:=_sk.get_bone_rest(_indices["Pelvis"]).origin
		_clip.position_track_insert_key(_tracks["shift"],_at,base+_rest.Root.basis.inverse()*_shift)
