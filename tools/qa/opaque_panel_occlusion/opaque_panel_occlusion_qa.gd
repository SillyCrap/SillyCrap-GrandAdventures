extends SceneTree
## QA-only: geometry candidates, never attach an enabled world occluder.
## Actual Architecture.house and ClosedRoom.shell output, original material and collision.
const INSET := 0.018
const EPS := 0.0005
var checks := 0
var candidate_panels := 0
var native_rays := 0
var aperture_rays := 0
var blocked_by_collider_rays := 0
var confirmed_proxy_hits := 0
var finite_ranges := 0
var min_range := INF

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FAIL ",label)
		quit(1)
		assert(ok,label)
	checks += 1
	print("PASS ",label)

func collision_snapshot(house: Node3D) -> Array:
	var rows: Array = []
	for body: StaticBody3D in house.find_children("*","StaticBody3D",true,false):
		for shape: CollisionShape3D in body.find_children("*","CollisionShape3D",true,false):
			rows.append([body.collision_layer,body.collision_mask,shape.shape,shape.transform,shape.disabled])
	return rows

func authored_shells(house: Node3D, material: Material) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node in house.get_children():
		if node is MeshInstance3D and node.mesh is ArrayMesh and node.get_active_material(0) == material:
			result.append(node)
	return result

func native_box_faces(boxes: Array[AABB]) -> PackedVector3Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segment := BoxMesh.new()
	for part in boxes:
		segment.size = part.size
		st.append_from(segment,0,Transform3D(Basis.IDENTITY,part.get_center()))
	return st.commit().get_faces()

func same_faces(a: PackedVector3Array,b: PackedVector3Array) -> bool:
	if a.size() != b.size(): return false
	for i in a.size():
		if a[i].distance_squared_to(b[i]) > EPS*EPS: return false
	return true

func mesh_hit(vertices: PackedVector3Array, from: Vector3, to: Vector3) -> bool:
	for i in range(0,vertices.size(),3):
		if Geometry3D.segment_intersects_triangle(from,to,vertices[i],vertices[i+1],vertices[i+2]) != null:
			return true
	return false

func proxy_hit(boxes:Array[AABB],from:Vector3,to:Vector3) -> bool:
	for b in boxes:
		if b.intersects_segment(from,to) != null: return true
	return false

# QA-only shared-world fail-closed eligibility prototype.
# A complete, current active camera inventory is mandatory. This intentionally
# disables proxies if even one camera is looking elsewhere; no global runtime use.
func eligible_for_all(owner:MeshInstance3D, original_mesh:Mesh, original_material:Material, cameras:Array[Camera3D], complete_inventory:bool) -> bool:
	if not complete_inventory or cameras.is_empty():
		return false
	if not is_instance_valid(owner) or not owner.is_inside_tree() or not owner.is_visible_in_tree():
		return false
	if owner.mesh==null or owner.mesh!=original_mesh or owner.get_active_material(0)!=original_material or owner.material_overlay!=null or owner.transparency>0.0:
		return false
	if owner.visibility_range_begin!=0.0 or owner.custom_aabb.has_volume() or owner.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return false
	if not owner.global_transform.is_finite() or not is_finite(owner.visibility_range_end) or not is_finite(owner.visibility_range_end_margin):
		return false
	var material:=original_material as ShaderMaterial
	if material==null or material.shader==null or material.next_pass!=null or float(material.get_shader_parameter("displace"))!=0.0:
		return false
	# Inherited HLOD visibility dependencies are not safely inferred.
	var ancestor:Node = owner
	while ancestor is Node3D:
		if not ancestor.visibility_parent.is_empty(): return false
		ancestor=ancestor.get_parent()
	var local_bounds:=owner.mesh.get_aabb()
	var transform:=owner.global_transform
	var global_bounds:=transform*local_bounds
	if not global_bounds.has_volume(): return false
	var world_center:=global_bounds.get_center()
	var corners:PackedVector3Array=[]
	for x in [local_bounds.position.x,local_bounds.end.x]:
		for y in [local_bounds.position.y,local_bounds.end.y]:
			for z in [local_bounds.position.z,local_bounds.end.z]:
				corners.append(transform*Vector3(x,y,z))
	var seen:Dictionary={}
	for camera in cameras:
		if not is_instance_valid(camera) or not camera.is_inside_tree() or camera.get_world_3d()!=owner.get_world_3d():
			return false
		if camera.get_viewport().get_camera_3d()!=camera or not camera.is_current() or camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:
			return false
		var viewport_id:=camera.get_viewport().get_instance_id()
		if seen.has(viewport_id): return false
		seen[viewport_id]=true
		if (camera.cull_mask & owner.layers)==0: return false
		var at:=camera.get_camera_transform().origin
		if not at.is_finite() or global_bounds.grow(0.05).has_point(at): return false
		# Owner must be strictly inside its actual full-alpha range, with
		# extra 5m guard. Finite range measured from transformed AABB center.
		if owner.visibility_range_end>0.0 and at.distance_to(world_center)>=owner.visibility_range_end-maxf(0.0,owner.visibility_range_end_margin)-5.0:
			return false
		for corner in corners:
			if not camera.is_position_in_frustum(corner): return false
	return true

func make_camera(parent:Node,center:Vector3) -> Camera3D:
	var camera:=Camera3D.new()
	parent.add_child(camera)
	camera.global_position=center+Vector3(0,0,18)
	camera.look_at(center,Vector3.UP)
	camera.make_current()
	return camera

func prove_seat_gate(house:Node3D,owner:MeshInstance3D) -> void:
	var original_mesh:=owner.mesh
	var original_material:=owner.get_active_material(0)
	var center:Vector3=(owner.global_transform*owner.mesh.get_aabb()).get_center()
	var root_cam:=make_camera(root,center)
	var vp1:=SubViewport.new()
	var vp2:=SubViewport.new()
	for vp in [vp1,vp2]:
		vp.size=Vector2i(480,320)
		vp.world_3d=owner.get_world_3d()
		root.add_child(vp)
	var p1:=make_camera(vp1,center)
	var p2:=make_camera(vp2,center)
	var cameras:Array[Camera3D]=[root_cam,p1,p2]
	check(eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: real root and both local current SubViewports all in full visible aperture-safe range")
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,false),"gate: incomplete camera inventory fails closed")
	p2.global_position=center+Vector3(0,0,owner.visibility_range_end+30.0)
	p2.look_at(center,Vector3.UP)
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: distant P2 beyond original draw range disables shared occluder")
	p2.global_position=center+Vector3(0,0,owner.visibility_range_end-owner.visibility_range_end_margin-4.0)
	p2.look_at(center,Vector3.UP)
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: near original fade threshold remains disabled")
	p2.global_position=center+Vector3(0,0,owner.visibility_range_end-owner.visibility_range_end_margin-7.0)
	p2.look_at(center,Vector3.UP)
	check(eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: all seats strictly inside source full-alpha range may pass")
	p2.global_position=center+Vector3(0,0,18)
	p2.look_at(center,Vector3.UP)
	var original_mask:=p2.cull_mask
	p2.cull_mask=0
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: P2 camera layer exclusion disables proxy for everyone")
	p2.cull_mask=original_mask
	house.visible=false
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: hidden ancestor rejects")
	house.visible=true
	p2.look_at(p2.global_position+Vector3(0,0,10),Vector3.UP)
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: off-frustum P2 conservatively disables shared occluder")
	p2.look_at(center,Vector3.UP)
	p2.global_position=center
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: camera inside owner bounds disables possible backface/inside-wall false cull")
	p2.global_position=center+Vector3(0,0,18)
	p2.look_at(center,Vector3.UP)
	var leased:=make_camera(vp2,center)
	leased.global_position=center+Vector3(0,0,owner.visibility_range_end+30.0)
	leased.look_at(center,Vector3.UP)
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: stale prior player camera cannot stand in for leased cinematic camera")
	cameras[2]=leased
	check(not eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: real far cinematic camera disables shared proxy")
	leased.global_position=center+Vector3(0,0,18)
	leased.look_at(center,Vector3.UP)
	check(eligible_for_all(owner,original_mesh,original_material,cameras,true),"gate: all actual cameras near again requalify")
	check(not eligible_for_all(owner,BoxMesh.new(),original_material,cameras,true),"gate: source mesh replacement invalidates original geometry proof")
	root_cam.queue_free()
	vp1.queue_free()
	vp2.queue_free()

func prove_house(houses,room,budget_type,w:float,d:float,storeys:int,tiles:String,label:String) -> void:
	var house:Node3D = houses.house(w,d,storeys,tiles,false,false,true,0,false)
	root.add_child(house)
	house.position = Vector3(10+checks*0.2,3,9)
	house.rotation.y = 0.63
	var mats = load("res://scripts/mats.gd")
	var plaster:ShaderMaterial = mats.plaster()
	var shells := authored_shells(house,plaster)
	check(shells.size()==storeys,label+" actual opaque exterior shell count")
	check(house.has_node("RecessedClosedGlass") and house.has_node("SharedClosedInterior"),label+" original glass and furnished rooms present")
	var body_before := collision_snapshot(house)
	check(body_before.size()>0,label+" actual authored physics body retained")
	var collision_boxes: Array[AABB] = []
	for row: Array in body_before:
		if row[2] is BoxShape3D:
			var bsize: Vector3 = row[2].size
			collision_boxes.append(row[3] * AABB(-bsize*0.5,bsize))
	var all_verified := true
	var all_apertures_open := true
	var all_ray_hits_safe := true
	var all_original_opaque := true
	var y := 0.4
	var panel_count := 0
	for floor in storeys:
		var sw := w*(1.0-floor*0.22)
		var sd := d*(1.0-floor*0.22)
		var mid := Vector3(0,y+2.7*0.5,0)
		var size := Vector3(sw-0.2,2.7,sd-0.2)
		var at_y := y+(1.5 if floor==0 else 1.4)
		var at_z := sd*0.5-0.05
		var win := Vector2(1.1 if floor==0 else 1.4,1.0)
		var ends := [-sw/3.0,sw/3.0] if floor==0 else [0.0]
		var holes: Array[Rect2] = []
		for x:float in ends:
			holes.append(room.aperture(Vector3(x,at_y,at_z),win.x,win.y))
		var parts:Array[AABB] = room.shell(mid,size,holes)
		var shell:MeshInstance3D = shells[floor]
		var actual := shell.mesh.get_faces()
		all_verified = all_verified and same_faces(native_box_faces(parts),actual)
		var mat := shell.get_active_material(0) as ShaderMaterial
		all_original_opaque = all_original_opaque and mat == plaster and mat.shader != null and float(mat.get_shader_parameter("displace"))==0.0 and mat.next_pass == null and shell.transparency == 0.0
		all_original_opaque = all_original_opaque and not mat.shader.code.contains("ALPHA =") and not mat.shader.code.contains("discard;") and not mat.shader.code.contains("depth_draw_never")
		var probes:Array[AABB] = []
		for part in parts:
			var inset := part.grow(-INSET)
			if not inset.has_volume(): continue
			all_verified = all_verified and part.encloses(inset)
			# A real BoxOccluder3D resource, never enabled or installed.
			var proxy_resource := BoxOccluder3D.new()
			proxy_resource.size = inset.size
			all_verified = all_verified and proxy_resource.size.is_equal_approx(inset.size)
			probes.append(inset)
			panel_count += 1
		# At each actual glass aperture, sample 25 points at three angles;
		# front-only segments stop inside the room rather than crossing back wall.
		var front := mid.z+size.z*0.5
		for hole in holes:
			for ix in 5:
				for iy in 5:
					var q := hole.position + hole.size * Vector2(0.18+0.16*ix,0.18+0.16*iy)
					for off:float in [-0.035,0.0,0.035]:
						var a := Vector3(q.x+off,q.y,front+0.25)
						var b := Vector3(q.x-off,q.y,front-0.25)
						aperture_rays += 1
						if proxy_hit(collision_boxes,a,b): blocked_by_collider_rays += 1
						all_apertures_open = all_apertures_open and not proxy_hit(probes,a,b) and not mesh_hit(actual,a,b)
		# Sample rays from four exterior faces across all panel coordinates.
		# Candidate intersections must also cross the native original opaque mesh.
		for axis in [0,2]:
			for side:float in [-1.0,1.0]:
				for i in 13:
					for j in 7:
						var p := mid
						p.y += size.y*(float(j)/6.0-0.5)*0.96
						var cross_axis := 2 if axis==0 else 0
						p[cross_axis] += size[cross_axis]*(float(i)/12.0-0.5)*0.96
						var a := p
						a[axis] += side*(size[axis]*0.5+0.3)
						var b := p
						native_rays += 1
						if proxy_hit(probes,a,b):
							confirmed_proxy_hits += 1
							all_ray_hits_safe = all_ray_hits_safe and mesh_hit(actual,a,b)
		y += 3.5
	check(all_verified,label+" native shell triangle arrays exactly match authored solid panel boxes/insets")
	check(all_original_opaque,label+" exact original plaster shader, no displacement/alpha/depth bypass")
	check(all_apertures_open,label+" native window apertures never blocked by inset proxies")
	check(all_ray_hits_safe,label+" candidate crossings from exterior imply native wall mesh hit")
	candidate_panels += panel_count
	# Existing actual WorldBudget visibility assignment, not changed in production.
	var budget = budget_type.new()
	budget.set_ranges(house,false)
	for shell in shells:
		if shell.visibility_range_end > 0.0:
			finite_ranges += 1
			min_range = minf(min_range,shell.visibility_range_end)
	if storeys==1: prove_seat_gate(house,shells[0])
	check(collision_snapshot(house)==body_before,label+" collision geometry/layers untouched")
	check(house.get_node("RecessedClosedGlass").visible and house.get_node("SharedClosedInterior").visible,label+" pane/interior visibility unchanged")
	print("INVENTORY ",label,": ",panel_count," candidate panels, ",shells.size()," native shell meshes, ",budget.ranged," existing range assignments")
	house.queue_free()

func run() -> void:
	# Dynamic loads after autoload readiness, as existing window QA does.
	var houses=load("res://scripts/architecture.gd")
	var room=load("res://scripts/visual/closed_room.gd")
	var budget=load("res://scripts/world_budget.gd")
	prove_house(houses,room,budget,4.3,3.45,1,"green","Alf farm shed proportions")
	prove_house(houses,room,budget,9.15,6.6,3,"grey","Wind Bell three-storey home proportions")
	# A closed-room helper does not describe the special solid variation.
	var solid:Node3D=houses.house(4.6,4.0,1,"green",false,true,false,0,false)
	root.add_child(solid)
	check(not solid.has_node("RecessedClosedGlass") and not solid.has_node("HouseShellWithOpenings"),"Medusa solid style is explicitly a different template; never inferred")
	solid.queue_free()
	check(finite_ranges>0,"actual existing distance ranges prove persistent proxy unsafe without per-view lifetime coupling")
	check(blocked_by_collider_rays==aperture_rays,"negative control: every genuine aperture ray would be falsely blocked by the physics envelope used as occlusion")
	check(confirmed_proxy_hits>0,"positive control: native ray tests actually hit the inset wall proxies")
	await process_frame
	await process_frame
	print("OPAQUE PANEL QA ",checks," PASS; ",candidate_panels," inset geometric candidates, ",aperture_rays," aperture rays, ",native_rays," exterior ray probes (",confirmed_proxy_hits," proxy hits; ",blocked_by_collider_rays," collider false blocks); ",finite_ranges," finite-range native shells; min ",min_range,"m; NO RUNTIME OCCLUDER, GPU OR FPS CLAIM")
	quit(0)
