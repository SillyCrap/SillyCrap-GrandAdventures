extends SceneTree
## Original OG Lantern Town lookout city: native baked hill, not a mock.
const CITY=preload("res://scripts/world/valley_city.gd")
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
	var p:Node3D=root_city
	var houses:=0
	for n in p.get_children():
		if n is MultiMeshInstance3D and n.name.begins_with("Homes"):
			houses+=n.multimesh.instance_count
			expect(not n.ignore_occlusion_culling,"house occlusion stays enabled")
	expect(houses==int(src.notes.many),"all baked scenic houses preserved")
	expect(far_tris<near_tris,"original cheap distant geometry retained")
	print("LOOKOUT native QA ",checks-failed,"/",checks,", ",src.cells.size()," hill pairs, ",houses," houses, near tris=",near_tris,", far tris=",far_tris,", old range centers max delta=",max_shift," m. GPU view still requires hardware.")
	root_city.queue_free();await process_frame;quit(0 if failed==0 else 1)
