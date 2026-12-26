extends RefCounted
## Actual Main registry capture ONLY. Does not write approved cert/manifest.
## Current native provider identity and exact original Game pad coordinates.
const DRAFT:="user://world_stream_checkpoint_registry.draft.res"

static func _owner(main:Node3D,host:Node,hit:Dictionary)->String:
 if hit.is_empty():return ""
 var body=hit.get("collider")
 if not is_instance_valid(body) or not body is PhysicsBody3D or not body.is_inside_tree() or body.is_queued_for_deletion():return ""
 for i in host.runtimes.size():
  var rt:Node3D=host.runtimes[i]
  if rt.is_ancestor_of(body):return ("lower" if i==0 else "high") if rt.owns_ready_floor(body,hit.position) else ""
 if not main.level.is_ancestor_of(body):return ""
 var path:=String(main.level.get_path_to(body))
 return "" if "@" in path else "independent:"+path

static func _pad_owner(main:Node3D,host:Node,target:Vector3,strict_registered:bool)->String:
 var space:=main.get_world_3d().direct_space_state
 var probe=load("res://scripts/upper_route_checkpoints.gd")
 # Stable authored registry survey repeats original pre-player physical
 # proof, ignoring ONLY current actual controlled hero and original solo
 # companion bodies. Per-seat live dispatch/respawn still rechecks other
 # actors and the complete actual native floor independently.
 var excluded:Array[RID]=[]
 for player in main.players:
  if is_instance_valid(player.pet) and not excluded.has(player.pet.get_rid()):excluded.append(player.pet.get_rid())
 if main.players.size()==1:
  for companion in [main.stiffles,main.larry]:
   if is_instance_valid(companion) and not companion.controlled and not companion.roster_dormant and not main._owned(companion) and not excluded.has(companion.get_rid()):excluded.append(companion.get_rid())
 var hit:Dictionary=host._native_floor_at(space,target-Vector3.UP,1.,excluded)
 var owner:=_owner(main,host,hit)
 if owner.is_empty() or hit.normal.y<.81 or (strict_registered and absf(target.y-hit.position.y-1.)>.035) or not host._native_standing_clear(space,hit.position,excluded):return ""
 for edge:Vector2 in probe.EDGE_SAMPLES:
  var foot:Dictionary=host._native_floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25,excluded)
  if _owner(main,host,foot).is_empty() or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return ""
 return owner if host._native_full_body_lands(space,target,excluded) else ""

static func capture(main:Node3D,source_commit:String)->Dictionary:
 if not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd" or source_commit.length()!=40:return {}
 var host=main.get("world_stream_host")
 if not is_instance_valid(host) or not host.admitted or host.runtimes.size()!=2 or not is_instance_valid(main.level) or not main.level.is_inside_tree():return {}
 var game=main.get_tree().root.get_node_or_null("Game")
 if not is_instance_valid(game):return {}
 var raw:Dictionary=game.get("_checkpoint_site_pads")
 var pads:Dictionary={}
 var owners:Dictionary={}
 var missing:={}
 # Include only exact currently registered pad groups whose ALL 5 roots
 # retain original native floor/edge/headroom/drop. Unsupported registry
 # rows (if any) are listed explicitly and ordinary mode handles them.
 for key in raw:
  if not key is Vector3i or raw[key].size()!=5:return {}
  var found:Array[String]=[]
  for i in 5:
   var owner:=_pad_owner(main,host,raw[key][i],true)
   if owner.is_empty():missing[key]=i+1;break
   found.append(owner)
  if found.size()==5:
   pads[key]=PackedVector3Array(raw[key]);owners[key]=found
 var home=main.level.home
 if not is_instance_valid(home) or not main.level.is_ancestor_of(home):return {}
 var home_points:=PackedVector3Array()
 var home_owners:Array[String]=[]
 for i in 5:
  var p:Vector3=home.bunk(i)
  if not p.is_finite() or not home.indoors(p):return {}
  home_points.append(p)
  # Real authored dozing/wake owner, not a fabricated standable floor.
  home_owners.append("independent:"+String(main.level.get_path_to(home)))
 var companion_returns:={}
 var deferred_harbor_site_keys:={}
 var harbor_sites=preload("res://scripts/world/spawn_region_interest.gd").DEFERRED_SITES
 for fire in main.level.campfires:
  var center:Vector3=fire.checkpoint_position()
  var key:=Vector3i((center*10.).round())
  if not pads.has(key):continue
  var site=fire.get_meta("checkpoint_site","")
  if site in harbor_sites:deferred_harbor_site_keys[site]=key
  var original:=center+Vector3(-1.5,.5,1.98)
  var owner:=_pad_owner(main,host,original,false)
  if not owner.is_empty():companion_returns[key]={"at":original,"owner":owner}
 return {"schema":1,"source_commit":source_commit,"engine_hash":Engine.get_version_info().hash,"actual_native_host_verified":false,
  "pads":pads,"owners":owners,"missing":missing,"home_points":home_points,"home_owners":home_owners,"companion_returns":companion_returns,
  "original_registered_groups":raw.size(),"actual_verified_pad_groups":pads.size(),"deferred_harbor_site_keys":deferred_harbor_site_keys}

static func write_draft(main:Node3D,source_commit:String)->Dictionary:
 var registry:=capture(main,source_commit)
 if registry.is_empty():return {}
 var resource:=Resource.new();resource.set_meta("checkpoint_registry_v1",registry)
 if ResourceSaver.save(resource,DRAFT)!=OK:return {}
 return {"path":DRAFT,"sha256":FileAccess.get_sha256(DRAFT),"groups":registry.actual_verified_pad_groups,"original_groups":registry.original_registered_groups,"missing":registry.missing,"companion_returns":registry.companion_returns.size()}
