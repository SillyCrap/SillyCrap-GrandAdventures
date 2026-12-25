extends SceneTree
const CACHE=preload("res://tools/land/region_bake_cache.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const PACKER=preload("res://tools/land/baked_cell_pack.gd")
var LAND
var region: String
var SOURCE: String
var PACK: String
const DRESS=preload("res://scripts/land/dress.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const LOWER_SHA="082e9b243cdac5e668020b9776d0d5465af613df3ab42fb3c94611e1ab0af151"
var count:=0
var failures:=0
func _initialize():
	call_deferred("_run")
func check(ok:bool,label:String):
	count+=1
	if not ok:failures+=1;push_error(label)
func reset_plans(cache):
	for name in cache.REGIONS:
		load(cache.REGIONS[name])._land=null
func _run():
	region=OS.get_cmdline_user_args()[0]
	LAND=load(CACHE.REGIONS[region]);SOURCE="user://region_bakes/%s_proof.res"%region;PACK="user://land_cell_packs/%s_proof"%region
	var cache=CACHE.new()
	var reader=PACKER.new()
	var start=Time.get_ticks_usec()
	var land=cache.fresh_live_plan(region,LOWER_SHA)
	check(land!=null,"fresh actual region plan")
	if land==null:quit(1);return
	print("PLAN_US ",Time.get_ticks_usec()-start)
	var adjacent=load(cache.REGIONS["lantern" if region=="farm" else "farm"])
	check(adjacent._land!=null,"actual preceding live neighbour initialized")
	var adjacent_height=adjacent._land.g.h.duplicate()
	var rivers=land.rivers
	var roads=land.roads
	var bridges=land.bridges
	var water=LAND.ground_y(LAND.BOX.get_center().x,LAND.BOX.get_center().y)
	var lakes=land.lakes
	var height=land.g.h.duplicate()
	var maps_before=land.has_meta("maps")
	start=Time.get_ticks_usec()
	var data=cache.read_exact(land,region,LOWER_SHA,SOURCE,PACK)
	print("READ_US ",Time.get_ticks_usec()-start)
	check(not data.is_empty(),"read exact actual regional source")
	if data.is_empty():quit(1);return
	check(land.g.h==height and land.rivers==rivers and land.lakes==lakes and land.roads==roads and land.bridges==bridges and LAND.ground_y(LAND.BOX.get_center().x,LAND.BOX.get_center().y)==water,"live topology/water unchanged by read")
	check(not land.has_meta("meshes") and land.has_meta("maps")==maps_before,"read does not mutate caches")
	check(adjacent._land.g.h==adjacent_height,"read leaves live neighbour exactly unchanged")
	start=Time.get_ticks_usec()
	var original=cache.generate_payload(land)
	print("GENERATE_US ",Time.get_ticks_usec()-start)
	check(not original.is_empty(),"native procedural baseline generated")
	check(original.cells.size()==data.cells.size(),"cell counts match")
	check(original.rows==data.rows,"exact scatter buffers, transforms, custom data and variant indices")
	check(original.maps==data.maps,"derived maps exact")
	check(original.lies==data.lies,"layers exact")
	check(original.variants.keys()==data.variants.keys() or original.variants.keys().size()==data.variants.keys().size(),"variant keys")
	var tris=0
	var instances=0
	var variant_count=0
	for k in original.rows:
		for q in original.rows[k]:instances+=q[2].size()
	for i in original.cells.size():
		var a=original.cells[i];var b=data.cells[i]
		for j in 2:check(reader.exact_mesh(a[j],b[j]),"raw surface incl UV, custom data, normals and indices %s/%s"%[i,j])
		var shape_a=ConcavePolygonShape3D.new();shape_a.set_faces(a[0].get_faces())
		var shape_b=ConcavePolygonShape3D.new();shape_b.set_faces(b[0].get_faces())
		check(shape_a.get_faces()==shape_b.get_faces(),"exact native triangle collider %s"%i)
		tris+=a[0].get_faces().size()/3
	for k in original.variants:
		check(data.variants.has(k) and original.variants[k].size()==data.variants[k].size(),"variant group "+k)
		for j in original.variants[k].size():
			variant_count+=1
			check(reader.exact_mesh(original.variants[k][j],data.variants[k][j]),"raw authored variant "+k+str(j))
	print("COUNTS ",original.cells.size()," cells, ",tris," native near triangles, ",instances," scatter instances, ",variant_count," variants")
	reset_plans(cache)
	land=cache.fresh_live_plan(region,LOWER_SHA)
	var seed_water=LAND.ground_y(LAND.BOX.get_center().x,LAND.BOX.get_center().y)
	check(cache.seed_scatter_cache(land,data),"seed exact caches")
	check(land.rivers.size()==rivers.size() and land.lakes.size()==lakes.size() and land.roads.size()==roads.size() and LAND.ground_y(LAND.BOX.get_center().x,LAND.BOX.get_center().y)==seed_water,"live hydrology and roads retained")
	for k in DRESS.chosen(land):
		if not data.rows.has(k.name) or data.rows[k.name].is_empty():continue
		for mode in cache._variant_modes(k):
			var key=cache._variant_key(k.name,mode)
			check(is_same(DRESS.meshes(land,k,mode[0],mode[1]),data.variants[key]),"original DRESS lookup reuses cached variants "+key)
	var root_fixture:=Node3D.new();root.add_child(root_fixture)
	var material:=StandardMaterial3D.new()
	var body=cache.publish_skin(land,root_fixture,{"cells":[data.cells[0]]},material)
	check(body!=null and root_fixture.get_child_count()==3 and body.get_child_count()==1,"native scoped near/plain/collision publication")
	if body!=null:
		var near=root_fixture.get_child(1)
		var far=root_fixture.get_child(2)
		check(near.mesh==data.cells[0][0] and far.mesh==data.cells[0][1] and near.material_override==material and far.material_override==material,"both source meshes use live material")
		check(near.visibility_range_end==far.visibility_range_begin and body.get_child(0).shape.get_faces()==data.cells[0][0].get_faces(),"original native LOD and collision")
	root_fixture.free()
	reset_plans(cache)
	var altered=cache.fresh_live_plan(region,LOWER_SHA,0.25)
	check(altered!=null and altered.g.h!=height,"different old seam generated")
	check(cache.read_exact(altered,region,LOWER_SHA,SOURCE,PACK).is_empty(),"neighbor old seam mismatch rejected")
	check(cache.read_exact(altered,region,"0".repeat(64),SOURCE,PACK).is_empty(),"wrong lower source rejected")
	reset_plans(cache)
	land=cache.fresh_live_plan(region,LOWER_SHA)
	FINE.lite=true
	check(cache.read_exact(land,region,LOWER_SHA,SOURCE,PACK).is_empty(),"changed quality rejected")
	FINE.lite=false
	land.g.h[0]+=0.01
	check(cache.read_exact(land,region,LOWER_SHA,SOURCE,PACK).is_empty(),"changed planned geometry rejected")
	reset_plans(cache)
	# Alter actual upstream grid only, despite identical lower-source digest.
	var lantern=load(cache.REGIONS["lantern"])
	lantern.old=func(x:float,z:float)->float:return LOWER.ground_y(x,z)
	lantern.land()
	var farm=load(cache.REGIONS["farm"])
	if region=="dock":
		farm.old=func(x:float,z:float)->float:return LOWER.ground_y(x,z)
		farm.land()
	check(cache.fresh_live_plan(region,LOWER_SHA)==null,"author refuses already-planned unknown dependency")
	var moved=adjacent._land.g.h.duplicate()
	for i in moved.size():moved[i]+=0.25
	adjacent._land.g.h=moved
	LAND.old=func(x:float,z:float)->float:return LOWER.ground_y(x,z)
	var changed_neighbour=LAND.land()
	check(changed_neighbour.g.h!=height,"upstream authored seam change actually affects target grid")
	check(cache.read_exact(changed_neighbour,region,LOWER_SHA,SOURCE,PACK).is_empty(),"changed authentic upstream neighbour rejects candidate")
	reset_plans(cache)
	land=null
	altered=null
	print("REGION QA ",count-failures,"/",count)
	quit(0 if failures==0 else 1)

