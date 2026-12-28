extends RefCounted
## Developer-only read-only physical approach inspection for the owner's
## Huli Jing at Monk. The source alias is unconfirmed and this helper can
## NEVER create a portal, capture actor, normal NPC, boss, reward or save.
const ID:="phantom_blizzard_fox"
const SITE:="monk_forest"
const MODEL:="res://assets/models/dimension_capture/beasts/phantom_blizzard_fox/rig/phantom_blizzard_fox_rig.gltf"
const PLAN=preload("res://scripts/snow_city_plan.gd")
const MODEL_MARGIN:=.5
const BODY_CLEARANCE_MASK:=1|8|(1<<22)
const HEADROOM:=.55
const FLOOR_NORMAL:=.81
const FRINGE:=10.
# Actual source replay is needed only for the non-pine source MultiMesh
# transforms: headless Godot's dummy renderer returns zero transforms.
# Fail closed if the author subsequently edits the grove planting code.
const GROVE_SHA:="d4605982ea8393cce723df4b3b6a938e9e1ba0bdb6db9ba60a4dbf8b172621da"
const PINE_SHA:="290ced30ec9233f0f5f559c24b79f1e72dab3649788ac85ff60f755aec15ae48"
const RETURN_SITE:="lantern_pass"
const RETURN_NAME:="LanternPassFire"
# PREPARED_POINT is a nominated review approach X/Z, never a live spawn.
# If the native footing or visual clearance changes, re-survey.
const PREPARED_POINT:=Vector2(6,-485)

static func source_contract()->bool:
 var reg=load("res://scripts/world/alternate_dimension_location_registry.gd")
 var row:Dictionary=reg.capture_for(ID)
 var actual:Dictionary=reg.site_for(SITE)
 return row.get("owner_name")=="Huli Jing" and row.get("owner_location")=="Monk" and row.get("site")==SITE and row.get("native_model")==MODEL and row.get("alias_evidence","").contains("confirm exact model alias before enrollment") and row.get("capture_device")=="jade_chrono_talisman" and actual.get("return_fire")=="" and reg.tarot_for(5).get("site")==SITE

static func measure_model()->AABB:
 var pack:=load(MODEL) as PackedScene
 if pack==null:return AABB()
 var actor:=pack.instantiate()
 var result:AABB=load("res://scripts/world/niu_hu_site_survey.gd")._bounds(actor,Transform3D.IDENTITY)
 actor.free()
 return result

static func radius_for(box:AABB)->float:
 if not box.position.is_finite() or not box.size.is_finite() or box.size.y<.25:return INF
 return maxf(1.5,Vector2(maxf(absf(box.position.x),absf(box.end.x)),maxf(absf(box.position.z),absf(box.end.z))).length()+MODEL_MARGIN)

static func grove_for(level):
 return load("res://scripts/world/alternate_dimension_location_registry.gd").resolve_owner(level,SITE)

static func valid_level(level,chart)->bool:
 if not is_instance_valid(level) or not level.is_inside_tree() or level.get_script()==null or level.get_script().resource_path!="res://scripts/level.gd":return false
 if not is_instance_valid(chart) or chart.get_script()==null or chart.get_script().resource_path!="res://scripts/exploration_map.gd" or not chart._built.has("three_lantern_city"):return false
 var grove=grove_for(level)
 if not is_instance_valid(grove) or not grove.global_transform.is_equal_approx(Transform3D.IDENTITY) or not grove.get_parent().is_resident():return false
 if not is_instance_valid(level.high) or level.high.get_script()==null or level.high.get_script().resource_path!="res://scripts/high_mountain.gd" or not is_instance_valid(level.high.rock) or not level.high.global_transform.is_equal_approx(Transform3D.IDENTITY):return false
 var arrival=grove.get_parent().get_node_or_null("Arrival")
 if not is_instance_valid(arrival) or chart._built.three_lantern_city.at.distance_to(arrival.global_position)>.02:return false
 return is_instance_valid(level.high.get_node_or_null("Land/Ground")) and is_instance_valid(level.high.get_node_or_null("Land/Things")) and source_contract()

static func result(reason:String)->Dictionary:
 return {"placement_ready":false,"portal_ready":false,"capture_ready":false,"alias_confirmed":false,"reason":reason,"site":SITE,"model":ID}

static func floor_at(level,p:Vector2,nominal:=INF)->Dictionary:
 if not p.is_finite():return {}
 var y:float=level.high.land_face_y(p.x,p.y) if not is_finite(nominal) else nominal
 if not is_finite(y):return {}
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+4.,p.y),Vector3(p.x,y-5.,p.y),1))

static func is_floor(level,h:Dictionary)->bool:
 return not h.is_empty() and is_instance_valid(h.collider) and h.collider==level.high.get_node_or_null("Land/Ground")

static func highway_distance(high,p:Vector2)->float:
 var best:=INF
 # HighMountain.TRAIL stores x,z,height, not world XYZ.
 for i in range(high.TRAIL.size()-1):
  var a:Vector3=high.TRAIL[i];var b:Vector3=high.TRAIL[i+1]
  best=minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.y),Vector2(b.x,b.y))))
 return best

static func protects_authored_sites(level,chart,at:Vector3,radius:float)->bool:
 var p:=Vector2(at.x,at.z)
 if not PLAN.FOREST_BOUNDS.grow(FRINGE-radius).has_point(p):return false
 # Preserve the original forest trail/side paths, shrine, Cedar Rest,
 # quiet street, northern market, fortress/approach and old public road.
 if PLAN.nearest(p).x<8.+radius or highway_distance(level.high,p)<level.high.TRAIL_W+radius:return false
 if p.y>-435. and p.x<-53. or p.y>-414. and p.x>-37.:return false
 if p.distance_to(Vector2(PLAN.FOREST_SHRINE.x,PLAN.FOREST_SHRINE.z))<8.+radius or p.distance_to(Vector2(-54.,-453.))<8.+radius:return false
 if not load("res://scripts/narrator_daughter_towns.gd").town_at(chart,at,"",1.).is_empty():return false
 for fire in level.campfires:
  if is_instance_valid(fire) and p.distance_to(Vector2(fire.global_position.x,fire.global_position.z))<15.+radius:return false
 # Preserve nearby authored but cold/unmounted public arrival pads as well.
 for source in load("res://scripts/upper_route_checkpoints.gd").SITES:
  var center:Vector3=source[1]
  if absf(center.y-at.y)<12. and p.distance_to(Vector2(center.x,center.z))<15.+radius:return false
 # Radius samples preserve the fortress's authored reserve, even between
 # floor sample locations. Existing physical bodies remain additionally tested.
 if PLAN.forest_reserved(p):return false
 for i in 16:
  if PLAN.forest_reserved(p+Vector2.from_angle(TAU*i/16.)*radius):return false
 return true

static func _visual_add(out:Array,tf:Transform3D,mesh:Mesh)->void:
 if is_instance_valid(mesh):out.append([tf*mesh.get_aabb(),tf,mesh])

## Explicit read-only inventory of actual native tree root placement plus
## exact deterministic nonpine replay (counts checked against native scene
## owners). Never call every frame. No new transform, node, asset or prop.
static func visual_sources(level)->Dictionary:
 if FileAccess.get_sha256("res://scripts/snow_city.gd")!=GROVE_SHA or FileAccess.get_sha256("res://scripts/monk_pine_components.gd")!=PINE_SHA:return {"ok":false}
 var grove=grove_for(level)
 if not is_instance_valid(grove):return {"ok":false}
 var roots:Array=grove.get_meta("pine_root_records",[])
 if roots.is_empty():return {"ok":false}
 var out=[]
 var parts=load("res://scripts/monk_pine_components.gd")
 for row in roots:
  var mesh:Mesh=parts.detailed(row.source,row.part) if row.detail else parts.parts(row.source)[row.part].mesh
  _visual_add(out,grove.global_transform*Transform3D(row.basis.scaled(Vector3.ONE*float(row.scale)),row.root),mesh)
 var rng:=RandomNumberGenerator.new();rng.seed=716
 var counts:Dictionary={"bamboo":0,"bush_snow":0,"rocks_b":0}
 var shrine:=Vector2(PLAN.FOREST_SHRINE.x,PLAN.FOREST_SHRINE.z)
 var kits={}
 for kind in counts:
  kits[kind]=load("res://scripts/terrain.gd").kit_mesh(kind)
  if kits[kind].is_empty():return {"ok":false}
 for index in 2250:
  var p:=Vector2(rng.randf_range(-92.,-3.),rng.randf_range(-488.,-403.))
  if p.y>-435. and p.x<-53.:continue
  if p.y>-414. and p.x>-37.:continue
  if PLAN.forest_reserved(p) or p.distance_to(Vector2(-54.,-453.))<4.5:continue
  if PLAN.nearest(p).x<3.1 or p.distance_to(shrine)<5.:continue
  var q:=Vector3(p.x,level.high.land_face_y(p.x,p.y),p.y)
  var slope:=Vector2(level.high.land_face_y(p.x+.7,p.y)-level.high.land_face_y(p.x-.7,p.y),level.high.land_face_y(p.x,p.y+.7)-level.high.land_face_y(p.x,p.y-.7)).length()
  if slope>1.45:continue
  var fraction:=rng.randf()
  var kind:="pines" if fraction<.31 else "pine_clump" if fraction<.53 else "bamboo" if fraction<.73 else "bush_snow" if fraction<.90 else "rocks_b"
  var h:=rng.randf_range(4.1,7.8) if kind in ["pines","pine_clump"] else rng.randf_range(2.2,4.4) if kind=="bamboo" else rng.randf_range(.55,1.5)
  var angle:=rng.randf()*TAU
  if not counts.has(kind):continue
  var mesh:Mesh=kits[kind][0];var s:float=kits[kind][1]*h
  q.y-=mesh.get_aabb().position.y*s+.05
  var tf:=Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*s),q)
  if not parts.highway_clear(PLAN,mesh,tf):continue
  _visual_add(out,grove.global_transform*tf,mesh)
  counts[kind]+=1
 for kind in counts:
  var node=grove.get_node_or_null("Grove_"+kind)
  if not is_instance_valid(node) or node.multimesh.instance_count!=counts[kind]:return {"ok":false}
 # Actual baked-land source transforms retained by native Things, not
 # dummy renderer transform getters. Grass/lawn and moving wind not tested.
 var things=level.high.get_node_or_null("Land/Things")
 if not is_instance_valid(things) or things.list.is_empty():return {"ok":false}
 for row in things.list:
  _visual_add(out,things.global_transform*row[4],row[1].mesh)
 return {"ok":true,"rows":out,"pine_count":roots.size(),"rest_counts":counts,"baked_count":things.list.size()}

## Broad transformed AABB filter, then actual triangle clipping to the
## candidate's vertical slab/projected cylinder. No blanket canopy AABB
## rejection or hidden intersection from the dummy renderer's transforms.
static func visually_blocked(rows:Array,box:AABB,cache:Dictionary={})->bool:
 for row in rows:
  if not row[0].intersects(box):continue
  var mesh:Mesh=row[2]
  var faces:PackedVector3Array
  if cache.has(mesh):faces=cache[mesh]
  else:
   faces=mesh.get_faces();cache[mesh]=faces
  var tf:Transform3D=row[1]
  for k in range(0,faces.size(),3):
   var a:=tf*faces[k];var b:=tf*faces[k+1];var c:=tf*faces[k+2]
   if AABB(a,Vector3.ZERO).expand(b).expand(c).grow(.001).intersects(box) and _cylinder_intersects([a,b,c],box):return true
 return false

static func _cylinder_intersects(poly:Array,box:AABB)->bool:
 var p:=_clip_y(poly,box.position.y,true)
 p=_clip_y(p,box.end.y,false)
 if p.is_empty():return false
 var center:=Vector2(box.get_center().x,box.get_center().z)
 var r:=box.size.x*.5
 var q:=PackedVector2Array()
 for v:Vector3 in p:
  var uv:=Vector2(v.x,v.z)
  if uv.distance_to(center)<=r:return true
  q.append(uv)
 if q.size()>=3 and Geometry2D.is_point_in_polygon(center,q):return true
 for i in q.size():
  if center.distance_to(Geometry2D.get_closest_point_to_segment(center,q[i],q[(i+1)%q.size()]))<=r:return true
 return false

static func _clip_y(poly:Array,y:float,upper:bool)->Array:
 var out=[]
 for i in poly.size():
  var a:Vector3=poly[i];var b:Vector3=poly[(i+1)%poly.size()]
  var ina:=a.y>=y if upper else a.y<=y
  var inb:=b.y>=y if upper else b.y<=y
  if ina:out.append(a)
  if ina!=inb:out.append(a.lerp(b,(y-a.y)/(b.y-a.y)))
 return out

static func inspect_geometry(level,chart,p:Vector2,box:AABB)->Dictionary:
 if not valid_level(level,chart):return result("missing_real_monk_owner")
 var radius:=radius_for(box)
 if not is_finite(radius):return result("missing_authentic_model")
 if not p.is_finite() or not PLAN.FOREST_BOUNDS.grow(FRINGE-radius).has_point(p):return result("outside_monk_neighborhood")
 var h:=floor_at(level,p)
 if not is_floor(level,h) or h.normal.y<FLOOR_NORMAL:return result("native_baked_floor_missing_or_steep")
 if not protects_authored_sites(level,chart,h.position,radius):return result("protected_path_town_or_sanctuary")
 var foot:Vector3=h.position
 var lo:=foot.y;var hi:=foot.y
 var samples:Array[Vector2]=[p]
 for ring:float in [radius*.5,radius]:
  for i in 16:samples.append(p+Vector2.from_angle(TAU*float(i)/16.)*ring)
 var space:PhysicsDirectSpaceState3D=level.get_world_3d().direct_space_state
 var shape:=CylinderShape3D.new();shape.radius=.42;shape.height=1.78
 var probe:=PhysicsShapeQueryParameters3D.new();probe.shape=shape;probe.collision_mask=BODY_CLEARANCE_MASK
 for q:Vector2 in samples:
  var f:=floor_at(level,q,foot.y)
  if not is_floor(level,f) or f.normal.y<FLOOR_NORMAL or absf(f.position.y-foot.y)>.7:return result("broken_or_steep_footprint")
  if not load("res://scripts/narrator_daughter_towns.gd").town_at(chart,f.position,"",1.).is_empty():return result("settlement_footprint")
  lo=minf(lo,f.position.y);hi=maxf(hi,f.position.y)
  probe.transform=Transform3D(Basis.IDENTITY,f.position+Vector3.UP*(shape.height*.5+.14))
  if not space.intersect_shape(probe,1).is_empty():return result("footprint_occupied")
 shape.radius=radius;shape.height=box.size.y+HEADROOM
 probe.transform=Transform3D(Basis.IDENTITY,Vector3(foot.x,hi+shape.height*.5+.14,foot.z))
 if not space.intersect_shape(probe,1).is_empty():return result("model_physics_envelope_occupied")
 var r:=result("native_geometry_only_visual_unchecked")
 r.geometry_ready=true;r.at=foot;r.radius=radius;r.floor_relief=hi-lo;r.samples=samples.size()
 r.visual_box=AABB(Vector3(foot.x-radius,lo+.09,foot.z-radius),Vector3(radius*2.,hi-lo+box.size.y+HEADROOM,radius*2.))
 r.trail_distance=PLAN.nearest(p).x
 r.in_authored_grove=PLAN.FOREST_BOUNDS.has_point(p)
 return r

static func inspect_pocket(level,chart,p:Vector2,box:AABB,visual:Dictionary)->Dictionary:
 var r:=inspect_geometry(level,chart,p,box)
 if not r.get("geometry_ready",false):return r
 if not visual.get("ok",false) or visual.get("rows",[]).is_empty() or visual.get("pine_count",0)<1 or visual.get("baked_count",0)<1:return result("unverified_foliage_source")
 if visually_blocked(visual.rows,r.visual_box):return result("native_tree_or_prop_visual_envelope_occupied")
 r.erase("visual_box")
 r.placement_ready=true;r.reason="native_pocket_geometry_only"
 return r

## Existing public approach, NOT a newly certified local portal return.
## Read-only native floor/body/edge evaluation, no checkpoint writes.
static func inspect_public_approach(level,chart)->Dictionary:
 var bad={"approach_ready":false,"return_ready":false,"portal_ready":false}
 if not valid_level(level,chart):return bad
 var found=[]
 for f in level.campfires:
  if is_instance_valid(f) and f.name==RETURN_NAME and f.get_meta("checkpoint_site","")==RETURN_SITE:found.append(f)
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
 return {"approach_ready":true,"return_ready":false,"portal_ready":false,"site":RETURN_SITE,"pads":fire.seat_pads.duplicate(),"center":center}

static func inspect_prepared(level,chart)->Dictionary:
 if not valid_level(level,chart):return result("missing_real_monk_owner")
 var r:=inspect_pocket(level,chart,PREPARED_POINT,measure_model(),visual_sources(level))
 r.public_approach=inspect_public_approach(level,chart)
 return r
