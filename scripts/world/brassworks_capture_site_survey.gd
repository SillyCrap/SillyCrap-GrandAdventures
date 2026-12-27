extends RefCounted
## Explicit developer-only physical preparation of the owner's BeltonsIron
## capture location. Never an enemy/capture/portal/teleport/save authority.
const ID:="thunderhorn_bellwraith"
const SITE:="brassworks"
const MODEL:="res://assets/models/dimension_capture/beasts/thunderhorn_bellwraith/rig/thunderhorn_bellwraith_motion.gltf"
const FIRE:="BrassworksYardFire"
const FLOOR_NORMAL:=.81
const MASK:=1|8|(1<<22)
const MODEL_MARGIN:=.75
const HEADROOM:=.55
const NEIGHBORHOOD:=65.
# Selected site (world X/Z), static approach only; later recheck native Y.
const PREPARED_POINT:=Vector2(-210,-929)

static func source_contract()->bool:
 var reg=load("res://scripts/world/alternate_dimension_location_registry.gd")
 var row:Dictionary=reg.capture_for(ID)
 var s:Dictionary=reg.site_for(SITE)
 return row.get("owner_name")=="Yang Yanguai" and row.get("owner_location")=="BeltonsIron" and row.get("site")==SITE and row.get("native_model")==MODEL and row.get("alias_evidence","").contains("confirm exact model alias before enrollment") and row.get("capture_device")=="jade_chrono_talisman" and s.get("return_fire")==FIRE and reg.tarot_for(13).get("site")==SITE and reg.tarot_for(13).get("asset_candidate")=="tarot_13_tyrant_belton"

static func result(reason:String)->Dictionary:
 return {"placement_ready":false,"portal_ready":false,"capture_ready":false,"alias_confirmed":false,"return_ready":false,"reason":reason,"site":SITE,"model":ID}

static func measure_model()->AABB:
 var pack:=load(MODEL) as PackedScene
 if pack==null:return AABB()
 var model=pack.instantiate()
 var box:AABB=load("res://scripts/world/niu_hu_site_survey.gd")._bounds(model,Transform3D.IDENTITY)
 model.free()
 return box

static func radius_for(box:AABB)->float:
 if not box.position.is_finite() or not box.size.is_finite() or box.size.y<.25:return INF
 return maxf(1.5,Vector2(maxf(absf(box.position.x),absf(box.end.x)),maxf(absf(box.position.z),absf(box.end.z))).length()+MODEL_MARGIN)

static func wharf_for(level):
 if not is_instance_valid(level):return null
 var works=load("res://scripts/world/alternate_dimension_location_registry.gd").resolve_owner(level,SITE)
 if not is_instance_valid(works):return null
 var station=works.get_parent()
 if not is_instance_valid(station) or station.name!="OreTransferTrestle":return null
 return station.get_parent()

static func valid_level(level,chart)->bool:
 if not is_instance_valid(level) or not level.is_inside_tree() or level.get_script()==null or level.get_script().resource_path!="res://scripts/level.gd":return false
 if not is_instance_valid(chart) or chart.get_script()==null or chart.get_script().resource_path!="res://scripts/exploration_map.gd" or not chart._built.has(SITE):return false
 var wharf=wharf_for(level)
 if not is_instance_valid(wharf) or not is_instance_valid(level.gloom) or wharf.get_parent()!=level.gloom:return false
 if not is_instance_valid(level.high) or not is_instance_valid(level.high.rock) or not level.high.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
 if not is_instance_valid(level.high.get_node_or_null("Land/Ground")) or not is_instance_valid(level.high.get_node_or_null("Land/Things")) or not is_instance_valid(level.high.get_node_or_null("RockAroundMine")):return false
 if chart._built[SITE].at.distance_to(wharf.to_global(Vector3(-17.62,.84,36.34)))>.02:return false
 # Actual native cargo and lift owners, not empty deferred shells.
 for pair in [["GloomLightningCargoHarbor","res://scripts/gloom_lightning_harbor.gd"],["LightningPassengerLiftAndSkywalk","res://scripts/gloom_passenger_lift.gd"]]:
  var matches=level.find_children(pair[0],"Node3D",true,false)
  if matches.size()!=1 or matches[0].get_script()==null or matches[0].get_script().resource_path!=pair[1]:return false
  if matches[0].get_child_count()==0:return false
 return source_contract()

static func floor_at(level,p:Vector2,nominal:=INF)->Dictionary:
 if not p.is_finite():return {}
 var y:float=level.high.land_face_y(p.x,p.y) if not is_finite(nominal) else nominal
 if not is_finite(y):return {}
 return level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+4,p.y),Vector3(p.x,y-5,p.y),1))

static func native_ground(level,h:Dictionary)->bool:
 return not h.is_empty() and is_instance_valid(h.collider) and h.collider==level.high.get_node_or_null("Land/Ground")

static func line_distance(p:Vector2,line:Array,xy:=false)->float:
 var best:=INF
 for i in range(line.size()-1):
  var a:Vector3=line[i];var b:Vector3=line[i+1]
  best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.y if xy else a.z),Vector2(b.x,b.y if xy else b.z))))
 return best

static func lava_clear(level,p:Vector2,radius:float)->bool:
 # Actual production hazard stamps; add continuous river/inter-stamp
 # margin plus lava-pool radius. This is not a change to contact damage.
 for row in level.gloom.lava_pools:
  var at:Vector3=row[0]
  if p.distance_to(Vector2(at.x,at.z))<float(row[1])+radius+1.:return false
 return true

static func exclusion(level,chart,p:Vector2,radius:float)->String:
 var wharf=wharf_for(level)
 var q:Vector3=wharf.to_local(Vector3(p.x,wharf.global_position.y,p.y))
 if p.distance_to(Vector2(chart._built[SITE].at.x,chart._built[SITE].at.z))>NEIGHBORHOOD:return "outside_brassworks_neighborhood"
 # Public ash traversal, ore transfer, hoist/load yard, smithy and apron.
 # Reserve the full deck/hoist footprint even on terrain far below it.
 if q.z>=-25.-radius and q.z<=53.+radius and absf(q.x)<5.+radius:return "public_ash_crossing"
 if Rect2(-31,23,51,30).grow(radius).has_point(Vector2(q.x,q.z)):return "freight_and_old_berth"
 # Reserve native elevated passenger/cargo/lift complex in plan; also
 # the underground mine mouth and actual bore travel corridor.
 if line_distance(p,load("res://scripts/jade_cliff_line.gd").ALIGNMENT)<load("res://scripts/jade_cliff_line.gd").HALF+radius:return "rail_alignment"
 if Rect2(-237,-903,35,36).grow(radius).has_point(p):return "lightning_cargo_or_lift"
 if Rect2(-211,-925,61,64).grow(radius).has_point(p):
  # Passenger skywalk/terrace at 225m, not the lower western caldera.
  # Conservative vertical protection: don't nominate near its footprint.
  return "elevated_passenger_complex"
 if line_distance(p,load("res://scripts/jade_bores.gd").GLOOM)<5.+radius:return "mine_route"
 if line_distance(p,level.high.TRAIL,true)<level.high.TRAIL_W+radius:return "public_highway"
 var y:float=level.high.land_face_y(p.x,p.y)
 if not load("res://scripts/narrator_daughter_towns.gd").town_at(chart,Vector3(p.x,y,p.y),"",1.+radius).is_empty():return "settlement_or_passenger_floor"
 for row in load("res://scripts/upper_route_checkpoints.gd").SITES:
  var at:Vector3=row[1]
  if p.distance_to(Vector2(at.x,at.z))<15.+radius:return "public_checkpoint"
 if not lava_clear(level,p,radius):return "lava_envelope"
 return ""

static func visual_sources(level)->Dictionary:
 var things=level.high.get_node_or_null("Land/Things")
 if not is_instance_valid(things) or things.list.is_empty():return {"ok":false}
 var rows=[]
 for row in things.list:
  var mesh:Mesh=row[1].mesh
  var tf:Transform3D=things.global_transform*row[4]
  if is_instance_valid(mesh):rows.append([tf*mesh.get_aabb(),tf,mesh])
 # Native actual author geometry. Do not read generated MultiMesh instance
 # transforms from dummy renderer; unseen non-land MultiMeshes fail closed.
 for base in [level.gloom,level.high.get_node("RockAroundMine")]+level.find_children("GloomLightningCargoHarbor","Node3D",true,false)+level.find_children("LightningPassengerLiftAndSkywalk","Node3D",true,false):
  for m in base.find_children("*","MultiMeshInstance3D",true,false):
   # The known local kiln smoke is an animated atmospheric emitter,
   # not solid vegetation or set dressing. Its freight sector is reserved.
   if not String(m.get_path()).ends_with("/KilnPlume/Plume/Puffs"):return {"ok":false,"reason":"untested_batched_visuals"}
  for n in base.find_children("*","MeshInstance3D",true,false):
   if n.mesh==null:continue
   rows.append([n.global_transform*n.mesh.get_aabb(),n.global_transform,n.mesh])
 return {"ok":true,"rows":rows,"baked_count":things.list.size()}

static func inspect_geometry(level,chart,p:Vector2,box:AABB)->Dictionary:
 if not valid_level(level,chart):return result("missing_real_brassworks_owner")
 var r:=radius_for(box)
 if not p.is_finite() or not is_finite(r):return result("missing_authentic_model_or_position")
 var why:=exclusion(level,chart,p,r)
 if not why.is_empty():return result(why)
 var hit:=floor_at(level,p)
 if not native_ground(level,hit) or hit.normal.y<FLOOR_NORMAL:return result("native_baked_floor_missing_or_steep")
 var at:Vector3=hit.position
 # Below-deck gorge shelves are not a candidate just because they are flat.
 if absf(at.y-level.gloom.c.y)>3.:return result("not_public_caldera_elevation")
 var samples:Array[Vector2]=[p]
 for ring in [r*.5,r]:
  for i in 16:samples.append(p+Vector2.from_angle(TAU*i/16.)*float(ring))
 var lo:=at.y;var hi:=at.y
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 var shape:=CylinderShape3D.new();shape.radius=.4;shape.height=1.78
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=MASK
 for x in samples:
  var h:=floor_at(level,x,at.y)
  if not native_ground(level,h) or h.normal.y<FLOOR_NORMAL or absf(h.position.y-at.y)>.7:return result("broken_or_steep_footprint")
  if not lava_clear(level,x,.4):return result("lava_footprint")
  lo=minf(lo,h.position.y);hi=maxf(hi,h.position.y)
  q.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*(shape.height*.5+.14))
  if not space.intersect_shape(q,1).is_empty():return result("native_footprint_occupied")
 shape.radius=r;shape.height=box.size.y+HEADROOM
 q.transform=Transform3D(Basis.IDENTITY,Vector3(at.x,hi+shape.height*.5+.14,at.z))
 if not space.intersect_shape(q,1).is_empty():return result("model_physics_envelope_occupied")
 var out:=result("native_geometry_only_visual_unchecked")
 out.geometry_ready=true;out.at=at;out.radius=r;out.floor_relief=hi-lo;out.samples=samples.size()
 out.freight_distance=p.distance_to(Vector2(chart._built[SITE].at.x,chart._built[SITE].at.z))
 out.rail_distance=line_distance(p,load("res://scripts/jade_cliff_line.gd").ALIGNMENT)
 var lava:=INF
 for row in level.gloom.lava_pools:
  var c:Vector3=row[0]
  lava=minf(lava,p.distance_to(Vector2(c.x,c.z))-float(row[1]))
 out.lava_edge_distance=lava
 # Existing ash/basalt plate top is at +.079..+.184m; low ornamental floor
 # can remain under the creature's feet. Reserve volume from +.20 onward.
 out.visual_box=AABB(Vector3(at.x-r,lo+.20,at.z-r),Vector3(r*2,hi-lo+box.size.y+HEADROOM,r*2))
 return out

static func inspect_pocket(level,chart,p:Vector2,box:AABB,visual:Dictionary)->Dictionary:
 var out:=inspect_geometry(level,chart,p,box)
 if not out.get("geometry_ready",false):return out
 if not visual.get("ok",false) or visual.get("rows",[]).is_empty() or visual.get("baked_count",0)<1:return result("unverified_native_visuals")
 if load("res://scripts/world/monk_capture_site_survey.gd").visually_blocked(visual.rows,out.visual_box):return result("native_prop_visual_envelope_occupied")
 out.erase("visual_box");out.placement_ready=true;out.reason="native_pocket_geometry_only"
 return out

static func inspect_public_approach(level,chart)->Dictionary:
 var bad={"approach_ready":false,"portal_ready":false,"return_ready":false}
 if not valid_level(level,chart):return bad
 var found=[]
 for fire in level.campfires:
  if is_instance_valid(fire) and fire.name==FIRE and fire.get_meta("checkpoint_site","")==SITE:found.append(fire)
 if found.size()!=1:return bad
 var f=found[0];var game=level.get_tree().root.get_node_or_null("Game")
 var center:Vector3=f.checkpoint_position();var key:=Vector3i((center*10.).round())
 if not is_instance_valid(game) or f.seat_pads.size()!=5 or game._checkpoint_site_pads.get(key)!=f.seat_pads:return bad
 var probe=load("res://scripts/upper_route_checkpoints.gd")
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 for pad:Vector3 in f.seat_pads:
  var h:Dictionary=probe._floor_at(space,pad-Vector3.UP,1.)
  if h.is_empty() or h.collider!=wharf_for(level).get_node_or_null("OreTransferTrestle") or h.normal.y<FLOOR_NORMAL or absf(h.position.y+1.-pad.y)>.035 or not probe._standing_clear(space,h.position) or not probe._full_body_lands(space,pad):return bad
  for offset:Vector2 in probe.EDGE_SAMPLES:
   var edge:Dictionary=probe._floor_at(space,h.position+Vector3(offset.x,0,offset.y),.25)
   if edge.is_empty() or edge.collider!=h.collider or edge.normal.y<FLOOR_NORMAL or absf(edge.position.y-h.position.y)>.24:return bad
 return {"approach_ready":true,"portal_ready":false,"return_ready":false,"site":SITE,"pads":f.seat_pads.duplicate(),"center":center}

static func inspect_prepared(level,chart)->Dictionary:
 if not valid_level(level,chart):return result("missing_real_brassworks_owner")
 var out:=inspect_pocket(level,chart,PREPARED_POINT,measure_model(),visual_sources(level))
 out.public_approach=inspect_public_approach(level,chart)
 return out

## The actual original ash footway runs UNDER the elevated CalderaSecretRail.
## A broad ray from 176m can select the rail roof instead of the lower public
## bridge. Explicit survey only; no new floor, teleporter or route authority.
static func ash_walk_floor(level,chart,local:Vector2)->Dictionary:
 if not valid_level(level,chart) or not local.is_finite() or absf(local.x)>1.1 or local.y< -23.2 or local.y>31.15:return {}
 var wharf=wharf_for(level)
 # The source _span joint has a very short lip at local z24. A ray can
 # contact its thin vertical seam instead of its adjacent standing top.
 # Return the actual adjacent support position (never invented nominal Y).
 for dz:float in [0.,.08,-.08,.16,-.16]:
  if local.y+dz< -23.2 or local.y+dz>31.15:continue
  var world:Vector3=wharf.to_global(Vector3(local.x,0.,local.y+dz))
  var from:=world+Vector3.UP*1.25
  var to:=world-Vector3.UP*2.5
  var hit:Dictionary=level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1))
  if hit.is_empty() or hit.normal.y<.65:continue
  var body=hit.collider
  if body!=wharf.get_node_or_null("OreTransferTrestle") and body!=level.high.get_node_or_null("RockAroundMine") and body!=level.high.get_node_or_null("Land/Ground"):continue
  hit.support_offset=dz
  return hit
 return {}
