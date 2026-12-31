extends SceneTree
## Native data-only proof. Run against isolated author-stage files in exact
## package paths; no signature/manifest is fabricated. The normal exported
## verification entry point must refuse this source-only fixture.
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const AUTHOR=preload("res://tools/land/bound_slope_inventory.gd")
const VERIFY=preload("res://scripts/world/verified_world_stream_package.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
var passes:=0
var failures:=0
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
	if ok:passes+=1
	else:failures+=1;printerr("FAIL ",label)
func _run():
	if not OS.is_debug_build() or OS.has_feature("template") or not "--qa-bound-split-data" in OS.get_cmdline_user_args():quit(2);return
	check(VERIFY.new().split_data("lower")==null,"unverified existing package refuses")
	for owner in ["lower","high"]:
		var found:=AUTHOR.collect(owner)
		check(not found.is_empty(),owner+" actual immutable source inventory")
		if found.is_empty():continue
		check(found.actual_native_host_verified==false,"author data remains unsigned")
		var record:Dictionary=found.record;var allow:Dictionary=found.artifacts;var source_sha:String=record.source_sha
		var data=DATA.open_bound_data(owner,record,allow,source_sha)
		check(data!=null,owner+" exact binding open")
		if data==null:continue
		var metrics:Dictionary=data.metrics()
		check(metrics.split.index_files==1 and metrics.split.header_files==1 and metrics.split.mesh_files==0 and metrics.split.scatter_files==0 and metrics.plain_files==0 and metrics.split.retained_meshes==0,owner+" opens only header/index")
		var header:Resource=data.header_bake()
		check(header.cells.is_empty() and header.strewn.is_empty() and header.h.size()==header.w*header.d and data.land()!=null,owner+" original header backed land")
		var native:Resource=ResourceLoader.load(DATA.LOWER if owner=="lower" else DATA.HIGH,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
		check(PREP._hash([header.w,header.d,header.step,header.from,header.h,header.lies,header.maps,header.order,header.notes])==PREP._hash([native.w,native.d,native.step,native.from,native.h,native.lies,native.maps,native.order,native.notes]),owner+" original exact header")
		check(data.cell_count()==native.cells.size(),owner+" exact compact count")
		check(header.get_meta(PREP.META,{})==native.get_meta(PREP.META,{}),owner+" exact prepared metadata")
		var last:int=data.cell_count()-1
		var pair:Array=data.near_pair(last)
		check(pair.size()==2 and PREP._hash(pair)==PREP._hash(native.cells[last]),owner+" exact cold restored near/plain")
		var plain:ArrayMesh=data.plain_mesh(0)
		check(plain!=null and PREP._hash(plain)==PREP._hash(native.cells[0][1]),owner+" exact independent original skyline")
		var scatter:Array=data.raw_scatter(0)
		var same:=not scatter.is_empty()
		for row in scatter:
			same=same and PREP._hash(row[2])==PREP._hash(native.strewn[row[0]][row[1]])
		check(same,owner+" exact source scatter row")
		metrics=data.metrics()
		check(metrics.split.mesh_files==1 and metrics.split.scatter_files==1 and metrics.plain_files==1 and metrics.split.retained_meshes==0 and metrics.split.retained_scatter==0,owner+" one lazy read each; no payload retained by reader")
		native=null;pair=[];plain=null;scatter=[]
		var rel:String="terrain_split/"+owner+"/split/"
		var bad:Dictionary=allow.duplicate(true);bad.erase(rel+"mesh_00000.res")
		check(DATA.open_bound_data(owner,record,bad,source_sha)==null,owner+" missing cold mesh")
		bad=allow.duplicate(true);bad[rel+"scatter_00000.res"].sha256="0".repeat(64)
		check(DATA.open_bound_data(owner,record,bad,source_sha)==null,owner+" changed scatter digest")
		bad=allow.duplicate(true);bad[rel+"header.res"].bytes+=1
		check(DATA.open_bound_data(owner,record,bad,source_sha)==null,owner+" wrong size")
		bad=allow.duplicate(true);bad[rel+"duplicate.res"]=allow[rel+"mesh_00000.res"]
		check(DATA.open_bound_data(owner,record,bad,source_sha)==null,owner+" duplicate/unexpected inventory artifact")
		var rec:Dictionary=record.duplicate(true);rec.split_index_sha=record.plain_index_sha
		check(DATA.open_bound_data(owner,rec,allow,source_sha)==null,owner+" swapped index identity")
		check(DATA.open_bound_data(owner,record,allow,"0".repeat(64))==null,owner+" wrong source")
		check(DATA.open_bound_data("high" if owner=="lower" else "lower",record,allow,source_sha)==null,owner+" cross-owner/source mismatch")
		check(DATA.open_bound_data("../"+owner,record,allow,source_sha)==null,owner+" path injection refused")
		rec=record.duplicate(true);rec.mesh_cells+=1
		check(DATA.open_bound_data(owner,rec,allow,source_sha)==null,owner+" wrong cell count")
		# Separate disposable source fixture mode. Never write to a
		# release package or existing user project.
		if "--qa-bound-corrupt-disposable" in OS.get_cmdline_user_args() and FileAccess.file_exists("res://bound_data_disposable_qa.marker"):
			var cold_path:String=DATA.ROOT+rel+"mesh_00000.res"
			var original:=FileAccess.get_file_as_bytes(cold_path)
			var wrong:=FileAccess.open(cold_path,FileAccess.WRITE)
			if not original.is_empty() and wrong!=null:
				wrong.store_buffer(PackedByteArray([1,2,3]));wrong.close()
				var cold=DATA.open_bound_data(owner,record,allow,source_sha)
				var denied:bool=cold!=null and cold.near_pair(0).is_empty() and cold.metrics().split.mesh_files==0
				var restore:=FileAccess.open(cold_path,FileAccess.WRITE)
				if restore!=null:restore.store_buffer(original);restore.close()
				check(denied,owner+" actual cold corrupt bytes refused without eager decode")
				check(FileAccess.get_sha256(cold_path)==allow[rel+"mesh_00000.res"].sha256,owner+" restored original fixture bytes")
			else:check(false,owner+" disposable fixture corruption setup")
	print("BOUND SLOPE DATA QA ",passes,"/",passes+failures)
	quit(0 if failures==0 else 1)
