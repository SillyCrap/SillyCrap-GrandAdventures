extends SceneTree
func _initialize():run.call_deferred()
func run():
	var fine=load("res://scripts/visual/how_fine.gd")
	fine.lite=true;fine.handheld=1
	load("res://scripts/mats.gd").set_handheld_materials(true)
	var tool=load("res://tools/land/shipped_bound_split_payloads.gd")
	var scope:Dictionary={"split_payloads":{},"split_scatter_footprints":{},"split_dependencies":{}}
	for owner in ["lower","high"]:
		var audit:Dictionary=tool.audit_owner(owner)
		if audit.is_empty() or audit.actual_native_host_verified!=false:print("TYPED SPLIT FAIL actual source ",owner);quit(1);return
		scope.split_payloads[owner]=audit.record;scope.split_scatter_footprints[owner]=audit.footprint
		scope.split_dependencies[owner]=audit.dependency
		print("TYPED SPLIT PASS actual ",owner," mesh=",audit.record.mesh_cells," raw scatter=",audit.record.scatter_cells," footprint rows=",audit.footprint.row_count," immutable candidate files=",audit.artifacts.size()," project dependencies=",audit.dependency.dependency_sha256.size())
	if tool.audit_scope(scope).size()!=2:print("TYPED SPLIT FAIL closed scope");quit(1);return
	var bad=scope.duplicate(true);bad.split_payloads.lower.mesh_cells+=1
	if not tool.audit_scope(bad).is_empty():print("TYPED SPLIT FAIL false cell count");quit(1);return
	bad=scope.duplicate(true);bad.split_scatter_footprints.high.path="terrain_split/lower/scatter_footprints.res"
	if not tool.audit_scope(bad).is_empty():print("TYPED SPLIT FAIL owner path swap");quit(1);return
	bad=scope.duplicate(true);bad.split_scatter_footprints.lower.sha256="0".repeat(64)
	if not tool.audit_scope(bad).is_empty():print("TYPED SPLIT FAIL false footprint digest");quit(1);return
	bad=scope.duplicate(true);bad.split_scatter_footprints.erase("high")
	if not tool.audit_scope(bad).is_empty():print("TYPED SPLIT FAIL omitted footprint owner");quit(1);return
	bad=scope.duplicate(true);bad.split_dependencies.lower.dependency_sha256["user://fake-private.res"]="0".repeat(64)
	if not tool.audit_scope(bad).is_empty():print("TYPED SPLIT FAIL mutable dependency");quit(1);return
	bad=scope.duplicate(true);bad.split_dependencies.high.source_bytes+=1
	if not tool.audit_scope(bad).is_empty():print("TYPED SPLIT FAIL source byte count");quit(1);return
	var fake_manifest={"artifacts":{},"profile":{"os":"Linux","lite":true,"plain":true,"handheld":1},"source_commit":"0".repeat(40)}
	var false_draft={"schema":1,"actual_native_host_verified":false,"scope":scope}
	if not tool.add_to_manifest(fake_manifest,"user://never-write",func(_src,_stage,_rel,_manifest):return true,false_draft).is_empty() or not fake_manifest.artifacts.is_empty():print("TYPED SPLIT FAIL false draft could copy");quit(1);return
	print("TYPED SPLIT SOURCE AUDIT 10/10, native host authority NOT granted")
	quit(0)
