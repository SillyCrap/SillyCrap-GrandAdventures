extends SkeletonModifier3D
## Walter's web toes are authentic asymmetrical foot child controls.
## Preserve the grounded waddle, belly skid and flight ownership.
## Only ordinary grounded visual support; no wing or body motion.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const IDS:=[[10860, 1000, 998, 6929, 7252, 426, 10858, 663, 425, 999, 6975, 797, 958, 400, 1173], [5337, 6084, 9698, 16470, 16469, 16472, 9697, 9701, 5331, 16378, 5349, 9699, 16471, 9647, 16473]]
const REST:=[
	[Vector3(-0.207428, 0.0, 0.072571),Vector3(-0.200117, 0.000993, 0.075729),Vector3(-0.211161, 0.001052, 0.073799),Vector3(-0.277836, 0.002042, 0.054287),Vector3(-0.213891, 0.002675, 0.089433),Vector3(-0.287434, 0.003136, 0.063365),Vector3(-0.270127, 0.00355, 0.038577),Vector3(-0.271262, 0.00357, 0.019887),Vector3(-0.275373, 0.003878, 0.035459),Vector3(-0.215684, 0.004306, 0.07217),Vector3(-0.193301, 0.00495, 0.047925),Vector3(-0.211675, 0.005203, 0.101076),Vector3(-0.197614, 0.00547, 0.077119),Vector3(-0.28496, 0.005527, 0.063523),Vector3(-0.207216, 0.005561, 0.100552)],
	[Vector3(0.136849, 0.000306, -0.04451),Vector3(0.158463, 0.000884, -0.043552),Vector3(0.152401, 0.000902, 0.056141),Vector3(0.176613, 0.000913, 0.021751),Vector3(0.142001, 0.000957, 0.009648),Vector3(0.169202, 0.000976, 0.057944),Vector3(0.192561, 0.000985, 0.047738),Vector3(0.145516, 0.001191, 0.105117),Vector3(0.129752, 0.001196, 0.107283),Vector3(0.14923, 0.001293, -0.049524),Vector3(0.248932, 0.001309, 0.071866),Vector3(0.197007, 0.00137, 0.074563),Vector3(0.204878, 0.001399, 0.044836),Vector3(0.123797, 0.00153, 0.010675),Vector3(0.228067, 0.001689, 0.051967)]]
const REACH:=.055
const MAX_PELVIS_DROP:=.035
var _hips:=-1
var pelvis_drop:=0.0
var animator:AnimationPlayer
var _legs:Array[Vector3i]=[]
var _toes:Array[int]=[]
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
	if sk.get_bone_count()!=24:return false
	_hips=sk.find_bone("hips")
	if _hips<0:return false
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==1 and node.mesh.surface_get_array_len(0) ==17906:
			mesh=node;break
	if not mesh:return false
	var ar:=mesh.mesh.surface_get_arrays(0)
	var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var bs:PackedInt32Array=ar[Mesh.ARRAY_BONES]
	var ws:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var stride:=bs.size()/vs.size()
	if stride not in [4,8] or bs.size()!=vs.size()*stride or ws.size()!=bs.size():return false
	var ids:Array=IDS
	var expected:Array=REST
	for side in 2:
		var suffix:String=["L","R"][side]
		var leg:=Vector3i(sk.find_bone("thigh."+suffix),sk.find_bone("shin."+suffix),sk.find_bone("foot."+suffix))
		if mini(leg.x,mini(leg.y,leg.z))<0 or sk.get_bone_parent(leg.y)!=leg.x or sk.get_bone_parent(leg.z)!=leg.y:return false
		var hip:=sk.get_bone_global_rest(leg.x);var knee:=sk.get_bone_global_rest(leg.y);var ankle:=sk.get_bone_global_rest(leg.z)
		var axis:=ankle.origin-hip.origin
		if axis.length_squared()<.0001:return false
		var pole:Vector3=(knee.origin-hip.origin).slide(axis.normalized())
		if pole.length_squared()<.00000001:return false
		var toe:=sk.find_bone("walter_web_toes."+suffix)
		if toe<0 or sk.get_bone_parent(toe)!=leg.z:return false
		_toes.append(toe)
		_legs.append(leg);_poles.append(hip.basis.inverse()*pole)
		var points:Array=[]
		for j in ids[side].size():
			var index:int=ids[side][j]
			if vs[index].distance_to(expected[side][j])>.00002:return false
			var row:Array=[]
			var total:=0.0;var own:=0.0
			for k in stride:
				var weight:=ws[index*stride+k]
				if weight<.00001:continue
				var bind:=bs[index*stride+k]
				var bone:=mesh.skin.get_bind_bone(bind)
				if bone<0:bone=sk.find_bone(mesh.skin.get_bind_name(bind))
				if bone<0:return false
				row.append([bone,mesh.skin.get_bind_pose(bind)*vs[index],weight])
				total+=weight
				if bone==toe or bone in [leg.x,leg.y,leg.z]:own+=weight
			if absf(total-1.)>.002 or own<.8:return false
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
	if not permit or not body.is_on_floor() or _legs.size()!=2 or _samples.size()!=2 or _leases.size()!=2:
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
	# Walter begins on the left foot, then alternates support.
	var u:=fposmod(animator.current_animation_position/maxf(.01,animator.current_animation_length)+.5*side,1.0)
	return u<.5


func _process_modification_with_delta(_dt:float)->void:
	applied=[false,false];pelvis_drop=0.
	if not _permit or _fresh<Engine.get_physics_frames()-1:
		clear();return
	var sk:=get_skeleton()
	var scale:=maxf(.01,sk.global_basis.y.length())
	var local_up:=sk.global_basis.inverse()*Vector3.UP*scale
	var planes:Array=[]
	var wants:=[0.,0.]
	var gaps:=[0.,0.]
	var planted:=[false,false]
	for side in 2:
		var live:Dictionary=_leases[side].read()
		if live.is_empty() or live.normal.y<.87:
			planes.append(null);continue
		var plane:Plane=live.plane
		planes.append(plane)
		var h:=INF
		for i in _samples[side].size():
			h=minf(h,sk.to_global(skin_point(sk,side,i)).y-_body_height)
		gaps[side]=_gap(sk,side,plane)
		planted[side]=in_stance(side) and h<.030*scale
		# Keep the original swing at least as high as it was before any
		# visual hip adjustment; no wind-up or belly-slide pose is eligible.
		wants[side]=maxf(.002*scale,h) if planted[side] else maxf(.002*scale,gaps[side])
	# A short straight penguin leg cannot extend through the floor plane;
	# a mild visual hip settling creates legitimate reach. Use only when both
	# native sole contact receipts exist, and roll back if the other swing
	# cannot be maintained, or the rooted stance error grows.
	if planes[0]!=null and planes[1]!=null:
		for side in 2:
			if planted[side]:
				pelvis_drop=minf(pelvis_drop,maxf(-MAX_PELVIS_DROP,(wants[side]-gaps[side])/scale))
	var original_hips:=sk.get_bone_global_pose(_hips)
	var original: Array=[]
	if pelvis_drop<-.002:
		for side in 2:
			var leg:=_legs[side]
			original.append([sk.get_bone_global_pose(leg.x),sk.get_bone_global_pose(leg.y),sk.get_bone_global_pose(leg.z),sk.get_bone_global_pose(_toes[side])])
		var hips:=original_hips
		hips.origin+=local_up*pelvis_drop
		sk.set_bone_global_pose(_hips,hips)
	else:
		pelvis_drop=0.
	_apply_targets(sk,scale,local_up,planes,wants)
	if pelvis_drop<0.:
		var safe:=true
		for side in 2:
			var now:=_gap(sk,side,planes[side])
			if not planted[side] and now<gaps[side]-.002*scale:safe=false
			if planted[side] and absf(now-wants[side])>absf(gaps[side]-wants[side])+.002*scale:safe=false
		if not safe:
			sk.set_bone_global_pose(_hips,original_hips)
			for side in 2:_apply_pose(sk,side,original[side])
			applied=[false,false];pelvis_drop=0.
			_apply_targets(sk,scale,local_up,planes,wants)

func _gap(sk:Skeleton3D,side:int,plane:Plane)->float:
	var g:=INF
	for i in _samples[side].size():
		var p:=sk.to_global(skin_point(sk,side,i))
		g=minf(g,plane.distance_to(p)/plane.normal.y)
	return g

func _apply_pose(sk:Skeleton3D,side:int,pose:Array)->void:
	var leg:=_legs[side]
	sk.set_bone_global_pose(leg.x,pose[0])
	sk.set_bone_global_pose(leg.y,pose[1])
	sk.set_bone_global_pose(leg.z,pose[2])
	sk.set_bone_global_pose(_toes[side],pose[3])

func _apply_targets(sk:Skeleton3D,scale:float,local_up:Vector3,planes:Array,wants:Array)->void:
	for side in 2:
		if planes[side]==null:continue
		var plane:Plane=planes[side]
		var gap:=_gap(sk,side,plane)
		var wanted:float=wants[side]
		var delta:=wanted-gap
		if absf(delta)<.003*scale:continue
		var limit:float=clampf(delta/scale,-REACH,REACH)*_weights[side]
		var best: Array=[]
		var error:=absf(delta)
		for factor in [.25,.5,.75,1.,1.25,1.5,2.]:
			var d:=clampf(limit*factor,-REACH,REACH)
			var pose:=_candidate(sk,side,local_up*d)
			if pose.is_empty():continue
			var actual:=_predict_gap(sk,side,pose,plane)
			if absf(actual-wanted)>=error-.0002:continue
			error=absf(actual-wanted);best=pose
		if best.is_empty():continue
		_apply_pose(sk,side,best)
		applied[side]=true

func _predict_gap(sk:Skeleton3D,side:int,pose:Array,plane:Plane)->float:
	var leg:=_legs[side]
	var g:=INF
	for row in _samples[side]:
		var p:=Vector3.ZERO
		for part in row:
			var bone:int=part[0]
			var t:Transform3D=pose[0] if bone==leg.x else (pose[1] if bone==leg.y else (pose[2] if bone==leg.z else (pose[3] if bone==_toes[side] else sk.get_bone_global_pose(bone))))
			p+=(t*part[1])*part[2]
		g=minf(g,plane.distance_to(sk.to_global(p))/plane.normal.y)
	return g

func _candidate(sk:Skeleton3D,side:int,offset:Vector3)->Array:
	var leg:=_legs[side]
	var hip:=sk.get_bone_global_pose(leg.x)
	var knee:=sk.get_bone_global_pose(leg.y)
	var foot:=sk.get_bone_global_pose(leg.z)
	var toe:=sk.get_bone_global_pose(_toes[side])
	var a:=knee.origin-hip.origin;var b:=foot.origin-knee.origin
	var extension:=toe.origin-foot.origin
	var span:=a+b+offset
	if span.length_squared()<.0001 or minf(a.length(),b.length())<.01:return []
	var axis:=span.normalized()
	var pole:=a.slide((a+b).normalized()).slide(axis)
	if pole.length_squared()<.00000001:
		pole=(hip.basis*_poles[side]).slide(axis)
		if pole.length_squared()<.00000001:return []
	var al:=a.length();var bl:=b.length()
	# Preserve Walter's measured short-leg bend during authored
	# swing and cap only new corrective flex.
	var flex:=maxf(deg_to_rad(76.0),a.angle_to(b))
	var minimum:=sqrt(maxf(0.,al*al+bl*bl+2.*al*bl*cos(flex)))
	var d:=clampf(span.length(),maxf(absf(al-bl)+.001,minimum),al+bl-.0001)
	var along:=(d*d+al*al-bl*bl)/(2.*d)
	var first:=axis*along+pole.normalized()*sqrt(maxf(0.,al*al-along*along))
	var new_lower:=axis*d-first
	var rotate_lower:=Basis(Quaternion(b.normalized(),new_lower.normalized()))
	hip.basis=Basis(Quaternion(a.normalized(),first.normalized()))*hip.basis
	knee.basis=rotate_lower*knee.basis
	knee.origin=hip.origin+first
	foot.origin=knee.origin+new_lower
	toe.origin=foot.origin+extension
	return [hip,knee,foot,toe]
