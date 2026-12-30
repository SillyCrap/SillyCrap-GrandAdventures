extends SkeletonModifier3D
## Cheeks' asymmetric toe fans are children of the true feet. Respect
## the authored high-knee walk/run and independent wings/airhorn. Only
## ordinary grounded visual support, never a takeoff or baby-assist pose.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const IDS:=[[1112, 10218, 10064, 10710, 1146, 10063, 3972, 2388, 10164, 10157, 3576, 1242, 541, 2108, 1120], [7098, 7657, 7725, 9438, 7656, 7205, 9227, 10686, 8911, 8125, 7658, 8126, 7294, 7336, 7331]]
const REST:=[
	[Vector3(-0.286253, 0.011764, 0.082501),Vector3(-0.184462, 0.018033, 0.083657),Vector3(-0.270887, 0.018277, 0.078989),Vector3(-0.180427, 0.018958, 0.07789),Vector3(-0.288325, 0.019223, 0.054966),Vector3(-0.266151, 0.019254, 0.053958),Vector3(-0.195038, 0.019329, -0.117934),Vector3(-0.300371, 0.019365, 0.081072),Vector3(-0.182001, 0.019725, 0.094882),Vector3(-0.201289, 0.019934, 0.051609),Vector3(-0.173745, 0.020088, 0.069609),Vector3(-0.363802, 0.020267, 0.005491),Vector3(-0.383502, 0.020435, 0.008008),Vector3(-0.298574, 0.020655, 0.092776),Vector3(-0.286237, 0.020677, 0.09537)],
	[Vector3(-0.006972, 0.016117, 0.08054),Vector3(0.044749, 0.017679, -0.056866),Vector3(0.087038, 0.017873, 0.082441),Vector3(0.197361, 0.017887, 0.011386),Vector3(0.052031, 0.018398, -0.050533),Vector3(0.002963, 0.018546, -0.114702),Vector3(0.191739, 0.018602, 0.00163),Vector3(0.00381, 0.01864, -0.087075),Vector3(0.117212, 0.018661, 0.081694),Vector3(0.120658, 0.018771, -0.024821),Vector3(0.022951, 0.01887, -0.098867),Vector3(0.144122, 0.018935, -0.016468),Vector3(0.016059, 0.018974, -0.059774),Vector3(0.022282, 0.019041, -0.017397),Vector3(0.006584, 0.019069, 0.018152)]]
const REACH:=.045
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
	if sk.get_bone_count()!=18:return false
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==1 and node.mesh.surface_get_array_len(0) ==10834:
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
		var hoof:=sk.find_bone("toe_fan."+suffix)
		if hoof<0 or sk.get_bone_parent(hoof)!=leg.z:return false
		_toes.append(hoof)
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
				if bone==hoof or bone in [leg.x,leg.y,leg.z]:own+=weight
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
	# Cheeks begins on the right foot, then alternates support.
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
		# Search around the desired vertical adjustment: the visible hoof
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
	var hoof:=sk.get_bone_global_pose(_toes[side])
	var a:=knee.origin-hip.origin;var b:=foot.origin-knee.origin
	var sibling:=hoof.origin-foot.origin
	var span:=a+b+offset
	if span.length_squared()<.0001 or minf(a.length(),b.length())<.01:return []
	var axis:=span.normalized()
	var pole:=a.slide((a+b).normalized()).slide(axis)
	if pole.length_squared()<.00000001:
		pole=(hip.basis*_poles[side]).slide(axis)
		if pole.length_squared()<.00000001:return []
	var al:=a.length();var bl:=b.length()
	# Cheeks deliberately folds the short legs past 120 degrees in
	# the real gait. Do not deepen that authored fold.
	var flex:=maxf(deg_to_rad(118.0),a.angle_to(b))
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
	hoof.origin=foot.origin+sibling
	return [hip,knee,foot,hoof]
