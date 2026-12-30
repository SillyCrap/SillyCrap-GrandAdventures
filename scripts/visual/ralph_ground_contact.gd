extends SkeletonModifier3D
## Adaptive visual grounding for the two very different webbed paws on
## Ralph's actual native hop rig. Preserve paired takeoff and the rude hand
## gesture; only the leg chains are corrected, retaining authored ankle/toe rotations.
const LEASE:=preload("res://scripts/visual/motion_contact_lease.gd")
const RAW_IDS:=[[665,6207,673,6243,1106,6239,676,477,505,6244],[4071,4068,4763,8345,4070,8501,9215,9216,9277]]
const HIDE_IDS:=[[666,6693,674,6727,1117,6723,677,478,506,6728],[4080,4077,4725,8823,4079,8971,9514,9515,9568]]
const REST_POINTS:=[
	[Vector3(-.172438,.003236,-.092541),Vector3(-.287318,.008223,-.080299),Vector3(-.088839,.004192,-.054448),Vector3(-.122768,.007608,-.134601),Vector3(-.212593,0,-.009615),Vector3(-.279130,.009630,-.112793),Vector3(-.135848,.077119,-.281318),Vector3(-.293235,.012716,-.104713),Vector3(-.229294,.018212,-.163405),Vector3(-.115974,.063977,-.246321)],
	[Vector3(.187696,.069574,.210260),Vector3(.162994,.068294,.209151),Vector3(.376573,.072614,.125530),Vector3(.176131,.000501,-.013223),Vector3(.172435,.069458,.215984),Vector3(.205380,.005749,.024364),Vector3(.332019,.106245,.202884),Vector3(.333286,.118252,.216470),Vector3(.339038,.066769,.132614)]]
const REACH:=.095
var animator:AnimationPlayer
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
	if sk.get_bone_count()!=25:return false
	animator=player
	var mesh:MeshInstance3D
	for node in sk.find_children("*","MeshInstance3D",true,false):
		if node.skin and node.mesh and node.mesh.get_surface_count()==3 and node.mesh.surface_get_array_len(0) in [9489,10372]:
			mesh=node;break
	if not mesh:return false
	var ar:=mesh.mesh.surface_get_arrays(0)
	var vs:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
	var bs:PackedInt32Array=ar[Mesh.ARRAY_BONES]
	var ws:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
	if bs.size()!=vs.size()*8 or ws.size()!=bs.size():return false
	var ids:Array=HIDE_IDS if vs.size()==10372 else RAW_IDS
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
			if vs[index].distance_to(REST_POINTS[side][j])>.00002:return false
			var row:Array=[]
			for k in 8:
				var weight:=ws[index*8+k]
				if weight<.00001:continue
				var bind:=bs[index*8+k]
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

func _in_stance()->bool:
	if not is_instance_valid(animator):return false
	if animator.current_animation=="idle":return true
	if animator.current_animation not in ["walk","run"]:return false
	# Both webbed toes use the exact same support phase in the original
	# frog_dog_gait clip; never magnetically plant the airborne swing.
	var u:=fposmod(animator.current_animation_position/maxf(.01,animator.current_animation_length),1.0)
	return u<(.25 if animator.current_animation=="run" else .29)

func _process_modification_with_delta(_dt:float)->void:
	applied=[false,false]
	if not _permit or _fresh<Engine.get_physics_frames()-1:
		clear();return
	var sk:=get_skeleton()
	var stance:=_in_stance()
	var scale:=maxf(.01,sk.global_basis.y.length())
	var local_up:=sk.global_basis.inverse()*Vector3.UP*scale
	for side in 2:
		var live:Dictionary=_leases[side].read()
		if live.is_empty() or live.normal.y<.87:continue
		var plane:Plane=live.plane
		var gap:=INF
		var height:=INF
		for i in _samples[side].size():
			var p:=sk.to_global(skin_point(sk,side,i))
			gap=minf(gap,plane.distance_to(p)/plane.normal.y)
			height=minf(height,p.y-_body_height)
		# A crossfade may keep an old foot lifted after a new idle clip
		# begins. Do not pull that leg down until it is near its stance.
		var planted:=stance and height<.043*scale
		var correction:=.002*scale-gap
		if not planted:correction=maxf(0.0,correction)
		if absf(correction)<.003*scale:continue
		var offset:Vector3=local_up*clampf(correction/scale,-REACH,REACH)*_weights[side]
		applied[side]=_place(sk,side,offset)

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
	# The original paired hop may fold farther than the corrective cap.
	# Preserve that authored fold, never force a new deeper one.
	var flex:=maxf(deg_to_rad(115.0),a.angle_to(b))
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
