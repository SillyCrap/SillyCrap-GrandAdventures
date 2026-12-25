extends Node3D
## Explicit whole-building, one-way physical residency. Do not enroll arbitrary
## live/quest/transport owners or merge the proxy through WorldBudget. The host
## must gate movement and portals until resident() and native destination QA.
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const PIECES=preload("res://scripts/buildings/pieces.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const PROXY_ROOT:="user://building_stream_proxy_v1"
const VERSION:=1
const MAX_PROXY:=32*1024*1024
const META_KEYS:=["size","order","sockets","levels","bore","ties","route","triangles"]
enum State {PROXY, QUEUED, ATTACHING, RESIDENT, BLOCKED}
var _state:=State.PROXY
var _key:=""
var _original_order:Dictionary={}
var _local_bounds:=AABB()
var _proxy:MeshInstance3D
var _expected_shapes:=0
var _full_loader:Callable
var _fallback:Callable
var _queued_by:Dictionary={}
var _admissions:=0
var _fallback_used:=false

static func _key_for(order:Dictionary)->String:
 return BAKE.key(MAKER.roll(order),PIECES,FINE.lite,FINE.plain_materials())
static func _meta(p:Dictionary,b:Dictionary)->Dictionary:
 return {"size":MAKER.footprint(p),"order":p,"sockets":b.sockets,"levels":b.levels,"bore":MAKER.bore(p),"ties":b.ties,"route":b.route,"triangles":Vector2i(b.triangles,b.far_triangles)}
static func _bounds(b:Dictionary)->AABB:
 var box:AABB=b.near.get_aabb()
 for q in b.solids+b.ramps:
  box=box.merge(q[0]*AABB(-q[1]*0.5,q[1]))
 for q in b.hulls:
  for v in q[1]:box=box.expand(q[0]*v)
 return box
static func _valid_bounds(box:AABB)->bool:
 return box.position.is_finite() and box.size.is_finite() and box.size.x>0 and box.size.y>0 and box.size.z>0
static func _eligible(p:Dictionary,b:Dictionary)->bool:
 return p.get("walk_in",false) and p.get("trade","")!="honey" and not b.sockets.has("drip_from") and b.near is ArrayMesh and b.far is ArrayMesh and b.solids.size()+b.ramps.size()+b.hulls.size()>0 and _valid_bounds(_bounds(b))
static func _proxy_path(key:String)->String:return PROXY_ROOT.path_join(key+".res")
static func write_proxy(original_order:Dictionary,final_order:Dictionary,built:Dictionary)->bool:
 # Source authoring only: separate physical resource contains no near mesh,
 # body or door arrays. The original existing full pack stays on disk.
 if not BAKE.writing() or not _eligible(final_order,built):return false
 var key:=_key_for(original_order)
 if key.is_empty() or not FileAccess.file_exists(BAKE.path_for(key)):return false
 var metadata:=_meta(final_order,built)
 if not BAKE.pure(metadata):return false
 var far:=BAKE._save_mesh(built.far,MAKER._bake_materials(final_order))
 if far.is_empty():return false
 var resource:=Resource.new()
 resource.set_meta("version",VERSION);resource.set_meta("key",key);resource.set_meta("source",BAKE.source_context())
 resource.set_meta("data",var_to_bytes({"meta":metadata,"bounds":_bounds(built),"shapes":built.solids.size()+built.ramps.size()+built.hulls.size()}));resource.set_meta("far",far)
 if DirAccess.make_dir_recursive_absolute(PROXY_ROOT)!=OK:return false
 var path:=_proxy_path(key);var tmp:=path+".%d.res"%OS.get_process_id()
 if ResourceSaver.save(resource,tmp,ResourceSaver.FLAG_COMPRESS)!=OK:return false
 var digest:=FileAccess.get_sha256(tmp);var side:=FileAccess.open(tmp+".sha256",FileAccess.WRITE)
 if digest.is_empty() or side==null:DirAccess.remove_absolute(tmp);return false
 side.store_string(digest);side.close()
 if DirAccess.rename_absolute(tmp,path)!=OK:return false
 return DirAccess.rename_absolute(tmp+".sha256",path+".sha256")==OK

static func _proxy_record(key:String)->Dictionary:
 if not BAKE.reading() or key.is_empty():return {}
 var path:=_proxy_path(key);var f:=FileAccess.open(path,FileAccess.READ);var side:=FileAccess.open(path+".sha256",FileAccess.READ)
 if f==null or side==null:return {}
 var length:=f.get_length();f.close()
 if side.get_length()>128 or length<=0 or length>MAX_PROXY:return {}
 var digest:=side.get_as_text().strip_edges();side.close()
 if digest.length()!=64 or digest!=FileAccess.get_sha256(path):return {}
 var pack:=ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
 return _decode_proxy(key,pack)

static func _decode_proxy(key:String,pack:Resource)->Dictionary:
 if pack==null or pack.get_meta("version",-1)!=VERSION or pack.get_meta("key","")!=key or pack.get_meta("source","")!=BAKE.source_context():return {}
 if not pack.get_meta("data",null) is PackedByteArray or not pack.get_meta("far",null) is Dictionary:return {}
 var data:Variant=bytes_to_var(pack.get_meta("data"))
 if not data is Dictionary or not BAKE.pure(data) or not data.get("meta") is Dictionary or not data.meta.has_all(META_KEYS) or not data.get("bounds") is AABB or not _valid_bounds(data.bounds) or int(data.get("shapes",0))<=0:return {}
 var mesh:=BAKE._read_mesh(pack.get_meta("far"),MAKER._bake_materials(data.meta.order),{})
 if mesh==null:return {}
 data["far"]=mesh
 return data

# Native source-scope entry point; packaged provider must attest split proxy
# resource in its final-source manifest before replacing this source reader.
# Fallback is original Maker.make immediately if no valid far-only record.
static func create(order:Dictionary,enabled:bool,verified_proxy_provider:Callable=Callable(),verified_full_provider:Callable=Callable())->Node3D:
 if not enabled:return MAKER.make(order)
 var frozen:=order.duplicate(true)
 var key:=_key_for(frozen);var row:Dictionary={}
 # Only a host-supplied package gate that has already verified the exact
 # manifest entry SHA may supply a Resource here. No file path is accepted.
 if verified_proxy_provider.is_valid() and not key.is_empty():
  var pack:Variant=verified_proxy_provider.call(key)
  if pack is Resource:row=_decode_proxy(key,pack)
 else:row=_proxy_record(key)
 if row.is_empty():
  if "--experimental-world-stream-host" in OS.get_cmdline_user_args():
   print("BUILDING_STREAM_FALLBACK style=",frozen.get("style","")," seed=",frozen.get("seed",0)," name=",frozen.get("name","")," key=",key," plan=",MAKER.roll(frozen))
  return MAKER.make(order)
 var self_script=load("res://scripts/world/building_stream_owner.gd")
 var owner:Node3D=self_script.new()
 owner.add_to_group("building_stream_owner");owner._key=key;owner._original_order=frozen;owner._local_bounds=row.bounds;owner._expected_shapes=row.shapes
 if verified_full_provider.is_valid():
  var sealed_source:=BAKE.source_context()
  owner._full_loader=func():
   var payload:Variant=verified_full_provider.call(key,BAKE.VERSION,sealed_source)
   return BAKE._unpack(payload,MAKER._bake_materials) if payload is Dictionary and not payload.is_empty() else {}
 else:owner._full_loader=func():return BAKE.read(key,MAKER._bake_materials)
 owner._fallback=func():return MAKER.make(frozen)
 owner.name="Building_%s_%d"%[row.meta.order.style,row.meta.order.seed]
 for k in META_KEYS:owner.set_meta(k,row.meta[k])
 owner._proxy=MeshInstance3D.new();owner._proxy.name="Far";owner._proxy.mesh=row.far;owner._proxy.visibility_range_begin=0.0;owner._proxy.visibility_range_end=maxf(420.0,row.meta.size.length()*60.0);owner.add_child(owner._proxy)
 return owner

func resident()->bool:return _state==State.RESIDENT
func state()->int:return _state
func admissions()->int:return _admissions
func fallback_used()->bool:return _fallback_used
func body()->StaticBody3D:return get_node_or_null("Body") as StaticBody3D
func requires_point(world_xyz:Vector3,margin:=3.0)->bool:
 return is_inside_tree() and world_xyz.is_finite() and _local_bounds.grow(clampf(margin,0.0,24.0)).has_point(to_local(world_xyz))
func _owner_ok(seat:int,host_verified:bool)->bool:return host_verified and seat>=1 and seat<=5
func _queue(owner_id:Variant)->void:
 _queued_by[owner_id]=true
 if _state==State.PROXY:_state=State.QUEUED;_admit.call_deferred()
func request_point(seat:int,world_xyz:Vector3,host_verified:bool,margin:=3.0)->bool:
 if not _owner_ok(seat,host_verified) or not requires_point(world_xyz,margin):return false
 if resident():return true
 _queue(seat);return false
func request_portal(seat:int,socket_name:String,world_xyz:Vector3,host_verified:bool)->bool:
 if not _owner_ok(seat,host_verified) or not requires_point(world_xyz) or not (socket_name=="door" or socket_name.begins_with("landing_") or socket_name.begins_with("balcony_")):return false
 var sockets:Dictionary=get_meta("sockets",{});var socket:Variant=sockets.get(socket_name,null)
 if not socket is Vector3 or to_global(socket).distance_to(world_xyz)>2.0:return false
 if resident():return true
 _queue(seat);return false
func gate_segment(seat:int,from:Vector3,to:Vector3,host_verified:bool)->bool:
 if not _owner_ok(seat,host_verified) or not is_inside_tree() or not from.is_finite() or not to.is_finite():return false
 var box:=_local_bounds.grow(1.25);var a:=to_local(from);var b:=to_local(to)
 if not box.has_point(a) and not box.has_point(b) and box.intersects_segment(a,b)==null:return true
 if resident():return true
 _queue(seat);return false
# Host supplies the real sweep's world-space AABB, including capsule radius
# and vertical extremities. Transform into this rotated owner's local frame
# conservatively; unlike a 2D proximity test, separated elevations remain out.
func gate_swept_bounds(seat:int,world_bounds:AABB,host_verified:bool,npc:Node3D=null)->bool:
 if not host_verified or not is_inside_tree() or not _valid_bounds(world_bounds):return false
 var owner_id:Variant=seat
 if seat==0:
  if not is_instance_valid(npc) or not npc is CharacterBody3D or not npc.is_inside_tree():return false
  owner_id="npc:%d"%npc.get_instance_id()
 elif not _owner_ok(seat,host_verified):return false
 var local_sweep:=global_transform.affine_inverse()*world_bounds
 if not _local_bounds.grow(0.35).intersects(local_sweep):return true
 if resident():return true
 _queue(owner_id);return false

# The authoritative host's original authored checkpoint survey may need
# this owner's physical walls/headroom. This is not a player or NPC seat.
func request_registration_bounds(world_bounds:AABB,host_verified:bool)->bool:
 if not host_verified or not is_inside_tree() or not _valid_bounds(world_bounds):return false
 if not _local_bounds.grow(.35).intersects(global_transform.affine_inverse()*world_bounds):return true
 if resident():return true
 _queue("original_checkpoint_registration");return false

func _same_metadata(n:Node3D)->bool:
 for k in META_KEYS:
  if not n.has_meta(k) or n.get_meta(k)!=get_meta(k):return false
 return n.has_node("Near") and n.has_node("Far") and n.has_node("Body") and n.get_node("Body").get_child_count()==_expected_shapes
func _admit()->void:
 if _state!=State.QUEUED or not is_inside_tree():return
 _state=State.ATTACHING;_admissions+=1
 var cached:Dictionary=_full_loader.call()
 var next:Node3D
 if not cached.is_empty():next=MAKER._node(cached.order,cached.built)
 if next==null or not _same_metadata(next):
  if next!=null:next.free()
  _fallback_used=true;next=_fallback.call()
 if next==null or not _same_metadata(next):
  if next!=null:next.free()
  _state=State.BLOCKED;return
 # Keep the referenced owner root and external children stable. Replace only
 # the original proxy. Fresh original nodes retain internal object references.
 remove_child(_proxy);_proxy.free();_proxy=null
 for child in next.get_children():next.remove_child(child);add_child(child)
 next.free()
 load("res://scripts/world_budget.gd").new().set_ranges(self,FINE.handheld)
 # Physics authority requires actual registered native body, not a mesh node
 # or render-visible flag. Keep all loaded owner state for this session.
 await get_tree().physics_frame;await get_tree().process_frame;await get_tree().physics_frame
 if not is_inside_tree():return
 var physical:=body()
 if physical!=null and PhysicsServer3D.body_get_space(physical.get_rid())==get_world_3d().space and PhysicsServer3D.body_get_shape_count(physical.get_rid())==_expected_shapes:_state=State.RESIDENT
 else:_state=State.BLOCKED
