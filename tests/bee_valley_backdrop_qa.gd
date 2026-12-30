extends SceneTree
const AREA:=AABB(Vector3(-190.,-51.,-174.),Vector3(20.,29.,43.))
func middle(z:float)->float:
	var line:PackedVector3Array=load("res://scripts/bee_cave_passage.gd").centerline()
	for i in line.size()-1:
		if z>line[i+1].z:return lerpf(line[i].x,line[i+1].x,clampf((z-line[i].z)/(line[i+1].z-line[i].z),0.,1.))
	return line[-1].x

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0)
	var p = game.player(1)
	var pet:CharacterBody3D=p.pet
	var cam:Camera3D=p.cam.cam
	var ri=load("res://scripts/bee_cave_passage.gd")
	var backdrop: MeshInstance3D = game.level.get_node_or_null("ValleyBackdropFloor")
	if not backdrop or backdrop.get_child_count()!=0 or backdrop.mesh.get_faces().size()%6!=0 or backdrop.mesh.get_faces().size()>72:
		push_error("Missing scenery-only valley backdrop of a few flat panels")
		quit(2)
		return
	var edge_faces := backdrop.mesh.get_faces()
	for from: Vector3 in [Vector3(-240.,-33.,-152.),Vector3(-330.,-33.,-60.),Vector3(-430.,-33.,200.)]:      # (only out west: everywhere else there's ground)
		var retained := false
		var start: Vector3 = backdrop.to_local(from)
		var end: Vector3 = backdrop.to_local(from + Vector3.DOWN*9.)
		for j in range(0,edge_faces.size(),3):
			if Geometry3D.segment_intersects_triangle(start,end,edge_faces[j],edge_faces[j+1],edge_faces[j+2])!=null:
				retained = true
				break
		if not retained:
			push_error("Removed nearby backdrop outside the cave clearance")
			quit(3)
			return
	var candidates:Array=[]
	for m:MeshInstance3D in game.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree() or m.mesh==null or (m.layers&cam.cull_mask)==0:
			continue
		if not AREA.intersects(m.global_transform*m.get_aabb()):
			continue
		var geom:PackedVector3Array=m.mesh.get_faces()
		if geom.is_empty(): continue
		var mat:Material=m.material_override
		if not mat and m.mesh.get_surface_count()>0: mat=m.get_active_material(0)
		var kind:="opaque"
		var cull:=1
		if mat is BaseMaterial3D:
			if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: kind="transparent"
			if mat.cull_mode == BaseMaterial3D.CULL_DISABLED: cull=0
			elif mat.cull_mode == BaseMaterial3D.CULL_FRONT: cull=-1
		if mat is ShaderMaterial:
			if "blend_add" in mat.shader.code: kind="additive"
			elif "ALPHA" in mat.shader.code: kind="shader alpha"
			if "cull_disabled" in mat.shader.code: cull=0
			elif "cull_front" in mat.shader.code: cull=-1
		var tx:Transform3D=m.global_transform
		var inv:=tx.affine_inverse()
		candidates.append([m,geom,inv,tx*m.get_aabb(),kind,cull,mat])
	print("BEE-SHEET candidates ",candidates.size())
	var map:Dictionary={}
	var sampled := 0
	for mark in 18:
		var z:float= -134. + float(mark)*-1.6
		var x:=middle(z)
		var h:float=ri.floor_at_z(z)
		var here:=Vector3(x,h,z)
		pet.global_position=here+Vector3.UP*.12
		pet.velocity=Vector3.ZERO
		pet.set("facing",Vector3.FORWARD)
		p.cam.set_view(1)
		p.cam.yaw=0.
		p.cam.snap()
		for tick in 3: await physics_frame
		var eye:=cam.global_position
		var floor_y:float=ri.floor_at_z(z-3.)
		for shift:float in [-.95,-.48,0.,.48,.95]:
			var target:=Vector3(middle(z-3.)+shift,floor_y+1.25,z-3.)
			trace_line(candidates,map,mark,eye,target,"rig")
			trace_line(candidates,map,mark,here+Vector3(shift,1.62,0.),target,"eye")
			sampled += 2
	if not map.is_empty():
		for key:String in map.keys():
			push_error("BEE BACKDROP camera obstruction "+key+" "+str(map[key]))
		quit(4)
		return
	print("BEE BACKDROP PASS: ",sampled," clear view rays through the entrance; backdrop retained outside the cut")
	game.queue_free()
	await process_frame
	quit()

func trace_line(candidates:Array,map:Dictionary,mark:int,eye:Vector3,target:Vector3,view:String)->void:
	for entry:Array in candidates:
		if entry[4]=="additive" or not entry[3].intersects_segment(eye,target):
			continue
		var start:Vector3=entry[2]*eye
		var end:Vector3=entry[2]*target
		var v:PackedVector3Array=entry[1]
		for j in range(0,v.size(),3):
			var r=Geometry3D.segment_intersects_triangle(start,end,v[j],v[j+1],v[j+2])
			if r==null:continue
			var edge:Vector3=(v[j+2]-v[j]).cross(v[j+1]-v[j])
			var front:=edge.dot(end-start)<0.
			if (entry[5]==1 and not front) or (entry[5]==-1 and front):
				continue
			var node:MeshInstance3D=entry[0]
			var key:=str(node.get_path())+" ["+str(entry[4])+"]"
			if not map.has(key):
				map[key]=[0,[]]
			map[key][0]+=1
			if map[key][1].size()<5: map[key][1].append([mark,view,node.global_transform*r])
			break
