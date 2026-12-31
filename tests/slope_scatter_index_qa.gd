extends SceneTree
## Metadata-only native footprint interest, selected original row decode,
## and actual lower ordinary DRESS publication. Candidate-only source QA;
## high footprints are base prepared rows (not combined append/tread proof).
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const INDEX=preload("res://scripts/land/slope_scatter_index.gd")
const NATIVE=preload("res://tools/land/baked_cell_pack.gd")
var checks:=0
var fails:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	checks+=1
	if not ok:fails+=1;push_error(label)
	else:print("PASS ",label)
func _run()->void:
	var args:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		var a:=arg.split("=",true,1)
		if a.size()==2:args[a[0]]=a[1]
	var source:String=args.get("source","");var folder:String=args.get("split","");var split_sha:String=args.get("split_sha","")
	var footprint:String=args.get("footprint","");var footprint_sha:String=args.get("footprint_sha","")
	if not OS.is_debug_build() or OS.has_feature("template") or not footprint.begins_with("user://") or not "--qa-slope-scatter-index" in OS.get_cmdline_user_args():quit(2);return
	var fine=load("res://scripts/visual/how_fine.gd");fine.lite=true;load("res://scripts/mats.gd").set_handheld_materials(true)
	var reader:=SPLIT.new()
	if not reader.open_index(source,folder,split_sha,1):quit(1);return
	var index:=INDEX.new()
	check(not index.open(reader,split_sha,footprint,"0".repeat(64)),"wrong footprint index digest cannot admit rows")
	if not index.open(reader,split_sha,footprint,footprint_sha):quit(1);return
	var ids:=index.row_ids()
	check(not ids.is_empty() and reader.stats().mesh_files==0 and reader.stats().scatter_files==0,"all native footprint metadata available without payload decode")
	var sample:=index.descriptor(ids[ids.size()/2])
	var nearby:=index.nearby([sample.physical_bounds.get_center()],0.0)
	check(nearby.has(ids[ids.size()/2]) and reader.stats().scatter_files==0,"physical AABB query does not read scene payloads")
	var visual:=index.nearby([sample.bounds.get_center()],0.0,false)
	check(visual.has(ids[ids.size()/2]) and reader.stats().scatter_files==0,"visual AABB query does not read scene payloads")
	var h:=reader.load_header()
	var bake:Resource=load("res://scripts/land/baked_land.gd").new()
	for key in SPLIT.HEADER_FIELDS:
		if key!="source_meta":bake.set(key,h[key])
	var land=bake.land()
	var dress=load("res://scripts/land/dress.gd")
	var kinds:Dictionary={}
	for k in dress.chosen(land):kinds[k.name]=k
	var sample_roles:Dictionary={}
	for id in ids:
		var row:Dictionary=index.descriptor(id)
		if not sample_roles.has(row.kind):sample_roles[row.kind]=id
	# Select one actual complete row per original kind, preserving its source
	# variant and transform buffer; only those independent buckets decode.
	var selected:Array=[]
	for kind in sample_roles:
		var id:String=sample_roles[kind]
		var row:Dictionary=index.descriptor(id)
		var q:=index.row_payload(id)
		check(q.size()==3 and q[0]==row.variant and q[2].size()==row.instances and q[1].size()==20*row.instances,"exact selected native scatter row "+kind)
		if q.size()==3:selected.append([id,q])
	check(reader.stats().mesh_files==0 and reader.stats().scatter_files<=selected.size() and reader.stats().scatter_files<reader.manifest().scatter_rows.size(),"selected scatter decodes only its independent bucket(s), no near meshes")
	print("SCATTER_INDEX_SELECTED ",selected.size()," of ",ids.size()," ",reader.stats())
	# Independent ordinary source comparison (loaded only now, for QA).
	var master:=ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP);master.ours()
	var compare:=NATIVE.new()
	for pair in selected:
		var id:String=pair[0];var q:Array=pair[1];var row:Dictionary=index.descriptor(id)
		var ordinal:=int(id.get_slice(":",id.get_slice_count(":")-1))
		check(compare._stored_equal(master.strewn[row.kind][ordinal],q),"selected row exact ordinary filtered master "+row.kind)
	if index.is_lower():
		# Real lower publication only. High prepared base rows still lack
		# its separately verified special tread/Bee Bowl append authority.
		var lower_root:=Node3D.new();var ordinary_root:=Node3D.new()
		var things= dress.make_things(land,lower_root);var ordinary= dress.make_things(master.land(),ordinary_root)
		var subtotal:=0
		for pair in selected:
			var id:String=pair[0];var q:Array=pair[1];var row:Dictionary=index.descriptor(id)
			var k:Dictionary=kinds[row.kind]
			var ordinal:=int(id.get_slice(":",id.get_slice_count(":")-1))
			dress.put_batch(land,lower_root,things,k,q,dress.material(land,k),row.bounds)
			dress.put_batch(master.land(),ordinary_root,ordinary,k,master.strewn[row.kind][ordinal],dress.material(master.land(),k),row.bounds)
			subtotal+=q[2].size()
		check(things.list.size()==subtotal and ordinary.list.size()==subtotal,"actual original Things source instance count for selected rows")
		check(things._next_shape_index==ordinary._next_shape_index and things._next_shape_index>0,"actual original native Things shape count for selected rows")
		var actual_shapes:=PhysicsServer3D.body_get_shape_count(things.get_rid())
		var ref_shapes:=PhysicsServer3D.body_get_shape_count(ordinary.get_rid())
		check(actual_shapes==ref_shapes and actual_shapes==things._next_shape_index,"actual PhysicsServer shape registration count exact")
		var shape_match:=true
		for i in actual_shapes:
			if PhysicsServer3D.body_get_shape_transform(things.get_rid(),i)!=PhysicsServer3D.body_get_shape_transform(ordinary.get_rid(),i):shape_match=false
			var a_shape:=PhysicsServer3D.body_get_shape(things.get_rid(),i);var b_shape:=PhysicsServer3D.body_get_shape(ordinary.get_rid(),i)
			if PhysicsServer3D.shape_get_type(a_shape)!=PhysicsServer3D.shape_get_type(b_shape) or PhysicsServer3D.shape_get_data(a_shape)!=PhysicsServer3D.shape_get_data(b_shape):shape_match=false
		check(shape_match,"actual original PhysicsServer shape types/data/transforms exact")
		var matches:=true
		for i in things.list.size():
			var a:Array=things.list[i];var b:Array=ordinary.list[i]
			if a[0].name!=b[0].name or a[3]!=b[3] or a[4]!=b[4] or a[5]!=b[5]:matches=false
		check(matches,"actual native Things variant/order/transform/snow records exact")
		lower_root.free();ordinary_root.free()
	else:check(master.has_meta("prepared_high_audit"),"prepared high base audited separately, no claimed special append publication")
	print("SLOPE SCATTER INDEX QA ",checks-fails,"/",checks)
	quit(0 if fails==0 else 1)
