extends RefCounted
## Explicit source-only Android preview author. Unlike a desktop portable
## delta, this target must use an independently reviewed Linux lite/plain
## native host reference from the EXACT SAME source commit. No native Android
## evidence or route can be invented by this cross-platform package writer.
const PHYSICAL=preload("res://tools/land/shipped_physical_owners.gd")
const TERRAIN=preload("res://tools/land/shipped_terrain_stream.gd")
const BUILDINGS=preload("res://tools/land/shipped_building_certificate.gd")
const SCOPE=preload("res://scripts/world/android_preview_scope.gd")
const REFERENCE_BLOCKS=["terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]
func add_to_manifest(manifest:Dictionary,stage:String,copy_exact:Callable)->bool:
 if OS.has_feature("template") or OS.get_name()!="Linux" or not copy_exact.is_valid() or manifest.has(SCOPE.MARKER):return false
 var target:Dictionary=SCOPE._profile(manifest.get("profile",{}),"Android")
 if target.is_empty() or not SCOPE._hex(manifest.get("source_commit"),40):return false
 var h=ResourceLoader.load(TERRAIN.CERT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
 var b=ResourceLoader.load(BUILDINGS.CERT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
 if h==null or b==null:return false
 var host=h.get_meta("world_stream_host_certificate",{})
 var building=b.get_meta("building_proxy_host_certificate",{})
 if not host is Dictionary or not building is Dictionary or host.get("actual_native_host_verified")!=true or building.get("actual_native_host_verified")!=true or host.get("source_commit")!=manifest.source_commit or building.get("source_commit")!=manifest.source_commit:return false
 var original:=SCOPE._profile(host.get("profile",{}),"Linux")
 if original.is_empty() or original!=building.get("profile",{}):return false
 for key in ["engine_hash","engine_string","game_version","lite","plain","handheld"]:
  if original[key]!=target[key]:return false
 # Native closed capture, independent reviewed certs, exact source and all
 # original artifacts are still validated by the unmodified strict author.
 var reference=manifest.duplicate(true)
 reference.profile=original.duplicate(true)
 if not PHYSICAL.new().add_if_requested(true,reference,stage,copy_exact):return false
 var nested={"profile":original.duplicate(true),"source_commit":manifest.source_commit}
 for key in REFERENCE_BLOCKS:
  if not reference.get(key) is Dictionary or manifest.has(key):return false
  nested[key]=reference[key].duplicate(true)
 manifest.artifacts=reference.artifacts
 var host_sha:=FileAccess.get_sha256(TERRAIN.CERT)
 var building_sha:=FileAccess.get_sha256(BUILDINGS.CERT)
 var digest:=SCOPE.payload_digest(manifest)
 if not SCOPE._hex(host_sha) or not SCOPE._hex(building_sha) or not SCOPE._hex(digest):return false
 manifest[SCOPE.MARKER]={"schema":1,"contract":SCOPE.CONTRACT,"native_android_verified":false,"actual_native_host_verified":false,"source_commit":manifest.source_commit,"reference_source_commit":manifest.source_commit,"reference_host_sha":host_sha,"reference_building_sha":building_sha,"target_payload_digest":digest,"linux_source_evidence":nested}
 return not SCOPE.inspect(manifest).is_empty()
