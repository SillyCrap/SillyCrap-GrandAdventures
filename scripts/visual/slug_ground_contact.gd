extends SkeletonModifier3D
## Grown Super Slug has two authentic boots and a separate tail.
## Apply only after his original procedural ground pose, leaving shell,
## cape, tail, milk, flex and flight authority alone.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const IDS:=[[118463, 44952, 43167, 43684, 43108, 118125, 117895, 117893, 118467, 43105, 117828, 117825, 117819, 43113, 43103], [125159, 125155, 125945, 125160, 125962, 125944, 126513, 125968, 57827, 57856, 57860, 125150, 57823, 126515, 125141]]
const REST:=[
	[Vector3(-0.234897, 0.000274, 0.085495),Vector3(-0.258605, 0.000342, 0.088465),Vector3(-0.260074, 0.000345, 0.098323),Vector3(-0.230023, 0.000361, 0.09142),Vector3(-0.262827, 0.00037, 0.099165),Vector3(-0.249742, 0.000383, 0.072243),Vector3(-0.267541, 0.000402, 0.097992),Vector3(-0.277553, 0.000407, 0.097224),Vector3(-0.213714, 0.000432, 0.097235),Vector3(-0.25914, 0.000434, 0.114375),Vector3(-0.314648, 0.000448, 0.106999),Vector3(-0.29931, 0.000463, 0.11168),Vector3(-0.28347, 0.000467, 0.103668),Vector3(-0.227912, 0.000468, 0.116865),Vector3(-0.229827, 0.000473, 0.110628)],
	[Vector3(0.086185, 0.000036, 0.175736),Vector3(0.099253, 0.000079, 0.170355),Vector3(0.101537, 0.000183, 0.191792),Vector3(0.071316, 0.000314, 0.18179),Vector3(0.074087, 0.000378, 0.234615),Vector3(0.069282, 0.000391, 0.211378),Vector3(0.153951, 0.000405, 0.215447),Vector3(0.094799, 0.000405, 0.239798),Vector3(0.072378, 0.000405, 0.15798),Vector3(0.061523, 0.000417, 0.131656),Vector3(0.065401, 0.000424, 0.131792),Vector3(0.102827, 0.000429, 0.143875),Vector3(0.070062, 0.00043, 0.132189),Vector3(0.133478, 0.000435, 0.22786),Vector3(0.054941, 0.00044, 0.143885)]]
const TAIL_IDS:=[104095, 104099, 104093, 104097, 11953, 104094, 104092, 104101, 104082, 11958, 104181, 104120, 104098, 104706, 104100]
const TAIL_REST:=[Vector3(0.239915, 0.0, -0.20545),Vector3(0.207088, 0.000234, -0.184548),Vector3(0.220553, 0.00024, -0.196038),Vector3(0.224972, 0.000338, -0.192059),Vector3(0.251881, 0.000758, -0.209653),Vector3(0.245989, 0.000827, -0.212268),Vector3(0.222763, 0.00091, -0.201115),Vector3(0.196009, 0.000953, -0.176807),Vector3(0.152165, 0.000956, -0.149343),Vector3(0.249924, 0.000999, -0.204195),Vector3(0.140845, 0.001048, -0.133938),Vector3(0.171448, 0.001078, -0.165447),Vector3(0.205549, 0.001144, -0.19041),Vector3(0.237168, 0.001202, -0.195545),Vector3(0.195856, 0.001222, -0.18271)]
const REACH:=.055
const MAX_TILT:=.18
const MAX_ROOT_SHIFT:=.07
var visual_root:Node3D
var _base_transform:=Transform3D.IDENTITY
var _root_adjusted:=false
var _flat_steady:=false
var visual_tilt:=0.0
var visual_shift:=0.0
var _tail_samples:Array=[]
var _tail_lease=LEASE.new()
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

func setup(sk:Skeleton3D,_player:AnimationPlayer)->bool:
	if sk.get_bone_count()!=42:return false
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.name=="Runtime" and node.mesh.get_surface_count()==1 and node.mesh.surface_get_array_len(0)==145383:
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
		var toe:=sk.find_bone("toe."+suffix)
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
	# Super Slug's separate trailing sole is part of the original
	# support tripod. Fit its actual weighted surface, not a fake leg.
	var tail_bones:=[sk.find_bone("tailBase"),sk.find_bone("tailMid"),sk.find_bone("tailTip")]
	if tail_bones.any(func(i):return i<0):return false
	for i in TAIL_IDS.size():
		var index:int=TAIL_IDS[i]
		if vs[index].distance_to(TAIL_REST[i])>.00002:return false
		var row:Array=[]
		var total:=0.0;var own:=0.0
		for j in stride:
			var w:=ws[index*stride+j]
			if w<.00001:continue
			var bind:=bs[index*stride+j]
			var bone:=mesh.skin.get_bind_bone(bind)
			if bone<0:bone=sk.find_bone(mesh.skin.get_bind_name(bind))
			if bone<0:return false
			row.append([bone,mesh.skin.get_bind_pose(bind)*vs[index],w])
			total+=w
			if bone in tail_bones:own+=w
		if absf(total-1.)>.002 or own<.8:return false
		_tail_samples.append(row)
	return true

func tail_point(sk:Skeleton3D,i:int)->Vector3:
	var p:=Vector3.ZERO
	for part in _tail_samples[i]:
		p+=(sk.get_bone_global_pose(part[0])*part[1])*part[2]
	return p

func skin_point(sk:Skeleton3D,side:int,i:int)->Vector3:
	var p:=Vector3.ZERO
	for part in _samples[side][i]:
		p+=(sk.get_bone_global_pose(part[0])*part[1])*part[2]
	return p

func begin_tick()->void:
	# The original procedural pose re-establishes its flat/air stance
	# each tick. Never feed our previous visual slope into that pose.
	if _root_adjusted and is_instance_valid(visual_root):
		visual_root.transform=_base_transform
	_root_adjusted=false;_flat_steady=false;visual_tilt=0.;visual_shift=0.
	_fresh=-1;_permit=false

func clear()->void:
	begin_tick()
	_tail_lease.clear()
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

	# The native body has one physical ground contact, but the original
	# sculpt uses two boots and a trailing pad. Follow one continuous
	# actual plane only; no guessed terrain or body movement.
	_sample_tripod(body,sk,space,scale)

func _sample_tripod(body:CharacterBody3D,sk:Skeleton3D,space:PhysicsDirectSpaceState3D,scale:float)->void:
	_tail_lease.clear()
	if not is_instance_valid(visual_root) or _tail_samples.is_empty():return
	var center:=Vector3.ZERO
	for i in _tail_samples.size():center+=sk.to_global(tail_point(sk,i))
	center/=_tail_samples.size();center.y=_body_height
	_query.from=center+Vector3.UP*.23*scale
	_query.to=center-Vector3.UP*.23*scale
	var hit:=space.intersect_ray(_query)
	if not LEASE.grounded_surface(body,hit) or hit.normal.y<.87 or not _tail_lease.capture(hit):return
	if _leases.any(func(c):return not c.matches(hit.collider)):return
	var live:Dictionary=_tail_lease.read()
	var left:Dictionary=_leases[0].read();var right:Dictionary=_leases[1].read()
	if live.is_empty() or left.is_empty() or right.is_empty():return
	var n:Vector3=live.normal
	if n.dot(left.normal)<.99 or n.dot(right.normal)<.99:return
	# A compound collider may have disconnected parallel surfaces.
	# Compare actual hit points against the same plane before tilting.
	var support:Plane=live.plane
	if absf(support.distance_to(left.point))>.005*scale or absf(support.distance_to(right.point))>.005*scale:return
	var angle:=acos(clampf(n.y,-1.,1.))
	if angle<.008:
		# The original flat support already has its own authored tripod.
		# Do not layer unnecessary ground corrections on a continuous
		# level plane. Different-height steps still use individual feet.
		_flat_steady=true
		return
	if angle>.30:return
	var origin:=visual_root.global_transform
	var axis:=Vector3.UP.cross(n).normalized()
	var tilt:=minf(angle,MAX_TILT)
	_base_transform=visual_root.transform
	visual_root.global_transform=Transform3D(Basis(axis,tilt)*origin.basis,origin.origin)
	var low:=INF
	for side in 2:
		var plane:Plane=(left if side==0 else right).plane
		for i in _samples[side].size():
			low=minf(low,plane.distance_to(sk.to_global(skin_point(sk,side,i)))/plane.normal.y)
	var tail_plane:Plane=live.plane
	for i in _tail_samples.size():
		low=minf(low,tail_plane.distance_to(sk.to_global(tail_point(sk,i)))/tail_plane.normal.y)
	if not is_finite(low):
		visual_root.transform=_base_transform;return
	var shift:=clampf(.002*scale-low,-MAX_ROOT_SHIFT*scale,MAX_ROOT_SHIFT*scale)
	visual_root.global_position+=Vector3.UP*shift
	_root_adjusted=true;visual_tilt=tilt;visual_shift=shift

func in_stance(_side:int)->bool:
	# Super Slug's real gait is procedural. Physics eligibility and
	# actual sole lift determine stance; no imaginary AnimationPlayer.
	return true

func _process_modification_with_delta(_dt:float)->void:
	applied=[false,false]
	if not _permit or _fresh<Engine.get_physics_frames()-1:
		clear();return
	if _flat_steady:return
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
	# The broad real boots have a shallow source knee bend;
	# modest correction may never deepen an intentional larger pose.
	var flex:=maxf(deg_to_rad(50.0),a.angle_to(b))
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
