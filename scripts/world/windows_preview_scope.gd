extends RefCounted
## Separate, explicitly selected Windows hardware-test authority. No local
## files, arbitrary CLI profile override or Linux->Windows certification.
## The normal package gate still verifies the embedded signature, target
## profile and imported bytes. This is only a view of immutable Linux reference
## evidence inside a distinct Windows target package.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const FLAG="--windows-physical-preview"
const MARKER="windows_physical_preview"
const CONTRACT="windows_x86_64_full_desktop_hardware_preview_v1"
const PROFILE=["engine_hash","engine_string","game_version","os","arch","features","lite","plain","handheld"]
const REFERENCE=["source_commit","profile","terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]
const FIELDS=["schema","contract","native_windows_verified","actual_native_host_verified","source_commit","reference_source_commit","reference_host_sha","reference_building_sha","source_delta_digest","target_payload_digest","linux_source_evidence"]
const HOST_PATH="terrain_stream/host_admission.res"
const BUILDING_PATH="building_proxies/owner_certificate.res"

static func requested()->bool:
 # Normal launch of an actual preview distribution automatically selects
 # it. This marker is only a hint; PackageCache must still verify every
 # byte and the signed platform/reference contract before admission.
 return OS.has_feature("template") and OS.get_name()=="Windows" and OS.has_feature("x86_64") and (FLAG in OS.get_cmdline_user_args() or distribution_hint())

# UI/updater distinction ONLY; not permission. The actual signed package
# reader still verifies every byte and the explicit launch selection.
static func distribution_hint()->bool:
 if not OS.has_feature("template") or OS.get_name()!="Windows":return false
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
 if not _hex(p.engine_hash,40) or p.os!=platform or p.arch!="x86_64" or not p.features is Array or p.features!=(["windows"] if platform=="Windows" else []):return {}
 if not p.lite is bool or not p.plain is bool or p.lite or p.plain or not _integer(p.handheld) or int(p.handheld) not in [-1,0]:return {}
 var result:Dictionary=p.duplicate(true);result.handheld=int(p.handheld)
 return result

# Exact typed canonical inventory of the expected Windows imported payloads
# and immutable artifacts. The post-export target PCK byte audit is separate
# evidence, not a circular self-hash embedded inside its own signed file.
static func payload_digest(m:Dictionary)->String:
 var profile:=_profile(m.get("profile"),"Windows")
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
   var row:Variant=entries[path]
   if not row is Dictionary or not _hex(row.get("sha256")) or not _integer(row.get("bytes")) or float(row.bytes)<=0. or float(row.bytes)>9007199254740991.:return ""
   inventory.append([collection,path,row.sha256,int(row.bytes)])
 return PREP._hash([profile,m.source_commit,inventory])

# Pure marker structure and target inventory parity; useful for source
# tests but NEVER grants runtime permission by itself. Only requested()
# plus PackageCache's signed actual Windows gate can admit this view.
static func inspect(m:Dictionary)->Dictionary:
 var p:Variant=m.get(MARKER)
 if not p is Dictionary or p.size()!=FIELDS.size() or not p.has_all(FIELDS):return {}
 if not _integer(p.schema) or int(p.schema)!=1 or p.contract!=CONTRACT or not p.native_windows_verified is bool or p.native_windows_verified or not p.actual_native_host_verified is bool or p.actual_native_host_verified:return {}
 if not _hex(p.source_commit,40) or p.source_commit!=m.get("source_commit") or not _hex(p.reference_source_commit,40) or p.reference_source_commit==p.source_commit:return {}
 for key in ["reference_host_sha","reference_building_sha","source_delta_digest","target_payload_digest"]:
  if not _hex(p[key]):return {}
 var digest:=payload_digest(m)
 if digest.is_empty() or digest!=p.target_payload_digest:return {}
 for key in REFERENCE:
  if key in ["source_commit","profile"]:continue
  if m.has(key):return {} # Never label the Windows package native-certified.
 var ref:Variant=p.linux_source_evidence
 if not ref is Dictionary or ref.size()!=REFERENCE.size() or not ref.has_all(REFERENCE) or ref.source_commit!=p.reference_source_commit:return {}
 var target:=_profile(m.profile,"Windows")
 var original:=_profile(ref.profile,"Linux")
 if original.is_empty():return {}
 for key in ["engine_hash","engine_string","game_version","arch","lite","plain","handheld"]:
  if target[key]!=original[key]:return {}
 for key in ["terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]:
  if not ref[key] is Dictionary:return {}
 if ref.terrain_stream.get("source_commit")!=ref.source_commit or ref.physical_stream_profile.get("source_commit")!=ref.source_commit:return {}
 var cave:Variant=ref.cave_owners.get("queen_hall",{})
 if not cave is Dictionary:return {}
 for row in [ref.terrain_stream,ref.building_proxy_owners,cave]:
  if not row.get("host_certified") is bool or not row.host_certified:return {}
 var artifacts:Dictionary=m.artifacts
 if artifacts.get(HOST_PATH,{}).get("sha256")!=p.reference_host_sha or artifacts.get(BUILDING_PATH,{}).get("sha256")!=p.reference_building_sha:return {}
 return ref.duplicate(true)
