extends SceneTree
## Original OG Lantern Town lookout city: native baked hill, not a mock.
const CITY=preload("res://scripts/world/valley_city.gd")
const BUDGET=preload("res://scripts/world_budget.gd")
const YARD=preload("res://scripts/world/lantern_yard.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
var checks:=0
var failed:=0
func expect(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func triangles(m:Mesh)->int:
	var total:=0
	for i in m.get_surface_count():
		total+=m.surface_get_array_index_len(i)/3
	return total
func run()->void:
	var src=load(CITY.FILE)
	var root_city:=CITY.put_up();root.add_child(root_city)
	var hill:=root_city.get_node("Hill")
	var m:Array[MeshInstance3D]=[]
	for n in hill.get_children():
		if n is MeshInstance3D and n.mesh!=null:m.append(n)
	var far_tris:=0;var near_tris:=0;var max_shift:=0.0
	expect(m.size()==src.cells.size()*2,"all native hill mesh nodes resident")
	if m.size()!=src.cells.size()*2:quit(1);return
	for i in src.cells.size():
		var q=src.cells[i]
		var near:MeshInstance3D=m[i*2];var far:MeshInstance3D=m[i*2+1]
		expect(near.mesh==q[0] and far.mesh==q[1],"both exact baked mesh resources resident")
		var bounds:AABB=q[0].get_aabb().merge(q[1].get_aabb())
		expect(near.custom_aabb.is_equal_approx(bounds) and far.custom_aabb.is_equal_approx(bounds),"shared conservative bounds")
		expect(near.ignore_occlusion_culling and far.ignore_occlusion_culling,"only explicit hill pair ignores occlusion")
		expect(near.visibility_range_end>0.0 and near.visibility_range_end==far.visibility_range_begin,"same original near/far threshold")
		expect(far.visibility_range_end==0.0 and near.visibility_range_begin==0.0,"no unresident gap beyond threshold")
		near_tris+=triangles(q[0]);far_tris+=triangles(q[1]);max_shift=maxf(max_shift,q[0].get_aabb().get_center().distance_to(q[1].get_aabb().get_center()))
	expect(src.cells.size()==35,"actual lookout has 35 hill cell pairs")
	expect(hill.find_children("*","CollisionObject3D",true,false).is_empty(),"scenic city still not collidable")
	# Production applies its world budget after the city is made, not before.
	BUDGET.tidy(root_city,FINE.lite)
	var houses:=0;var house_tris:=0;var landmarks:=0;var landmark_tris:=0
	var viewpoints: Array[Vector3] = []
	for pt:Vector2 in YARD.EDGE:
		for lift in [0.7,1.5,2.8]:
			for approach in [0.0,2.5,6.5]:
				viewpoints.append(Vector3(pt.x,lift,pt.y-approach))
	# Real camera at the middle of the lookout, facing the actual city.
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(.4,1.5,59.0)
	camera.look_at(Vector3(CITY.MID,8.0,190.0))
	camera.fov=62.0
	var visible_samples:=0
	for k in src.notes.homes.size():
		var q: Array = src.notes.homes[k]
		var home:=root_city.get_node_or_null("Homes%d"%k) as MultiMeshInstance3D
		expect(home!=null,"authored home batch retained by full world budget")
		if home==null:continue
		var chosen:Mesh=q[2] if FINE.lite else q[0]
		expect(home.multimesh.mesh==chosen and home.multimesh.buffer==q[1],"exact original visual mesh, positions, colour and all original instances")
		expect(home.ignore_occlusion_culling and home.custom_aabb.has_volume() and home.multimesh.custom_aabb.is_equal_approx(home.custom_aabb),"actual bounded home bypasses terrain proxy occlusion")
		expect(home.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no additional skyline shadow draw")
		var data:PackedFloat32Array=q[1]
		for k2 in range(0,data.size(),16):
			var pose:=Transform3D(Vector3(data[k2],data[k2+4],data[k2+8]),Vector3(data[k2+1],data[k2+5],data[k2+9]),Vector3(data[k2+2],data[k2+6],data[k2+10]),Vector3(data[k2+3],data[k2+7],data[k2+11]))
			var part:AABB=pose*chosen.get_aabb()
			expect(home.custom_aabb.grow(.001).encloses(part),"bounds enclose every exact transformed original home")
			if camera.is_position_in_frustum(part.get_center()):visible_samples+=1
		expect(_covers_lookout(home,viewpoints),"no range rejection on actual lookout edge/approach")
		houses+=home.multimesh.instance_count
		house_tris+=triangles(chosen)*home.multimesh.instance_count
	for k in src.notes.one.size():
		var q:Array=src.notes.one[k]
		var part:=root_city.get_node_or_null("Piece%d"%k) as MeshInstance3D
		expect(part!=null,"authored landmark retained by full world budget")
		if part==null:continue
		expect(part.mesh==q[0] and part.transform.is_equal_approx(q[1]),"exact original landmark mesh and transform")
		expect(part.ignore_occlusion_culling and part.custom_aabb.is_equal_approx(part.mesh.get_aabb()),"actual landmark protected from terrain occlusion with original bounds")
		expect(_covers_lookout(part,viewpoints),"landmark remains within visibility range at authored lookout")
		expect(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"landmark still has no shadow pass")
		landmarks+=1
		landmark_tris+=triangles(part.mesh)
	expect(houses==int(src.notes.many),"all baked scenic houses preserved")
	expect(landmarks==src.notes.one.size(),"all towers, stairways and walls preserved")
	expect(visible_samples>50,"substantial original skyline geometry inside real lookout camera frustum")
	expect(house_tris<(56000 if FINE.lite else 80000) and landmark_tris<50000,"original cheap authored city triangle budget retained")
	expect(root_city.find_children("*","CollisionObject3D",true,false).is_empty(),"decorative city still no physics objects")
	expect(far_tris<near_tris,"original cheap distant geometry retained")
	camera.queue_free()
	print("LOOKOUT native QA ",checks-failed,"/",checks,", ",src.cells.size()," hill pairs, ",houses," houses, ",landmarks," landmarks, ",visible_samples," frustum samples, ",viewpoints.size()," approach viewpoints, near tris=",near_tris,", far tris=",far_tris,", houses tris=",house_tris,", landmarks tris=",landmark_tris,", old range centers max delta=",max_shift," m. GPU view still requires hardware.")
	root_city.queue_free();await process_frame;quit(0 if failed==0 else 1)


func _covers_lookout(node:GeometryInstance3D, viewpoints:Array[Vector3])->bool:
	var box:AABB=node.global_transform*node.custom_aabb
	for at in viewpoints:
		if node.visibility_range_begin>0.0 and at.distance_to(box.get_center())<node.visibility_range_begin:return false
		if node.visibility_range_end>0.0 and at.distance_to(box.get_center())>node.visibility_range_end:return false
	return true
