extends SceneTree
## Compare native bounded cell waves to the original row-major source loop.
var SKIN
var FACES
var FINE
var CHECK
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failed+=1
	print("SKIN CELLS ","PASS " if ok else "FAIL ",label)
func digest(v)->String:return var_to_bytes(v).hex_encode().sha256_text()
func mesh_hash(m:Mesh)->String:return digest(m.surface_get_arrays(0))
func exact(label:String,land):
	var all=SKIN.points(land)
	var expected:Array=[]
	var shape_hash:Array=[]
	for cz in range(0,land.g.d-1,SKIN.CELL):
		for cx in range(0,land.g.w-1,SKIN.CELL):
			var q=SKIN.cell(land,all,cx,cz)
			if q.is_empty():continue
			expected.append([mesh_hash(q[0]),mesh_hash(q[1])])
			shape_hash.append(digest(FACES.extract(q[0])))
	var owner:=Node3D.new();root.add_child(owner)
	SKIN.cover(land,owner)
	var body=owner.get_node("Ground")
	check(owner.get_child_count()==expected.size()*2+1 and body.get_child_count()==expected.size(),label+" exact original cell/mesh and collision count")
	var actual:Array=[];var physical:Array=[];var lod:=true
	for i in expected.size():
		var near=owner.get_child(1+i*2);var far=owner.get_child(2+i*2)
		actual.append([mesh_hash(near.mesh),mesh_hash(far.mesh)])
		physical.append(digest(body.get_child(i).shape.get_faces()))
		var range_end=FINE.swap(SKIN.CELL*land.g.step*2.6,SKIN.CELL*land.g.step*1.4)
		lod=lod and is_equal_approx(near.visibility_range_end,range_end) and near.visibility_range_end==far.visibility_range_begin and near.custom_aabb==far.custom_aabb
	check(actual==expected,label+" exact ordered original near/far native mesh arrays")
	check(physical==shape_hash,label+" exact original ordered native collision triangle arrays")
	check(lod,label+" exact original LOD boundaries/shared bounds")
	print("SKIN CELLS COUNT ",label," ",expected.size())
	owner.free()
func run():
	await process_frame
	if not OS.get_user_data_dir().ends_with("GA-Dot-20261231-QA"):quit(3);return
	SKIN=load("res://scripts/land/skin.gd");FACES=load("res://scripts/land/collision_faces.gd")
	FINE=load("res://scripts/visual/how_fine.gd");FINE.lite=true;FINE.handheld=1
	check(SKIN.cell_worker_budget(0,64,false)==0 and SKIN.cell_worker_budget(8,1,false)==1,"zero/single-core original safe fallback")
	check(SKIN.cell_worker_budget(100,8,true)==2 and SKIN.cell_worker_budget(100,64,true)==2,"handheld memory bounded to two native scratch jobs")
	check(SKIN.cell_worker_budget(100,64,false)==24 and SKIN.cell_worker_budget(100,32,false)==24 and SKIN.cell_worker_budget(100,16,false)==12 and SKIN.cell_worker_budget(5,64,false)==5 and SKIN.cell_worker_budget(100,4,false)==2,"desktop scales with existing work and CPU reservation")
	var lower=load("res://scripts/world/lower_slopes.gd")
	var planner=load("res://tools/land/region_bake_cache.gd").new()
	var lower_hash=FileAccess.get_sha256(lower.FILE)
	var pass_land=planner.fresh_live_plan("pass",lower_hash)
	var jade=load("res://scripts/world/jade_land.gd").land()
	var bog=planner.fresh_live_plan("bog",lower_hash)
	if pass_land==null or jade==null or bog==null:quit(2);return
	exact("Jade Valley handheld",jade)
	exact("Honey Bog handheld",bog)
	FINE.lite=false;FINE.handheld=0
	exact("West Pass desktop",pass_land)
	print("SKIN CELLS RESULT ",checks-failed,"/",checks)
	quit(int(failed>0))
