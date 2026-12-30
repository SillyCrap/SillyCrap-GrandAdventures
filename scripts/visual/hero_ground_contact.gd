extends SkeletonModifier3D
## Stiffles and Larry retain their authored four-hoof stride and special
## attacks/flight. Independent exact per-hero sole calibration with no
## torso motion or changes to animation clips, root physics or hands.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const STIFFLES_IDS:=[[6359, 6280, 6404, 4181, 9816, 4905, 4989, 4223, 9817, 4493, 4465, 4464, 9818, 4178, 10126], [5480, 7131, 5373, 8203, 7490, 1910, 1881, 1890, 7139, 820, 11676, 819, 792, 1258, 1891], [4664, 5133, 4657, 4658, 10098, 10474, 18302, 5132, 10212, 5126, 5154, 10100, 5062, 10294, 4656], [5316, 5404, 6561, 5504, 489, 6825, 295, 297, 5195, 331, 252, 6560, 294, 6820, 6563]]
const STIFFLES_REST:=[
	[Vector3(0.092852, -0.525357, 0.126042),Vector3(0.087481, -0.525313, 0.122683),Vector3(0.128337, -0.5252, 0.103252),Vector3(0.107268, -0.525197, 0.146732),Vector3(0.052945, -0.525164, 0.12333),Vector3(0.114831, -0.525069, 0.06478),Vector3(0.115187, -0.525069, 0.144748),Vector3(0.060242, -0.525066, 0.140096),Vector3(0.080696, -0.525019, 0.058412),Vector3(0.058621, -0.524932, 0.06431),Vector3(0.073918, -0.524572, 0.149442),Vector3(0.088411, -0.52433, 0.123122),Vector3(0.097211, -0.52424, 0.139318),Vector3(0.124063, -0.52403, 0.0773),Vector3(0.082218, -0.523913, 0.144358)],
	[Vector3(-0.088067, -0.525289, 0.120391),Vector3(-0.122238, -0.52517, 0.073757),Vector3(-0.124625, -0.5251, 0.128078),Vector3(-0.054305, -0.525049, 0.073754),Vector3(-0.091053, -0.525037, 0.123263),Vector3(-0.061865, -0.524984, 0.062167),Vector3(-0.075532, -0.524843, 0.14882),Vector3(-0.056773, -0.524734, 0.134716),Vector3(-0.050113, -0.524608, 0.112738),Vector3(-0.088861, -0.524294, 0.122119),Vector3(-0.113198, -0.524252, 0.146159),Vector3(-0.117502, -0.524247, 0.142342),Vector3(-0.126109, -0.524163, 0.08532),Vector3(-0.107873, -0.524072, 0.147411),Vector3(-0.067593, -0.524037, 0.147731)],
	[Vector3(0.126595, -0.525348, -0.345872),Vector3(0.135675, -0.525245, -0.330041),Vector3(0.123427, -0.525215, -0.348983),Vector3(0.080802, -0.525171, -0.39923),Vector3(0.081852, -0.525141, -0.355587),Vector3(0.158719, -0.525097, -0.377411),Vector3(0.152577, -0.525089, -0.328679),Vector3(0.158131, -0.525079, -0.338467),Vector3(0.085723, -0.525061, -0.405393),Vector3(0.153619, -0.524982, -0.396387),Vector3(0.141085, -0.524972, -0.415963),Vector3(0.089861, -0.52495, -0.33579),Vector3(0.123434, -0.524388, -0.346994),Vector3(0.11931, -0.524314, -0.327385),Vector3(0.098737, -0.524222, -0.324735)],
	[Vector3(-0.133822, -0.525348, -0.33295),Vector3(-0.121537, -0.525315, -0.338361),Vector3(-0.122886, -0.525251, -0.349015),Vector3(-0.080296, -0.525131, -0.363809),Vector3(-0.113378, -0.525043, -0.321835),Vector3(-0.125153, -0.524907, -0.348401),Vector3(-0.081606, -0.524892, -0.400673),Vector3(-0.106441, -0.524443, -0.320242),Vector3(-0.161815, -0.5244, -0.359682),Vector3(-0.123803, -0.524372, -0.348051),Vector3(-0.14755, -0.524371, -0.411418),Vector3(-0.132755, -0.52437, -0.418003),Vector3(-0.159745, -0.524251, -0.340881),Vector3(-0.131201, -0.52423, -0.335842),Vector3(-0.118626, -0.524204, -0.326102)]]
const LARRY_IDS:=[[13633, 27081, 11609, 28203, 28430, 10769, 27666, 28435, 12476, 12478, 12474, 11399, 11614, 28425, 12477], [3011, 19607, 4688, 3007, 5455, 2318, 4429, 4477, 3728, 3013, 19169, 4476, 2305, 3724, 2317], [28421, 10952, 27632, 27631, 11822, 28419, 28099, 28104, 13428, 11625, 28486, 14423, 28481, 27633, 27629], [3535, 1551, 3539, 16908, 18874, 3537, 19392, 1859, 5160, 1548, 19570, 1450, 16755, 16903, 1545]]
const LARRY_REST:=[
	[Vector3(0.126449, -0.725133, 0.181083),Vector3(0.097073, -0.725114, 0.273482),Vector3(0.098855, -0.725106, 0.195816),Vector3(0.134252, -0.725067, 0.271359),Vector3(0.151973, -0.724997, 0.196668),Vector3(0.11229, -0.724907, 0.301968),Vector3(0.093712, -0.724799, 0.233325),Vector3(0.165418, -0.724742, 0.225927),Vector3(0.149282, -0.724721, 0.285268),Vector3(0.173668, -0.724698, 0.291066),Vector3(0.145687, -0.724547, 0.278453),Vector3(0.125675, -0.724439, 0.305574),Vector3(0.178145, -0.724252, 0.278729),Vector3(0.135197, -0.724073, 0.299627),Vector3(0.153982, -0.723789, 0.289698)],
	[Vector3(-0.146786, -0.725398, 0.190253),Vector3(-0.108323, -0.725233, 0.186275),Vector3(-0.095217, -0.725127, 0.235147),Vector3(-0.173696, -0.725088, 0.242405),Vector3(-0.094814, -0.725043, 0.205173),Vector3(-0.14365, -0.724938, 0.273475),Vector3(-0.12935, -0.724899, 0.247588),Vector3(-0.131505, -0.72483, 0.300099),Vector3(-0.134763, -0.724591, 0.24678),Vector3(-0.093039, -0.724538, 0.263954),Vector3(-0.136232, -0.724494, 0.276846),Vector3(-0.120827, -0.724397, 0.306231),Vector3(-0.165113, -0.724321, 0.294711),Vector3(-0.153965, -0.724152, 0.290547),Vector3(-0.174366, -0.723961, 0.291139)],
	[Vector3(0.160456, -0.725074, -0.22224),Vector3(0.133257, -0.725044, -0.334146),Vector3(0.094961, -0.724967, -0.289099),Vector3(0.104528, -0.724947, -0.240263),Vector3(0.139821, -0.724943, -0.233918),Vector3(0.143425, -0.724887, -0.265558),Vector3(0.139317, -0.724685, -0.264867),Vector3(0.148481, -0.724653, -0.244963),Vector3(0.183411, -0.724445, -0.23118),Vector3(0.12422, -0.724202, -0.210675),Vector3(0.184017, -0.723818, -0.269091),Vector3(0.168746, -0.723785, -0.216815),Vector3(0.177705, -0.723112, -0.295793),Vector3(0.117852, -0.723014, -0.332317),Vector3(0.091824, -0.720809, -0.289687)],
	[Vector3(-0.154587, -0.725068, -0.230844),Vector3(-0.125799, -0.724971, -0.210862),Vector3(-0.139542, -0.724954, -0.263419),Vector3(-0.109507, -0.724894, -0.226714),Vector3(-0.139503, -0.724877, -0.226761),Vector3(-0.143996, -0.724762, -0.264752),Vector3(-0.11012, -0.724658, -0.323335),Vector3(-0.167364, -0.724653, -0.216232),Vector3(-0.094071, -0.724501, -0.288052),Vector3(-0.128804, -0.724391, -0.33507),Vector3(-0.101343, -0.724377, -0.281802),Vector3(-0.179307, -0.724336, -0.220694),Vector3(-0.176696, -0.724324, -0.287992),Vector3(-0.185836, -0.723638, -0.263369),Vector3(-0.17973, -0.722073, -0.294002)]]
const REACH:=.085
var species:="stiffles"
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
	if sk.get_bone_count() not in [31,32]:return false
	species="stiffles" if sk.get_bone_count()==31 else "larry"
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.surface_get_array_len(0)==(18323 if species=="stiffles" else 29182):
			mesh=node;break
	if not mesh:return false
	var ar:=mesh.mesh.surface_get_arrays(0)
	var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var bs:PackedInt32Array=ar[Mesh.ARRAY_BONES]
	var ws:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var stride:=bs.size()/vs.size()
	if stride not in [4,8] or bs.size()!=vs.size()*stride or ws.size()!=bs.size():return false
	var ids:Array=STIFFLES_IDS if species=="stiffles" else LARRY_IDS
	var expected:Array=STIFFLES_REST if species=="stiffles" else LARRY_REST
	for side in 4:
		var lead:String=["FL","FR","BL","BR"][side]
		var leg:=Vector3i(sk.find_bone(lead+"_upper"),sk.find_bone(lead+"_lower"),sk.find_bone(lead+"_hoof"))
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
	var flex:=maxf(deg_to_rad((95.0 if side<2 else 105.0) if species=="stiffles" else (105.0 if side<2 else 100.0)),a.angle_to(b))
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
