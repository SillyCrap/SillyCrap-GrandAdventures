extends SceneTree
## Actual live source Jade, Bog and shipped High Mountain lawn catalog/interest.
var checks:=0
var failures:=0
var LAWN
var DRESS
var FINE
var pets:Array=[]
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1
	print("LAWN CATALOG ","PASS " if ok else "FAIL ",label)
func test_region(label:String,land):
	var owner:=Node3D.new();root.add_child(owner)
	var all:Array=DRESS.chosen(land)
	var lawn:Node3D=DRESS.make_lawn(land,owner,all)
	lawn.set_process(false)
	var box:Rect2=land.g.box()
	var center=box.get_center()
	var count:int=lawn.kinds.size()
	var cold_meshes=0
	for k in lawn.kinds:
		if k.has("_mesh"):cold_meshes+=k._mesh.size()
	check(count>0 and cold_meshes==0 and lawn._prepared_kinds==0,label+" distant near mesh catalog genuinely cold")
	for pet in pets:pet.position=Vector3(box.end.x+800,100,box.end.y+800)
	lawn._look()
	check(lawn.tiles.is_empty() and lawn._jobs.is_empty() and not lawn._prefetch_catalog,label+" far five seats no resource or tile admission")
	var cur=Vector2i(floori(center.x/LAWN.SIDE),floori(center.y/LAWN.SIDE))
	var before=LAWN._sums(cur,land,lawn.kinds,LAWN.thick)
	pets[4].position=Vector3(box.end.x+lawn._reach+16.0,0,center.y)
	lawn._look()
	check(lawn._prefetch_catalog and lawn._prepared_kinds==0 and lawn._jobs.is_empty(),label+" P5 early approach prefetch only")
	lawn._process(0.0)
	check(lawn._prepared_kinds==1 and lawn.tiles.is_empty(),label+" bounded single native catalog kind per frame")
	pets[4].position=Vector3(center.x,land.height(center.x,center.y)+1,center.y)
	lawn._look()
	check(lawn._prepared_kinds==count and not lawn._jobs.is_empty(),label+" P5 actual arrival completes original catalog before worker")
	var after=LAWN._sums(cur,land,lawn.kinds,LAWN.thick)
	check(before==after,label+" original deterministic source placement buffers unchanged")
	var mesh_count:=0
	var exact:=true
	for k in lawn.kinds:
		mesh_count+=k._mesh.size()+k._plain.size()
		exact=exact and k._mesh==DRESS.meshes(land,k) and k._paint!=null
		if k.has("plain"):exact=exact and k._plain==DRESS.meshes(land,k,true)
	check(exact and mesh_count>0,label+" source native meshes/materials and plain LOD identities unchanged")
	# Existing worker teardown drains real placement tasks on owner destruction.
	print("LAWN CATALOG RESOURCES ",label," deferred kinds=",count," native mesh variants=",mesh_count)
	owner.free()
func run():
	await process_frame
	if not OS.get_user_data_dir().ends_with("GA-Dot-20261231-QA"):quit(3);return
	LAWN=load("res://scripts/land/lawn.gd");DRESS=load("res://scripts/land/dress.gd");FINE=load("res://scripts/visual/how_fine.gd");FINE.lite=true;FINE.handheld=1
	for i in 5:
		var p:=Node3D.new();p.add_to_group("pet");root.add_child(p);pets.append(p)
	var lower=load("res://scripts/world/lower_slopes.gd")
	var planner=load("res://tools/land/region_bake_cache.gd").new()
	var digest=FileAccess.get_sha256(lower.FILE)
	var jade=planner.fresh_live_plan("jade",digest)
	var bog=planner.fresh_live_plan("bog",digest)
	var high=load("res://assets/land/high_mountain.res").land()
	if jade==null or bog==null or high==null:quit(2);return
	test_region("Jade Valley",jade)
	test_region("Honey Bog",bog)
	test_region("High Mountain",high)
	for p in pets:p.free()
	print("LAWN CATALOG RESULT ",checks-failures,"/",checks)
	quit(int(failures>0))
