extends SceneTree
## Author the original plain skyline independently of near mesh data.
## No physical certificate, no gameplay integration, no source edits.
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const PLAIN=preload("res://scripts/land/slope_plain_reader.gd")
const NATIVE=preload("res://tools/land/baked_cell_pack.gd")
func _initialize():call_deferred("_run")
func _run()->void:
	var args:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		var row:=arg.split("=",true,1)
		if row.size()==2:args[row[0]]=row[1]
	var source:String=args.get("source","");var input:String=args.get("split","");var split_sha:String=args.get("split_sha","");var out:String=args.get("out","")
	var native:=NATIVE.new();var split:=SPLIT.new()
	if not native._safe_output(out) or not split.open_index(source,input,split_sha,0):quit(2);return
	var stage:=out+".staging"
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(out)) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(stage)) or FileAccess.file_exists(out):quit(2);return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(stage))!=OK:quit(2);return
	var plan:=split.manifest();var rows:Array=[]
	for i in plan.mesh_rows.size():
		var pair:=split.load_mesh(i)
		if pair.size()!=2:print(native._failure("missing original pair",stage));quit(1);return
		var plain:ArrayMesh=pair[1]
		var key:String=plan.mesh_rows[i].key
		var path:=stage.path_join("plain_%05d.res"%i)
		var artifact:=Resource.new()
		artifact.set_meta("schema",PLAIN.SCHEMA);artifact.set_meta("split_index_sha",split_sha);artifact.set_meta("source_sha",plan.source_sha);artifact.set_meta("ordinal",i);artifact.set_meta("key",key);artifact.set_meta("mesh",plain.duplicate_deep(Resource.DEEP_DUPLICATE_ALL))
		if not native._save_bundle(artifact,path):print(native._failure("plain save failed",stage));quit(1);return
		var restore:=SPLIT._resource(path)
		if restore==null or not restore.get_meta("mesh",null) is ArrayMesh or not native.exact_mesh(plain,restore.get_meta("mesh")):
			print(native._failure("native plain mismatch",stage));quit(1);return
		rows.append({"ordinal":i,"key":key,"bounds":plain.get_aabb(),"surfaces":plain.get_surface_count(),"path":path.get_file(),"bytes":SPLIT.file_size(path),"sha256":FileAccess.get_sha256(path)})
	var index:=Resource.new();index.set_meta("slope_plain",{"schema":PLAIN.SCHEMA,"source_sha":plan.source_sha,"generation":plan.generation,"split_index_sha":split_sha,"rows":rows,"native_route_certificate":false,"admission_owner_verified":false})
	var path:=stage.path_join("index.res")
	if not native._save_bundle(index,path):print(native._failure("plain index failure",stage));quit(1);return
	var digest:=FileAccess.get_sha256(path);var reader:=PLAIN.new()
	if not reader.open(split,split_sha,stage,digest):print(native._failure("plain index validation failure",stage));quit(1);return
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(stage),ProjectSettings.globalize_path(out))!=OK:print(native._failure("plain publish failure",stage));quit(1);return
	print("SLOPE PLAIN INDEX ",{"ok":true,"cells":rows.size(),"index_sha":digest,"out":out,"source_sha":plan.source_sha})
	quit(0)
