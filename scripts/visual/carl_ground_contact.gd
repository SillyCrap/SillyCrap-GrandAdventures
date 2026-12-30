extends SkeletonModifier3D
## Carl ordinary ground stride only. The actual fore carpus and hind
## hock joints have distinct bend planes; child fetlocks retain their
## original orientations and offsets. Independent CarlJump owns all jumps.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const IDS:=[[5712, 5488, 5656, 1067, 917, 1421, 914, 1219, 913, 912, 5494, 970, 1069, 5486, 5487], [4618, 6897, 4590, 4568, 4585, 4458, 4505, 6773, 4691, 4508, 4459, 4157, 6899, 4465, 4690], [5307, 576, 4982, 524, 389, 331, 352, 384, 606, 387, 388, 5055, 502, 578, 4979], [2601, 6336, 2267, 3633, 3111, 2527, 2605, 2600, 2803, 3267, 2801, 6321, 2839, 3631, 2668]]
const REST:=[
	[Vector3(-0.036707, 0.0, 0.218134),Vector3(-0.063128, 0.000574, 0.12211),Vector3(-0.060671, 0.000588, 0.215417),Vector3(-0.070281, 0.001113, 0.217865),Vector3(-0.005948, 0.00122, 0.184968),Vector3(-0.018153, 0.001726, 0.125583),Vector3(-0.051941, 0.001889, 0.188311),Vector3(-0.044777, 0.00217, 0.218542),Vector3(-0.094767, 0.002383, 0.18997),Vector3(-0.095958, 0.002652, 0.143362),Vector3(-0.002327, 0.003885, 0.152774),Vector3(-0.085556, 0.007653, 0.205916),Vector3(-0.051782, 0.009077, 0.190604),Vector3(-0.082257, 0.019245, 0.12261),Vector3(-0.090622, 0.019558, 0.134333)],
	[Vector3(0.18867, 0.000036, 0.153655),Vector3(0.124445, 0.00006, 0.145053),Vector3(0.171709, 0.000241, 0.156916),Vector3(0.157187, 0.000931, 0.1622),Vector3(0.16933, 0.001569, 0.131187),Vector3(0.167094, 0.001615, 0.13379),Vector3(0.195841, 0.001927, 0.074246),Vector3(0.107803, 0.002254, 0.092297),Vector3(0.208954, 0.002452, 0.108069),Vector3(0.150203, 0.003094, 0.058083),Vector3(0.118897, 0.004758, 0.075174),Vector3(0.105856, 0.004764, 0.114219),Vector3(0.14205, 0.005199, 0.160052),Vector3(0.168228, 0.007486, 0.161516),Vector3(0.197103, 0.011095, 0.144795)],
	[Vector3(-0.151855, 0.000622, -0.31839),Vector3(-0.185935, 0.001127, -0.263415),Vector3(-0.223943, 0.001323, -0.350099),Vector3(-0.199216, 0.001461, -0.266219),Vector3(-0.166837, 0.002226, -0.352925),Vector3(-0.233388, 0.00233, -0.296151),Vector3(-0.215315, 0.002705, -0.269156),Vector3(-0.193853, 0.003037, -0.283616),Vector3(-0.154248, 0.003286, -0.2887),Vector3(-0.208448, 0.004438, -0.362467),Vector3(-0.152157, 0.005069, -0.337414),Vector3(-0.180924, 0.006725, -0.362767),Vector3(-0.201768, 0.007619, -0.262921),Vector3(-0.181641, 0.007954, -0.26282),Vector3(-0.239104, 0.008184, -0.312916)],
	[Vector3(0.063254, 0.000331, -0.349831),Vector3(0.060265, 0.001289, -0.446119),Vector3(0.006196, 0.001518, -0.418712),Vector3(0.079909, 0.002274, -0.357447),Vector3(0.062596, 0.002516, -0.370492),Vector3(0.037831, 0.00291, -0.449167),Vector3(0.090672, 0.003337, -0.377961),Vector3(0.014418, 0.003381, -0.367109),Vector3(0.066893, 0.003853, -0.349422),Vector3(0.089803, 0.003942, -0.411786),Vector3(0.051644, 0.005993, -0.346776),Vector3(0.005646, 0.019074, -0.429881),Vector3(0.036915, 0.019815, -0.455395),Vector3(0.076254, 0.02301, -0.367922),Vector3(0.073124, 0.025907, -0.433404)]]
const REACH:=.07
var animator:AnimationPlayer
var _legs:Array[Vector3i]=[]
var _toes:Array[int]=[]
var _poles:Array[Vector3]=[]
var _samples:Array=[]
var _leases:Array=[]
var _weights:=[0.0,0.0,0.0,0.0]
var _fresh:=-1
var _permit:=false
var _body_height:=0.0
var _query:PhysicsRayQueryParameters3D
var applied:=[false,false,false,false]

func setup(sk:Skeleton3D,player:AnimationPlayer)->bool:
	if sk.get_bone_count()!=45:return false
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==2 and node.mesh.surface_get_array_len(0)==7400:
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
	for side in 4:
		var suffix:String=["L","R"][side%2]
		var lead:String="front" if side<2 else "back"
		var joint:String="carpus" if side<2 else "hock"
		var leg:=Vector3i(sk.find_bone(lead+"upper."+suffix),sk.find_bone(lead+"lower."+suffix),sk.find_bone(lead+joint+"."+suffix))
		if mini(leg.x,mini(leg.y,leg.z))<0 or sk.get_bone_parent(leg.y)!=leg.x or sk.get_bone_parent(leg.z)!=leg.y:return false
		var hip:=sk.get_bone_global_rest(leg.x);var knee:=sk.get_bone_global_rest(leg.y);var ankle:=sk.get_bone_global_rest(leg.z)
		var axis:=ankle.origin-hip.origin
		if axis.length_squared()<.0001:return false
		var pole:Vector3=(knee.origin-hip.origin).slide(axis.normalized())
		if pole.length_squared()<.00000001:return false
		var toe:=sk.find_bone(lead+"fetlock."+suffix)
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
	_weights=[0.0,0.0,0.0,0.0]

func physics_sample(body:CharacterBody3D,dt:float,permit:bool)->void:
	if not permit or not body.is_on_floor() or _legs.size()!=4 or _samples.size()!=4 or _leases.size()!=4:
		clear();return
	var sk:=get_skeleton()
	_fresh=Engine.get_physics_frames();_permit=true;_body_height=body.global_position.y
	var scale:=maxf(.01,sk.global_basis.y.length())
	if _query==null:_query=PhysicsRayQueryParameters3D.new()
	_query.exclude=[body.get_rid()];_query.collision_mask=body.collision_mask
	var space:=body.get_world_3d().direct_space_state
	for side in 4:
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

func in_stance(_side:int)->bool:
	# Preserve Carl's actual four-beat gait by sampling the weighted
	# sole height; his front and hind limbs are intentionally offset.
	return is_instance_valid(animator) and animator.current_animation in ["idle","walk","run"]

func _process_modification_with_delta(_dt:float)->void:
	applied=[false,false,false,false]
	if not _permit or _fresh<Engine.get_physics_frames()-1:
		clear();return
	var sk:=get_skeleton()
	var scale:=maxf(.01,sk.global_basis.y.length())
	var local_up:=sk.global_basis.inverse()*Vector3.UP*scale
	for side in 4:
		var live:Dictionary=_leases[side].read()
		if live.is_empty() or live.normal.y<.87:continue
		var plane:Plane=live.plane
		var gap:=INF;var height:=INF
		for i in _samples[side].size():
			var p:=sk.to_global(skin_point(sk,side,i))
			gap=minf(gap,plane.distance_to(p)/plane.normal.y)
			height=minf(height,p.y-_body_height)
		var planted:=in_stance(side) and height<.027*scale
		var wanted:=maxf(.002*scale,height) if planted else .002*scale
		var delta:float=wanted-gap
		if not planted:delta=maxf(0.,delta)
		if absf(delta)<.003*scale:continue
		# Search around the desired vertical adjustment: the visible distal hoof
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
	# Carl's fore carpus and hind hock bends differ by design.
	# Retain deep authored pose; bound only new corrective folding.
	var flex:=maxf(deg_to_rad(88.0 if side<2 else 98.0),a.angle_to(b))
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
