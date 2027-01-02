extends RefCounted
## Immutable compiled physical-stream admission. PackageCache validates the
## embedded compiled signature and exact final import profile before this
## adapter sees any owner. No source scans, user://, CLI promotion, or
## partial package activation. The same admitted gate survives later wakes.
const PACKAGE=preload("res://scripts/land/cache/package_cache.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const MODES=preload("res://scripts/world/stream_mode_scope.gd")
const WINDOWS_PREVIEW=preload("res://scripts/world/windows_preview_scope.gd")
const ANDROID_PREVIEW=preload("res://scripts/world/android_preview_scope.gd")
const CONTRACT="physical_xyz_terrain_scatter_transport_and_checkpoint_v1"
const COMBINED="combined_physical_xyz_terrain_cave_building_v1"
const LOWER="res://assets/land/lower_slopes.res"
const PATHS={"lower":"terrain_stream/lower_actual_manifest.res","high":"terrain_stream/high_actual_manifest.res","prepared":"terrain_stream/high_prepared.res","certificate":"terrain_stream/host_admission.res","registry":"terrain_stream/checkpoint_registry.res"}
const CAVE="caves/queen_hall_v1.res"
const BUILDING_CERT="building_proxies/owner_certificate.res"
const REGIONS={"LanternTown":["LanternInn","NoodleHouse","BoozeShop","DumplingShop","MilkBar","MusicShop","HatShop","WeedShop","GloveShop","CanalHouse","LanternMaker","HillHouse1","HillTeahouse","HillHouse2","HillHouse3"],"JadeValley":["HillHouse1","HillHouse2","LanternWorkshop","HillTeahouse","HillHouse3"],"HoneyBog":["ToadstoolTeahouse"]}
var error:=""
var _gate
var _profile:Dictionary={}
var _base:Dictionary={}
var _scope:Dictionary={}
var _registry:Dictionary={}
var _prepared_record:Dictionary={}
var _keys:Dictionary={}
var _owner_rows:Dictionary={}
var _verified:=false
var _windows_preview:=false
var _android_preview:=false
var _prepared_checked:Resource
var _selected_split_active:Dictionary={}
var _split_bindings:Dictionary={}
var _bound_data_cache:Dictionary={}
const BOUND_REGIONS={"named_checkpoints":"bound_named_checkpoint_qa","bowl":"bound_bowl_append_cold_qa","bog":"bound_bog_owner_qa","jade":"bound_jade_owner_qa","fixed_high":"bound_fixed_land_qa","highlake":"bound_highlake_owner_qa","mine":"bound_mine_owner_qa"}
var _bound_region_bindings:Dictionary={}
var _bound_region_selected:Dictionary={}
var _bound_native_profile:Dictionary={}
var _bound_native_report_sha:=""
var _bound_source_commit:=""

func _reject(reason:String)->bool:
	_verified=false;_windows_preview=false;_android_preview=false;_base.clear();_scope.clear();_registry.clear();_profile.clear();_keys.clear();_owner_rows.clear();_prepared_record.clear();_prepared_checked=null;_selected_split_active.clear();_split_bindings.clear();_bound_data_cache.clear();_bound_region_bindings.clear();_bound_region_selected.clear();_bound_native_profile.clear();_bound_native_report_sha="";_bound_source_commit="";_gate=null;error=reason
	return false
func _hash_valid(s:Variant,n:=64)->bool:
	if not s is String or s.length()!=n:return false
	for c in s:
		if not c in "0123456789abcdef":return false
	return true
# The signed certificate stores a native integer, whereas JSON deserializes
# numeric fields as floats. Compare only this exact numeric representation;
# all other typed keys and values must remain identical to the certificate.
func _profile_matches(certificate:Variant,manifest:Variant)->bool:
	if not certificate is Dictionary or not manifest is Dictionary:return false
	var expected=["engine_hash","engine_string","game_version","os","arch","features","lite","plain","handheld"]
	if certificate.size()!=expected.size() or manifest.size()!=expected.size() or not certificate.has_all(expected) or not manifest.has_all(expected):return false
	for key in ["engine_hash","engine_string","game_version","os","arch"]:
		if not certificate[key] is String or not manifest[key] is String or certificate[key]!=manifest[key]:return false
	for key in ["lite","plain"]:
		if not certificate[key] is bool or not manifest[key] is bool or certificate[key]!=manifest[key]:return false
	if not certificate.features is Array or not manifest.features is Array or certificate.features.size()!=manifest.features.size():return false
	for i in certificate.features.size():
		if not certificate.features[i] is String or not manifest.features[i] is String or certificate.features[i]!=manifest.features[i]:return false
	if not certificate.handheld is int:return false
	var n=manifest.handheld
	return (n is int or n is float) and is_finite(float(n)) and float(n)==float(certificate.handheld)
func _owner_ok(owner:Variant)->bool:
	if not owner is String:return false
	if owner in ["lower","high"]:return true
	if not owner.begins_with("independent:"):return false
	var p:String=owner.trim_prefix("independent:")
	return not p.is_empty() and not p.contains("..") and not p.contains("@") and not p.begins_with("/") and not p.contains(":")
func _registry_ok(r:Dictionary,source:String)->bool:
	if not r.has_all(["schema","pads","owners","home_points","home_owners","companion_returns","source_commit","engine_hash","actual_native_host_verified"]):return false
	if r.schema!=1 or r.actual_native_host_verified!=false or r.source_commit!=source or r.engine_hash!=Engine.get_version_info().hash:return false
	if not r.pads is Dictionary or not r.owners is Dictionary or r.pads.is_empty() or r.pads.size()!=r.owners.size() or not r.companion_returns is Dictionary:return false
	if not r.home_points is PackedVector3Array or r.home_points.size()!=5 or not r.home_owners is Array or r.home_owners.size()!=5:return false
	for i in 5:
		if not r.home_points[i].is_finite() or not _owner_ok(r.home_owners[i]):return false
	for k in r.pads:
		if not k is Vector3i or not r.pads[k] is PackedVector3Array or not r.owners.get(k) is Array:return false
		var points=r.pads[k];var owners=r.owners[k]
		if points.is_empty() or points.size()>5 or points.size()!=owners.size():return false
		for i in points.size():
			if not points[i].is_finite() or not _owner_ok(owners[i]):return false
	for k in r.companion_returns:
		var row=r.companion_returns[k]
		if not r.pads.has(k) or not row is Dictionary or not row.get("at") is Vector3 or not row.at.is_finite() or not _owner_ok(row.get("owner")):return false
		if row.has("kind") or row.has("pad_index"):
			if row.size()!=4 or row.get("kind")!="surveyed_pad" or row.get("pad_index")!=2 or r.pads[k].size()!=5 or row.at!=r.pads[k][2] or row.owner!=r.owners[k][2]:return false
	return not PREP._hash(r).is_empty()
func _active_ok(a:Variant)->bool:
	return a is Dictionary and a.get("schema",0)==1 and a.get("host_verified",false)==true and a.get("seats") is Array and a.get("pins") is Array and a.get("cameras") is Array and _hash_valid(PREP._hash(a))
func _scope_ok(s:Variant,terrain:Dictionary,combined:Dictionary)->bool:
	if not s is Dictionary or not s.has_all(["supported_modes","unsupported_modes","tested_seats","tested_mode_seats","tested_routes","owner_registry","checkpoint_registry_sha"]):return false
	if not _hash_valid(s.checkpoint_registry_sha) or PREP._hash(s)!=terrain.get("scope_digest","") or terrain.get("scope_digest")!=combined.get("scope_digest"):return false
	if not MODES.matches_manifest(s,terrain) or not MODES.matches_manifest(s,combined):return false
	for name in ["tested_routes","owner_registry"]:
		if s[name]!=terrain.get(name) or s[name]!=combined.get(name):return false
	if not s.supported_modes is Array or s.supported_modes.is_empty() or not s.unsupported_modes is Array or not s.tested_seats is Array or s.tested_seats.is_empty() or not s.tested_routes is Array or s.tested_routes.is_empty() or not s.owner_registry is Dictionary:return false
	# The same exact scope validator is used by the author and reader.
	# LAN is permitted only for a sealed independently tested mode/count.
	if not MODES.valid(s):return false
	var seen={}
	for seat in s.tested_seats:
		if not seat is int or seat<1 or seat>5 or seen.has(seat):return false
		seen[seat]=true
	for route in s.tested_routes:
		if not route is String or route.is_empty():return false
	for owner in ["lower","high","queen_hall","building_proxy_certificate"]:
		if not _hash_valid(s.owner_registry.get(owner)):return false
	return true
func _artifact_sha(rel:String)->String:
	if _gate==null or _gate.artifact_path(rel).is_empty():return ""
	return str(_gate._manifest.artifacts[rel].sha256)
func _load(rel:String,meta:String)->Dictionary:
	var artifact=_gate.load_artifact(rel)
	if artifact==null:return {}
	var row=artifact.get_meta(meta,{})
	return row if row is Dictionary else {}
func _plan(rel:String,record:Dictionary,certificate_digest:String,source:String,mutated:bool)->Dictionary:
	var draft=_gate.load_artifact(rel)
	if draft==null:return {}
	var p=draft.get_meta("plan",{});var survey=draft.get_meta("survey",{})
	if not p is Dictionary or not survey is Dictionary or not p.has_all(["schema","source_sha","generation","grid_keys","required","probes","native_route_certificate","admission_owner_verified","lead_radius","auto_interest"]) or not survey.has_all(["rows","missing_probes","unassigned","runtime_geometry_mutated"]):return {}
	if p.schema!=1 or p.source_sha!=source or p.generation!=(PREP.SOURCE.get_file() if mutated else LOWER.get_file())+":"+source or p.native_route_certificate!=false or p.admission_owner_verified!=false or survey.runtime_geometry_mutated!=mutated:return {}
	if not p.grid_keys is PackedStringArray or not survey.rows is Array or p.grid_keys.is_empty() or p.grid_keys.size()!=survey.rows.size() or p.grid_keys.size()!=int(record.get("cells",0)):return {}
	if not p.probes is Dictionary or not p.required is Dictionary or not survey.missing_probes is PackedStringArray or not survey.unassigned is Dictionary:return {}
	if record.get("source_sha")!=source or record.get("runtime_geometry_mutated")!=mutated or record.get("survey_digest")!=certificate_digest:return {}
	if PREP._hash([p,survey.rows,survey.missing_probes,survey.unassigned,survey.runtime_geometry_mutated])!=certificate_digest:return {}
	return p.duplicate(true)
func _building_ok(m:Dictionary,scope:Dictionary,source:String)->bool:
	var b=m.get("building_proxy_owners",{})
	if not b is Dictionary or b.get("host_certified")!=true or b.get("expanded_admission")!=true or b.get("host_contract")!="swept_xyz_and_explicit_destination_v1" or b.get("certificate")!=BUILDING_CERT or b.get("scope_flags")!={"LanternTown":true,"JadeValley":true,"HoneyBog":true}:return false
	if _artifact_sha(BUILDING_CERT)!=scope.owner_registry.building_proxy_certificate:return false
	var c=_load(BUILDING_CERT,"building_proxy_host_certificate")
	if c.get("schema")!=1 or c.get("actual_native_host_verified")!=true or c.get("source_commit")!=source or c.get("engine_hash")!=Engine.get_version_info().hash or not _profile_matches(c.get("profile"),m.profile) or c.get("source")!=m.building_source or c.get("scope_flags")!=b.scope_flags or c.get("native_report_sha")!=b.get("native_report_sha") or c.get("host_contract")!="physical_xyz_and_explicit_portal_destinations_v1":return false
	var expected={}
	for region in REGIONS:
		for name in REGIONS[region]:expected[region+"/"+name]=true
	var records=b.get("owners",{});var owners=c.get("owners",{})
	if not records is Dictionary or not owners is Dictionary or records.size()!=expected.size() or owners.size()!=expected.size():return false
	for name in expected:
		var row=records.get(name,{});var original=owners.get(name,{})
		if not row is Dictionary or not original is Dictionary or not _hash_valid(row.get("key")) or original.get("key")!=row.key or row.get("source")!=m.building_source or not _hash_valid(original.get("plan_sha")):return false
		var parts:String=name;var path=original.get("relative_path","")
		if not path is String or path.contains("..") or path.contains("@") or not path.begins_with(parts.get_slice("/",0)+"/") or not path.ends_with("/"+parts.get_slice("/",1)):return false
		var t=original.get("transform")
		if not t is Transform3D or not t.origin.is_finite() or not t.basis.x.is_finite() or not t.basis.y.is_finite() or not t.basis.z.is_finite() or t.basis.determinant()<=.0001:return false
		if row.get("artifact")!="building_proxies/"+row.key+".res" or row.get("full_artifact")!="buildings/"+row.key+".res" or int(row.get("proxy_version",0))!=1 or int(row.get("full_version",0))!=3 or int(row.get("shapes",0))<=0:return false
		# Hash full payload bytes now but do not decode near, door, collision or
		# material resources before the later actual building-owner admission.
		if _artifact_sha(row.artifact).is_empty() or _artifact_sha(row.full_artifact).is_empty():return false
		if _keys.has(row.key):return false
		_keys[row.key]=row.duplicate(true)
		_owner_rows[name]=original.duplicate(true)
	return true
func _cave(m:Dictionary,scope:Dictionary)->Resource:
	var cave_owners=m.get("cave_owners",{})
	if not cave_owners is Dictionary:return null
	var row=cave_owners.get("queen_hall",{})
	if not row is Dictionary or row.get("host_certified")!=true or row.get("host_contract")!="swept_xyz_and_explicit_destination_v1" or row.get("artifact")!=CAVE or _artifact_sha(CAVE)!=scope.owner_registry.queen_hall:return null
	var a=_gate.load_artifact(CAVE)
	if a==null:return null
	var mobile:bool=m.profile.get("lite",false)
	var p=a.get_meta("queen_cave_mobile_stream" if mobile else "queen_cave_stream",{})
	if not p is Dictionary or not p.get("faces") is PackedVector3Array:return null
	for key in ["schema","cut_z","sources","faces_sha","resident_triangles","deep_triangles","backface","hall_triangles","hall_blocks","proxy_triangles","proxy_blocks"]:
		if p.get(key)!=row.get(key):return null
	if not p.sources is Dictionary:return null
	for filename in (["solid.res","rock_light_hall.res","rock_light_down.res","spots.res"] if mobile else ["solid.res","rock_hall.res","rock_light_hall.res","rock_down.res","spots.res"]):
		if not _hash_valid(p.sources.get(filename)) or FileAccess.get_sha256("res://assets/models/hive/"+filename)!=p.sources[filename]:return null
	if p.faces.size()!=3*(p.resident_triangles+p.deep_triangles):return null
	var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(p.faces))
	if h.finish().hex_encode()!=p.faces_sha:return null
	if not p.get("hall_bounds") is AABB:return null
	var box:AABB=p.hall_bounds
	var reported=row.get("hall_bounds",[])
	var exact=[box.position.x,box.position.y,box.position.z,box.size.x,box.size.y,box.size.z]
	if not reported is Array or reported.size()!=6:return null
	for i in 6:
		if not reported[i] is float and not reported[i] is int or not is_equal_approx(float(reported[i]),float(exact[i])):return null
	return a
func profile_compatible(lite:bool,plain:bool,handheld:int)->bool:
	if _profile.is_empty() or _profile.get("lite")!=lite or _profile.get("plain")!=plain:return false
	var original:=int(_profile.get("handheld",-999))
	# Desktop full-material Auto(-1) to explicit Full(0) is the same
	# authored build. Never reopen a different immutable profile or claim
	# Lite/Plain(1) can use this original full-resolution physical pack.
	return original==handheld or not plain and OS.get_name() in ["Linux","Windows"] and original in [-1,0] and handheld in [-1,0]
# A true preview permit verifies the signed *portable* contract; it is not
# proof that Windows hardware has passed the reference Linux route tests.
func windows_preview_active()->bool:return _windows_preview and is_verified_for_stream()
func android_preview_active()->bool:return _android_preview and is_verified_for_stream()
# A genuine Full(0) desktop package is verified via the existing Auto
# (-1) alternate at the title. Resolve the actual saved Full/Auto preference
# once before construction so all ordinary readers use that exact same gate.
# No legacy, Lite/Plain, cross-platform or unverified profile may request it.
static func desktop_full_resolution_needed(profile:Dictionary,lite:bool,plain:bool,handheld:int,platform:String,quality:int)->bool:
	if not platform in ["Linux","Windows"] or profile.get("os")!=platform or lite or plain or handheld!=-1 or not quality in [0,2]:return false
	if profile.get("lite")!=false or profile.get("plain")!=false:return false
	var authored:Variant=profile.get("handheld")
	return (authored is int or authored is float) and authored==0
func needs_desktop_full_resolution(quality:int)->bool:
	return is_verified_for_stream() and desktop_full_resolution_needed(_profile,FINE.lite,FINE.plain_materials(),FINE.handheld,OS.get_name(),quality)

func is_verified_for_stream()->bool:
	return _verified and _gate!=null and _gate.ready() and profile_compatible(FINE.lite,FINE.plain_materials(),FINE.handheld)
func verify_prepared(prepared:Resource)->bool:
	if not is_verified_for_stream() or prepared==null:return false
	if prepared==_prepared_checked:return true
	if prepared.resource_path!=_base.get("prepared_path") or not prepared.has_meta(PREP.META):return false
	var meta=prepared.get_meta(PREP.META)
	if not meta is Dictionary or meta.get("native_route_certificate",true) or meta.get("admission_owner_verified",true) or meta.get("bowl_trees_included",true):return false
	var id=meta.get("identity",{})
	if not id is Dictionary or id.get("schema")!=PREP.SCHEMA or id.get("source")!=PREP.SOURCE or id.get("source_sha")!=_scope.owner_registry.high or id.get("fingerprint")!=_prepared_record.get("prepared_fingerprint"):return false
	var ver=Engine.get_version_info()
	if id.get("engine")!={"major":ver.major,"minor":ver.minor,"patch":ver.patch,"hash":ver.hash} or id.get("under")!=PREP.UNDER or id.get("steep")!=PREP.STEEP or id.get("cut_segments")!=load("res://scripts/world/mountain_rock.gd").bee_lantis():return false
	var unsigned=id.duplicate(true);unsigned.erase("fingerprint")
	if PREP._hash(unsigned)!=id.fingerprint:return false
	var components=PREP.components(prepared)
	if components.is_empty() or components!=meta.get("components") or components!=_prepared_record.get("prepared_components"):return false
	_prepared_checked=prepared
	return true
static func native_desktop_profile_allowed(platform:String,deck_pack:bool,lite:bool,plain:bool,handheld:int)->bool:
	if deck_pack:return platform=="Linux" and lite and plain and handheld==1
	return platform in ["Linux","Windows"] and not lite and not plain and handheld in [-1,0]

func open(lite:bool,plain:bool,handheld:int)->bool:
	if _verified:return profile_compatible(lite,plain,handheld)
	var android_requested:=ANDROID_PREVIEW.requested()
	var android_portable=load("res://scripts/world/android_portable_stream_scope.gd")
	var windows_portable=load("res://scripts/world/windows_portable_stream_scope.gd")
	var android_portable_requested:bool=android_portable!=null and android_portable.requested()
	var windows_portable_requested:bool=windows_portable!=null and windows_portable.requested()
	if not OS.has_feature("template"):return _reject("not compiled")
	if android_requested or android_portable_requested:
		if not lite or not plain or handheld!=1:return _reject("not exact Android lite/plain quality")
	elif not native_desktop_profile_allowed(OS.get_name(),FINE.deck_native_profile(),lite,plain,handheld):return _reject("not supported compiled desktop/Deck quality")
	_gate=PACKAGE.shared(lite,plain,handheld)
	var gate_error:=""
	if _gate==null:
		gate_error=PACKAGE.shared_rejection_reason(lite,plain,handheld)
		if handheld in [-1,0]:
			var alternate:=-1 if handheld==0 else 0
			_gate=PACKAGE.shared(lite,plain,alternate)
			if _gate==null:
				var alternate_error:=PACKAGE.shared_rejection_reason(lite,plain,alternate)
				if alternate_error!=gate_error:gate_error+="; alternate quality: "+alternate_error
	if _gate==null or not _gate.ready():return _reject("immutable package gate rejected: "+gate_error)
	var m:Dictionary=_gate._manifest
	_profile=m.profile.duplicate(true)
	if not profile_compatible(lite,plain,handheld):return _reject("not exact package profile")
	var preview:=false
	var mobile_preview:=false
	var portable:=false
	if m.has("android_portable_stream") or m.has("windows_portable_stream"):
		if m.has("android_portable_stream") and m.has("windows_portable_stream") or m.has(ANDROID_PREVIEW.MARKER) or m.has(WINDOWS_PREVIEW.MARKER):return _reject("conflicting portable targets")
		var is_android:bool=m.has("android_portable_stream")
		var helper=android_portable if is_android else windows_portable
		var marker_name:String="android_portable_stream" if is_android else "windows_portable_stream"
		if helper==null or not helper.runtime_target_allowed(lite,plain,handheld):return _reject("portable target/runtime quality mismatch")
		var evidence:Dictionary=helper.inspect(m)
		if evidence.is_empty():return _reject("portable exact native reference inventory mismatch")
		var marker:Dictionary=m[marker_name]
		if _artifact_sha(PATHS.certificate)!=marker.reference_host_sha or _artifact_sha(BUILDING_CERT)!=marker.reference_building_sha:return _reject("portable source host certificate bytes mismatch")
		m=m.duplicate(false)
		for key in evidence:m[key]=evidence[key]
		portable=true
	elif android_portable_requested or windows_portable_requested:return _reject("portable target manifest missing")
	elif m.has(ANDROID_PREVIEW.MARKER):
		if not android_requested or m.has(WINDOWS_PREVIEW.MARKER):return _reject("Android hardware preview not selected")
		var mobile_reference:=ANDROID_PREVIEW.inspect(m)
		if mobile_reference.is_empty():return _reject("Android portable reference or target inventory mismatch")
		var mobile_marker:Dictionary=m[ANDROID_PREVIEW.MARKER]
		if _artifact_sha(PATHS.certificate)!=mobile_marker.reference_host_sha or _artifact_sha(BUILDING_CERT)!=mobile_marker.reference_building_sha:return _reject("Android Linux reference certificate bytes mismatch")
		m=m.duplicate(false)
		for key in mobile_reference:m[key]=mobile_reference[key]
		mobile_preview=true
	elif android_requested:return _reject("Android preview package missing")
	elif m.has(WINDOWS_PREVIEW.MARKER):
		if not WINDOWS_PREVIEW.requested():return _reject("Windows hardware preview not selected")
		var reference:=WINDOWS_PREVIEW.inspect(m)
		if reference.is_empty():return _reject("Windows portable reference or target inventory mismatch")
		var marker:Dictionary=m[WINDOWS_PREVIEW.MARKER]
		if _artifact_sha(PATHS.certificate)!=marker.reference_host_sha or _artifact_sha(BUILDING_CERT)!=marker.reference_building_sha:return _reject("Windows Linux reference certificate bytes mismatch")
		# Read-only local evidence view. Keep the original immutable target
		# PackageCache, Windows profile, import/artifact inventory and signature.
		# The unchanged Linux certificates are validated only as Linux evidence.
		m=m.duplicate(false)
		for key in reference:m[key]=reference[key]
		preview=true
	elif WINDOWS_PREVIEW.requested():return _reject("Windows preview package missing")
	var combined=m.get("physical_stream_profile",{});var terrain=m.get("terrain_stream",{});var source=m.get("source_commit","")
	if not _hash_valid(source,40) or not combined is Dictionary or combined.get("schema")!=1 or combined.get("host_contract")!=COMBINED or combined.get("source_commit")!=source or not terrain is Dictionary or terrain.get("source_commit")!=source or terrain.get("host_contract")!=CONTRACT or terrain.get("host_certified")!=true or terrain.get("paths")!=PATHS:return _reject("not jointly certified")
	var c=_load(PATHS.certificate,"world_stream_host_certificate")
	if c.get("schema")!=1 or c.get("actual_native_host_verified")!=true or c.get("source_commit")!=source or c.get("host_contract")!=CONTRACT or c.get("engine_hash")!=Engine.get_version_info().hash or not _profile_matches(c.get("profile"),m.profile) or c.get("native_report_sha")!=terrain.get("native_report_sha") or not _hash_valid(c.get("native_report_sha")):return _reject("host certificate mismatch")
	if not _scope_ok(c.get("scope"),terrain,combined) or not _active_ok(c.get("lower_active")) or not _active_ok(c.get("high_active")):return _reject("host scope mismatch")
	_scope=c.scope.duplicate(true)
	if _artifact_sha(PATHS.registry)!=_scope.checkpoint_registry_sha or terrain.get("checkpoint_registry_sha")!=_scope.checkpoint_registry_sha:return _reject("checkpoint registry bytes mismatch")
	_registry=_load(PATHS.registry,"checkpoint_registry_v1")
	if not _registry_ok(_registry,source) or (MODES.permits(_scope,"offline_continue",1) and _registry.companion_returns.is_empty()):return _reject("checkpoint registry mismatch")
	if _artifact_sha(PATHS.lower)!=c.get("lower_draft_sha") or _artifact_sha(PATHS.high)!=c.get("high_draft_sha") or _artifact_sha(PATHS.prepared)!=c.get("prepared_sha") or c.get("prepared_fingerprint")!=terrain.get("prepared_fingerprint"):return _reject("terrain artifact identity mismatch")
	if FileAccess.get_sha256(LOWER)!=_scope.owner_registry.lower or FileAccess.get_sha256(PREP.SOURCE)!=_scope.owner_registry.high:return _reject("original terrain identity mismatch")
	if not terrain.get("lower") is Dictionary or not terrain.get("high") is Dictionary or not _hash_valid(c.get("lower_survey_digest")) or not _hash_valid(c.get("high_survey_digest")) or not _hash_valid(c.get("prepared_fingerprint")):return _reject("invalid signed survey identity")
	var lower=_plan(PATHS.lower,terrain.lower,c.lower_survey_digest,_scope.owner_registry.lower,false)
	var high=_plan(PATHS.high,terrain.high,c.high_survey_digest,_scope.owner_registry.high,true)
	if lower.is_empty() or high.is_empty():return _reject("raw native survey mismatch")
	for p in [lower,high]:
		# Exact tested host activation policy, in memory only after authority.
		p.schema=2;p.native_route_certificate=true;p.admission_owner_verified=true;p.lead_radius=48.;p.vertical_lead=40.;p.auto_interest=false
	high.generation="prepared-high:"+c.prepared_fingerprint;high.source_sha=c.prepared_sha
	if not _building_ok(m,_scope,source):return _reject("physical building owner mismatch")
	var cave=_cave(m,_scope)
	if cave==null:return _reject("physical cave owner mismatch")
	_prepared_record=terrain.duplicate(true)
	_base={"lower_plan":lower,"high_plan":high,"lower_active":c.lower_active.duplicate(true),"high_active":c.high_active.duplicate(true),"prepared_path":_gate.artifact_path(PATHS.prepared),"cave_artifact":cave,"cave_host_verified":true,"building_options":{"runtime_admission":true,"expanded_admission":true,"jade_admission":true,"bog_admission":true}}
	_verified=true;_windows_preview=preview;_android_preview=mobile_preview;error=""
	_bound_native_profile=c.profile.duplicate(true);_bound_native_report_sha=c.native_report_sha;_bound_source_commit=source
	var claims_split:=_scope.has("split_payloads") or _scope.has("split_scatter_footprints") or _scope.has("split_dependencies") or _scope.has("bound_region_owners")
	if portable and not claims_split:return _reject("portable target must contain complete typed split/region owners")
	if claims_split:
		if preview or mobile_preview:return _reject("split physical contract not available in preview")
		if _scope.get("bound_region_contract")!="typed_native_selected_regions_v1":return _reject("no closed independently certified native selected region contract")
		for owner in ["lower","high"]:
			var data=split_data(owner)
			if data==null:return _reject("split immutable data owner refused "+owner)
			var scatter=load("res://scripts/land/slope_scatter_index.gd").new()
			if not scatter.open_certified(data._split,self,owner):return _reject("split immutable scatter owner refused "+owner)
		# Complete regional scope is independently sealed, distinct from the split cell data.
		if not _verify_region_inventory():return _reject("certified native region owner inventory incomplete")
		# This only recognizes the genuinely certified closed data contract.
		# Actual selected detached construction, live owner/native support
		# census and initial Main handoff are still mandatory. A refusal at
		# any stage returns to the ordinary original world path.
	# Do not decode high until a real selected physical world needs it.
	# Host loads the verified path once; verify_prepared checks its complete
	# exact typed cut and native geometry before any detached publication.
	return true
func base_config()->Dictionary:
	if not is_verified_for_stream():return {}
	var result=_base.duplicate(true)
	result["verified_package"]=self;result["verify_prepared"]=verify_prepared
	result.building_options["verified_proxy_provider"]=building_proxy
	result.building_options["verified_full_provider"]=building_payload
	return result
func registry()->Dictionary:return _registry.duplicate(true) if is_verified_for_stream() else {}
func permits_mode(mode:String,count:int)->bool:
	return is_verified_for_stream() and MODES.permits(_scope,mode,count)
func permits_lan_host_roster(local:int,total:int)->bool:
	return is_verified_for_stream() and MODES.permits_lan_host_roster(_scope,local,total)
func selection(request:Dictionary,game)->Dictionary:
	if not is_verified_for_stream():return {"stream":false,"reason":error,"config":{}}
	var scope=_scope.duplicate(true);scope.schema=1;scope.host_contract=CONTRACT
	var result:Dictionary=load("res://scripts/world/world_stream_title_selection.gd").decide(request,scope,registry(),base_config(),game,true)
	_selected_split_active.clear();_bound_region_selected.clear()
	if result.get("stream",false) and _scope.has("split_payloads"):
		var chosen:Dictionary=result.get("config",{})
		for owner in ["lower","high"]:
			var active=chosen.get(owner+"_active")
			if not _active_ok(active):_selected_split_active.clear();return result
			_selected_split_active[owner]=active.duplicate(true)
		_bound_region_selected={"mode":result.mode,"arrival_mode":result.arrival_mode,"positions":result.positions.duplicate(true),"companion":result.companion.duplicate(true),"seats":result.seats.duplicate(),"active":_selected_split_active.duplicate(true),"durable_complete":result.arrival_mode=="offline_fresh","durable_keys":[],"durable_points":[],"pending_bear":false,"opening_pending_ok":result.arrival_mode=="offline_fresh"}
		if result.arrival_mode=="offline_continue":
			var save=load("res://scripts/save_game.gd")
			var view:Dictionary=load("res://scripts/world/save_arrival_preview.gd").selected(result.slot_id,[1,2,3,4,5],game,Vector3.INF,_registry.pads)
			if view.get("ok",false) and view.get("all_have_survey",false) and view.get("save_sha256") == result.save_sha256:
				for row in view.rows:
					_bound_region_selected.durable_keys.append(row.center_key)
					_bound_region_selected.durable_points.append(row.pad_candidate)
				_bound_region_selected.durable_complete=view.rows.size()==5
			var progress:Variant=save._slot_record(result.slot_id).get("progress",{})
			var bear:Variant=progress.get("checkpoint_bear",{}) if progress is Dictionary else null
			_bound_region_selected.pending_bear=not bear is Dictionary or not bear.get("pending",[]).is_empty() or not bear.get("proposed_slots",[]).is_empty() or int(bear.get("retry_slot",0))>0
			var opening:Variant=progress.get("opening_chapter") if progress is Dictionary else null
			_bound_region_selected.opening_pending_ok=_bound_region_selected.durable_complete and opening is Dictionary and opening.get("version")==1 and opening.get("stage")=="initial_ambush" and opening.get("route_leg")==0 and opening.get("early_cave_seen",false)==false
	return result

## A future certified runtime receives only the plan already approved by
## this package and the actual selected title request's active interest.
## No caller-supplied plan, mode, active interest or boolean is accepted.
func bound_split_construction(owner:String)->Dictionary:
	if bound_split_owner_binding(owner).is_empty() or _selected_split_active.size()!=2 or not _selected_split_active.has(owner):return {}
	var plan:Dictionary=_base.get(owner+"_plan",{})
	var active:Dictionary=_selected_split_active[owner]
	if plan.get("native_route_certificate")!=true or plan.get("admission_owner_verified")!=true or not _active_ok(active):return {}
	return {"plan":plan.duplicate(true),"active":active.duplicate(true)}
func building_source()->String:return _gate.building_source() if is_verified_for_stream() else ""
func building_proxy(key:String)->Resource:
	if not is_verified_for_stream() or not _keys.has(key):return null
	var r=_gate.load_artifact(_keys[key].artifact)
	if r==null or r.get_meta("version",-1)!=1 or r.get_meta("key","")!=key or r.get_meta("source","")!=building_source():return null
	return r
func building_payload(key:String,version:int,source:String)->Dictionary:
	if not is_verified_for_stream() or not _keys.has(key) or version!=3 or source!=building_source():return {}
	return _gate.building_payload(key,version,source)

## Attached owner identity, not merely artifact availability. The actual
## authored scene may have changed a placement or fallen back to ordinary
## generation; such a mismatch cannot grant partial adventure dispatch.
# The actual owner has a different signed payload on Android/plain mobile.
# Use the exact metadata namespace from prepare(), not desktop evidence.
static func live_cave_payload_matches(artifact:Resource,proof:Variant,mobile:bool,owner_mobile:bool)->bool:
	if artifact==null or mobile!=owner_mobile or not proof is Dictionary:return false
	var payload=artifact.get_meta("queen_cave_mobile_stream" if mobile else "queen_cave_stream",{})
	if not payload is Dictionary or not payload.has_all(["faces_sha","sources"]) or not proof.has_all(["faces_sha","sources"]):return false
	if not payload.faces_sha is String or payload.faces_sha.length()!=64 or not payload.sources is Dictionary or payload.sources.is_empty():return false
	return proof.faces_sha==payload.faces_sha and proof.sources==payload.sources

var live_owner_reason:=""

func _live_owner_refused(reason:String)->bool:
	live_owner_reason=reason
	return false

func verify_live_owners(level:Node3D,buildings:Array,caves:Array,publishing:Node=null)->bool:
	live_owner_reason=""
	if not is_verified_for_stream() or not is_instance_valid(level) or not level.is_inside_tree() or level.get_script()==null or level.get_script().resource_path!="res://scripts/level.gd" or _owner_rows.size()!=21 or caves.size()!=1:return _live_owner_refused("provider/profile census: %d buildings, %d caves"%[buildings.size(),caves.size()])
	var expected_ids:Dictionary=_owner_rows.duplicate()
	if claims_bound_split():
		if not is_instance_valid(level.valley):return _live_owner_refused("missing actual Valley")
		for pair in [["jade","JadeValley",level.valley.cold_jade_qa],["bog","HoneyBog",level.valley.cold_bog_qa]]:
			var adapter=pair[2]
			if not is_instance_valid(adapter):continue
			if not level.is_ancestor_of(adapter) or not adapter.runtime_allowed() or bound_region_binding(pair[0]).is_empty():return _live_owner_refused("unauthenticated delayed region "+pair[0])
			if adapter==publishing:
				if adapter.state!=adapter.State.MOUNTING:return _live_owner_refused("unready published region "+pair[0])
			elif adapter.state!=adapter.State.READY:
				for id in _owner_rows:
					if id.begins_with(pair[1]+"/"):expected_ids.erase(id)
	if buildings.size()!=expected_ids.size():return _live_owner_refused("authenticated resident building census %d/%d"%[buildings.size(),expected_ids.size()])
	var seen={};var bake=load("res://scripts/buildings/assembly_bake.gd")
	for n in buildings:
		if not is_instance_valid(n) or not n is Node3D or not level.is_ancestor_of(n) or n.get_script()==null or n.get_script().resource_path!="res://scripts/world/building_stream_owner.gd":return _live_owner_refused("building owner identity")
		var region=n.get_parent()
		if not is_instance_valid(region) or not REGIONS.has(str(region.name)) or not level.is_ancestor_of(region):return _live_owner_refused("building region identity")
		var authentic=level.get("town")
		if str(region.name)!="LanternTown":
			var valley=level.get("valley")
			if not is_instance_valid(valley):return _live_owner_refused("valley identity")
			authentic=valley.get("jade") if str(region.name)=="JadeValley" else valley.get("bog")
		if authentic!=region:return _live_owner_refused("authored region identity")
		var id=str(region.name)+"/"+str(n.name)
		if seen.has(id) or not expected_ids.has(id):return _live_owner_refused("unknown or duplicate building "+id)
		seen[id]=true
		var expected=_owner_rows[id];var order=n.get_meta("order",null)
		if str(region.get_parent().get_path_to(n))!=expected.relative_path or n.global_transform!=expected.transform or n.get("_key")!=expected.key or not order is Dictionary or not bake.pure(order) or bake._digest(order)!=expected.plan_sha:return _live_owner_refused("building transform/key/plan "+id)
		var record=_keys[expected.key];var box:Variant=n.get("_local_bounds")
		if not box is AABB or int(n.get("_expected_shapes"))!=int(record.shapes):return _live_owner_refused("building shape count "+id)
		var reported=record.get("bounds",[]);var exact=[box.position.x,box.position.y,box.position.z,box.size.x,box.size.y,box.size.z]
		if not reported is Array or reported.size()!=6:return _live_owner_refused("building bound record "+id)
		for i in 6:
			if not is_equal_approx(float(reported[i]),float(exact[i])):return _live_owner_refused("building bound "+id)
	var cave=caves[0]
	if not is_instance_valid(cave) or not cave is Node3D or not level.is_ancestor_of(cave) or cave.get_script()==null or cave.get_script().resource_path!="res://scripts/world/queen_cave_stream_owner.gd":return _live_owner_refused("cave owner identity")
	var actual=cave.get("cave");var proof=cave.get("_proof")
	if not is_instance_valid(actual) or not level.is_ancestor_of(actual) or cave.get_parent()!=actual or actual.transform!=Transform3D(Basis.IDENTITY,load("res://scripts/bee_cave_passage.gd").CHAMBER):return _live_owner_refused("original cave transform")
	if not live_cave_payload_matches(_base.cave_artifact,proof,_profile.get("lite",false),cave.get("_mobile_profile")):return _live_owner_refused("cave profile/source/face proof")
	return true

## Internal read-only owner binding from the actual immutable and fully
## verified compiled package. No caller-supplied path, user cache, source
## digest or editor probe can confer a bound split identity.
func bound_split_owner_binding(owner:String)->Dictionary:
	if not OS.has_feature("template") or not is_verified_for_stream() or _windows_preview or _android_preview or owner not in ["lower","high"]:return {}
	# Immutable package bytes and exact signed authority are checked once;
	# construction may ask for the same typed binding several times.
	if _split_bindings.has(owner):return _split_bindings[owner].duplicate(true)
	var payloads=_scope.get("split_payloads")
	var footprints=_scope.get("split_scatter_footprints")
	var dependencies=_scope.get("split_dependencies")
	for group in [payloads,footprints,dependencies]:
		if not group is Dictionary or group.size()!=2 or not group.has_all(["lower","high"]):return {}
	var record=payloads[owner];var fp=footprints[owner];var dep=dependencies[owner]
	if not record is Dictionary or record.size()!=5 or not record.has_all(["source_sha","split_index_sha","plain_index_sha","mesh_cells","scatter_cells"]):return {}
	if not fp is Dictionary or fp.size()!=5 or not fp.has_all(["path","sha256","bytes","native_identity","row_count"]):return {}
	if not dep is Dictionary or dep.size()!=5 or not dep.has_all(["source_path","source_sha","source_bytes","generation","dependency_sha256"]):return {}
	var source_path:=LOWER if owner=="lower" else PACKAGE.ROOT+PATHS.prepared
	var expected:String=_scope.owner_registry.lower if owner=="lower" else _base.high_plan.source_sha
	if not _hash_valid(expected) or record.source_sha!=expected or dep.source_sha!=expected or dep.source_path!=source_path or dep.generation!=source_path.get_file().get_basename()+":"+expected:return {}
	if not dep.source_bytes is int or dep.source_bytes<=0:return {}
	var raw=FileAccess.open(source_path,FileAccess.READ)
	if raw==null or raw.get_length()!=dep.source_bytes or FileAccess.get_sha256(source_path)!=expected:return {}
	if not _hash_valid(record.split_index_sha) or not _hash_valid(record.plain_index_sha) or not record.mesh_cells is int or record.mesh_cells<=0 or not record.scatter_cells is int or record.scatter_cells<0:return {}
	if not dep.dependency_sha256 is Dictionary or dep.dependency_sha256.is_empty():return {}
	for path in dep.dependency_sha256:
		if not path is String or not path.begins_with("res://") or path.contains("..") or path.contains("\\") or not _hash_valid(dep.dependency_sha256[path]):return {}
	var wanted:="terrain_split/"+owner+"/scatter_footprints.res"
	if fp.path!=wanted or not _hash_valid(fp.sha256) or not fp.bytes is int or fp.bytes<=0 or not fp.row_count is int or fp.row_count<=0:return {}
	var identity=fp.native_identity
	if not identity is Dictionary or identity.size()!=4 or not identity.has_all(["engine_hash","engine_string","handheld","source_sha"]):return {}
	var ver:=Engine.get_version_info()
	if identity.engine_hash!=ver.hash or identity.engine_string!=ver.string or identity.handheld!=_profile.handheld or not identity.source_sha is Dictionary or identity.source_sha.is_empty():return {}
	for path in identity.source_sha:
		if not path is String or path.contains("..") or path.contains("\\") or not (path.begins_with("res://scripts/land/") or path in ["res://scripts/mats.gd","res://scripts/visual/how_fine.gd"]) or not _hash_valid(identity.source_sha[path]):return {}
	var m:Dictionary=_gate._manifest
	var summary=_prepared_record.get("bound_split_author_scope",{})
	if not summary is Dictionary or summary.size()!=4 or summary.get("schema")!=1 or summary.get("source_author_only")!=true or summary.get("scope_digest")!=PREP._hash([payloads,footprints,dependencies]):return {}
	var count:=0
	for rel in m.artifacts:
		if rel is String and rel.begins_with("terrain_split/"):count+=1
	if not summary.get("artifacts") is int and not summary.get("artifacts") is float:return {}
	if float(summary.artifacts)!=float(count) or count<=0:return {}
	var prefix:="terrain_split/"+owner+"/"
	if _artifact_sha(prefix+"split/index.res")!=record.split_index_sha or _artifact_sha(prefix+"plain/index.res")!=record.plain_index_sha or _artifact_sha(wanted)!=fp.sha256:return {}
	var frow:Dictionary=m.artifacts.get(wanted,{})
	if float(frow.get("bytes",-1))!=float(fp.bytes):return {}
	var binding={"record":record.duplicate(true),"dependency":dep.duplicate(true),"footprint":fp.duplicate(true),"artifacts":m.artifacts.duplicate(true)}
	_split_bindings[owner]=binding
	return binding.duplicate(true)

## Lightweight current permit check for every native cell/batch publication.
## Never rehash the original full slope or duplicate the complete signed
## manifest per row. Rejection/profile change invalidates this route.
func valid_split_runtime(owner:String,record:Dictionary)->bool:
	return OS.has_feature("template") and is_verified_for_stream() and not _windows_preview and not _android_preview and _split_bindings.has(owner) and _split_bindings[owner].record==record

func split_data(owner:String):
	if bound_split_owner_binding(owner).is_empty():return null
	if not _bound_data_cache.has(owner):
		var data=load("res://scripts/land/bound_slope_data.gd").open_certified(owner,self)
		if data==null:return null
		_bound_data_cache[owner]=data
	return _bound_data_cache[owner]

func owns_bound_header(owner:String,header:Resource)->bool:
	return is_verified_for_stream() and _bound_data_cache.has(owner) and _bound_data_cache[owner].header_bake()==header

func claims_bound_split()->bool:
	return is_verified_for_stream() and _scope.has("split_payloads")

func permits_native_route(route:String)->bool:
	return is_verified_for_stream() and _scope.get("tested_routes",[]).has(route)

func canyon_certified_points()->Array:
	if not claims_bound_split() or not permits_native_route("actual_canyon_native_settlement") or not FINE.lite or not FINE.plain_materials():return []
	var choice:=bound_region_selection();var record:=bound_region_binding("named_checkpoints")
	if choice.is_empty() or record.is_empty() or not choice.durable_complete or choice.pending_bear:return []
	var pts:Array=[]
	for row in choice.positions:pts.append(row.at)
	if not choice.companion.is_empty():pts.append(choice.companion.at)
	for at in choice.durable_points:
		if not at in pts:pts.append(at)
	for id in ["chasm_settlements","chasm_north_bank","chasm_bell_tower"]:
		var row:Dictionary=record.record.named.get(id,{})
		if row.is_empty():return []
		for alias in row.aliases:
			if not _registry.pads.has(alias) or _registry.pads[alias]!=row.pads or alias in choice.durable_keys:return []
	return pts

## Every regional owner record is derived from the same native scope
## certificate and actual report, never from a caller's config/debug state.
func _verify_region_inventory()->bool:
	var scope:Variant=_scope.get("bound_region_owners")
	if not scope is Dictionary or scope.size()!=BOUND_REGIONS.size() or not scope.has_all(BOUND_REGIONS.keys()):return false
	var expected:Dictionary={}
	var manifest:Dictionary=_gate._manifest
	for owner in BOUND_REGIONS:
		var module=load("res://scripts/world/"+BOUND_REGIONS[owner]+".gd")
		if module==null or not module.has_method("certified_artifacts") or not module.has_method("certified_record_ok"):return false
		var paths:PackedStringArray=module.certified_artifacts(_bound_native_profile) if owner=="fixed_high" else module.certified_artifacts()
		var root:String="region_owners/"+String(owner)+"/"
		var record_path:String=root+"owner.res"
		if paths.is_empty() or not "owner.res" in paths:return false
		var a:Variant=scope[owner]
		if not a is Dictionary or a.size()!=9 or not a.has_all(["schema","source_commit","engine_hash","profile","native_report_sha","native_owner_verified","record_sha256","artifact_paths","artifact_sha256"]):return false
		if a.schema!=1 or a.source_commit!=_bound_source_commit or a.engine_hash!=Engine.get_version_info().hash or a.profile!=_bound_native_profile or a.native_report_sha!=_bound_native_report_sha or a.native_owner_verified!=true or not _hash_valid(a.record_sha256) or a.record_sha256!=_artifact_sha(record_path):return false
		if not a.artifact_paths is PackedStringArray or a.artifact_paths!=paths or not a.artifact_sha256 is Dictionary or a.artifact_sha256.size()!=paths.size() or not a.artifact_sha256.has_all(Array(paths)):return false
		var artifacts:Dictionary={}
		for relative in paths:
			var rel:String=root+relative
			if expected.has(rel) or relative.is_empty() or relative.begins_with("/") or rel.contains("..") or rel.contains("\\") or not manifest.artifacts.has(rel):return false
			var full:String=_gate.artifact_path(rel)
			var row:Dictionary=manifest.artifacts[rel]
			var native:Variant=a.artifact_sha256[relative]
			if full.is_empty() or not _hash_valid(row.get("sha256")) or not row.has("bytes") or float(row.bytes)<=0 or not native is Dictionary or native.size()!=2 or native.get("sha256")!=row.sha256 or not native.get("bytes") is int or float(native.bytes)!=float(row.bytes):return false
			expected[rel]=true
			artifacts[relative]={"path":full,"sha256":row.sha256,"bytes":int(row.bytes)}
		var resource:Resource=_gate.load_artifact(record_path)
		if resource==null or resource.get_script()!=null or (resource.get_meta_list().size()!=1 or not resource.has_meta("native_owner_record")):return false
		var record:Variant=resource.get_meta("native_owner_record")
		if not record is Dictionary or record.is_empty() or not module.certified_record_ok(record):return false
		_bound_region_bindings[owner]={"record":record,"attestation":a.duplicate(true),"artifacts":artifacts}
	for rel in manifest.artifacts:
		if rel is String and rel.begins_with("region_owners/") and not expected.has(rel):return false
	var summary:Variant=_prepared_record.get("bound_region_author_scope")
	return _bound_region_bindings.size()==BOUND_REGIONS.size() and summary is Dictionary and summary.size()==4 and summary.get("schema")==1 and summary.get("source_author_only")==true and summary.get("scope_digest")==PREP._hash(scope) and float(summary.get("artifacts",-1))==float(expected.size())

func bound_region_binding(owner:String)->Dictionary:
	if not OS.has_feature("template") or not is_verified_for_stream() or not _bound_region_bindings.has(owner):return {}
	return _bound_region_bindings[owner].duplicate(true)

func valid_bound_region_runtime(owner:String)->bool:
	return OS.has_feature("template") and is_verified_for_stream() and _bound_region_bindings.has(owner)

func valid_bound_region_record(owner:String,record:Dictionary)->bool:
	return valid_bound_region_runtime(owner) and _bound_region_bindings[owner].record==record

func bound_region_selection()->Dictionary:
	if not OS.has_feature("template") or not is_verified_for_stream() or _bound_region_bindings.size()!=BOUND_REGIONS.size():return {}
	return _bound_region_selected.duplicate(true)

func bound_region_choice(owner:String)->Dictionary:
	if bound_region_selection().is_empty() or not BOUND_REGIONS.has(owner):return {}
	var module=load("res://scripts/world/"+BOUND_REGIONS[owner]+".gd")
	return module.choose_certified(self) if module!=null and module.has_method("choose_certified") else {}
