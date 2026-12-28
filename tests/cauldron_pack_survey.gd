extends SceneTree
const D=preload("res://dungeons/cauldron_of_reincarnation.tscn")
var d:Node3D
var failures:=0
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("FAIL "+msg)
	else:print("PASS "+msg)
func floor_clear(local:Vector3)->bool:
	var center:Vector3=d.to_global(local);var space=d.get_world_3d().direct_space_state
	for v:Vector2 in [Vector2.ZERO,Vector2(.44,0),Vector2(-.44,0),Vector2(0,.44),Vector2(0,-.44),Vector2(.311,.311),Vector2(-.311,.311),Vector2(.311,-.311),Vector2(-.311,-.311)]:
		var b:=center+Vector3(v.x,0,v.y)
		var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(b+Vector3.UP*.7,b-Vector3.UP*.65,1))
		if h.is_empty() or absf(h.position.y-center.y)>.12 or h.normal.y<.78:return false
	var cap:=CapsuleShape3D.new();cap.radius=.52;cap.height=1.52
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=cap;q.collision_mask=1;q.transform=Transform3D(Basis.IDENTITY,center+Vector3.UP*.84)
	return space.intersect_shape(q,1).is_empty()
func run()->void:
	d=D.instantiate();root.add_child(d)
	for i in range(10):await physics_frame
	var route_bounds:Array[AABB]=[
		AABB(Vector3(-4,-.2,-2),Vector3(8,8,12)),
		AABB(Vector3(-7,-.2,7),Vector3(14,8,13)),
		AABB(Vector3(-14.0,-.2,9.0),Vector3(28,8,8)),
		AABB(Vector3(-4,-.2,19),Vector3(8,8,11))]
	var bad:=[];var full:=0;var exact_texture:=true;var tri:=0
	for n:Node3D in d._pack_formations:
		if n.get_meta("full_topology"):full+=1
		for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
			var bounds:=m.global_transform*m.get_aabb()
			for zone:AABB in route_bounds:
				if bounds.intersects(zone):bad.append([n.get_meta("original_pack"),bounds]);break
			for i:int in range(m.mesh.get_surface_count()):
				var mat:=m.get_active_material(i) as StandardMaterial3D
				if mat==null or mat.albedo_texture==null or not mat.albedo_texture.resource_path.ends_with("_4k.jpg"):exact_texture=false
				var a:=m.mesh.surface_get_arrays(i)
				tri+=a[Mesh.ARRAY_INDEX].size()/3
	print("PACK FORMATIONS ",d._pack_formations.size()," full=",full," triangles=",tri," bad=",bad)
	check(d._pack_formations.size()==40 and full==1,"40 actual owner rock modules, one exact full hero")
	check(exact_texture,"all native rock formations retain original 4K source atlas")
	check(bad.is_empty(),"all visual pack formation bounds outside route/camera volume")
	var rows=[
		["entry",Rect2(-2.35,2.2,4.7,3.7),[Vector3(-1.65,0,4.2),Vector3(1.65,0,5.2)]],
		["east",Rect2(9.65,11.6,2.35,2.8),[Vector3(11.90,0,11.65),Vector3(11.90,0,14.35)]],
		["west",Rect2(-12.0,11.6,2.35,2.8),[Vector3(-11.90,0,11.65),Vector3(-11.90,0,14.35)]]
	]
	for row:Array in rows:
		for anchor:Vector3 in row[2]:check(floor_clear(anchor),"%s anchor %s actual floor + capsule"%[row[0],anchor])
		var r:Rect2=row[1]
		for dz in [0.,.5,1.]:
			for dx in [0.,.5,1.]:
				var pt:=r.position+r.size*Vector2(dx,dz)
				check(floor_clear(Vector3(pt.x,0,pt.y)),"%s supported combat bounds %s"%[row[0],pt])
	# Actual colliders fingerprint emitted independently of node order.
	var files:Array[String]=[]
	for b:StaticBody3D in d.find_children("*","StaticBody3D",true,false):
		for c:CollisionShape3D in b.find_children("*","CollisionShape3D",true,false):
			var data:=""
			if c.shape is BoxShape3D:data=str(c.shape.size)
			elif c.shape is CylinderShape3D:data=str([c.shape.radius,c.shape.height])
			else:data=c.shape.get_class()
			files.append(str([b.collision_layer,b.collision_mask,c.global_transform,data]))
	files.sort()
	print("COLLIDER_SIGNATURE ",files.size()," ",("\n".join(files)).sha256_text())
	print("CAULDRON PACK NATIVE SURVEY ",checks-failures,"/",checks)
	quit(1 if failures else 0)
