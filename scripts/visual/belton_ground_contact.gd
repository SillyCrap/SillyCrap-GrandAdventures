extends SkeletonModifier3D
## Belton's upright boxing stance uses two unequal actual rear-hoof
## surfaces. Keep his punches, glove and torso animation authoritative;
## adapt ordinary idle/stride height visually, without physical force.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const RAW_IDS:=[[6040,6017,144,145,6039,88,6036,6038,146,142,139,6042,147,205],[8644,8618,4556,4561,4232,4380,4234,4237,4558,4557]]
const HIDE_IDS:=[[151,5925,150,145,5945,84,5941,5944,152,148,154,153,203],[8525,8502,4497,4175,4170,4343,4172,4498,4499,4496]]
const RAW_REST:=[
	[Vector3(-.216003,0,-.096662),Vector3(-.292206,.000737,-.064549),Vector3(-.209707,.00044,-.080378),Vector3(-.237372,.000703,-.114601),Vector3(-.246324,.001119,-.025729),Vector3(-.279567,.002179,-.112776),Vector3(-.278777,.00098,-.035597),Vector3(-.219334,.000769,-.034602),Vector3(-.210091,.001098,-.055905),Vector3(-.263302,.003173,-.024978),Vector3(-.266805,.000576,-.114211),Vector3(-.230564,.000425,-.112617),Vector3(-.238301,.005238,-.022104),Vector3(-.232007,.021327,-.14913)],
	[Vector3(.139749,.000131,-.173705),Vector3(.108101,.002104,-.133147),Vector3(.192662,.000293,-.143252),Vector3(.173853,.001602,-.080773),Vector3(.116853,.000552,-.157216),Vector3(.173012,.000582,-.169635),Vector3(.117944,.001546,-.104588),Vector3(.142630,.001826,-.081903),Vector3(.197087,.003412,-.103085),Vector3(.190826,.001818,-.09757)]]
const HIDE_REST:=[
	[Vector3(-.216003,0,-.096662),Vector3(-.292206,.000737,-.064549),Vector3(-.209707,.00044,-.080378),Vector3(-.266805,.000576,-.114211),Vector3(-.246324,.001119,-.025729),Vector3(-.279567,.002179,-.112776),Vector3(-.278777,.00098,-.035597),Vector3(-.219334,.000769,-.034602),Vector3(-.210091,.001098,-.055905),Vector3(-.263302,.003173,-.024978),Vector3(-.233968,.000564,-.113609),Vector3(-.238301,.005238,-.022104),Vector3(-.232007,.021327,-.14913)],
	[Vector3(.139749,.000131,-.173705),Vector3(.108101,.002104,-.133147),Vector3(.192662,.000293,-.143252),Vector3(.142630,.001826,-.081903),Vector3(.116853,.000552,-.157216),Vector3(.173012,.000582,-.169635),Vector3(.117944,.001546,-.104588),Vector3(.190826,.001818,-.09757),Vector3(.197087,.003412,-.103085),Vector3(.175156,.004328,-.082781)]]
const REACH:=.075
const MAX_PELVIS_DROP:=.055
var animator:AnimationPlayer
var _hips:=-1
var pelvis_drop:=0.0
var _legs:Array[Vector3i]=[]
var _poles:Array[Vector3]=[]
var _samples:Array=[]
var _leases:Array=[]
var _weights:=[0.0,0.0]
var _fresh:=-1
var _permit:=false
var _body_height:=0.0
var _query:PhysicsRayQueryParameters3D
var applied:=[false,false]

func setup(sk:Skeleton3D,player:AnimationPlayer)->bool:
	if sk.get_bone_count()!=26:return false
	_hips=sk.find_bone("hips")
	if _hips<0:return false
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==1 and node.mesh.surface_get_array_len(0) in [9575,9393]:
			mesh=node;break
	if not mesh:return false
	var ar:=mesh.mesh.surface_get_arrays(0)
	var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var bs:PackedInt32Array=ar[Mesh.ARRAY_BONES]
	var ws:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
	var stride:=4 if vs.size()==9393 else 8
	if bs.size()!=vs.size()*stride or ws.size()!=bs.size():return false
	var ids:Array=HIDE_IDS if vs.size()==9393 else RAW_IDS
	var expected:Array=HIDE_REST if vs.size()==9393 else RAW_REST
	for side in 2:
		var suffix:String=["L","R"][side]
		var leg:=Vector3i(sk.find_bone("thigh."+suffix),sk.find_bone("shin."+suffix),sk.find_bone("foot."+suffix))
		if mini(leg.x,mini(leg.y,leg.z))<0 or sk.get_bone_parent(leg.y)!=leg.x or sk.get_bone_parent(leg.z)!=leg.y:return false
		var hip:=sk.get_bone_global_rest(leg.x);var knee:=sk.get_bone_global_rest(leg.y);var ankle:=sk.get_bone_global_rest(leg.z)
		var axis:=ankle.origin-hip.origin
		if axis.length_squared()<.0001:return false
		var pole:Vector3=(knee.origin-hip.origin).slide(axis.normalized())
		if pole.length_squared()<.00000001:return false
		_legs.append(leg);_poles.append(hip.basis.inverse()*pole)
		var points:Array=[]
		for j in ids[side].size():
			var index:int=ids[side][j]
			if vs[index].distance_to(expected[side][j])>.00002:return false
			var row:Array=[]
			for k in stride:
				var weight:=ws[index*stride+k]
				if weight<.00001:continue
				var bind:=bs[index*stride+k]
				var bone:=mesh.skin.get_bind_bone(bind)
				if bone<0:bone=sk.find_bone(mesh.skin.get_bind_name(bind))
				if bone<0:return false
				row.append([bone,mesh.skin.get_bind_pose(bind)*vs[index],weight])
			points.append(row)
		_samples.append(points);_leases.append(LEASE.new())
	return true

func skin_point(sk:Skeleton3D,side:int,i:int)->Vector3:
	var p:=Vector3.ZERO
	for part in _samples[side][i]:
		p+=(sk.get_bone_global_pose(part[0])*part[1])*part[2]
	return p

func begin_tick()->void:
	_fresh=-1;_permit=false

func clear()->void:
	begin_tick()
	for c in _leases:c.clear()
	_weights=[0.0,0.0]

func physics_sample(body:CharacterBody3D,dt:float,permit:bool)->void:
	if not permit or not body.is_on_floor() or _legs.size()!=2:
		clear();return
	var sk:=get_skeleton()
	_fresh=Engine.get_physics_frames();_permit=true;_body_height=body.global_position.y
	var scale:=maxf(.01,sk.global_basis.y.length())
	if _query==null:_query=PhysicsRayQueryParameters3D.new()
	_query.exclude=[body.get_rid()];_query.collision_mask=body.collision_mask
	var space:=body.get_world_3d().direct_space_state
	for side in 2:
		var center:=Vector3.ZERO
		for i in _samples[side].size():center+=sk.to_global(skin_point(sk,side,i))
		center/=_samples[side].size()
		center.y=_body_height
		_query.from=center+Vector3.UP*.23*scale
		_query.to=center-Vector3.UP*.23*scale
		var hit:=space.intersect_ray(_query)
		if LEASE.grounded_surface(body,hit) and hit.normal.y>.87 and absf(hit.position.y-center.y)<.16*scale and _leases[side].capture(hit):
			_weights[side]=move_toward(_weights[side],1.0,dt*12.0)
		else:
			_leases[side].clear();_weights[side]=0.0

func in_stance(side:int)->bool:
	if not is_instance_valid(animator):return false
	if animator.current_animation=="idle":return true
	if animator.current_animation not in ["walk","run"]:return false
	# The two legs alternate their actual boxing-stride support intervals.
	var u:=fposmod(animator.current_animation_position/maxf(.01,animator.current_animation_length)+.5*side,1.0)
	return u<.52

func _process_modification_with_delta(_dt:float)->void:
	applied=[false,false];pelvis_drop=0.0
	if not _permit or _fresh<Engine.get_physics_frames()-1:
		clear();return
	var sk:=get_skeleton()
	var scale:=maxf(.01,sk.global_basis.y.length())
	var local_up:=sk.global_basis.inverse()*Vector3.UP*scale
	var desired:=[0.0,0.0]
	var valid:=[false,false]
	for side in 2:
		var live:Dictionary=_leases[side].read()
		if live.is_empty() or live.normal.y<.87:continue
		var plane:Plane=live.plane
		var gap:=INF;var height:=INF
		for i in _samples[side].size():
			var p:=sk.to_global(skin_point(sk,side,i))
			gap=minf(gap,plane.distance_to(p)/plane.normal.y)
			height=minf(height,p.y-_body_height)
		# Original toe roll is intentional. Never drag a lifted rear hoof
		# down during a swing or when a gait crossfade still has it raised.
		var planted:=in_stance(side) and height<.030*scale
		var wanted:=maxf(.002*scale,height) if planted else .002*scale
		var delta:=wanted-gap
		if not planted:delta=maxf(0.,delta)
		if absf(delta)<.003*scale:delta=0.
		desired[side]=clampf(delta/scale,-REACH,REACH)*_weights[side]
		valid[side]=true
		if planted:pelvis_drop=minf(pelvis_drop,maxf(-MAX_PELVIS_DROP,desired[side]))
	# Near-straight boxer knees cannot be made longer. A small visual hip
	# drop creates legitimate reach; independently compensate the swing
	# leg so its authored airborne height stays untouched.
	if pelvis_drop<-.0002:
		var hips:=sk.get_bone_global_pose(_hips)
		hips.origin+=local_up*pelvis_drop
		sk.set_bone_global_pose(_hips,hips)
	for side in 2:
		var delta:float=desired[side]-pelvis_drop
		if absf(delta)>.0002 and (valid[side] or pelvis_drop<-.0002):
			applied[side]=_place(sk,side,local_up*delta)

func _place(sk:Skeleton3D,side:int,offset:Vector3)->bool:
	var leg:=_legs[side]
	var hip:=sk.get_bone_global_pose(leg.x)
	var knee:=sk.get_bone_global_pose(leg.y)
	var ankle:=sk.get_bone_global_pose(leg.z)
	var a:=knee.origin-hip.origin;var b:=ankle.origin-knee.origin
	var span:=a+b+offset
	if span.length_squared()<.0001 or minf(a.length(),b.length())<.01:return false
	var axis:=span.normalized()
	var pole:=a.slide((a+b).normalized()).slide(axis)
	if pole.length_squared()<.00000001:
		pole=(hip.basis*_poles[side]).slide(axis)
		if pole.length_squared()<.00000001:return false
	var al:=a.length();var bl:=b.length()
	# The authored boxing stride can bend farther than the corrective cap.
	# Preserve that authored fold, never force a new deeper one.
	var flex:=maxf(deg_to_rad(85.0),a.angle_to(b))
	var minimum:=sqrt(maxf(0.,al*al+bl*bl+2.*al*bl*cos(flex)))
	var d:=clampf(span.length(),maxf(absf(al-bl)+.001,minimum),al+bl-.0001)
	var along:=(d*d+al*al-bl*bl)/(2.*d)
	var first:=axis*along+pole.normalized()*sqrt(maxf(0.,al*al-along*along))
	hip.basis=Basis(Quaternion(a.normalized(),first.normalized()))*hip.basis
	knee.basis=Basis(Quaternion(b.normalized(),(axis*d-first).normalized()))*knee.basis
	knee.origin=hip.origin+first;ankle.origin=hip.origin+axis*d
	sk.set_bone_global_pose(leg.x,hip)
	sk.set_bone_global_pose(leg.y,knee)
	sk.set_bone_global_pose(leg.z,ankle)
	return true
