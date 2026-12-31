extends SceneTree
## Author-only audit of existing scatter-batch stream's actual exact
## footprint generator against independent split source data. No combined
## physical admission; unresolved origins are reported, never moved.
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const NATIVE=preload("res://tools/land/baked_cell_pack.gd")
class TerrainIndex extends Node3D:
	var reader
	var prefix:String
	var boxes:Dictionary={}
	var keys:PackedStringArray=[]
	func setup(r):
		reader=r;var plan:Dictionary=r.manifest();prefix=plan.generation+":"
		for row in plan.mesh_rows:
			var key:=prefix+String(row.key);boxes[key]=row.bounds;keys.append(key)
	func interested(at:Vector3,radius:float)->PackedStringArray:
		var out:=PackedStringArray()
		for ordinal in reader.nearby(at,radius):out.append(keys[ordinal])
		out.sort() # Exact ordering of the existing CellStream spatial API.
		return out
	func bounds(id:String)->AABB:return boxes.get(id,AABB())
func _initialize():call_deferred("_run")
func _run()->void:
	var args:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		var v:=arg.split("=",true,1)
		if v.size()==2:args[v[0]]=v[1]
	var source:String=args.get("source","");var directory:String=args.get("split","");var split_sha:String=args.get("split_sha","")
	var out:String=args.get("out","")
	if not out.begins_with("user://") or not out.ends_with(".res") or out.contains("..") or FileAccess.file_exists(out):quit(2);return
	var reader:=SPLIT.new()
	if not reader.open_index(source,directory,split_sha,0):quit(1);return
	var p:=reader.manifest();var h:=reader.load_header()
	if h.is_empty():quit(1);return
	var fine=load("res://scripts/visual/how_fine.gd")
	fine.lite=args.get("lite","0")=="1"
	load("res://scripts/mats.gd").set_handheld_materials(args.get("plain","0")=="1")
	var bake:Resource=load("res://scripts/land/baked_land.gd").new()
	for field in SPLIT.HEADER_FIELDS:
		if field!="source_meta":bake.set(field,h[field])
	for key in h.source_meta:bake.set_meta(key,h.source_meta[key])
	var allrows:Dictionary={};var original_positions:Dictionary={}
	for k in p.scatter_kinds:
		var rows:Array=[];rows.resize(k[1]);allrows[k[0]]=rows;original_positions[k[0]]=rows.duplicate()
	for bucket in p.scatter_rows.size():
		var rows:=reader.load_scatter(bucket)
		if rows.is_empty():quit(1);return
		for i in rows.size():
			var row:Array=rows[i];allrows[row[0]][row[1]]=row[2];original_positions[row[0]][row[1]]=[bucket,i]
	bake.strewn=allrows.duplicate(true)
	bake.ours()
	var sown:Dictionary=bake.strewn
	var land=bake.land()
	var dress=load("res://scripts/land/dress.gd")
	var terrain:=TerrainIndex.new();terrain.setup(reader)
	# Explicit unowned source origin audit; this is the current exact native
	# configure contract, independent from far visual footprints.
	var unowned:=0;var unowned_rows:=0;var samples:Array=[]
	for kind in sown:
		for ordinal in sown[kind].size():
			var missed:=false
			for at in sown[kind][ordinal][2]:
				if not terrain.interested(at[0].origin,0.0).is_empty():continue
				unowned+=1;missed=true
				if samples.size()<10:samples.append([kind,ordinal,at[0].origin])
			if missed:unowned_rows+=1
	print("SCATTER NATIVE ORIGIN AUDIT unowned=",unowned," rows=",unowned_rows," samples=",samples)
	var stream=load("res://scripts/land/scatter_batch_stream.gd").new()
	var chosen:Array=dress.chosen(land)
	var native_ok:bool=stream.configure(land,sown,terrain,chosen)
	print("SCATTER NATIVE CONFIGURE ",native_ok," rows=",stream._rows.size())
	if not native_ok:
		stream.free();terrain.free();quit(3);return
	# Extract metadata-only exact native visual/physical footprints, row
	# ordering and terrain dependencies. No data is granted host authority.
	# Source raw rows removed by ours() require a translation to their old
	# index; use the actual original filter on one row, never infer by origin.
	var exact:=NATIVE.new();var source_map:Dictionary={}
	for kind in allrows:
		var kept:=0
		for i in allrows[kind].size():
			var one:Resource=load("res://scripts/land/baked_land.gd").new()
			one.w=bake.w;one.d=bake.d;one.from=bake.from;one.step=bake.step;one.notes=bake.notes
			if h.source_meta.has("ours"):one.set_meta("ours",h.source_meta.ours)
			one.strewn={kind:[allrows[kind][i]]};one.ours()
			if one.strewn[kind].is_empty():continue
			if kept>=sown[kind].size() or not exact._stored_equal(one.strewn[kind][0],sown[kind][kept]):
				print("SCATTER retained identity mismatch ",kind," ",i);stream.free();terrain.free();quit(1);return
			source_map[kind+":"+str(kept)]={"original":i,"location":original_positions[kind][i]}
			kept+=1
		if kept!=sown[kind].size():quit(1);return
	var rows:Dictionary={}
	for key in stream._rows:
		var original:Dictionary=source_map[key];var row:Dictionary=stream._rows[key]
		rows[key]={"kind":row.kind.name,"variant":row.source[0],"instances":row.source[2].size(),"original":original.original,"location":original.location,"bounds":row.bounds,"physical_bounds":row.physical_bounds,"deps":row.deps,"far":float(row.kind.get("far",120.0))+dress.CELL*0.7}
	var identity:Dictionary=load("res://scripts/land/slope_scatter_index.gd").native_identity()
	if identity.is_empty():quit(1);return
	var artifact:=Resource.new()
	artifact.set_meta("slope_scatter_footprints",{"schema":1,"native_identity":identity,"source_sha":p.source_sha,"split_index_sha":split_sha,"generation":p.generation,"lite":fine.lite,"plain":fine.plain_materials(),"rows":rows,"native_route_certificate":false,"admission_owner_verified":false})
	if not exact._save_bundle(artifact,out):quit(1);return
	print("SCATTER FOOTPRINT INDEX rows=",rows.size()," sha=",FileAccess.get_sha256(out)," out=",out)
	stream.free();terrain.free();quit(0)
