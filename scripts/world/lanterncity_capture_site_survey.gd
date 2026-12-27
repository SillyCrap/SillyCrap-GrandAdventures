extends RefCounted
## Read-only development survey for the owner's Fengxi / LanternCity row.
## Never enroll a creature, spawn a portal, claim a reward or write a save.
const ID:="tusker_boar_demon_fengxi"
const SITE:="three_lantern_city"
const MODEL:="res://assets/models/dimension_capture/beasts/tusker_boar_demon_fengxi/rig/tusker_boar_demon_fengxi_rig.gltf"
const RETURN_NAME:="ThreeLanternCityFire"
const PLAN=preload("res://scripts/snow_city_plan.gd")
const MONK=preload("res://scripts/world/monk_capture_site_survey.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const PIRATE=preload("res://scripts/pirate_cat_docks.gd")
const MASK:=1|8|(1<<22)
const MODEL_MARGIN:=.65
const HEADROOM:=.55
const FLOOR_NORMAL:=.81
# Only review the market's east/south outside shoulder, not its busy
# plazas, buildings or the neighboring protected freight route/forest.
const REVIEW:=Rect2(43.,-448.,126.,165.)
const CAMP=preload("res://scripts/chick_camp_landform.gd")
# Original southern terrain-only candidate, retained for diagnostic parity.
# It is not a connected site. Prefer EAST_REVIEW_POINT for later review.
const PREPARED_POINT:=Vector2(87,-293)
const EAST_REVIEW_POINT:=Vector2(128,-368)
const CITY_SHA:="d20711b4ce37b7e7d484100333af74146b4354c1e3a921239587d5c0347ffeee"
const PLAN_SHA:="190fd3ced8585b02d9884c255cbf8f7bea85de27b3ef4ea280b1cce845927188"

static func source_contract()->bool:
 var row:Dictionary=REG.capture_for(ID)
 var own:Dictionary=REG.site_for(SITE)
 var tarot:Dictionary=REG.tarot_for(19)
 return row.get("owner_name")=="Fengxi" and row.get("owner_location")=="LanternCity" and row.get("site")==SITE and row.get("native_model")==MODEL and row.get("alias_evidence")=="direct source name" and row.get("capture_device")=="jade_chrono_talisman" and own.get("return_fire")==RETURN_NAME and tarot.get("site")==SITE and tarot.get("model_id")!=ID and REG.tarot_for(16).get("site")!=SITE

static func city_for(level):
 return REG.resolve_owner(level,SITE)

static func valid_level(level,chart)->bool:
 if not is_instance_valid(level) or not level.is_inside_tree() or level.get_script()==null or level.get_script().resource_path!="res://scripts/level.gd":return false
 if not is_instance_valid(chart) or chart.get_script()==null or chart.get_script().resource_path!="res://scripts/exploration_map.gd" or not chart._built.has(SITE):return false
 var city=city_for(level)
 if not is_instance_valid(city) or not city.is_resident() or not city.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
 if not is_instance_valid(level.high) or not is_instance_valid(level.high.rock) or level.high.get_script()==null or level.high.get_script().resource_path!="res://scripts/high_mountain.gd" or not level.high.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
 var arrival=city.get_node_or_null("Arrival")
 if not is_instance_valid(arrival) or chart._built[SITE].at.distance_to(arrival.global_position)>.02:return false
 return is_instance_valid(level.high.get_node_or_null("Land/Ground")) and is_instance_valid(level.high.get_node_or_null("Land/Things")) and source_contract()

static func measure_model()->AABB:
 var pack:=load(MODEL) as PackedScene
 if pack==null:return AABB()
 var actor:=pack.instantiate()
 var box:AABB=load("res://scripts/world/niu_hu_site_survey.gd")._bounds(actor,Transform3D.IDENTITY)
 actor.free()
 return box

static func radius_for(box:AABB)->float:
 if not box.position.is_finite() or not box.size.is_finite() or box.size.y<.25:return INF
 return maxf(1.75,Vector2(maxf(absf(box.position.x),absf(box.end.x)),maxf(absf(box.position.z),absf(box.end.z))).length()+MODEL_MARGIN)

static func result(reason:String)->Dictionary:
 return {"placement_ready":false,"portal_ready":false,"capture_ready":false,"return_ready":false,"reason":reason,"site":SITE,"model":ID}

static func floor_at(level,p:Vector2,nominal:=INF)->Dictionary:
 return MONK.floor_at(level,p,nominal)

static func segment_distance(p:Vector2,line:Array)->float:
 var best:=INF
 for i in line.size()-1:
  var a:Vector3=line[i];var b:Vector3=line[i+1]
  best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.z),Vector2(b.x,b.z))))
 return best

static func protected(level,chart,at:Vector3,radius:float)->bool:
 var p:=Vector2(at.x,at.z)
 if not REVIEW.grow(-radius).has_point(p):return true
 if PLAN.FOREST_BOUNDS.grow(radius+4.).has_point(p) or PLAN.PARK.grow(radius+5.).has_point(p):return true
 if CAMP.PAD.grow(radius+6.).has_point(p) or segment_distance(p,CAMP.ROUTE)<6.+radius:return true
 for lift:Vector4 in PLAN.LIFTS:
  if absf(p.x-lift.x)<15.+radius and absf(p.y-lift.y)<6.+radius:return true
 if PLAN.nearest(p).x<8.+radius or MONK.highway_distance(level.high,p)<level.high.TRAIL_W+radius+1.5:return true
 if segment_distance(p,PIRATE.SWITCHBACK)<6.+radius or p.distance_to(Vector2(PIRATE.ANCHOR.x,PIRATE.ANCHOR.z))<26.+radius:return true
 for plaza:Rect2 in PLAN.PLAZAS:
  if plaza.grow(radius+5.).has_point(p):return true
 for lot in PLAN.lots():
  var spec:Vector4=lot[0]
  if p.distance_to(Vector2(spec.x,spec.y))<Vector2(spec.z,spec.w).length()*.5+radius+3.:return true
 if not load("res://scripts/narrator_daughter_towns.gd").town_at(chart,at,"",radius+1.).is_empty():return true
 for f in level.campfires:
  if is_instance_valid(f) and p.distance_to(Vector2(f.global_position.x,f.global_position.z))<15.+radius:return true
 for source in load("res://scripts/upper_route_checkpoints.gd").SITES:
  var center:Vector3=source[1]
  if absf(center.y-at.y)<12. and p.distance_to(Vector2(center.x,center.z))<15.+radius:return true
 return false

# Read real baked native source transforms, not dummy-renderer MultiMesh
# getters. For city structures and single authored meshes additionally
# inspect real world transforms; the outer shoulder explicitly avoids
# the authored urban/planting extent and all route corridors.
static func visual_sources(level)->Dictionary:
 var city=city_for(level)
 if not is_instance_valid(city) or FileAccess.get_sha256("res://scripts/snow_city.gd")!=CITY_SHA or FileAccess.get_sha256("res://scripts/snow_city_plan.gd")!=PLAN_SHA:return {"ok":false}
 var things=level.high.get_node_or_null("Land/Things")
 if not is_instance_valid(things) or things.list.is_empty():return {"ok":false}
 var rows=[];var resident={}
 for row in things.list:
  MONK._visual_add(rows,things.global_transform*row[4],row[1].mesh)
  if not resident.has(row[0].name):resident[row[0].name]={}
  resident[row[0].name][row[4]]=true
 var num:=rows.size()
 for item in city.find_children("*","MeshInstance3D",true,false):
  if item.is_visible_in_tree() and item.mesh!=null:MONK._visual_add(rows,item.global_transform,item.mesh)
 var individual:=rows.size()-num
 var tree_count:=courtyard_rows(level,city,rows)
 if tree_count<=0:return {"ok":false}
 return {"ok":true,"rows":rows,"baked_count":num,"city_mesh_count":individual,"courtyard_count":tree_count,"resident":resident}

## Exact source replay, because headless dummy renderer has no MultiMesh
## transforms. Keep original plan, centers, seed-free offsets, counts and
## original native pine mesh; never plant or mutate any tree.
static func courtyard_rows(level,city,out:Array)->int:
 var kit:Array=load("res://scripts/terrain.gd").kit_mesh("pines")
 if kit.is_empty():return -1
 var sites:=[Vector2(-21.,-352.),Vector2(-6.,-352.),Vector2(-22.,-368.),Vector2(-6.,-368.)]
 for z in range(-427,-306,7):
  for x in range(-46,132,9):
   var p:=Vector2(x+sin(z*.2)*1.3,z+cos(x*.31)*1.5)
   if PLAN.nearest(p).x<5.3 or PLAN._road_distance(p)<5.5:continue
   if p.distance_to(Vector2(103.,-382.))<8. or p.distance_to(Vector2(-31.,-363.))<7.:continue
   var blocked:=false
   for lot in PLAN.lots():
    var a:Vector4=lot[0]
    if p.distance_to(Vector2(a.x,a.y))<Vector2(a.z,a.w).length()*.5+1.7:blocked=true;break
   if not blocked and posmod(x+z,4)==0:sites.append(p)
 for row in 4:
  var line:PackedVector3Array=PLAN.routes()[5+row]
  for i in range(7,line.size()-7,13):
   var a:Vector3=line[i]
   var tang:Vector3=(line[i+1]-line[i-1]).slide(Vector3.UP).normalized()
   for side:float in [-1.,1.]:
    var q:=a+Vector3(-tang.z,0,tang.x)*side*5.55
    var p:=Vector2(q.x,q.z)
    if PLAN.nearest(p).x<5.1 or PLAN._road_distance(p)<5.3:continue
    if p.distance_to(Vector2(87.,-338.))<5. or p.distance_to(Vector2(-31.,-363.))<7.:continue
    var blocked:=false
    for lot in PLAN.lots():
     var lot_at:Vector4=lot[0]
     if p.distance_to(Vector2(lot_at.x,lot_at.y))<Vector2(lot_at.z,lot_at.w).length()*.5+1.1:blocked=true;break
    for old in sites:
     if p.distance_to(old)<3.5:blocked=true;break
    if not blocked:sites.append(p)
 var grove=city.get_node_or_null("CityCourtyardPines")
 if not is_instance_valid(grove) or grove.multimesh.instance_count!=sites.size():return -1
 var mesh:Mesh=kit[0]
 for i in sites.size():
  var q:=Vector3(sites[i].x,level.high.land_face_y(sites[i].x,sites[i].y),sites[i].y)
  var scale:float=float(kit[1])*(3.8+float(i%4)*.6)
  q.y-=mesh.get_aabb().position.y*scale+.04
  MONK._visual_add(out,city.global_transform*Transform3D(Basis(Vector3.UP,i*.71).scaled(Vector3.ONE*scale),q),mesh)
 return sites.size()

## Every original baked prop transform within a conservative 24m review
## neighborhood must be resident, including source cells whose geometry
## overlaps the envelope. Cold distant proxies do not certify absence.
static func source_coverage(level,p:Vector2,vis:Dictionary)->bool:
 var resident:Dictionary=vis.get("resident",{})
 if resident.is_empty():return false
 var things=level.high.get_node_or_null("Land/Things")
 if not is_instance_valid(things) or not things.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
 var expected:=0
 var dress=load("res://scripts/land/dress.gd")
 for kind in dress.chosen(things.land):
  if kind.get("near",false) or not level.high.rock.strewn.has(kind.name):continue
  for q in level.high.rock.strewn[kind.name]:
   for row in q[2]:
    var tf:Transform3D=row[0]
    if p.distance_to(Vector2(tf.origin.x,tf.origin.z))>24.:continue
    expected+=1
    if not resident.get(kind.name,{}).has(tf):return false
 return expected>0


static func inspect_geometry(level,chart,p:Vector2,box:AABB)->Dictionary:
 if not valid_level(level,chart):return result("missing_real_city_owner")
 var radius:=radius_for(box)
 if not is_finite(radius):return result("missing_authentic_model")
 if not p.is_finite() or not REVIEW.grow(-radius).has_point(p):return result("outside_review_shoulder")
 var h:=floor_at(level,p)
 if not MONK.is_floor(level,h) or h.normal.y<FLOOR_NORMAL:return result("native_baked_floor_missing_or_steep")
 if protected(level,chart,h.position,radius):return result("protected_town_trace_or_route")
 var foot:Vector3=h.position;var lo:=foot.y;var hi:=foot.y
 var samples:Array[Vector2]=[p]
 for ring:float in [radius*.5,radius]:
  for i in 16:samples.append(p+Vector2.from_angle(TAU*float(i)/16.)*ring)
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 var shape:=CylinderShape3D.new();shape.radius=.42;shape.height=1.78
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=shape;probe.collision_mask=MASK
 for q:Vector2 in samples:
  var f:=floor_at(level,q,foot.y)
  if not MONK.is_floor(level,f) or f.normal.y<FLOOR_NORMAL or absf(f.position.y-foot.y)>.7:return result("broken_or_steep_footprint")
  lo=minf(lo,f.position.y);hi=maxf(hi,f.position.y)
  probe.transform=Transform3D(Basis.IDENTITY,f.position+Vector3.UP*(shape.height*.5+.14))
  if not space.intersect_shape(probe,1).is_empty():return result("footprint_occupied")
 shape.radius=radius;shape.height=box.size.y+HEADROOM
 probe.transform=Transform3D(Basis.IDENTITY,Vector3(foot.x,hi+shape.height*.5+.14,foot.z))
 if not space.intersect_shape(probe,1).is_empty():return result("model_physics_envelope_occupied")
 var r:=result("native_geometry_only_visual_unchecked")
 r.geometry_ready=true;r.at=foot;r.radius=radius;r.floor_relief=hi-lo;r.samples=samples.size()
 r.visual_box=AABB(Vector3(foot.x-radius,lo+.09,foot.z-radius),Vector3(radius*2.,hi-lo+box.size.y+HEADROOM,radius*2.))
 r.street_distance=PLAN.nearest(p).x;r.highway_distance=MONK.highway_distance(level.high,p);r.freight_distance=segment_distance(p,PIRATE.SWITCHBACK)
 return r

static func inspect_pocket(level,chart,p:Vector2,box:AABB,vis:Dictionary)->Dictionary:
 var r:=inspect_geometry(level,chart,p,box)
 if not r.get("geometry_ready",false):return r
 if not vis.get("ok",false) or vis.get("baked_count",0)<1 or vis.get("city_mesh_count",0)<1 or vis.get("courtyard_count",0)<1 or vis.get("rows",[]).is_empty():return result("unverified_visual_source")
 if not source_coverage(level,p,vis):return result("native_scatter_not_resident")
 if MONK.visually_blocked(vis.rows,r.visual_box):return result("native_scene_visual_envelope_occupied")
 r.erase("visual_box");r.placement_ready=true;r.reason="native_pocket_geometry_only"
 return r

static func inspect_public_approach(level,chart)->Dictionary:
 var bad={"approach_ready":false,"return_ready":false,"portal_ready":false}
 if not valid_level(level,chart):return bad
 var found=[]
 for f in level.campfires:
  if is_instance_valid(f) and f.name==RETURN_NAME and f.get_meta("checkpoint_site","")==SITE:found.append(f)
 if found.size()!=1:return bad
 var fire=found[0]
 var game=level.get_tree().root.get_node_or_null("Game")
 var center:Vector3=fire.checkpoint_position()
 var key:=Vector3i((center*10.).round())
 if not is_instance_valid(game) or fire.seat_pads.size()!=5 or game._checkpoint_site_pads.get(key)!=fire.seat_pads:return bad
 var probe=load("res://scripts/upper_route_checkpoints.gd")
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 for pad:Vector3 in fire.seat_pads:
  var h:Dictionary=probe._floor_at(space,pad-Vector3.UP,1.)
  if h.is_empty() or not level.is_ancestor_of(h.collider) or h.normal.y<FLOOR_NORMAL or absf(h.position.y+1.-pad.y)>.035 or not probe._standing_clear(space,h.position) or not probe._full_body_lands(space,pad):return bad
  for offset:Vector2 in probe.EDGE_SAMPLES:
   var edge=probe._floor_at(space,h.position+Vector3(offset.x,0,offset.y),.25)
   if edge.is_empty() or not level.is_ancestor_of(edge.collider) or edge.normal.y<FLOOR_NORMAL or absf(edge.position.y-h.position.y)>.24:return bad
 return {"approach_ready":true,"return_ready":false,"portal_ready":false,"site":SITE,"pads":fire.seat_pads.duplicate(),"center":center}

static func inspect_prepared(level,chart)->Dictionary:
 if not valid_level(level,chart):return result("missing_real_city_owner")
 var r:=inspect_pocket(level,chart,PREPARED_POINT,measure_model(),visual_sources(level))
 r.public_approach=inspect_public_approach(level,chart)
 return r

## New preferred geometry review pocket: two actual native hero roundtrips
## on current source identified the eastern market-side shoulder as the
## connected alternative to the isolated southern pocket. Recheck its
## resident native floor and source transforms, not a fixed spawn height.
## This is NOT a teleport or runtime admission primitive.
static func inspect_eastern_review(level,chart)->Dictionary:
 if not valid_level(level,chart):return result("missing_real_city_owner")
 var r:=inspect_pocket(level,chart,EAST_REVIEW_POINT,measure_model(),visual_sources(level))
 r.public_approach=inspect_public_approach(level,chart)
 return r
