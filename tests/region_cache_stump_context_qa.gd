extends SceneTree
const CACHE_PATH="res://tools/land/region_bake_cache.gd"
const LOWER_SHA="082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151"
const SOURCE="user://region_bakes/stump_proof.res"
const PACK="user://land_cell_packs/stump_proof"
var cache
var lower
var bog
var wood
var terrain
var samples:=PackedFloat64Array()
var report:Dictionary
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
func reset_plans():
	for n in cache.REGIONS:load(cache.REGIONS[n])._land=null
	wood._old=Callable()
	if is_instance_valid(terrain):terrain.free()
	terrain=null
func original_plan(shift_bog:=false):
	bog.old=func(x:float,z:float)->float:return lower.ground_y(x,z)
	bog.land()
	if shift_bog:
		var moved=bog._land.g.h.duplicate()
		for i in moved.size():moved[i]+=0.25
		bog._land.g.h=moved
	terrain=load("res://scripts/terrain.gd").new()
	samples.clear()
	report={"calls":0,"bog":0,"lower":0,"fallback":0,"other":0}
	# This is the actual StumpHome.install callback, only counting queries.
	wood._old=func(x:float,z:float)->float:
		var next=terrain.set_in(x,z)
		report.calls+=1
		var owner:=2
		if next==bog:report.bog+=1;owner=0
		elif next==lower:report.lower+=1;owner=1
		elif next==null:report.fallback+=1;owner=3
		else:report.other+=1
		var y:float=next.ground_y(x,z) if next!=null else terrain.height_at(x,z)
		samples.append_array(PackedFloat64Array([x,y,z,owner]))
		return y
	return wood.land()
func _run():
	cache=load(CACHE_PATH).new()
	lower=load("res://scripts/world/lower_slopes.gd")
	bog=load(cache.REGIONS["bog"])
	wood=load(cache.REGIONS["stump"])
	var t=Time.get_ticks_usec()
	var candidate=cache.fresh_live_plan("stump",LOWER_SHA)
	print("STUMP_PLAN_US ",Time.get_ticks_usec()-t)
	check(candidate!=null,"author home plan")
	if candidate==null:quit(1);return
	var authors=cache.stump_boundary_samples.duplicate()
	var author_report=cache.stump_boundary_report.duplicate()
	print("STUMP_AUTHOR_BOUNDARY ",author_report)
	check(author_report.calls>0 and author_report.bog>0 and author_report.lower>0 and author_report.fallback==0 and author_report.other==0 and authors.size()==author_report.calls*4,"every old seam query selected true Bog/Lower owner")
	var candidate_heights=candidate.g.h.duplicate()
	var candidate_open:PackedByteArray=candidate.get_meta("open")
	check(candidate_open.size()==candidate.g.w*candidate.g.d and candidate_open.count(3)>0,"real authored cut excludes overlap cells")
	print("STUMP_OPEN ",candidate_open.count(3)," of ",candidate_open.size())
	reset_plans()
	var actual=original_plan()
	check(actual!=null and report==author_report and samples==authors,"actual instance callback EVERY query exact owner/value/order")
	check(actual.g.h==candidate_heights and actual.get_meta("open")==candidate_open,"actual full live grid and open mask exact")
	print("STUMP_ORIGINAL_BOUNDARY ",report)
	var t2=Time.get_ticks_usec()
	var cached=cache.read_exact(actual,"stump",LOWER_SHA,SOURCE,PACK)
	print("STUMP_READ_US ",Time.get_ticks_usec()-t2)
	check(not cached.is_empty(),"actual callback plan accepts exact source")
	if cached.is_empty():quit(1);return
	t2=Time.get_ticks_usec()
	var procedural=cache.generate_payload(actual)
	print("STUMP_GENERATE_US ",Time.get_ticks_usec()-t2)
	check(procedural.cells.size()==cached.cells.size(),"same actual cut cell count")
	check(procedural.rows==cached.rows and procedural.maps==cached.maps and procedural.lies==cached.lies,"exact placement buffers/maps/layers")
	var packer=load("res://tools/land/baked_cell_pack.gd").new()
	var tris:=0;var count:=0;var variant_count:=0
	for k in procedural.rows:
		for row in procedural.rows[k]:count+=row[2].size()
	for i in procedural.cells.size():
		for j in 2:check(packer.exact_mesh(procedural.cells[i][j],cached.cells[i][j]),"native full draw mesh "+str(i)+"/"+str(j))
		var a=ConcavePolygonShape3D.new();a.set_faces(procedural.cells[i][0].get_faces())
		var b=ConcavePolygonShape3D.new();b.set_faces(cached.cells[i][0].get_faces())
		check(a.get_faces()==b.get_faces(),"native exact collider "+str(i))
		tris+=a.get_faces().size()/3
	for k in procedural.variants:
		check(cached.variants.has(k) and cached.variants[k].size()==procedural.variants[k].size(),"exact mesh variant group "+k)
		for j in procedural.variants[k].size():
			variant_count+=1
			check(packer.exact_mesh(procedural.variants[k][j],cached.variants[k][j]),"exact native variant "+k+str(j))
	print("STUMP_COUNTS ",procedural.cells.size()," cells, ",tris," near triangles, ",count," scatter instances, ",variant_count," variants")
	reset_plans()
	bog.old=func(x:float,z:float)->float:return lower.ground_y(x,z)
	bog.land()
	check(cache.fresh_live_plan("stump",LOWER_SHA)==null,"unknown preplanned Bog rejected")
	reset_plans()
	var altered=original_plan(true)
	check(altered.g.h!=candidate_heights and cache.read_exact(altered,"stump",LOWER_SHA,SOURCE,PACK).is_empty(),"changed actual Bog seam rejects candidate despite identical lower hash")
	reset_plans()
	var source_missing_before=lower.bare
	lower.bare=true
	check(cache.fresh_live_plan("stump",LOWER_SHA)==null,"missing covered Lower refuses authoring")
	lower.bare=source_missing_before
	reset_plans()
	print("STUMP CONTEXT QA ",checks-fails,"/",checks)
	quit(0 if fails==0 else 1)

