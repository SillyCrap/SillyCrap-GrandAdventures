extends SkeletonModifier3D
## Alf's four actual weighted fetlocks have different anatomical bend
## planes. Adapt ordinary grounded support, preserving the authored
## stride, neck/guitar and every actual hoof axis without moving the torso.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const RAW_IDS:=[[5390, 3903, 2967, 4469, 6102, 3293, 3296, 3290, 3291, 3294, 2966, 5391, 4477, 4467, 2972], [11705, 10303, 10645, 11001, 11452, 9484, 10304, 11453, 9168, 9807, 11000, 11454, 9169, 10647, 10301], [1401, 1114, 587, 1349, 589, 774, 987, 986, 258, 257, 1348, 508, 775, 772, 259], [6959, 4653, 6846, 4654, 6954, 6503, 5768, 4650, 6759, 6957, 6848, 6501, 6956, 4652, 4651]]
const RAW_REST:=[
	[Vector3(-0.048587, 0.000069, 0.105786),Vector3(-0.071822, 0.000333, 0.187456),Vector3(-0.09479, 0.000402, 0.157826),Vector3(-0.048984, 0.000431, 0.179953),Vector3(-0.036346, 0.000562, 0.182105),Vector3(-0.083655, 0.000872, 0.185686),Vector3(-0.028072, 0.001694, 0.137982),Vector3(-0.079512, 0.00191, 0.107169),Vector3(-0.095781, 0.002233, 0.127375),Vector3(-0.060168, 0.002522, 0.152776),Vector3(-0.095694, 0.01353, 0.15156),Vector3(-0.030812, 0.019077, 0.151037),Vector3(-0.05893, 0.026291, 0.146328),Vector3(-0.052155, 0.027519, 0.156089),Vector3(-0.086878, 0.031955, 0.117856)],
	[Vector3(0.109622, 0.0, 0.071327),Vector3(0.097112, 0.000292, 0.119817),Vector3(0.089211, 0.000684, 0.054649),Vector3(0.129427, 0.000745, 0.102569),Vector3(0.123689, 0.001057, 0.118302),Vector3(0.046578, 0.00135, 0.091788),Vector3(0.096825, 0.00153, 0.135999),Vector3(0.089527, 0.001684, 0.099619),Vector3(0.055071, 0.001889, 0.061916),Vector3(0.062793, 0.003309, 0.120613),Vector3(0.108699, 0.01098, 0.06616),Vector3(0.084019, 0.025318, 0.097473),Vector3(0.057443, 0.028615, 0.059177),Vector3(0.078467, 0.029459, 0.053541),Vector3(0.081581, 0.031092, 0.10573)],
	[Vector3(-0.166912, 0.000149, -0.12162),Vector3(-0.182868, 0.000279, -0.133775),Vector3(-0.197519, 0.000365, -0.118257),Vector3(-0.16035, 0.000743, -0.171009),Vector3(-0.191304, 0.000773, -0.151907),Vector3(-0.210707, 0.001016, -0.115963),Vector3(-0.185963, 0.001044, -0.19441),Vector3(-0.217365, 0.00113, -0.188436),Vector3(-0.22833, 0.001592, -0.148046),Vector3(-0.218258, 0.021926, -0.18897),Vector3(-0.18187, 0.024788, -0.195974),Vector3(-0.19622, 0.02811, -0.148033),Vector3(-0.211952, 0.028486, -0.146513),Vector3(-0.185973, 0.02896, -0.153455),Vector3(-0.217455, 0.035676, -0.164333)],
	[Vector3(0.010931, 0.00019, -0.230242),Vector3(-0.044132, 0.000237, -0.199709),Vector3(-0.008834, 0.000243, -0.215214),Vector3(-0.02159, 0.000398, -0.188792),Vector3(-0.017074, 0.000852, -0.266881),Vector3(-0.023726, 0.000866, -0.225321),Vector3(-0.053475, 0.000868, -0.262272),Vector3(-0.061542, 0.001024, -0.220486),Vector3(0.007451, 0.001052, -0.207309),Vector3(0.002138, 0.001539, -0.25253),Vector3(-0.025723, 0.023525, -0.226259),Vector3(-0.029363, 0.023842, -0.218026),Vector3(-0.025786, 0.024986, -0.269933),Vector3(-0.044984, 0.026198, -0.214115),Vector3(-0.060038, 0.029143, -0.235821)]]
const HIDE_IDS:=[[5327, 3854, 2915, 4415, 6022, 3247, 3250, 3244, 3245, 3248, 2914, 5328, 4423, 4413, 2920], [11555, 10158, 10495, 10854, 11302, 9357, 10159, 11303, 9045, 9675, 10853, 11304, 9046, 10497, 10156], [1381, 1099, 576, 1332, 578, 766, 976, 975, 254, 253, 1331, 501, 767, 764, 255], [6880, 4599, 6767, 4600, 6875, 6417, 5693, 4596, 6680, 6878, 6769, 6415, 6877, 4598, 4597]]
const HIDE_REST:=[
	[Vector3(-0.048587, 0.000069, 0.105786),Vector3(-0.071822, 0.000333, 0.187456),Vector3(-0.09479, 0.000402, 0.157826),Vector3(-0.048984, 0.000431, 0.179953),Vector3(-0.036346, 0.000562, 0.182105),Vector3(-0.083655, 0.000872, 0.185686),Vector3(-0.028072, 0.001694, 0.137982),Vector3(-0.079512, 0.00191, 0.107169),Vector3(-0.095781, 0.002233, 0.127375),Vector3(-0.060168, 0.002522, 0.152776),Vector3(-0.095694, 0.01353, 0.15156),Vector3(-0.030812, 0.019077, 0.151037),Vector3(-0.05893, 0.026291, 0.146328),Vector3(-0.052155, 0.027519, 0.156089),Vector3(-0.086878, 0.031955, 0.117856)],
	[Vector3(0.109622, 0.0, 0.071327),Vector3(0.097112, 0.000292, 0.119817),Vector3(0.089211, 0.000684, 0.054649),Vector3(0.129427, 0.000745, 0.102569),Vector3(0.123689, 0.001057, 0.118302),Vector3(0.046578, 0.00135, 0.091788),Vector3(0.096825, 0.00153, 0.135999),Vector3(0.089527, 0.001684, 0.099619),Vector3(0.055071, 0.001889, 0.061916),Vector3(0.062793, 0.003309, 0.120613),Vector3(0.108699, 0.01098, 0.06616),Vector3(0.084019, 0.025318, 0.097473),Vector3(0.057443, 0.028615, 0.059177),Vector3(0.078467, 0.029459, 0.053541),Vector3(0.081581, 0.031092, 0.10573)],
	[Vector3(-0.166912, 0.000149, -0.12162),Vector3(-0.182868, 0.000279, -0.133775),Vector3(-0.197519, 0.000365, -0.118257),Vector3(-0.16035, 0.000743, -0.171009),Vector3(-0.191304, 0.000773, -0.151907),Vector3(-0.210707, 0.001016, -0.115963),Vector3(-0.185963, 0.001044, -0.19441),Vector3(-0.217365, 0.00113, -0.188436),Vector3(-0.22833, 0.001592, -0.148046),Vector3(-0.218258, 0.021926, -0.18897),Vector3(-0.18187, 0.024788, -0.195974),Vector3(-0.19622, 0.02811, -0.148033),Vector3(-0.211952, 0.028486, -0.146513),Vector3(-0.185973, 0.02896, -0.153455),Vector3(-0.217455, 0.035676, -0.164333)],
	[Vector3(0.010931, 0.00019, -0.230242),Vector3(-0.044132, 0.000237, -0.199709),Vector3(-0.008834, 0.000243, -0.215214),Vector3(-0.02159, 0.000398, -0.188792),Vector3(-0.017074, 0.000852, -0.266881),Vector3(-0.023726, 0.000866, -0.225321),Vector3(-0.053475, 0.000868, -0.262272),Vector3(-0.061542, 0.001024, -0.220486),Vector3(0.007451, 0.001052, -0.207309),Vector3(0.002138, 0.001539, -0.25253),Vector3(-0.025723, 0.023525, -0.226259),Vector3(-0.029363, 0.023842, -0.218026),Vector3(-0.025786, 0.024986, -0.269933),Vector3(-0.044984, 0.026198, -0.214115),Vector3(-0.060038, 0.029143, -0.235821)]]
const REACH:=.075
var animator:AnimationPlayer
var _legs:Array[Vector3i]=[]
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
	if sk.get_bone_count()!=22:return false
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==1 and node.mesh.surface_get_array_len(0) in [13279,13126]:
			mesh=node;break
	if not mesh:return false
	var ar:=mesh.mesh.surface_get_arrays(0)
	var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var bs:PackedInt32Array=ar[Mesh.ARRAY_BONES]
	var ws:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var stride:=bs.size()/vs.size()
	if stride not in [4,8] or bs.size()!=vs.size()*stride or ws.size()!=bs.size():return false
	var ids:Array=HIDE_IDS if vs.size()==13126 else RAW_IDS
	var expected:Array=HIDE_REST if vs.size()==13126 else RAW_REST
	for side in 4:
		var suffix:String=["L","R"][side%2]
		var lead:String="front" if side<2 else "back"
		var leg:=Vector3i(sk.find_bone(lead+"upper."+suffix),sk.find_bone(lead+"lower."+suffix),sk.find_bone(lead+"fetlock."+suffix))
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
				if bone in [leg.x,leg.y,leg.z]:own+=weight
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
	# No invented biped phase: his authentic four-leg gait has
	# asymmetric support. Test actual weighted sole height against
	# the actor's ground instead of assigning all four a fixed phase.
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
		var planted:=in_stance(side) and height<.026*scale
		var wanted:=maxf(.002*scale,height) if planted else .002*scale
		var delta:float=wanted-gap
		if not planted:delta=maxf(0.,delta)
		if absf(delta)<.003*scale:continue
		# Search around the desired vertical adjustment: the visible hoof
		# does not occupy the foot joint. Each candidate retains the
		# original lower-leg length, and is scored on actual skin points.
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
		applied[side]=true

func _predict_gap(sk:Skeleton3D,side:int,pose:Array,plane:Plane)->float:
	var leg:=_legs[side]
	var g:=INF
	for row in _samples[side]:
		var p:=Vector3.ZERO
		for part in row:
			var bone:int=part[0]
			var t:Transform3D=pose[0] if bone==leg.x else (pose[1] if bone==leg.y else (pose[2] if bone==leg.z else sk.get_bone_global_pose(bone)))
			p+=(t*part[1])*part[2]
		g=minf(g,plane.distance_to(sk.to_global(p))/plane.normal.y)
	return g

func _candidate(sk:Skeleton3D,side:int,offset:Vector3)->Array:
	var leg:=_legs[side]
	var hip:=sk.get_bone_global_pose(leg.x)
	var knee:=sk.get_bone_global_pose(leg.y)
	var foot:=sk.get_bone_global_pose(leg.z)
	var a:=knee.origin-hip.origin;var b:=foot.origin-knee.origin
	var span:=a+b+offset
	if span.length_squared()<.0001 or minf(a.length(),b.length())<.01:return []
	var axis:=span.normalized()
	var pole:=a.slide((a+b).normalized()).slide(axis)
	if pole.length_squared()<.00000001:
		pole=(hip.basis*_poles[side]).slide(axis)
		if pole.length_squared()<.00000001:return []
	var al:=a.length();var bl:=b.length()
	# Fore carpus and hind hock use their own measured source
	# bend plane; never introduce an opposing bend or deeper fold.
	var flex:=maxf(deg_to_rad(65.0 if side<2 else 75.0),a.angle_to(b))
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
	return [hip,knee,foot]
