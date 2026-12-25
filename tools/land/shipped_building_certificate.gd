extends RefCounted
## Final actual-host source author wrapper. The separately native-proven
## low-level Far/full verifier is not itself a host/owner certificate.
## This only accepts independently captured real authored owner paths,
## exact transforms, rolled source metadata and explicit regional scope.
const PROXIES=preload("res://tools/land/shipped_building_proxies.gd")
const STREAM=preload("res://scripts/world/building_stream_owner.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const CERT:="user://building_stream_host_certified.res"
const REPORT:="user://building_stream_host_native_acceptance.log"
const CERT_REL:="building_proxies/owner_certificate.res"
const EXPECTED:={
	"LanternTown":["LanternInn","NoodleHouse","BoozeShop","DumplingShop","MilkBar","MusicShop","HatShop","WeedShop","GloveShop","CanalHouse","LanternMaker","HillHouse1","HillTeahouse","HillHouse2","HillHouse3"],
	"JadeValley":["HillHouse1","HillHouse2","LanternWorkshop","HillTeahouse","HillHouse3"],
	"HoneyBog":["ToadstoolTeahouse"]
}
func _hash_valid(s:String)->bool:
	if s.length()!=64:return false
	for c in s:
		if not c in "0123456789abcdef":return false
	return true
func _valid_transform(t:Variant)->bool:
	return t is Transform3D and t.origin.is_finite() and t.basis.x.is_finite() and t.basis.y.is_finite() and t.basis.z.is_finite() and t.basis.determinant()>0.0001
func validate_certificate(c:Dictionary,manifest:Dictionary)->Dictionary:
	if OS.has_feature("template") or not c.has_all(["schema","actual_native_host_verified","source_commit","engine_hash","profile","source","scope_flags","owners","native_report_sha","host_contract"]):return {}
	if c.schema!=1 or c.actual_native_host_verified!=true or c.source_commit!=manifest.get("source_commit","") or str(c.source_commit).length()!=40 or c.engine_hash!=Engine.get_version_info().hash or c.profile!=manifest.get("profile",{}):return {}
	if c.source!=manifest.get("building_source","") or c.source!=BAKE.source_context() or not _hash_valid(c.source):return {}
	if c.host_contract!="physical_xyz_and_explicit_portal_destinations_v1" or not _hash_valid(c.native_report_sha) or FileAccess.get_sha256(REPORT)!=c.native_report_sha:return {}
	if not c.scope_flags is Dictionary or not c.owners is Dictionary:return {}
	var expected={}
	for region in EXPECTED:
		if not c.scope_flags.get(region,null) is bool:return {}
		if c.scope_flags[region]:
			for name_ in EXPECTED[region]:expected[region+"/"+name_]=true
	if expected.is_empty() or c.owners.size()!=expected.size() or c.scope_flags.size()!=EXPECTED.size():return {}
	var rows={}
	for owner in c.owners:
		if not expected.has(owner):return {}
		var row=c.owners[owner]
		if not row is Dictionary or not row.has_all(["key","relative_path","transform","plan_sha"]) or not row.relative_path is String or row.relative_path.contains("..") or not _valid_transform(row.transform) or not _hash_valid(row.get("key","")) or not _hash_valid(row.get("plan_sha","")):return {}
		var parts=owner.split("/")
		if not row.relative_path.begins_with(parts[0]+"/") or not row.relative_path.ends_with("/"+parts[1]):return {}
		# Actual root placement stays in the typed verified certificate. The
		# source rolled plan digest must also agree with the actual proxy data,
		# so a valid key cannot be silently reassigned to an unrelated owner.
		var p=PROXIES.new()._read(STREAM._proxy_path(row.key),STREAM.MAX_PROXY)
		if p==null or p.get_meta("source","")!=c.source or not p.get_meta("data",null) is PackedByteArray:return {}
		var data=bytes_to_var(p.get_meta("data"))
		if not data is Dictionary or not data.get("meta") is Dictionary or not data.meta.get("order") is Dictionary or BAKE._digest(data.meta.order)!=row.plan_sha:return {}
		rows[owner]=row.key
	return rows
func add_to_manifest(manifest:Dictionary,stage:String,copy_exact:Callable,host_certified:bool)->bool:
	if OS.has_feature("template") or not host_certified or not copy_exact.is_valid() or not manifest.get("artifacts") is Dictionary or manifest.artifacts.has(CERT_REL) or not FileAccess.file_exists(CERT):return false
	var res=ResourceLoader.load(CERT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var c=res.get_meta("building_proxy_host_certificate",{}) if res!=null else {}
	if not c is Dictionary:return false
	var named=validate_certificate(c,manifest)
	if named.is_empty():return false
	var helper=PROXIES.new()
	if not helper.add_to_manifest(manifest,stage,named,copy_exact,true,true):return false
	if not copy_exact.call(CERT,stage,CERT_REL,manifest) or manifest.artifacts.get(CERT_REL,{}).get("sha256","")!=FileAccess.get_sha256(CERT):return false
	manifest.building_proxy_owners["certificate"]=CERT_REL
	manifest.building_proxy_owners["scope_flags"]=c.scope_flags
	manifest.building_proxy_owners["native_report_sha"]=c.native_report_sha
	manifest.building_proxy_owners["certificate_author_sha"]=FileAccess.get_sha256("res://tools/land/shipped_building_certificate.gd")
	return true
