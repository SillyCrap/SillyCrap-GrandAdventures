extends SkeletonModifier3D
## Chef's fitted toe pads are separate children of the true feet.
## Preserve running, hat, hand gestures, Honey Slap and body physics;
## adapt only actual weighted soles in ordinary grounded locomotion.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const RAW_IDS:=[[3892, 5877, 3735, 7004, 4727, 7052, 3484, 8929, 5882, 8318, 7013, 7010, 3624, 5045, 8317], [20973, 15139, 17011, 15649, 15143, 21487, 15146, 15546, 20271, 19965, 18793, 21868, 22342, 22679, 18952]]
const RAW_REST:=[
	[Vector3(-0.133465, 0.0, 0.104875),Vector3(-0.110229, 0.000912, 0.136252),Vector3(-0.137893, 0.001292, 0.062166),Vector3(-0.079667, 0.001459, 0.052346),Vector3(-0.124173, 0.001674, 0.005846),Vector3(-0.088923, 0.002683, 0.122533),Vector3(-0.144372, 0.00291, 0.120885),Vector3(-0.041969, 0.002945, 0.089954),Vector3(-0.086488, 0.00355, 0.13092),Vector3(-0.062208, 0.003708, 0.105483),Vector3(-0.073306, 0.004122, 0.095922),Vector3(-0.089572, 0.0042, 0.091789),Vector3(-0.145569, 0.004251, 0.049596),Vector3(-0.118234, 0.004325, 0.018394),Vector3(-0.058528, 0.004422, 0.12335)],
	[Vector3(0.249385, 0.000875, -0.008783),Vector3(0.209605, 0.001038, -0.028526),Vector3(0.139759, 0.001049, -0.09142),Vector3(0.106107, 0.001271, -0.078818),Vector3(0.223637, 0.001288, -0.013633),Vector3(0.221701, 0.001306, 0.013272),Vector3(0.204008, 0.001481, 0.024276),Vector3(0.142427, 0.001766, -0.014384),Vector3(0.205214, 0.001999, 0.050559),Vector3(0.203039, 0.003824, -0.050934),Vector3(0.191526, 0.004926, -0.058435),Vector3(0.226868, 0.005238, 0.032608),Vector3(0.228808, 0.005271, -0.001208),Vector3(0.245436, 0.005845, 0.002865),Vector3(0.17718, 0.006394, -0.073294)]]
const HIDE_IDS:=[[3612, 5517, 3474, 6635, 4420, 6685, 3235, 8482, 5522, 7898, 6644, 6641, 3368, 4701, 7897], [20147, 14508, 16334, 15012, 14512, 20627, 14515, 14909, 19500, 19248, 18106, 20988, 21381, 21628, 18254]]
const HIDE_REST:=[
	[Vector3(-0.133465, 0.0, 0.104875),Vector3(-0.110229, 0.000912, 0.136252),Vector3(-0.137893, 0.001292, 0.062166),Vector3(-0.079667, 0.001459, 0.052346),Vector3(-0.124173, 0.001674, 0.005846),Vector3(-0.088923, 0.002683, 0.122533),Vector3(-0.144372, 0.00291, 0.120885),Vector3(-0.041969, 0.002945, 0.089954),Vector3(-0.086488, 0.00355, 0.13092),Vector3(-0.062208, 0.003708, 0.105483),Vector3(-0.073306, 0.004122, 0.095922),Vector3(-0.089572, 0.0042, 0.091789),Vector3(-0.145569, 0.004251, 0.049596),Vector3(-0.118234, 0.004325, 0.018394),Vector3(-0.058528, 0.004422, 0.12335)],
	[Vector3(0.249385, 0.000875, -0.008783),Vector3(0.209605, 0.001038, -0.028526),Vector3(0.139759, 0.001049, -0.09142),Vector3(0.106107, 0.001271, -0.078818),Vector3(0.223637, 0.001288, -0.013633),Vector3(0.221701, 0.001306, 0.013272),Vector3(0.204008, 0.001481, 0.024276),Vector3(0.142427, 0.001766, -0.014384),Vector3(0.205214, 0.001999, 0.050559),Vector3(0.203039, 0.003824, -0.050934),Vector3(0.191526, 0.004926, -0.058435),Vector3(0.226868, 0.005238, 0.032608),Vector3(0.228808, 0.005271, -0.001208),Vector3(0.245436, 0.005845, 0.002865),Vector3(0.17718, 0.006394, -0.073294)]]
const REACH:=.065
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
	if sk.get_bone_count()!=29:return false
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==3 and node.mesh.surface_get_array_len(0) in [25020,24776]:
			mesh=node;break
	if not mesh:return false
	var ar:=mesh.mesh.surface_get_arrays(0)
	var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var bs:PackedInt32Array=ar[Mesh.ARRAY_BONES]
	var ws:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var stride:=bs.size()/vs.size()
	if stride not in [4,8] or bs.size()!=vs.size()*stride or ws.size()!=bs.size():return false
	var ids:Array=HIDE_IDS if vs.size()==24776 else RAW_IDS
	var expected:Array=HIDE_REST if vs.size()==24776 else RAW_REST
	for side in 2:
		var suffix:String=["L","R"][side]
		var leg:=Vector3i(sk.find_bone("thigh."+suffix),sk.find_bone("shin."+suffix),sk.find_bone("foot."+suffix))
		if mini(leg.x,mini(leg.y,leg.z))<0 or sk.get_bone_parent(leg.y)!=leg.x or sk.get_bone_parent(leg.z)!=leg.y:return false
		var hip:=sk.get_bone_global_rest(leg.x);var knee:=sk.get_bone_global_rest(leg.y);var ankle:=sk.get_bone_global_rest(leg.z)
		var axis:=ankle.origin-hip.origin
		if axis.length_squared()<.0001:return false
		var pole:Vector3=(knee.origin-hip.origin).slide(axis.normalized())
		if pole.length_squared()<.00000001:return false
		var toe:=sk.find_bone("toe_pad."+suffix)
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
	# Chef's authored gait begins on the right foot, then alternates support.
	var u:=fposmod(animator.current_animation_position/maxf(.01,animator.current_animation_length)+.5*side,1.0)
	return u>=.5


func _process_modification_with_delta(_dt:float)->void:
	applied=[false,false]
	if not _permit or _fresh<Engine.get_physics_frames()-1:
		clear();return
	var sk:=get_skeleton()
	var scale:=maxf(.01,sk.global_basis.y.length())
	var local_up:=sk.global_basis.inverse()*Vector3.UP*scale
	for side in 2:
		var live:Dictionary=_leases[side].read()
		if live.is_empty() or live.normal.y<.87:continue
		var plane:Plane=live.plane
		var gap:=INF;var height:=INF
		for i in _samples[side].size():
			var p:=sk.to_global(skin_point(sk,side,i))
			gap=minf(gap,plane.distance_to(p)/plane.normal.y)
			height=minf(height,p.y-_body_height)
		var planted:=in_stance(side) and height<.030*scale
		var wanted:=maxf(.002*scale,height) if planted else .002*scale
		var delta:float=wanted-gap
		if not planted:delta=maxf(0.,delta)
		if absf(delta)<.003*scale:continue
		# Search around the desired vertical adjustment: the visible toe pad
		# does not occupy the foot joint. Each candidate retains both
		# original lower-leg offsets, and is scored on actual skin points.
		var limit:float=clampf(delta/scale,-REACH,REACH)*_weights[side]
		var best: Array=[]
		var error:=absf(delta)
		for factor in [.25,.5,.75,1.,1.25,1.5,2.]:
			var d:=clampf(limit*factor,-REACH,REACH)
			var pose:=_candidate(sk,side,local_up*d)
			if pose.is_empty():continue
			var actual:=_predict_gap(sk,side,pose,plane)
			if (not planted and actual<gap) or absf(actual-wanted)>=error-.0002:continue
			error=absf(actual-wanted);best=pose
		if best.is_empty():continue
		var leg:=_legs[side]
		sk.set_bone_global_pose(leg.x,best[0])
		sk.set_bone_global_pose(leg.y,best[1])
		sk.set_bone_global_pose(leg.z,best[2])
		sk.set_bone_global_pose(_toes[side],best[3])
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
	# Chef's authentic fast stride can fold above 100 degrees.
	# Retain deep authored pose; bound only new corrective folding.
	var flex:=maxf(deg_to_rad(84.0),a.angle_to(b))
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
