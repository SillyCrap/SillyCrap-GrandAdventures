extends RefCounted
## Source-only native data author; never grants owner or release authority.
## Invoke only in an actually admitted complete native Main after visiting
## the original owners and registering their real physical pads.
const CHECKPOINTS=preload("res://tests/world_stream_checkpoint_capture.gd")
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const BOWL_PROVIDER=preload("res://scripts/world/bound_bowl_append_cold_qa.gd")
const BOWL=preload("res://scripts/world/bee_bowl.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const ROOT="user://bound-region-author/"
static func _write(owner:String,record:Dictionary)->Dictionary:
 var folder:String=ROOT+owner;var path:String=folder+"/owner.res"
 if FileAccess.file_exists(path) or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:return {}
 var resource:=Resource.new();resource.set_meta("native_owner_record",record)
 if ResourceSaver.save(resource,path,ResourceSaver.FLAG_COMPRESS)!=OK:return {}
 return {"path":path,"sha256":FileAccess.get_sha256(path),"bytes":FileAccess.open(path,FileAccess.READ).get_length(),"native_owner_verified":false}

static func capture(main:Node3D,source_commit:String)->Dictionary:
 if not OS.is_debug_build() or OS.has_feature("template") or not NAMED.allowed() or not BOWL_PROVIDER.allowed() or source_commit.length()!=40 or not source_commit.is_valid_hex_number(false) or not is_instance_valid(main) or main.get_script().resource_path!="res://scripts/main.gd" or not main.is_playing():return {}
 var host:Node=main.world_stream_host
 if not is_instance_valid(host) or not host.admitted or host.runtimes.size()!=2 or host.verified_package!=null or main.level.campfires.size()!=load("res://scripts/checkpoint_bear.gd").registered_ids().size():return {}
 var registry:Dictionary=CHECKPOINTS.capture(main,source_commit)
 if registry.is_empty() or registry.actual_native_host_verified!=false:return {}
 var named:Dictionary={}
 for fire in main.level.campfires:
  var site:String=fire.get_meta("checkpoint_site","")
  if site.is_empty():continue
  var center:Vector3=fire.checkpoint_position();var key:=Vector3i((center*10.).round())
  if not registry.pads.has(key):continue
  var aliases:Array=[]
  for alias in registry.pads:
   if registry.pads[alias]==registry.pads[key] and registry.owners[alias]==registry.owners[key]:aliases.append(alias)
  named[site]={"fire":String(fire.name),"center":center,"key":key,"pads":registry.pads[key],"owners":registry.owners[key],"aliases":aliases}
 var record={"schema":1,"named":named}
 if not NAMED.certified_record_ok(record):return {}
 var runtime:Node3D=host.runtimes[1]
 if runtime.get_script().resource_path!="res://scripts/land/bound_baked_runtime.gd" or runtime._bound==null:return {}
 var data=runtime._bound
 var plan:Dictionary=main.world_stream_candidate.get("high_plan",{}).duplicate(true)
 if plan.is_empty() or plan.get("grid_keys",[]).size()!=data.cell_count():return {}
 plan.generation=data._split.manifest().generation
 var header=data.header_bake()
 if not header.strewn.is_empty():return {}
 BOWL.trees(header)
 var delta:=PREP.appended({},header.strewn);header.strewn={}
 if not delta.ok or delta.digest!=HIGH.expected_bowl_digest(FINE.lite):return {}
 var bowl:Dictionary=BOWL_PROVIDER.inspect(data,plan,delta.rows)
 if bowl.is_empty():return {}
 bowl.schema=1
 if not BOWL_PROVIDER.certified_record_ok(bowl):return {}
 # Refuse to overwrite previously observed records. Both exact source
 # records are authored from this one actual Main, not loaded from stale
 # fixture bytes. Source provenance and native route report are separate.
 if FileAccess.file_exists(ROOT+"named_checkpoints/owner.res") or FileAccess.file_exists(ROOT+"bowl/owner.res"):return {}
 var named_out:=_write("named_checkpoints",record);var bowl_out:=_write("bowl",bowl)
 if named_out.is_empty() or bowl_out.is_empty():return {}
 return {"source_commit":source_commit,"actual_native_host_verified":false,"named":named_out,"bowl":bowl_out,"named_sites":named.size(),"bowl_rows":bowl.count,"registry":registry}
