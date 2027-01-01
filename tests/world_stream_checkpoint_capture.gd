extends RefCounted
## Actual Main registry capture ONLY. Does not write approved cert/manifest.
## Current native provider identity and exact original Game pad coordinates.
const DRAFT:="user://world_stream_checkpoint_registry.draft.res"
const SHAPES=preload("res://scripts/world/highlake_native_shape_qa.gd")
const MINE=preload("res://scripts/world/bound_mine_owner_qa.gd")
# Scoped author-only structural witnesses from the actual independently
# observed complete native Mine. Never authorize a runtime from this file.
static func _native_mine_record(main:Node3D,host:Node)->Dictionary:
 if OS.has_feature("template") or not "--qa-native-owner-author-only" in OS.get_cmdline_user_args():return {}
 if host.has_meta("native_mine_capture_observation"):return host.get_meta("native_mine_capture_observation")
 var mine:Node3D=main.level.mine;var golden:Node3D=main.level.get_node_or_null("GoldenHoneyRoute")
 var r:Resource=ResourceLoader.load("user://bound-region-author/mine/owner.res","Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if mine==null or golden==null or r==null or r.get_meta_list().size()!=1 or not r.has_meta("native_owner_record"):return {}
 var record:Dictionary=r.get_meta("native_owner_record")
 if not MINE.certified_record_ok(record) or SHAPES.capture(mine)!=record.eager.mine_shape or SHAPES.capture(golden)!=record.eager.golden_shape or mine.line_hub.shuttles.map(func(c):return String(c.name))!=MINE.CONNECTED_NAMES:return {}
 host.set_meta("native_mine_capture_observation",record.eager)
 return record.eager
static func _mine_structural_owner(main:Node3D,host:Node,body:Node3D,edge:=false)->String:
 var record:=_native_mine_record(main,host)
 if record.is_empty():return ""
 var mine:Node3D=main.level.mine;var golden:Node3D=main.level.get_node_or_null("GoldenHoneyRoute")
 var source:Node3D=mine if mine.is_ancestor_of(body) else golden if golden.is_ancestor_of(body) else null
 if source==null:return ""
 var witness:=MINE._native_owner(source,body)
 if edge:return "native_complete_mine_edge"
 for row in record.sites.values():
  if witness in row.owners:return "independent:MineOwner/"+str(witness).sha256_text()
 return ""

static func _owner(main:Node3D,host:Node,hit:Dictionary)->String:
 if hit.is_empty():return ""
 var body=hit.get("collider")
 if not is_instance_valid(body) or not body is PhysicsBody3D or not body.is_inside_tree() or body.is_queued_for_deletion():return ""
 for i in host.runtimes.size():
  var rt:Node3D=host.runtimes[i]
  if rt.is_ancestor_of(body):return ("lower" if i==0 else "high") if rt.owns_ready_floor(body,hit.position) else ""
 if not main.level.is_ancestor_of(body):return ""
 var path:=String(main.level.get_path_to(body))
 return _mine_structural_owner(main,host,body) if "@" in path else "independent:"+path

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
  var edge_owner:=_owner(main,host,foot)
  if edge_owner.is_empty() and not foot.is_empty() and is_instance_valid(foot.get("collider")) and foot.collider is Node3D:edge_owner=_mine_structural_owner(main,host,foot.collider,true)
  if edge_owner.is_empty() or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return ""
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
  elif pads[key].size()==5 and not owners[key][2].is_empty() and _pad_owner(main,host,pads[key][2],true)==owners[key][2]:
   # Original resident Continue already uses this authenticated unused
   # surveyed pad if the historical offset is not standable.
   companion_returns[key]={"kind":"surveyed_pad","pad_index":2,"at":pads[key][2],"owner":owners[key][2]}
 return {"schema":1,"source_commit":source_commit,"engine_hash":Engine.get_version_info().hash,"actual_native_host_verified":false,
  "pads":pads,"owners":owners,"missing":missing,"home_points":home_points,"home_owners":home_owners,"companion_returns":companion_returns,
  "original_registered_groups":raw.size(),"actual_verified_pad_groups":pads.size(),"deferred_harbor_site_keys":deferred_harbor_site_keys}

static func write_draft(main:Node3D,source_commit:String)->Dictionary:
 var registry:=capture(main,source_commit)
 if registry.is_empty():return {}
 var resource:=Resource.new();resource.set_meta("checkpoint_registry_v1",registry)
 if ResourceSaver.save(resource,DRAFT)!=OK:return {}
 return {"path":DRAFT,"sha256":FileAccess.get_sha256(DRAFT),"groups":registry.actual_verified_pad_groups,"original_groups":registry.original_registered_groups,"missing":registry.missing,"companion_returns":registry.companion_returns.size()}
