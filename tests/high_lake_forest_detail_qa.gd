extends SceneTree
## Lightweight actual High Mountain field; no Main boot, GPU, or asset import.
func _initialize()->void: run.call_deferred()

func run()->void:
	var h = load("res://scripts/high_mountain.gd").new()
	h.w=int((h.X1-h.X0)/h.STEP)+1
	h.d=int((h.Z1-h.Z0)/h.STEP)+1
	h.heights.resize(h.w*h.d)
	for j in h.d:
		var z:float=h.Z0+j*h.STEP
		if z< -936. or z> -734.: continue
		for i in h.w:
			var x:float=h.X0+i*h.STEP
			if x< -190. or x>188.: continue
			h.heights[j*h.w+i] = h.height_at(x,z)
	root.add_child(h)
	var land = load("res://scripts/high_lake_landform.gd")
	var detail = load("res://scripts/visual/high_lake_forest_detail.gd").new().build(h)
	root.add_child(detail)
	var zones:PackedInt32Array=detail.get_meta("zone_counts")
	var sites:PackedVector4Array=detail.get_meta("understory_sites")
	var roots:PackedVector3Array=detail.get_meta("root_contacts")
	var tri:int=detail.get_meta("procedural_triangles")
	var logs:int=detail.get_meta("deadwood_count")
	var kit:int=detail.get_meta("native_mesh_count")
	var floaters:=0
	var buried:=0
	var wet:=0
	var play:=0
	var rails:=0
	var market:=0
	var reveal:=0
	for foot:Vector3 in roots:
		var p:=Vector2(foot.x,foot.z)
		var grade:float=h.land_face_y(p.x,p.y)
		if foot.y>grade+.002:floaters+=1
		if foot.y<grade-.12:buried+=1
		if grade<land.LAKE_Y+.22:wet+=1
		if land.footway(p).x<3.39:play+=1
		if land.sample(p,land.RAIL.TRACK).x<4.0:rails+=1
		for lane:Array in detail._market_lanes:
			if land.sample(p,lane).x<2.15:market+=1
		if p.distance_to(Vector2(land.HOME.x,land.HOME.z))<20.6:reveal+=1
	var children: Array[Node] =detail.find_children("*","MeshInstance3D",true,false)
	var mesh_triangles:=0
	var bad_meshes:=0
	for node:MeshInstance3D in children:
		if node.mesh==null or not node.mesh.get_aabb().size.is_finite() or node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			bad_meshes+=1
			continue
		for surf in node.mesh.get_surface_count():
			var index_count:int=node.mesh.surface_get_array_index_len(surf)
			mesh_triangles+=(index_count if index_count else node.mesh.surface_get_array_len(surf))/3
	var physical: int =detail.find_children("*","CollisionObject3D",true,false).size()
	var good:=zones.size()==4 and zones[0]>=18 and zones[1]>=20 and zones[2]>=8 and zones[3]>=10 and logs>=4 and kit>=3
	good=good and sites.size()<=130 and roots.size()>=300 and tri<8000 and mesh_triangles<24500 and bad_meshes==0 and physical==0
	good=good and floaters==0 and buried==0 and wet==0 and play==0 and rails==0 and market==0 and reveal==0
	var lake := Node3D.new()
	root.add_child(lake)
	var tree_seats:Array[Transform3D]=[]
	# Simulate existing live canopy centers over formerly valid sites and
	# exercise the extra trunk margin used by the full High Lake build.
	for index in [0,3,17,35,81]:
		var at:Vector4=sites[index]
		tree_seats.append(Transform3D(Basis.IDENTITY,Vector3(at.x,at.y,at.z)))
	lake.set_meta("shore_pine_seats",tree_seats)
	var under_canopy = load("res://scripts/visual/high_lake_forest_detail.gd").new().build(h,lake)
	lake.add_child(under_canopy)
	var overlaps:=0
	for site:Vector4 in under_canopy.get_meta("understory_sites"):
		for tree:Transform3D in tree_seats:
			if Vector2(site.x,site.z).distance_to(Vector2(tree.origin.x,tree.origin.z))<.64:
				overlaps+=1
	good=good and overlaps==0
	print("CANOPY keepout overlap ",overlaps," with ",tree_seats.size()," simulated established pine seats")
	print("WINTER UNDERSTORY zones=",zones," sites=",sites.size()," contact samples=",roots.size()," deadwood=",logs," native patches=",kit," proc tris=",tri," mesh tris=",mesh_triangles," batches=",children.size()," collision=",physical)
	print("CLEARANCE floats=",floaters," buried=",buried," wet=",wet," play=",play," rail=",rails," market=",market," cottage=",reveal," bad mesh=",bad_meshes)
	quit(0 if good else 1)
