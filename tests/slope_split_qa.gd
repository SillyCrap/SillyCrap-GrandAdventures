extends SceneTree
## Independent native lower/prepared-high partition proof. Run after
## pack_slope_split.gd with its printed index SHA, never the live game's data.
const READER=preload("res://scripts/land/slope_split_reader.gd")
const NATIVE=preload("res://tools/land/baked_cell_pack.gd")
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
	else:print("PASS ",label)
func mem()->int:return int(Performance.get_monitor(Performance.MEMORY_STATIC))
func _run()->void:
	var args:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		var a:=arg.split("=",true,1)
		if a.size()==2:args[a[0]]=a[1]
	var source:String=args.get("source","")
	var folder:String=args.get("out","")
	var index_sha:String=args.get("index_sha","")
	if not READER.safe_source(source) or not folder.begins_with("user://land_cell_packs/"):quit(2);return
	var before:=mem()
	if args.get("mode","")=="baseline":
		var original:=ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		if original==null:quit(1);return
		var total_batches:=0
		for rows in original.strewn.values():total_batches+=rows.size()
		print("FULL_ONLY_MEMORY static_before=",before," static_after=",mem()," meshes=",original.cells.size()," scatter_batches=",total_batches)
		quit(0);return
	var reader:=READER.new()
	check(not ResourceLoader.has_cached(source),"source master is not cached at independent reader entry")
	check(not reader.open_index(source,folder,"0".repeat(64),2),"wrong independent index digest rejected")
	if not reader.open_index(source,folder,index_sha,2):push_error("exact index could not open");quit(1);return
	var plan:=reader.manifest()
	check(not plan.native_route_certificate and not plan.admission_owner_verified and not plan.support_bounds_verified,"partition cannot grant physical authority")
	check(reader.stats().index_files==1 and reader.stats().header_files==0 and reader.stats().mesh_files==0 and reader.stats().scatter_files==0,"index alone decoded")
	var h:=reader.load_header()
	check(not h.is_empty() and not h.has("cells") and not h.has("strewn"),"independent header only real grid/notes, no mesh or scatter references")
	if h.is_empty():quit(1);return
	var partial=load("res://scripts/land/baked_land.gd").new()
	for key in READER.HEADER_FIELDS:
		if key!="source_meta":partial.set(key,h[key])
	for key in h.source_meta:partial.set_meta(key,h.source_meta[key])
	var point:=Vector3(h.from.x+h.step*2.31,0.0,h.from.y+h.step*3.46)
	var y:float=partial.land().height(point.x,point.z)
	check(is_finite(y) and partial.cells.is_empty() and partial.strewn.is_empty(),"actual original BakedLand query Works usable from header without cell decoding")
	var box:AABB=plan.mesh_rows[plan.mesh_rows.size()/2].bounds
	var candidate:=reader.nearby(box.get_center(),0.0)
	check(not candidate.is_empty() and reader.stats().mesh_files==0,"mesh interest resolves from index without native mesh read")
	check(reader.nearby(Vector3.INF,4.0).is_empty() and reader.nearby(Vector3.ZERO,-1.0).is_empty(),"malformed interest fails closed")
	var pick:int=candidate[0]
	var first:=reader.load_mesh(pick)
	check(first.size()==2 and reader.stats().mesh_files==1,"only requested native pair decoded")
	var repeated:=reader.load_mesh(pick)
	check(repeated.size()==2 and reader.stats().cache_hits==1 and reader.stats().mesh_files==1,"bounded cache hit does not reread source")
	var other:int=(pick+1)%plan.mesh_rows.size()
	var third:int=(pick+2)%plan.mesh_rows.size()
	reader.load_mesh(other);reader.load_mesh(third)
	check(reader.stats().retained_meshes<=2 and reader.stats().mesh_files==3,"bounded two-pair cache evicts old decoded pair")
	first.clear();repeated.clear()
	reader.load_mesh(pick)
	check(reader.stats().mesh_files==4 and reader.stats().retained_meshes==2,"evicted cell can decode independently again")
	var scatter_box:AABB=plan.scatter_rows[0].origin_bounds
	var scatter_near:=reader.nearby(scatter_box.get_center(),0.0,true)
	check(not scatter_near.is_empty() and reader.stats().scatter_files==0,"scatter origin query reads no embedded payload")
	var scatter:=reader.load_scatter(scatter_near[0])
	check(not scatter.is_empty() and reader.stats().scatter_files==1 and reader.stats().retained_meshes+reader.stats().retained_scatter<=2,"scatter payload independent of mesh and shares bounded cache")
	var scatter_count:=scatter.size()
	var first_value:float=scatter[0][2][1][0] if scatter_count>0 else 0.0
	if scatter_count>0:scatter[0][2][1][0]+=1.0
	scatter.clear()
	var reread:=reader.load_scatter(scatter_near[0])
	check(reread.size()==scatter_count and reread[0][2][1][0]==first_value and reader.stats().scatter_files==1,"caller mutation cannot alter retained scatter rows or packed buffers")
	reread.clear()
	print("LAZY_RESOURCE_METRICS ",reader.stats()," source_bytes=",plan.source_bytes," static_before=",before," static_now=",mem())
	check(not ResourceLoader.has_cached(source),"source master was not loaded into resource cache by index/header/selected chunks")
	if args.get("mode","")=="lazy":
		print("LAZY_ONLY QA ",checks-fails,"/",checks);quit(0 if fails==0 else 1);return
	reader.release_all()
	check(reader.stats().retained_meshes==0 and reader.stats().retained_scatter==0,"release clears all internally retained cell payloads")
	# The first full-source decode in this test occurs here, solely to
	# independently compare every authored mesh, scatter row and field.
	var source_res:=ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if source_res==null:quit(1);return
	print("FULL_MASTER_RESOURCE_METRICS cells=",source_res.cells.size()," static_now=",mem()," compressed_source_bytes=",plan.source_bytes)
	var cmp:=NATIVE.new()
	for field in READER.HEADER_FIELDS:
		if field=="source_meta":
			var m:Dictionary={}
			for key in source_res.get_meta_list():m[key]=source_res.get_meta(key)
			check(cmp._stored_equal(m,h[field]),"exact original source metadata")
		else:check(cmp._stored_equal(source_res.get(field),h[field]),"exact original header "+field)
	check(source_res.land().height(point.x,point.z)==y,"header-only original ground query exactly matches master")
	var split_cells:Array[Array]=[]
	for i in plan.mesh_rows.size():
		var pair:=reader.load_mesh(i)
		check(pair.size()==2 and cmp.exact_mesh(source_res.cells[i][0],pair[0]) and cmp.exact_mesh(source_res.cells[i][1],pair[1]),"exact native mesh pair/LOD/collision "+str(i))
		if pair.size()!=2:quit(1);return
		split_cells.append(pair)
	var reconstructed:Dictionary={}
	for item in plan.scatter_kinds:
		var rows:Array=[];rows.resize(item[1]);reconstructed[item[0]]=rows
	for i in plan.scatter_rows.size():
		var records:=reader.load_scatter(i)
		check(not records.is_empty(),"independent scatter chunk "+str(i))
		for row in records:
			reconstructed[row[0]][row[1]]=row[2]
	check(cmp._stored_equal(source_res.strewn,reconstructed),"all scatter variants, order, original transforms, packed buffers and snow values exact")
	check(split_cells.size()==source_res.cells.size(),"all original cells reassembled, none missing or invented")
	partial.cells=split_cells;partial.strewn=reconstructed
	if source_res.has_meta("prepared_high_audit"):
		var prep=load("res://scripts/land/high_prepared_generation.gd")
		check(prep.verify_draft(partial),"full prepared-high native component/draft identity reproduced and still unapproved")
	# Actual Skin.show path checks real representative mesh and not just
	# serialized data. Both use the same original near mesh collision faces.
	var skin=load("res://scripts/land/skin.gd")
	var a:=Node3D.new();var b:=Node3D.new()
	var body_a:=StaticBody3D.new();var body_b:=StaticBody3D.new()
	a.add_child(body_a);b.add_child(body_b)
	var paint:=StandardMaterial3D.new()
	skin.show(a,body_a,source_res.cells[pick],paint,source_res.step*skin.CELL)
	skin.show(b,body_b,partial.cells[pick],paint,partial.step*skin.CELL)
	check(body_a.get_child(0).shape.get_faces()==body_b.get_child(0).shape.get_faces(),"actual Skin collision geometry exact")
	check(a.get_child(1).visibility_range_end==b.get_child(1).visibility_range_end and a.get_child(2).visibility_range_begin==b.get_child(2).visibility_range_begin,"actual ordinary Skin render LOD exact")
	a.free();b.free()
	# Original legacy open-terrain filtering must remain exact after
	# reassembly. Prepared high already has its original ours marker.
	source_res.ours();partial.ours()
	check(cmp._stored_equal(source_res.strewn,partial.strewn),"original runtime open-land scatter filtering remains exact")
	# Negative on a disposable derived cell only; never modify master.
	reader.release_all()
	var path:=folder.path_join(plan.mesh_rows[pick].path)
	var absolute:=ProjectSettings.globalize_path(path);var backup:=absolute+".qa_saved"
	if FileAccess.file_exists(backup) or DirAccess.rename_absolute(absolute,backup)!=OK:quit(2);return
	var invalid:=FileAccess.open(path,FileAccess.WRITE)
	invalid.store_string("damaged derived mesh fixture");invalid.close()
	check(reader.load_mesh(pick).is_empty(),"damaged requested cell fails closed without decoding another")
	DirAccess.remove_absolute(absolute)
	if DirAccess.rename_absolute(backup,absolute)!=OK:quit(2);return
	check(reader.load_mesh(pick).size()==2,"restored original derived cell reads again")
	print("SLOPE SPLIT QA ",checks-fails,"/",checks)
	quit(0 if fails==0 else 1)
