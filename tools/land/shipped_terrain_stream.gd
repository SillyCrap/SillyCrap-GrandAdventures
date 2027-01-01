extends RefCounted
## Source-only final author adapter. Raw survey and prepared draft flags remain
## false. An independently produced actual native host certificate is required
## before copying any artifact into a signed release allowlist. Never turns
## draft authority flags on, and never reads a mutable release user:// file.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const MODES=preload("res://scripts/world/stream_mode_scope.gd")
const LOWER_DRAFT:="user://lower-actual-authoring.draft.res"
const HIGH_DRAFT:="user://high-actual-authoring.draft.res"
const PREPARED:="user://high-prepared-audit.prepared-draft.res"
const CERT:="user://world_stream_host_certified.res"
const REPORT:="user://world_stream_host_native_acceptance.log"
const REGISTRY:="user://world_stream_checkpoint_registry.draft.res"
const REL:={"lower":"terrain_stream/lower_actual_manifest.res","high":"terrain_stream/high_actual_manifest.res","prepared":"terrain_stream/high_prepared.res","certificate":"terrain_stream/host_admission.res","registry":"terrain_stream/checkpoint_registry.res"}
const BUCKETS:=["spawn","continue","transport","route","camera"]
func _hash_valid(s:String)->bool:
	if s.length()!=64:return false
	for c in s:
		if not c in "0123456789abcdef":return false
	return true
func _finite_points(rows:Variant)->bool:
	if not rows is Array:return false
	for point in rows:
		if not point is Vector3 or not point.is_finite():return false
	return true
func inspect_survey(draft:Resource,source_path:String,bake:Resource,expected_mutated:bool)->Dictionary:
	if OS.has_feature("template") or draft==null or bake==null:return {}
	var plan=draft.get_meta("plan",{});var survey=draft.get_meta("survey",{})
	var sha=FileAccess.get_sha256(source_path)
	if not _hash_valid(sha) or not plan is Dictionary or not survey is Dictionary:return {}
	if not plan.has_all(["schema","source_sha","generation","grid_keys","required","probes","native_route_certificate","admission_owner_verified","lead_radius","auto_interest"]) or not survey.has_all(["rows","missing_probes","unassigned","runtime_geometry_mutated"]):return {}
	if plan.schema!=1 or plan.source_sha!=sha or plan.generation!=source_path.get_file()+":"+sha or plan.native_route_certificate!=false or plan.admission_owner_verified!=false:return {}
	if survey.runtime_geometry_mutated!=expected_mutated or not plan.grid_keys is PackedStringArray or not plan.probes is Dictionary or not plan.required is Dictionary or not survey.unassigned is Dictionary or not survey.rows is Array or not survey.missing_probes is PackedStringArray:return {}
	if plan.grid_keys.size()!=bake.cells.size() or survey.rows.size()!=bake.cells.size() or bake.cells.is_empty():return {}
	for bucket in BUCKETS:
		if not _finite_points(plan.required.get(bucket,null)) or not _finite_points(survey.unassigned.get(bucket,null)):return {}
	var keys:={}
	var missing:=PackedStringArray()
	var triangles:=0
	var probes:=0
	for i in bake.cells.size():
		var pair=bake.cells[i];var row=survey.rows[i]
		if not pair is Array or pair.size()!=2 or not pair[0] is ArrayMesh or not pair[1] is ArrayMesh or not row is Dictionary or not row.has_all(["key","shape_index","bounds","matches","triangles"]):return {}
		var box:AABB=pair[0].get_aabb().merge(pair[1].get_aabb())
		var key="compact_%d@%.3f,%.3f,%.3f,%.3f"%[i,box.position.x,box.position.z,box.end.x,box.end.z]
		var n:int=pair[0].get_faces().size()/3
		if key!=plan.grid_keys[i] or row.key!=key or int(row.shape_index)!=i or row.bounds!=box or int(row.triangles)!=n or keys.has(key) or n<=0:return {}
		keys[key]=true;triangles+=n
		if not row.matches is Array:return {}
		if not plan.probes.has(key):
			if not row.matches.is_empty():return {}
			missing.append(key);continue
		var rays=plan.probes[key]
		if not rays is Array or rays.is_empty() or rays.size()!=row.matches.size():return {}
		for j in rays.size():
			var ray=rays[j];var match_=row.matches[j]
			if not ray is Array or ray.size()!=2 or not _finite_points(ray) or not match_ is Dictionary or not match_.has_all(["shape_index","triangle_sample","at","face_index"]):return {}
			if int(match_.shape_index)!=i or int(match_.triangle_sample)<0 or int(match_.triangle_sample)>=n or not match_.at is Vector3 or not match_.at.is_finite() or not box.grow(.08).has_point(match_.at):return {}
			probes+=1
	for key in plan.probes:
		if not keys.has(key):return {}
	if missing!=survey.missing_probes:return {}
	var digest=PREP._hash([plan,survey.rows,survey.missing_probes,survey.unassigned,survey.runtime_geometry_mutated])
	if not _hash_valid(digest):return {}
	# Certificate carries typed active config, not guessed route authority from
	# this geometry-only validation. All native draft flags remain false.
	return {"source":source_path,"source_sha":sha,"survey_digest":digest,"cells":bake.cells.size(),"triangles":triangles,"native_probe_records":probes,"missing_probe_cells":missing.size(),"runtime_geometry_mutated":expected_mutated}
func inspect_prepared(prepared:Resource)->Dictionary:
	if OS.has_feature("template") or not PREP.verify_draft(prepared):return {}
	var meta=prepared.get_meta(PREP.META)
	var components=PREP.components(prepared)
	if components.is_empty() or components!=meta.components:return {}
	return {"identity":meta.identity,"components":components,"bowl_trees_included":false,"native_route_certificate":false,"admission_owner_verified":false}
func _active_ok(active:Variant)->bool:
	if not active is Dictionary or active.get("schema",0)!=1 or active.get("host_verified",false)!=true or not active.get("seats") is Array or not active.get("pins") is Array or not active.get("cameras") is Array:return false
	# Canonical native typed data only; no serialized object/Callable injection.
	return _hash_valid(PREP._hash(active))
func _owner_ok(owner:Variant)->bool:
	if not owner is String:return false
	if owner in ["lower","high"]:return true
	if not owner.begins_with("independent:"):return false
	var path=owner.trim_prefix("independent:")
	return not path.is_empty() and not path.contains("..") and not path.contains("@") and not path.begins_with("/") and not path.contains(":")
func inspect_registry(registry:Resource,source_commit:String)->Dictionary:
	if OS.has_feature("template") or registry==null:return {}
	var r=registry.get_meta("checkpoint_registry_v1",{})
	if not r is Dictionary or not r.has_all(["schema","pads","owners","home_points","home_owners","companion_returns","source_commit","engine_hash","actual_native_host_verified"]):return {}
	# Registry is a native observation draft. Only the independent combined
	# host certificate approves this exact byte hash; never rewrite its flag.
	if r.schema!=1 or r.actual_native_host_verified!=false or r.source_commit!=source_commit or source_commit.length()!=40 or r.engine_hash!=Engine.get_version_info().hash:return {}
	if not r.pads is Dictionary or not r.owners is Dictionary or r.pads.is_empty() or r.pads.size()!=r.owners.size() or not r.companion_returns is Dictionary:return {}
	if not r.home_points is PackedVector3Array or r.home_points.size()!=5 or not r.home_owners is Array or r.home_owners.size()!=5:return {}
	for i in 5:
		if not r.home_points[i].is_finite() or not _owner_ok(r.home_owners[i]):return {}
	for key in r.pads:
		if not key is Vector3i or not r.owners.has(key) or not r.pads[key] is PackedVector3Array or not r.owners[key] is Array:return {}
		var points=r.pads[key];var owners=r.owners[key]
		if points.is_empty() or points.size()>5 or points.size()!=owners.size():return {}
		for i in points.size():
			if not points[i].is_finite() or not _owner_ok(owners[i]):return {}
	for key in r.companion_returns:
		if not key is Vector3i or not r.pads.has(key):return {}
		var row=r.companion_returns[key]
		if not row is Dictionary or not row.has_all(["at","owner"]) or not row.at is Vector3 or not row.at.is_finite() or not _owner_ok(row.owner):return {}
	if not _hash_valid(PREP._hash(r)):return {}
	return r
func _cert_ok(c:Dictionary,manifest:Dictionary,low:Dictionary,high:Dictionary,prepared:Dictionary)->bool:
	if not c.has_all(["schema","actual_native_host_verified","source_commit","engine_hash","profile","lower_draft_sha","high_draft_sha","prepared_sha","lower_survey_digest","high_survey_digest","prepared_fingerprint","lower_active","high_active","native_report_sha","host_contract","scope"]):return false
	if c.schema!=1 or c.actual_native_host_verified!=true or c.source_commit!=manifest.get("source_commit","") or str(c.source_commit).length()!=40 or c.engine_hash!=Engine.get_version_info().hash:return false
	if not c.profile is Dictionary or c.profile!=manifest.profile:return false
	if c.lower_draft_sha!=FileAccess.get_sha256(LOWER_DRAFT) or c.high_draft_sha!=FileAccess.get_sha256(HIGH_DRAFT) or c.prepared_sha!=FileAccess.get_sha256(PREPARED):return false
	if c.lower_survey_digest!=low.survey_digest or c.high_survey_digest!=high.survey_digest or c.prepared_fingerprint!=prepared.identity.fingerprint:return false
	if not _hash_valid(c.native_report_sha) or FileAccess.get_sha256(REPORT)!=c.native_report_sha or c.host_contract!="physical_xyz_terrain_scatter_transport_and_checkpoint_v1":return false
	var scope=c.scope
	if not scope is Dictionary or not scope.has_all(["supported_modes","unsupported_modes","tested_seats","tested_mode_seats","tested_routes","owner_registry","checkpoint_registry_sha"]) or not scope.supported_modes is Array or scope.supported_modes.is_empty() or not scope.unsupported_modes is Array or not scope.tested_routes is Array or scope.tested_routes.is_empty() or not scope.owner_registry is Dictionary or scope.owner_registry.is_empty() or not _hash_valid(scope.checkpoint_registry_sha):return false
	if not MODES.valid(scope):return false
	for seat in scope.tested_seats:
		if not seat is int or seat<1 or seat>5:return false
	# MODES.valid above requires exact, canonical, independently tested
	# LAN mode/count rows; no implicit activation from offline evidence.
	var ordered_seats:={}
	for seat in scope.tested_seats:
		if ordered_seats.has(seat):return false
		ordered_seats[seat]=true
	if FileAccess.get_sha256(REGISTRY)!=scope.checkpoint_registry_sha:return false
	var registry=inspect_registry(ResourceLoader.load(REGISTRY,"Resource",ResourceLoader.CACHE_MODE_IGNORE),c.source_commit)
	if registry.is_empty():return false
	if MODES.permits(scope,"offline_continue",1) and registry.companion_returns.is_empty():return false
	for route in scope.tested_routes:
		if not route is String or route.is_empty():return false
	if not scope.owner_registry.has_all(["lower","high"]) or scope.owner_registry.lower!=low.source_sha or scope.owner_registry.high!=high.source_sha:return false
	for owner in scope.owner_registry:
		if not owner is String or owner.is_empty() or not scope.owner_registry[owner] is String or not _hash_valid(scope.owner_registry[owner]):return false
	if not _hash_valid(PREP._hash(scope)):return false
	return _active_ok(c.lower_active) and _active_ok(c.high_active)
func add_to_manifest(manifest:Dictionary,stage:String,copy_exact:Callable,host_certified:bool)->bool:
	if OS.has_feature("template") or not host_certified or not manifest.get("profile") is Dictionary or not manifest.get("artifacts") is Dictionary or manifest.has("terrain_stream") or not copy_exact.is_valid():return false
	if not manifest.profile.get("os","") in ["Linux","Windows"]:return false
	var low_draft=ResourceLoader.load(LOWER_DRAFT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var high_draft=ResourceLoader.load(HIGH_DRAFT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var actual_low=ResourceLoader.load(LOWER.FILE,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var actual_prepared=ResourceLoader.load(PREPARED,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	var p=inspect_prepared(actual_prepared)
	if p.is_empty():return false
	var low=inspect_survey(low_draft,LOWER.FILE,actual_low,false)
	var high=inspect_survey(high_draft,PREP.SOURCE,actual_prepared,true)
	if low.is_empty() or high.is_empty() or not FileAccess.file_exists(CERT):return false
	var cr=ResourceLoader.load(CERT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var c=cr.get_meta("world_stream_host_certificate",{}) if cr!=null else {}
	if not c is Dictionary or not _cert_ok(c,manifest,low,high,p):return false
	var paths={"lower":LOWER_DRAFT,"high":HIGH_DRAFT,"prepared":PREPARED,"certificate":CERT,"registry":REGISTRY}
	for key in paths:
		if manifest.artifacts.has(REL[key]):return false
	for key in paths:
		if not copy_exact.call(paths[key],stage,REL[key],manifest) or manifest.artifacts.get(REL[key],{}).get("sha256","")!=FileAccess.get_sha256(paths[key]):return false
	# Optional newer compact split contract. A partial field set is a
	# hard author refusal, not a reason to silently ship ordinary authority
	# under a split-certified label. Original packages have no split scope.
	var has_regions:bool=c.scope.has("bound_region_owners")
	var has_split:bool=c.scope.has("split_payloads") or c.scope.has("split_scatter_footprints") or c.scope.has("split_dependencies") or has_regions
	var split_summary:Dictionary={}
	var region_summary:Dictionary={}
	if has_split:
		if not c.scope.has_all(["split_payloads","split_scatter_footprints","split_dependencies"]) or not manifest.get("author_tools") is Dictionary:return false
		var split_writer=load("res://tools/land/shipped_bound_split_payloads.gd")
		split_summary=split_writer.add_to_manifest(manifest,stage,copy_exact,c)
		if split_summary.is_empty() or not has_regions or c.scope.get("bound_region_contract")!="typed_native_selected_regions_v1":return false
		var region_writer=load("res://tools/land/shipped_bound_region_owners.gd")
		region_summary=region_writer.add_to_manifest(manifest,stage,copy_exact,c)
		if region_summary.is_empty():return false
		for path in ["res://tools/land/shipped_bound_region_owners.gd","res://tools/land/shipped_bound_split_payloads.gd","res://tools/land/bound_slope_inventory.gd","res://tools/land/slope_split_author.gd","res://tools/land/pack_slope_plain.gd","res://tools/land/slope_scatter_footprint_author.gd"]:
			var hash:=FileAccess.get_sha256(path)
			if not _hash_valid(hash):return false
			manifest.author_tools[path]=hash
	# JSON manifest stores only fixed scalar identity. Complete typed plans,
	# probe vectors, cut identity and active config live in verified .res files.
	manifest["terrain_stream"]={"source_commit":c.source_commit,"host_contract":c.host_contract,"host_certified":true,"native_report_sha":c.native_report_sha,"checkpoint_registry_sha":c.scope.checkpoint_registry_sha,"scope_digest":PREP._hash(c.scope),"supported_modes":c.scope.supported_modes,"unsupported_modes":c.scope.unsupported_modes,"tested_seats":c.scope.tested_seats,"tested_mode_seats":c.scope.tested_mode_seats,"tested_routes":c.scope.tested_routes,"owner_registry":c.scope.owner_registry,"lower":low,"high":high,"prepared_fingerprint":p.identity.fingerprint,"prepared_components":p.components,"paths":REL,"author_source_sha":FileAccess.get_sha256("res://tools/land/shipped_terrain_stream.gd")}
	if c.scope.has("tested_lan_host_rosters"):manifest["terrain_stream"]["tested_lan_host_rosters"]=c.scope.tested_lan_host_rosters
	if has_split:manifest["terrain_stream"]["bound_split_author_scope"]=split_summary
	if has_regions:manifest["terrain_stream"]["bound_region_author_scope"]=region_summary
	return true
