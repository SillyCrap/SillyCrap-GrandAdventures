extends SceneTree
## Scoped real West Pass source region, original baked meshes and scatter.
## Actual visual/collider/ground effect code, not a full campaign start.
var LOW
var SKIN
var DRESS
var ROAD
const PLAN=preload("res://scripts/world/jinx_path_plan.gd")
const ACTOR=preload("res://scripts/world/jinx_encounter.gd")
const VIS=preload("res://scripts/visual/jinx_sprite_visual.gd")
var PASS
var scene:Node3D
var land_root:Node3D
var base:StaticBody3D
var bounds:=Rect2(-65,-26,35,32)
func _initialize()->void:call_deferred("run")
func ground(at:Vector3)->Dictionary:
 var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,PASS.ground_y(at.x,at.z)+2.8,at.z),Vector3(at.x,PASS.ground_y(at.x,at.z)-2.8,at.z),1))
 return hit if not hit.is_empty() and hit.collider==base else {}
func allowed(at:Vector3)->bool:return bounds.has_point(Vector2(at.x,at.z)) and ROAD.snow_at(land_root,at)
func run()->void:
 LOW=load("res://scripts/world/lower_slopes.gd");SKIN=load("res://scripts/land/skin.gd");DRESS=load("res://scripts/land/dress.gd");ROAD=load("res://scripts/lowland_snow_road.gd")
 PASS=load("res://scripts/world/pass_land.gd")
 PASS.old=func(x:float,z:float):return LOW.ground_y(x,z)
 root.size=Vector2i(1152,648);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 scene=Node3D.new();root.add_child(scene)
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#b8cbd9")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#dceaf4");env.environment.ambient_light_energy=.55
 env.environment.fog_enabled=true;env.environment.fog_light_color=Color("#b8cbd9");env.environment.fog_density=.006
 scene.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-42,0);sun.light_color=Color("#fff1d6");sun.light_energy=.9;sun.shadow_enabled=true;scene.add_child(sun)
 # Use exact mesh arrays and placement receipts from the current production bake.
 var baked=LOW.baked();baked.ours();var land=baked.land()
 land_root=Node3D.new();land_root.name="ActualLowerSlopesWestPass";land_root.set_meta("land",land)
 base=StaticBody3D.new();base.name="Ground";base.add_to_group("land");land_root.add_child(base)
 var skin:Material=land.skin();var cells:=0
 var crop:=bounds.grow(42.)
 for pair in baked.cells:
  var b:AABB=pair[0].get_aabb()
  if crop.intersects(Rect2(b.position.x,b.position.z,b.size.x,b.size.z)):
   SKIN.show(land_root,base,pair,skin,SKIN.CELL*baked.step);cells+=1
 var sown:Dictionary={};var n:=0
 for key in baked.strewn:
  var rows:Array=[]
  for row in baked.strewn[key]:
   var where:Array=row[2]
   if where.is_empty():continue
   var stride:int=row[1].size()/where.size()
   var kept:=PackedFloat32Array();var receipts:Array=[]
   for k in where.size():
    var at:=Vector2(row[1][k*stride+3],row[1][k*stride+11])
    if crop.has_point(at):
     kept.append_array(row[1].slice(k*stride,(k+1)*stride));receipts.append(where[k])
   if receipts.size()>0:rows.append([row[0],kept,receipts]);n+=receipts.size()
  if not rows.is_empty():sown[key]=rows
 scene.add_child(land_root)
 # Use original dressing batches (their source poses and PBR assets); omit
 # only full map and far grass CPU overhead outside the captured region.
 var things=DRESS.make_things(land,land_root)
 for k in DRESS.chosen(land):
  if k.get("near",false) or not sown.has(k.name):continue
  var paint=DRESS.material(land,k)
  for row in sown[k.name]:DRESS.put_batch(land,land_root,things,k,row,paint)
 print("JINX PASS SOURCE original cells ",cells," original scatter entries ",n)
 var pass_root=load("res://scripts/world/pass_place.gd").new().build(null)
 scene.add_child(pass_root)
 land_root=pass_root.get_node("PassLand")
 base=land_root.get_node("Ground")
 var fx=load("res://scripts/snow_fx.gd").new();scene.add_child(fx)
 var snow=load("res://scripts/snow_ground.gd").new(bounds,false);scene.add_child(snow)
 load("res://scripts/visual/snow_footprints.gd").apply(self,true)
 for i in 5:await physics_frame
 var rows:Array=ROAD.windows(load("res://scripts/valley.gd").TRAIL)
 for row in rows:
  var b:Rect2=row.bounds
  var axis:Vector2=row.axis.normalized()
  var count:=0
  for x in range(1,ceili(b.size.x/.6)):
   for z in range(1,ceili(b.size.y/.6)):
    var at:=b.position+Vector2(x*.6,z*.6)
    var hit:=ground(Vector3(at.x,0.,at.y))
    if hit.is_empty() or not allowed(hit.position):continue
    for dir:Vector2 in [axis,-axis,axis.orthogonal(),-axis.orthogonal(),(axis+axis.orthogonal()*.5).normalized(),(-axis-axis.orthogonal()*.5).normalized()]:
     var travel:=Vector3(dir.x,0.,dir.y)*4.
     var route:=PLAN.choose(root.world_3d.direct_space_state,hit.position,travel,b,ground,allowed,[],.19,.56,1.)
     if not route.is_empty():
      count+=1
      if count<=5:print("JINX NATIVE CHOOSE ",hit.position," ",travel," ",route.points[0]," -> ",route.points[-1])
  print("JINX NATIVE CHOOSE COUNT ",count," bounds ",b)
  quit(0 if count>0 else 1);return
 quit(2)
