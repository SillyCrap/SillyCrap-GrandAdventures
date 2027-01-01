extends RefCounted
## Source-only helper for the final immutable package writer. Call only when
## the actual host's cave provider/portal contract is certified; never enables
## a runtime provider on its own or accepts a mutable user:// release cache.
const OWNER=preload("res://scripts/world/queen_cave_stream_owner.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const RELATIVE:="caves/queen_hall_v1.res"
const SOURCE:="user://queen_cave_stream_exact.res"
const MOBILE_SOURCE:="user://queen_cave_mobile_stream_exact.res"
static func source_for(profile:Dictionary)->String:return MOBILE_SOURCE if profile.get("lite",false) else SOURCE
func inspect(artifact:Resource,mobile:=false)->Dictionary:
	if OS.has_feature("template") or artifact==null:return {}
	var p=artifact.get_meta("queen_cave_mobile_stream" if mobile else "queen_cave_stream",{})
	if not p is Dictionary or not p.has_all(["schema","cut_z","sources","faces","faces_sha","resident_triangles","deep_triangles","backface","hall_bounds","hall_triangles","hall_blocks","proxy_triangles","proxy_blocks"]):return {}
	if p.schema!=OWNER.SCHEMA or p.cut_z!=OWNER.CUT_Z or not p.sources is Dictionary or not p.faces is PackedVector3Array:return {}
	for name_ in (OWNER.MOBILE_SOURCES if mobile else OWNER.SOURCES):
		if not p.sources.has(name_) or FileAccess.get_sha256(OWNER.AT+name_)!=p.sources[name_]:return {}
	# Independent original source load at author time only; no runtime raw script scan.
	var solid=load(OWNER.AT+"solid.res")
	if solid==null or solid.get_faces()!=p.faces or solid.backface_collision!=p.backface or OWNER.face_sha(p.faces)!=p.faces_sha:return {}
	var split=OWNER.partition(solid.get_faces())
	if split.is_empty() or split.resident.size()/3!=p.resident_triangles or split.deep.size()/3!=p.deep_triangles:return {}
	var high=load(OWNER.AT+("rock_light_hall.res" if mobile else "rock_hall.res"));var proxy=load(OWNER.AT+"rock_light_hall.res")
	if not OWNER._blocks_match(high,p.hall_blocks,p.hall_triangles) or not OWNER._blocks_match(proxy,p.proxy_blocks,p.proxy_triangles):return {}
	var bounds=AABB();var first=true
	for mesh in high.get_meta("blocks"):
		bounds=mesh.get_aabb() if first else bounds.merge(mesh.get_aabb());first=false
	if bounds!=p.hall_bounds:return {}
	return {"schema":p.schema,"cut_z":p.cut_z,"sources":p.sources,"faces_sha":p.faces_sha,"resident_triangles":p.resident_triangles,"deep_triangles":p.deep_triangles,"backface":p.backface,"hall_triangles":p.hall_triangles,"hall_blocks":p.hall_blocks,"proxy_triangles":p.proxy_triangles,"proxy_blocks":p.proxy_blocks,"hall_bounds":[bounds.position.x,bounds.position.y,bounds.position.z,bounds.size.x,bounds.size.y,bounds.size.z],"owner_source_sha":FileAccess.get_sha256("res://scripts/world/queen_cave_stream_owner.gd"),"author_source_sha":FileAccess.get_sha256("res://tools/land/shipped_cave_artifact.gd"),"artifact":RELATIVE}
# The source author uses exactly the reviewed material sentinel. Desktop
# Auto(-1) and explicit Full(0) are both real profiles, never a relabel.
static func _profile_supported(profile:Dictionary)->bool:
	if not profile.get("lite") is bool or not profile.get("plain") is bool or not profile.get("handheld") is int:return false
	if profile.lite!=FINE.lite or profile.plain!=FINE.plain_materials() or profile.handheld!=FINE.handheld:return false
	if profile.lite:return profile.get("os")=="Linux" and profile.plain and profile.handheld==1
	return profile.get("os","") in ["Linux","Windows"] and not profile.plain and profile.handheld in [-1,0]

func add_to_manifest(manifest:Dictionary,stage:String,copy_exact:Callable,host_certified:bool)->bool:
	if OS.has_feature("template") or not host_certified or not manifest.get("profile") is Dictionary or not manifest.get("artifacts") is Dictionary or not copy_exact.is_valid():return false
	var profile=manifest.profile
	if not _profile_supported(profile):return false
	var mobile:bool=profile.lite
	var source:=source_for(profile)
	if manifest.has("cave_owners") and not manifest.cave_owners is Dictionary:return false
	if manifest.get("cave_owners",{}).has("queen_hall") or manifest.artifacts.has(RELATIVE) or not FileAccess.file_exists(source):return false
	var details=inspect(ResourceLoader.load(source,"Resource",ResourceLoader.CACHE_MODE_IGNORE),mobile)
	if details.is_empty():return false
	if not copy_exact.call(source,stage,RELATIVE,manifest):return false
	var item=manifest.artifacts.get(RELATIVE,{})
	if not item is Dictionary or item.get("sha256","")!=FileAccess.get_sha256(source):return false
	details["host_contract"]="swept_xyz_and_explicit_destination_v1"
	details["host_certified"]=true
	if not manifest.has("cave_owners"):manifest["cave_owners"]={}
	manifest.cave_owners["queen_hall"]=details
	return true
