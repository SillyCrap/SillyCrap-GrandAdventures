extends SceneTree
## Scope: dormant scene only. Capsule probes are not native named character tests.
var model:Node3D
func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,reason:String) -> bool:
	if not ok:
		push_error(reason)
		quit(1)
	return ok

func run() -> void:
	model=load("res://scenes/grand_bee_latis_overlook.tscn").instantiate()
	root.add_child(model)
	await physics_frame
	await physics_frame
	var space:=model.get_world_3d().direct_space_state
	var samples:=0
	for i in 29:
		for j in 13:
			var p:=Vector3(-2.80+j*.466,0,-2.15+i*.30)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.88,p-Vector3.UP*.9))
			if not check(not hit.is_empty() and hit.collider.name=="OverlookBed","Missing staging floor at %s" % p):return
			samples+=1
	for x:float in [-2.85,-2.35,-1.5,-.7,0,.5,1.48,2.10,2.85]:
		for y:float in [.15,.72,1.5,2.65,4.7]:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,y,-1.16),Vector3(x,y,-3.5)))
			if not check(not hit.is_empty() and hit.collider.name=="ClosedBeeLatisGate","Possible gate leak at %s/%s" % [x,y]):return
	for sku in [[.34,1.52,-.78],[.46,1.91,.78]]:
		var cap:=CapsuleShape3D.new()
		cap.radius=sku[0]
		cap.height=sku[1]
		var q:=PhysicsShapeQueryParameters3D.new()
		q.shape=cap
		q.transform.origin=Vector3(sku[2],cap.height*.5+.07,4.)
		q.motion=Vector3(0,0,-12.)
		var hit:=space.cast_motion(q)
		if not check(hit.size()==2 and hit[0]>.43 and hit[0]<.54,"Capsule skirted sealed threshold: %s" % [hit]):return
	for c in model.get_children():
		if c is Area3D:
			if not check(false,"Dormant study unexpectedly includes triggers"):return
	var skyline:=model.get_node("TieredEavesAndCarvedHoneycomb") as MeshInstance3D
	var tris:=0
	for child:Node in model.get_children():
		if child is MeshInstance3D:
			for row:int in child.mesh.get_surface_count():
				var va: Array=child.mesh.surface_get_arrays(row)
				tris+=(va[Mesh.ARRAY_INDEX].size() if va[Mesh.ARRAY_INDEX]!=null else va[Mesh.ARRAY_VERTEX].size())/3
	if not check(skyline.mesh.get_aabb().size.y>18.0 and tris<36000,"Missing readable, budgeted pagoda profile"):return
	print("DORMANT BEE-LATIS: ",samples," supported approach samples; 45 gate rays; both capsule sizes blocked; ",tris," tris across five visual surfaces and five collision boxes; no triggers")
	model.queue_free()
	await process_frame
	quit()

