extends RefCounted
## Explicit, read-only capture-location survey. This is not a campaign
## encounter, Tarot location, portal, teleport, streaming-interest request,
## or capture/reward authority. Never run as an always-on settlement scanner.
const ID := "niu_hu_crushing_chasm"
const SITE := "lantern_old_spawn"
const MODEL := "res://assets/models/dimension_capture/beasts/niu_hu_crushing_chasm/locomotion/niu_hu_crushing_chasm_locomotion.gltf"
const RETURN_SITE := "lantern_town"
const RETURN_FIRE := Vector3(4,0,2) # legacy authored public checkpoint
const OLD_START := Vector3(0,0,6) # MountainLevel.START, not the new hidden house
const MAX_DISTANCE:=62.
const TOWN_MARGIN:=1.
const ROAD_SHOULDER:=3.6 # Valley.TRAIL_W, explicitly a half width
const POCKET_RADIUS_MIN:=2.
const HEADROOM:=.55
const FLOOR_NORMAL:=.81
const SOLID:=1
const BODY_CLEARANCE_MASK:=SOLID|8|(1<<22) # actual Pet mask includes brazier contact
# Nominated after native floor/clearance and both-party physical walks.
# This is world X/Z only; always derive Y from current resident terrain.
const PREPARED_POINT:=Vector2(-26,-12)

static func source_contract()->bool:
 var reg=load("res://scripts/world/alternate_dimension_location_registry.gd")
 var row:Dictionary=reg.capture_for(ID)
 var level_script=load("res://scripts/level.gd")
 var valley=load("res://scripts/valley.gd")
 return row.get("site")==SITE and row.get("native_model")==MODEL and row.get("capture_device")=="jade_chrono_talisman" and row.get("owner_location")=="Spawn Location by Latern Town" and level_script.START==OLD_START and is_equal_approx(valley.TRAIL_W,ROAD_SHOULDER)

## Only explicit caller review loads this detached model; no scene-tree
## enrollment, runtime animation, physics or dev practice actor.
static func measure_model()->AABB:
 var pack:=load(MODEL) as PackedScene
 if pack==null:return AABB()
 var model:=pack.instantiate() as Node3D
 if not is_instance_valid(model):return AABB()
 var bounds:=_bounds(model,Transform3D.IDENTITY)
 model.free()
 return bounds

static func _bounds(node:Node, parent:Transform3D)->AABB:
 var at:=parent
 if node is Node3D:at=parent*(node as Node3D).transform
 var box:=AABB()
 if node is MeshInstance3D and node.mesh!=null:box=at*node.get_aabb()
 for child in node.get_children():
  var b:=_bounds(child,at)
  if b.size.length_squared()<=0.:continue
  box=box.merge(b) if box.size.length_squared()>0. else b
 return box

static func clearance_radius(box:AABB)->float:
 if not box.position.is_finite() or not box.size.is_finite() or box.size.y<.25:return INF
 var extent:=Vector2(maxf(absf(box.position.x),absf(box.end.x)),maxf(absf(box.position.z),absf(box.end.z)))
 # Enclose a full yaw turn of actual source mesh plus space for limbs/snow.
 # This is static envelope only, not a certified attack/capture sweep.
 return maxf(POCKET_RADIUS_MIN,extent.length()+.75)

static func _row_fail(reason:String)->Dictionary:
 return {"placement_ready":false,"portal_ready":false,"capture_ready":false,"reason":reason,"site":SITE,"model":ID}

static func valid_level(level,chart)->bool:
 if not is_instance_valid(level) or not level.is_inside_tree() or level.get_script()==null or level.get_script().resource_path!="res://scripts/level.gd":return false
 if not is_instance_valid(chart) or chart.get_script()==null or chart.get_script().resource_path!="res://scripts/exploration_map.gd":return false
 var reg=load("res://scripts/world/alternate_dimension_location_registry.gd")
 if not is_instance_valid(reg.resolve_owner(level,SITE)) or not is_instance_valid(level.terrain):return false
 return level.terrain.is_inside_tree() and source_contract()

static func road_distance(point:Vector2)->float:
 var route:Array=load("res://scripts/valley.gd").pass_trail()
 var best:=INF
 # Valley's route points use (x,z,height), not world Vector3 ordering.
 for i in range(route.size()-1):
  var a:Vector3=route[i];var b:Vector3=route[i+1]
  best=minf(best,point.distance_to(Geometry2D.get_closest_point_to_segment(point,Vector2(a.x,a.y),Vector2(b.x,b.y))))
 return best

static func _outside_settlements(chart,p:Vector3)->bool:
 var towns=load("res://scripts/narrator_daughter_towns.gd")
 if not towns.town_at(chart,p,"",TOWN_MARGIN).is_empty():return false
 var point:=Vector2(p.x,p.z)
 # Deliberately use full authored settlement outlines even if their atlas
 # center-radius or vertical bounds miss a peripheral snow shelf.
 for poly in [load("res://scripts/world/lantern_land.gd").EDGE,load("res://scripts/world/farm_land.gd").EDGE,load("res://scripts/world/jade_land.gd").WALL]:
  var points:=PackedVector2Array(poly)
  if Geometry2D.is_point_in_polygon(point,points):return false
  for i in points.size():
   if point.distance_to(Geometry2D.get_closest_point_to_segment(point,points[i],points[(i+1)%points.size()]))<TOWN_MARGIN:return false
 return true

static func floor_at(level,point:Vector2,nominal:float=INF)->Dictionary:
 if not point.is_finite():return {}
 var height:float=level.terrain.ground_y(point.x,point.y) if not is_finite(nominal) else nominal
 if not is_finite(height):return {}
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 var query:=PhysicsRayQueryParameters3D.create(Vector3(point.x,height+4.,point.y),Vector3(point.x,height-5.,point.y),SOLID)
 return space.intersect_ray(query)

static func _lower_floor(level,hit:Dictionary)->bool:
 if hit.is_empty() or not is_instance_valid(hit.collider):return false
 var lower=level.terrain.get_node_or_null("LowerSlopes")
 if not is_instance_valid(lower) or not lower.is_inside_tree():return false
 if hit.collider==lower.get_node_or_null("Ground"):return true
 # Cold/missing terrain cells are never presumed safe, nor requested here.
 if lower.has_meta("cell_stream"):
  var rt=lower.get_meta("cell_stream")
  return is_instance_valid(rt) and rt.owns_ready_floor(hit.collider,hit.position)
 return false

static func _clear(space:PhysicsDirectSpaceState3D,at:Vector3,radius:float,height:float)->bool:
 var shape:=CylinderShape3D.new()
 shape.radius=radius;shape.height=height
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=shape;q.collision_mask=BODY_CLEARANCE_MASK
 q.transform=Transform3D(Basis.IDENTITY,at+Vector3.UP*(height*.5+.14))
 return space.intersect_shape(q,1).is_empty()

## Check each nominated site against source model envelope, full town
## outlines, public road half-width, real exact terrain floor/shape, and
## native checkpoint guard. No mutation even if every check succeeds.
static func inspect_pocket(level,chart,point:Vector2,box:AABB)->Dictionary:
 if not valid_level(level,chart):return _row_fail("missing_real_old_spawn_owner")
 var radius:=clearance_radius(box)
 if not is_finite(radius):return _row_fail("missing_authentic_model")
 if not point.is_finite() or point.distance_to(Vector2(OLD_START.x,OLD_START.z))>MAX_DISTANCE:return _row_fail("outside_old_spawn_neighborhood")
 if road_distance(point)<ROAD_SHOULDER+radius:return _row_fail("public_road")
 # The tempting flat pad farther north is the existing shrine lift yard,
 # not spare wilderness. Preserve its whole shaped approach and the tent.
 var shrine=load("res://scripts/goat_shrine.gd")
 var base:Vector3=shrine.BASE
 var top:Vector3=shrine.OLD_TOP
 if point.distance_to(Vector2(base.x,base.z))<shrine.BASE_R*1.6+radius or point.distance_to(Vector2(top.x,top.z))<shrine.R*1.25+radius:return _row_fail("ordinary_goat_shrine")
 var ruined:Vector3=shrine.TOP
 if point.distance_to(Vector2(ruined.x,ruined.z))<shrine.R*1.25+radius:return _row_fail("remote_goat_shrine")
 if point.distance_to(Vector2(-44.,-13.5))<5.3+radius:return _row_fail("ordinary_dusty_tent")
 # All public checkpoint pads/fires remain free of capture/portal objects.
 for fire in level.campfires:
  if is_instance_valid(fire) and Vector2(fire.global_position.x,fire.global_position.z).distance_to(point)<15.+radius:return _row_fail("public_checkpoint")
 var hit:=floor_at(level,point)
 if not _lower_floor(level,hit) or hit.normal.y<FLOOR_NORMAL:return _row_fail("native_lower_floor_missing_or_steep")
 var origin:Vector3=hit.position
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 var points:Array[Vector2]=[point]
 for ring in [radius*.5,radius]:
  for i in 16:points.append(point+Vector2.from_angle(TAU*float(i)/16.)*ring)
 var lo:=origin.y;var hi:=origin.y
 for q in points:
  var foot:=floor_at(level,q,origin.y)
  if not _lower_floor(level,foot) or foot.normal.y<FLOOR_NORMAL or absf(foot.position.y-origin.y)>.8:return _row_fail("broken_or_steep_footprint")
  if not _outside_settlements(chart,foot.position):return _row_fail("settlement_footprint")
  lo=minf(lo,foot.position.y);hi=maxf(hi,foot.position.y)
  # Actual ground, not a roof/wall, and a standing player-height probe.
  if not _clear(space,foot.position,.42,1.78):return _row_fail("footprint_occupied")
 # One full-width overhead cylinder catches obstacles in the gaps between
 # samples, clear above the highest native floor point rather than inside
 # a slope. Lower individual columns above protect the lower approaches.
 if not _clear(space,Vector3(origin.x,hi,origin.z),radius,box.size.y+HEADROOM):return _row_fail("model_envelope_occupied")
 var result:=_row_fail("native_pocket_geometry_only")
 result["placement_ready"]=true
 result["at"]=origin
 result["radius"]=radius
 result["floor_relief"]=hi-lo
 result["road_distance"]=road_distance(point)
 result["samples"]=points.size()
 return result

## Read-only exact existing public checkpoint identity by legacy metadata,
## not autogenerated node name. Seat pad registration was done by the normal
## checkpoint installer. Calls native existing fit tests, no save mutation.
static func inspect_return(level,chart)->Dictionary:
 if not valid_level(level,chart):return {"return_ready":false,"portal_ready":false}
 var found=[]
 for fire in level.campfires:
  if not is_instance_valid(fire) or fire.get_meta("checkpoint_site","")!=RETURN_SITE:continue
  if fire.global_position.distance_to(RETURN_FIRE)<.12:found.append(fire)
 if found.size()!=1:return {"return_ready":false,"portal_ready":false}
 var fire=found[0]
 var game=level.get_tree().root.get_node_or_null("Game")
 var center:Vector3=fire.checkpoint_position()
 var key:=Vector3i((center*10.).round())
 if not is_instance_valid(game) or fire.seat_pads.size()!=5 or game._checkpoint_site_pads.get(key)!=fire.seat_pads:return {"return_ready":false,"portal_ready":false}
 var probe=load("res://scripts/upper_route_checkpoints.gd")
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 for pad:Vector3 in fire.seat_pads:
  var h:Dictionary=probe._floor_at(space,pad-Vector3.UP,1.)
  if h.is_empty() or not level.is_ancestor_of(h.collider) or h.normal.y<FLOOR_NORMAL or absf(h.position.y+1.-pad.y)>.035 or not probe._standing_clear(space,h.position) or not probe._full_body_lands(space,pad):return {"return_ready":false,"portal_ready":false}
  for offset:Vector2 in probe.EDGE_SAMPLES:
   var edge=probe._floor_at(space,h.position+Vector3(offset.x,0,offset.y),.25)
   if edge.is_empty() or not level.is_ancestor_of(edge.collider) or edge.normal.y<FLOOR_NORMAL or absf(edge.position.y-h.position.y)>.24:return {"return_ready":false,"portal_ready":false}
 return {"return_ready":true,"portal_ready":false,"site":RETURN_SITE,"pads":fire.seat_pads.duplicate(),"center":center}

## Re-evaluate the single nominated pocket against the live exact source.
## Use only in an explicit later review; never as a tick/streaming trigger.
## Return-pad readiness is separate; neither result authorizes a portal.
static func inspect_prepared(level,chart)->Dictionary:
 if not valid_level(level,chart):return _row_fail("missing_real_old_spawn_owner")
 if not _lower_floor(level,floor_at(level,PREPARED_POINT)):return _row_fail("native_lower_floor_not_resident")
 var result:=inspect_pocket(level,chart,PREPARED_POINT,measure_model())
 result["public_return"]=inspect_return(level,chart)
 return result
