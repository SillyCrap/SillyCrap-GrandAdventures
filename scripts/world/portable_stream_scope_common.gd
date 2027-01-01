extends RefCounted
## Portable production admission metadata. No local files, editor override
## or Linux->target hardware certification. This only validates immutable portable
## reference evidence; common package verification and live target host
## readiness are required before admitting a playable streamed world.
## A valid marker never asserts target hardware verification.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const MODES=preload("res://scripts/world/stream_mode_scope.gd")
const REGION_OWNERS=["named_checkpoints","bowl","bog","jade","fixed_high","highlake","mine"]
const PROFILE=["engine_hash","engine_string","game_version","os","arch","features","lite","plain","handheld"]
const REFERENCE=["source_commit","profile","terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]
const FIELDS=["schema","contract","actual_native_host_verified","source_commit","reference_source_commit","reference_host_sha","reference_building_sha","target_payload_digest","linux_source_evidence"]
const HOST_PATH="terrain_stream/host_admission.res"
const BUILDING_PATH="building_proxies/owner_certificate.res"

static func _hex(value:Variant,n:int=64)->bool:
 if not value is String or value.length()!=n:return false
 for c in value:
  if not c in "0123456789abcdef":return false
 return true

static func _integer(value:Variant)->bool:
 return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value))


static func marker(platform:String)->String:
 return "android_portable_stream" if platform=="Android" else "windows_portable_stream" if platform=="Windows" else ""

static func contract(platform:String)->String:
 return "android_arm64_lite_plain_portable_stream_v1" if platform=="Android" else "windows_x86_64_full_desktop_portable_stream_v1" if platform=="Windows" else ""

static func _profile(p:Variant,platform:String,target:String)->Dictionary:
 if target not in ["Android","Windows"] or platform not in ["Linux",target]:return {}
 if not p is Dictionary or p.size()!=PROFILE.size() or not p.has_all(PROFILE):return {}
 for key in ["engine_hash","engine_string","game_version","os","arch"]:
  if not p[key] is String or p[key].is_empty():return {}
 if not _hex(p.engine_hash,40) or p.os!=platform or p.arch!=("arm64" if platform=="Android" else "x86_64") or not p.features is Array or p.features!=([platform.to_lower(),marker(target)] if platform==target else []):return {}
 if not p.lite is bool or not p.plain is bool or p.lite!=(target=="Android") or p.plain!=(target=="Android") or not _integer(p.handheld) or int(p.handheld) not in ([1] if target=="Android" else [-1,0]):return {}
 var result:Dictionary=p.duplicate(true);result.handheld=int(p.handheld)
 return result

# Exact typed canonical inventory of the expected target imported payloads
# and immutable artifacts. The post-export target PCK byte audit is separate
# evidence, not a circular self-hash embedded inside its own signed file.
static func payload_digest(m:Dictionary,target:String)->String:
 var profile:=_profile(m.get("profile"),target,target)
 if profile.is_empty() or not _hex(m.get("source_commit"),40):return ""
 var inventory:Array=[]
 for collection in ["imports","artifacts"]:
  var entries:Variant=m.get(collection)
  if not entries is Dictionary or entries.is_empty():return ""
  var paths:Array=entries.keys()
  for path in paths:
   if not path is String or path.is_empty() or path.contains("..") or path.contains("\\"):return ""
  paths.sort()
  for path in paths:
   if not path is String or path.is_empty() or path.contains("..") or path.contains("\\"):return ""
   if collection=="imports" and (not path.begins_with("res://.godot/imported/") or (target=="Android" and (path.contains(".s3tc.") or path.contains(".bptc."))) or (target=="Windows" and (path.contains(".etc2.") or path.contains(".astc.")))):return ""
   if collection=="artifacts" and (path.begins_with("/") or path.contains(":")):return ""
   var row:Variant=entries[path]
   if not row is Dictionary or row.size()!=2 or not _hex(row.get("sha256")) or not _integer(row.get("bytes")) or float(row.bytes)<=0. or float(row.bytes)>9007199254740991.:return ""
   inventory.append([collection,path,row.sha256,int(row.bytes)])
 return PREP._hash([profile,m.source_commit,inventory])

# Pure marker structure and target inventory parity; useful for source
# tests but NEVER grants runtime permission by itself. Only requested()
# plus PackageCache's signed target gate can admit this view.
static func inspect(m:Dictionary,platform:String)->Dictionary:
 if platform not in ["Android","Windows"]:return {}
 var native_field:="native_"+platform.to_lower()+"_verified"
 var fields=FIELDS+[native_field]
 var p:Variant=m.get(marker(platform))
 if not p is Dictionary or p.size()!=fields.size() or not p.has_all(fields) or m.has("android_physical_preview") or m.has("windows_physical_preview") or m.has(marker("Android" if platform=="Windows" else "Windows")):return {}
 if not _integer(p.schema) or int(p.schema)!=1 or p.contract!=contract(platform) or not p[native_field] is bool or p[native_field] or not p.actual_native_host_verified is bool or p.actual_native_host_verified:return {}
 if not _hex(p.source_commit,40) or p.source_commit!=m.get("source_commit") or not _hex(p.reference_source_commit,40) or p.reference_source_commit!=p.source_commit:return {}
 for key in ["reference_host_sha","reference_building_sha","target_payload_digest"]:
  if not _hex(p[key]):return {}
 var digest:=payload_digest(m,platform)
 if digest.is_empty() or digest!=p.target_payload_digest:return {}
 for key in REFERENCE:
  if key in ["source_commit","profile"]:continue
  if m.has(key):return {} # Never label the target package native-certified.
 var ref:Variant=p.linux_source_evidence
 if not ref is Dictionary or ref.size()!=REFERENCE.size() or not ref.has_all(REFERENCE) or ref.source_commit!=p.reference_source_commit:return {}
 var target:=_profile(m.profile,platform,platform)
 var original:=_profile(ref.profile,"Linux",platform)
 if original.is_empty():return {}
 for key in ["engine_hash","engine_string","game_version","lite","plain","handheld"]:
  if target[key]!=original[key]:return {}
 for key in ["terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]:
  if not ref[key] is Dictionary:return {}
 if ref.terrain_stream.get("source_commit")!=ref.source_commit or ref.physical_stream_profile.get("source_commit")!=ref.source_commit:return {}
 # Production portable split requires a complete typed scope rather than
 # the earlier minimal fresh solo/pair preview matrix.
 var matrix:Variant=ref.terrain_stream.get("tested_mode_seats",{})
 if not matrix is Dictionary or ref.physical_stream_profile.get("tested_mode_seats")!=matrix:return {}
 var scope=ref.terrain_stream
 if not scope.has_all(["supported_modes","unsupported_modes","tested_seats","tested_mode_seats"]):return {}
 var native={"supported_modes":scope.supported_modes,"unsupported_modes":scope.unsupported_modes,"tested_seats":[],"tested_mode_seats":{}}
 if not scope.tested_seats is Array:return {}
 for seat in scope.tested_seats:
  if not _integer(seat):return {}
  native.tested_seats.append(int(seat))
 for mode in matrix:
  if not mode is String or not matrix[mode] is Array:return {}
  var list:Array=[]
  for seat in matrix[mode]:
   if not _integer(seat):return {}
   list.append(int(seat))
  native.tested_mode_seats[mode]=list
 if scope.has("tested_lan_host_rosters"):
  var pairs=scope.tested_lan_host_rosters
  if not pairs is Array:return {}
  native["tested_lan_host_rosters"]=[]
  for pair in pairs:
   if not pair is Array or pair.size()!=2 or not _integer(pair[0]) or not _integer(pair[1]):return {}
   native.tested_lan_host_rosters.append([int(pair[0]),int(pair[1])])
 if not MODES.matches_manifest(native,scope) or not MODES.matches_manifest(native,ref.physical_stream_profile):return {}
 var cave:Variant=ref.cave_owners.get("queen_hall",{})
 if not cave is Dictionary:return {}
 for row in [ref.terrain_stream,ref.building_proxy_owners,cave]:
  if not row.get("host_certified") is bool or not row.host_certified:return {}
 var artifacts:Dictionary=m.artifacts
 if artifacts.get(HOST_PATH,{}).get("sha256")!=p.reference_host_sha or artifacts.get(BUILDING_PATH,{}).get("sha256")!=p.reference_building_sha:return {}
 # Typed split claim must match both independently signed scope digests.
 # The common reader separately checks all actual .res typed bindings,
 # original sources, dependency hashes and native footprint rows.
 var terrain:Dictionary=ref.terrain_stream
 var combined:Dictionary=ref.physical_stream_profile
 if not _hex(terrain.get("scope_digest")) or terrain.scope_digest!=combined.get("scope_digest"):return {}
 var summary:Variant=terrain.get("bound_split_author_scope")
 if not summary is Dictionary or summary.size()!=4 or not summary.has_all(["schema","source_author_only","scope_digest","artifacts"]):return {}
 if not _integer(summary.schema) or int(summary.schema)!=1 or not summary.source_author_only is bool or not summary.source_author_only or not _hex(summary.scope_digest) or not _integer(summary.artifacts) or summary.artifacts<=0:return {}
 var count:=0
 for path in artifacts:
  if path is String and path.begins_with("terrain_split/"):
   if not (path.begins_with("terrain_split/lower/") or path.begins_with("terrain_split/high/")):return {}
   count+=1
 if count!=int(summary.artifacts):return {}
 for owner in ["lower","high"]:
  var prefix="terrain_split/"+owner+"/"
  for suffix in ["split/index.res","plain/index.res","scatter_footprints.res"]:
   if not artifacts.has(prefix+suffix):return {}
 # Require the complete seven-owner source-authored region inventory too.
 var regions:Variant=terrain.get("bound_region_author_scope")
 if not regions is Dictionary or regions.size()!=4 or not regions.has_all(["schema","source_author_only","scope_digest","artifacts"]):return {}
 if not _integer(regions.schema) or int(regions.schema)!=1 or not regions.source_author_only is bool or not regions.source_author_only or not _hex(regions.scope_digest) or not _integer(regions.artifacts) or regions.artifacts<=0:return {}
 var region_count:=0
 for path in artifacts:
  if path is String and path.begins_with("region_owners/"):
   var parts=path.split("/")
   if parts.size()<3 or parts[1] not in REGION_OWNERS:return {}
   region_count+=1
 if region_count!=int(regions.artifacts):return {}
 for owner in REGION_OWNERS:
  if not artifacts.has("region_owners/"+owner+"/owner.res"):return {}
 return ref.duplicate(true)
