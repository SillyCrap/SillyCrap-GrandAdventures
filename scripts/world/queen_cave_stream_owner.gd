extends Node3D
## Optional exact Queen cave rock owner. The original down corridor and all
## live court/yard/quest/water/actors stay resident. One trusted immutable
## author payload holds the original ordered analytic faces (not a shape).
## Resident crossing faces and the authored far hall proxy remain until
## the real host's swept XYZ/explicit destination gate admits the deep hall.
const AT:="res://assets/models/hive/"
const FINE=preload("res://scripts/visual/how_fine.gd")
const PASSAGE=preload("res://scripts/bee_cave_passage.gd")
const WORLD_BUDGET=preload("res://scripts/world_budget.gd")
const GROUP:=&"cave_stream_owner"
const SCHEMA:=1
const CUT_Z:=-5.0
const SOURCES:=["solid.res","rock_hall.res","rock_light_hall.res","rock_down.res","spots.res"]
const MOBILE_SOURCES:=["solid.res","rock_light_hall.res","rock_light_down.res","spots.res"]
var _mobile_profile:=false
enum State {COLD,QUEUED,PUBLISHING,READY,FAILED}
var state:=State.COLD
var cave:Node3D
var body:StaticBody3D
var _skin:Material
var _full_faces:=PackedVector3Array()
var _resident:=PackedVector3Array()
var _deep:=PackedVector3Array()
var _proof:Dictionary={}
var _proxy:Array[MeshInstance3D]=[]
var _owned_near:Array[MeshInstance3D]=[]
var _room:=AABB()
var _guards:Array[AABB]=[]
var _approach:Array[AABB]=[]
var _deep_shape:CollisionShape3D
var _error:=""
var _near_loads:=0
static func face_sha(faces:PackedVector3Array)->String:
	var hash=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(var_to_bytes(faces));return hash.finish().hex_encode()
static func partition(faces:PackedVector3Array)->Dictionary:
	var resident:=PackedVector3Array();var deep:=PackedVector3Array()
	if faces.size()%3!=0:return {}
	for i in range(0,faces.size(),3):
		var a=faces[i];var b=faces[i+1];var c=faces[i+2]
		if not a.is_finite() or not b.is_finite() or not c.is_finite():return {}
		# Entire triangles stay intact; any triangle crossing the cut remains resident.
		if maxf(a.z,maxf(b.z,c.z))<CUT_Z:deep.append_array(PackedVector3Array([a,b,c]))
		else:resident.append_array(PackedVector3Array([a,b,c]))
	return {"resident":resident,"deep":deep}
static func bounds(faces:PackedVector3Array)->AABB:
	if faces.is_empty():return AABB()
	var out=AABB(faces[0],Vector3.ZERO)
	for v in faces:out=out.expand(v)
	return out
func prepare(owner:Node3D,artifact:Resource,host_verified:bool,skin:Material)->bool:
	if not host_verified or artifact==null or not is_instance_valid(owner):return false
	_mobile_profile=FINE.lite
	if _mobile_profile and (not FINE.plain_materials() or not artifact.has_meta("queen_cave_mobile_stream")):return false
	if owner.transform!=Transform3D(Basis.IDENTITY,PASSAGE.CHAMBER):return false
	var p=artifact.get_meta("queen_cave_mobile_stream" if _mobile_profile else "queen_cave_stream",{})
	if not p is Dictionary or not p.has_all(["schema","cut_z","sources","faces","faces_sha","resident_triangles","deep_triangles","backface","hall_bounds","hall_triangles","hall_blocks","proxy_triangles","proxy_blocks"]):return false
	if p.schema!=SCHEMA or p.cut_z!=CUT_Z or not p.sources is Dictionary or not p.faces is PackedVector3Array or not p.hall_bounds is AABB or not p.backface is bool:return false
	for source in (MOBILE_SOURCES if _mobile_profile else SOURCES):
		if not p.sources.has(source) or FileAccess.get_sha256(AT+source)!=p.sources[source]:return false
	if p.faces.is_empty() or p.faces_sha!=face_sha(p.faces):return false
	var split=partition(p.faces)
	if split.is_empty() or split.resident.size()/3!=p.resident_triangles or split.deep.size()/3!=p.deep_triangles or split.resident.is_empty() or split.deep.is_empty():return false
	# Far proxy is the actual existing authored light hall, never generated substitute.
	var proxy=load(AT+"rock_light_hall.res")
	if not _blocks_match(proxy,p.proxy_blocks,p.proxy_triangles):return false
	if _mobile_profile:
		if p.hall_blocks!=p.proxy_blocks or p.hall_triangles!=p.proxy_triangles:return false
		var exact_bounds=AABB();var first=true
		for mesh in proxy.get_meta("blocks"):
			exact_bounds=mesh.get_aabb() if first else exact_bounds.merge(mesh.get_aabb());first=false
		if exact_bounds!=p.hall_bounds:return false
	cave=owner;_skin=skin;_proof=p;_full_faces=p.faces;_resident=split.resident;_deep=split.deep
	name="QueenCaveRockStream";add_to_group(GROUP)
	var at=owner.position
	_room=AABB(p.hall_bounds.position+at,p.hall_bounds.size).merge(AABB(bounds(_deep).position+at,bounds(_deep).size))
	_guards.append(_room.grow(1.5))
	_approach.append(_room.grow(12.0))
	var route=PASSAGE.ROUTE
	for i in route.size()-1:
		var segment=AABB(route[i],Vector3.ZERO).expand(route[i+1])
		_approach.append(AABB(segment.position-Vector3(13,8,13),segment.size+Vector3(26,16,26)))
		# Wake well before the first view into the hall / actual missing deep floor.
		if i>=1:_guards.append(AABB(segment.position-Vector3(6,4,6),segment.size+Vector3(12,12,12)))
	body=StaticBody3D.new();body.name="CaveFloor";body.add_to_group("land")
	var resident_node=CollisionShape3D.new();resident_node.name="ResidentEntranceAndCrossing";resident_node.shape=_shape(_resident,p.backface);body.add_child(resident_node)
	cave.add_child(body)
	for block in proxy.get_meta("blocks"):
		var node=_mesh(block,"Rock" if _mobile_profile else "RockProxy");cave.hall.add_child(node,true);_proxy.append(node)
	return true
static func _shape(faces:PackedVector3Array,backface:bool)->ConcavePolygonShape3D:
	var shape=ConcavePolygonShape3D.new();shape.backface_collision=backface;shape.set_faces(faces);return shape
static func _triangles(mesh:Mesh)->int:
	var count:=0
	for i in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:return -1
		if mesh is ArrayMesh:count+=(mesh.surface_get_array_index_len(i) if mesh.surface_get_array_index_len(i)>0 else mesh.surface_get_array_len(i))/3
		else:return -1
	return count
static func _blocks_match(resource:Resource,blocks:int,triangles:int)->bool:
	if resource==null:return false
	var rows=resource.get_meta("blocks",[])
	if not rows is Array or rows.size()!=blocks:return false
	var total:=0
	for mesh in rows:
		if not mesh is ArrayMesh:return false
		var n=_triangles(mesh)
		if n<=0:return false
		total+=n
	return total==triangles
func _mesh(mesh:Mesh,label:String)->MeshInstance3D:
	var node=MeshInstance3D.new();node.name=label;node.mesh=mesh;node.material_override=_skin
	node.layers=2|(1<<13)
	return node
func analytic_faces()->PackedVector3Array:return _full_faces
func _transform_exact()->bool:
	return is_instance_valid(cave) and cave.is_inside_tree() and cave.global_transform==Transform3D(Basis.IDENTITY,PASSAGE.CHAMBER)
func _ready()->void:
	if not _transform_exact():_fail("owner world transform differs from authored cave")
func _touches(box:AABB,volumes:Array[AABB])->bool:
	for volume in volumes:
		if volume.intersects(box) or volume.has_point(box.position) or volume.has_point(box.end):return true
	return false
## Host calls this with actual moving sweep, before solver. Far stacked
## XZ-only overlap must not request this independent cave elevation.
func gate_swept_bounds(_seat:int,world_bounds:AABB,host_verified:bool,_npc:Node3D=null)->bool:
	if not _transform_exact():return false
	if not _touches(world_bounds,_approach):return true
	if state==State.READY:return true
	if host_verified:_queue()
	return not _touches(world_bounds,_guards)
## Explicit checkpoints, transit/teleport or return destinations request
## native data before moving a seat; the host must honor false.
func request_point(at:Vector3,host_verified:bool)->bool:
	if not _transform_exact():return false
	var box=AABB(at-Vector3.ONE*0.05,Vector3.ONE*0.1)
	if not _touches(box,_approach) or state==State.READY:return true
	if host_verified:_queue()
	return false
func _queue():
	if state!=State.COLD or not is_inside_tree():return
	state=State.QUEUED
	_admit.call_deferred()
func _fail(reason:String):
	_error=reason;state=State.FAILED
func _admit():
	if state!=State.QUEUED or not is_instance_valid(cave) or not is_inside_tree():return
	if not _transform_exact() or FINE.lite!=_mobile_profile or (_mobile_profile and not FINE.plain_materials()):_fail("profile/source changed");return
	var source:="rock_light_hall.res" if _mobile_profile else "rock_hall.res"
	if FileAccess.get_sha256(AT+source)!=_proof.sources[source]:_fail("profile/source changed");return
	var native:Resource=null
	if not _mobile_profile:
		native=load(AT+source);_near_loads+=1
		if not _blocks_match(native,_proof.hall_blocks,_proof.hall_triangles):_fail("exact native hall resource unavailable");return
	else:
		# Mobile's authored light hall is already its actual render mesh; do not
		# replace it with desktop geometry, reconstruct it or decode another copy.
		if _proxy.size()!=_proof.hall_blocks:_fail("original light hall absent");return
	var measured=AABB();var first=true
	var meshes:Array=[]
	if _mobile_profile:
		for node in _proxy:
			if not is_instance_valid(node) or node.get_parent()!=cave.hall:_fail("mobile hall owner changed");return
			meshes.append(node.mesh)
	else:meshes=native.get_meta("blocks")
	for mesh in meshes:
		measured=mesh.get_aabb() if first else measured.merge(mesh.get_aabb());first=false
	if measured!=_proof.hall_bounds:_fail("exact native hall bounds mismatch");return
	var deep=_shape(_deep,_proof.backface)
	if deep.get_faces()!=_deep:_fail("native collision face mismatch");return
	state=State.PUBLISHING
	# All native data validated before publishing at once on main thread.
	_deep_shape=CollisionShape3D.new();_deep_shape.name="ExactDeepHall";_deep_shape.shape=deep;body.add_child(_deep_shape)
	if _mobile_profile:
		# Preserve exact already-visible light meshes, material/layers/ranges,
		# no high resource decode and no visibility pop at collision admission.
		_owned_near.assign(_proxy)
	else:
		for block in native.get_meta("blocks"):
			var node=_mesh(block,"Rock");cave.hall.add_child(node,true);_owned_near.append(node)
			if "--no-budget" not in OS.get_cmdline_user_args():WORLD_BUDGET.new().set_ranges(node,false)
		for proxy in _proxy:
			proxy.get_parent().remove_child(proxy);proxy.free()
	_proxy.clear()
	# No actor can traverse a missing shape until native physics registration.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_instance_valid(body) or not body.is_inside_tree() or not is_instance_valid(_deep_shape) or _deep_shape.shape.get_faces()!=_deep or PhysicsServer3D.body_get_shape_count(body.get_rid())!=2 or PhysicsServer3D.body_get_shape(body.get_rid(),1)!=deep.get_rid():
		_fail("native publication interrupted");return
	state=State.READY
func status()->Dictionary:
	return {"state":state,"resident_triangles":_resident.size()/3,"deep_triangles":_deep.size()/3,"near_blocks":_owned_near.size(),"near_resource_loads":_near_loads,"proxy_blocks":_proxy.size(),"physical_shape_count":0 if not is_instance_valid(body) else body.get_child_count(),"error":_error}
