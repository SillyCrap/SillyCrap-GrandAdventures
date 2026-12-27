extends RefCounted
## Separate, explicitly selected Android hardware-test authority. No local
## files, arbitrary CLI profile override or Linux->Android certification.
## The normal package gate still verifies the embedded signature, target
## profile and imported bytes. This is only a view of immutable Linux reference
## evidence inside a distinct Android target package.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const MODES=preload("res://scripts/world/stream_mode_scope.gd")
const FEATURE="android_physical_preview"
const MARKER="android_physical_preview"
const CONTRACT="android_arm64_lite_plain_hardware_preview_v1"
const PROFILE=["engine_hash","engine_string","game_version","os","arch","features","lite","plain","handheld"]
const REFERENCE=["source_commit","profile","terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]
const FIELDS=["schema","contract","native_android_verified","actual_native_host_verified","source_commit","reference_source_commit","reference_host_sha","reference_building_sha","target_payload_digest","linux_source_evidence"]
const HOST_PATH="terrain_stream/host_admission.res"
const BUILDING_PATH="building_proxies/owner_certificate.res"

static func requested()->bool:
 return OS.has_feature("template") and OS.get_name()=="Android" and OS.has_feature("arm64") and OS.has_feature(FEATURE) and RenderingServer.get_current_rendering_method()=="gl_compatibility"

# UI/updater distinction ONLY; not permission. The actual signed package
# reader still verifies every byte and the explicit launch selection.
static func distribution_hint()->bool:
 if not OS.has_feature("template") or OS.get_name()!="Android":return false
 var path="res://assets/prebaked_cache/manifest.json"
 var file=FileAccess.open(path,FileAccess.READ)
 if file==null:return false
 if file.get_length()<=0 or file.get_length()>4*1024*1024:file.close();return false
 var raw=JSON.parse_string(file.get_as_text());file.close()
 return raw is Dictionary and raw.has(MARKER)

static func _hex(value:Variant,n:int=64)->bool:
 if not value is String or value.length()!=n:return false
 for c in value:
  if not c in "0123456789abcdef":return false
 return true

static func _integer(value:Variant)->bool:
 return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value))

static func _profile(p:Variant,platform:String)->Dictionary:
 if not p is Dictionary or p.size()!=PROFILE.size() or not p.has_all(PROFILE):return {}
 for key in ["engine_hash","engine_string","game_version","os","arch"]:
  if not p[key] is String or p[key].is_empty():return {}
 if not _hex(p.engine_hash,40) or p.os!=platform or p.arch!=("arm64" if platform=="Android" else "x86_64") or not p.features is Array or p.features!=(["android",FEATURE] if platform=="Android" else []):return {}
 if not p.lite is bool or not p.plain is bool or not p.lite or not p.plain or not _integer(p.handheld) or int(p.handheld)!=1:return {}
 var result:Dictionary=p.duplicate(true);result.handheld=int(p.handheld)
 return result

# Exact typed canonical inventory of the expected Android imported payloads
# and immutable artifacts. The post-export target PCK byte audit is separate
# evidence, not a circular self-hash embedded inside its own signed file.
static func payload_digest(m:Dictionary)->String:
 var profile:=_profile(m.get("profile"),"Android")
 if profile.is_empty() or not _hex(m.get("source_commit"),40):return ""
 var inventory:Array=[]
 for collection in ["imports","artifacts"]:
  var entries:Variant=m.get(collection)
  if not entries is Dictionary or entries.is_empty():return ""
  var paths:Array=entries.keys()
  for path in paths:
   if not path is String or path.is_empty():return ""
  paths.sort()
  for path in paths:
   if not path is String or path.is_empty():return ""
   if collection=="imports" and (path.contains(".s3tc.") or path.contains(".bptc.")):return ""
   var row:Variant=entries[path]
   if not row is Dictionary or not _hex(row.get("sha256")) or not _integer(row.get("bytes")) or float(row.bytes)<=0. or float(row.bytes)>9007199254740991.:return ""
   inventory.append([collection,path,row.sha256,int(row.bytes)])
 return PREP._hash([profile,m.source_commit,inventory])

# Pure marker structure and target inventory parity; useful for source
# tests but NEVER grants runtime permission by itself. Only requested()
# plus PackageCache's signed actual Android gate can admit this view.
static func inspect(m:Dictionary)->Dictionary:
 var p:Variant=m.get(MARKER)
 if not p is Dictionary or p.size()!=FIELDS.size() or not p.has_all(FIELDS):return {}
 if not _integer(p.schema) or int(p.schema)!=1 or p.contract!=CONTRACT or not p.native_android_verified is bool or p.native_android_verified or not p.actual_native_host_verified is bool or p.actual_native_host_verified:return {}
 if not _hex(p.source_commit,40) or p.source_commit!=m.get("source_commit") or not _hex(p.reference_source_commit,40) or p.reference_source_commit!=p.source_commit:return {}
 for key in ["reference_host_sha","reference_building_sha","target_payload_digest"]:
  if not _hex(p[key]):return {}
 var digest:=payload_digest(m)
 if digest.is_empty() or digest!=p.target_payload_digest:return {}
 for key in REFERENCE:
  if key in ["source_commit","profile"]:continue
  if m.has(key):return {} # Never label the Android package native-certified.
 var ref:Variant=p.linux_source_evidence
 if not ref is Dictionary or ref.size()!=REFERENCE.size() or not ref.has_all(REFERENCE) or ref.source_commit!=p.reference_source_commit:return {}
 var target:=_profile(m.profile,"Android")
 var original:=_profile(ref.profile,"Linux")
 if original.is_empty():return {}
 for key in ["engine_hash","engine_string","game_version","lite","plain","handheld"]:
  if target[key]!=original[key]:return {}
 for key in ["terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]:
  if not ref[key] is Dictionary:return {}
 if ref.terrain_stream.get("source_commit")!=ref.source_commit or ref.physical_stream_profile.get("source_commit")!=ref.source_commit:return {}
 # Older signed mobile references have only the minimal independently
 # observed fresh solo/pair scope. Expanded LAN reference packages must
 # carry both complete exact matrices, not guess a seat/mode cross-product.
 var matrix:Variant=ref.terrain_stream.get("tested_mode_seats",{})
 if not matrix is Dictionary or ref.physical_stream_profile.get("tested_mode_seats")!=matrix:return {}
 if matrix.size()==1 and matrix.has("offline_fresh"):
  var seats:Variant=matrix.offline_fresh
  if not seats is Array or seats.is_empty() or seats.size()>2:return {}
  var last:=0
  for seat in seats:
   if not _integer(seat) or int(seat)<=last or int(seat)>2:return {}
   last=int(seat)
 else:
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
 return ref.duplicate(true)
