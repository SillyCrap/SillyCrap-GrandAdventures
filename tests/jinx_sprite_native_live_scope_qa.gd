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
var live_actor:CharacterBody3D
var bounds:=Rect2(-65,-26,35,32)
func _initialize()->void:call_deferred("run")
func ground(at:Vector3)->Dictionary:
 var exclude:Array[RID]=[]
 if is_instance_valid(live_actor):exclude.append(live_actor.get_rid())
 var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,PASS.ground_y(at.x,at.z)+2.8,at.z),Vector3(at.x,PASS.ground_y(at.x,at.z)-2.8,at.z),1,exclude))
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
 var row:Dictionary=rows[0]
 var origin:=Vector3(-52.8998,-11.12768,-4.678278)
 var travel:=Vector3(3.988657,0.,-.301031)
 var route:=PLAN.choose(root.world_3d.direct_space_state,origin,travel,row.bounds,ground,allowed,[],.19,.56,1.)
 if route.is_empty():printerr("route refused");quit(2);return
 print("SCOPE ROUTE ",route.points[0]," -> ",route.points[-1])
 var host:=ScopeHost.new();root.add_child(host)
 var p=load("res://scripts/pet.gd").new();p.setup(Characters.named("Larry"),"p2_")
 var p1=load("res://scripts/pet.gd").new();p1.setup(Characters.named("Stiffles"),"p1_")
 scene.add_child(p1);p1.set_physics_process(false);p1.global_position=origin+Vector3(-12.,0.,0.)
 scene.add_child(p);p.global_position=origin+Vector3.UP*.08;p.forced={"move":travel.normalized()}
 host.players=[{"slot":1,"remote":false,"leaving":false,"pet":p1},{"slot":2,"remote":false,"leaving":false,"pet":p}]
 var service=load("res://scripts/world/jinx_encounter_service.gd").new()
 scene.add_child(service);service.set_physics_process(false);service.main=host
 var floor_owner:=ScopeSnow.new();floor_owner.land=land_root;scene.add_child(floor_owner)
 service.snow=floor_owner
 var curse=load("res://scripts/world/jinx_bad_luck_director.gd").new().setup(host)
 service.add_child(curse);service.curse=curse
 service._route={"id":ROAD.KEY,"window":row}
 var native_allowed:Callable=func(at:Vector3):return service._allowed(row,at)
 var a:=ACTOR.new()
 if not a.configure(service,curse,route,1,ground,native_allowed):printerr("configure refused");quit(3);return
 service.actor=a;live_actor=a;service.add_child(a)
 for i in 130:
  await physics_frame
  if not is_instance_valid(a):break
  var to:Vector3=(a.points[mini(a._leg,a.points.size()-1)]-a.global_position).slide(Vector3.UP)
  var dir:=to.normalized()
  var support:=PLAN.sample(a.global_position+dir*minf(.42,to.length()),a.bounds,ground,native_allowed,dir.cross(Vector3.UP),a.body_radius)
  if i%3==0 or a.phase=="burrow":
   print("SCOPE TICK ",i," phase ",a.phase," at ",a.global_position," velocity ",a.velocity," floor ",a.is_on_floor()," allow ",service.actor_allowed(a)," support ",support," next ",a._leg," steps ",a.sprite_stamp_count," stuck ",a._stuck," pet ",p.global_position)
  if a.phase=="run":
   var aim:Vector3=(a.global_position-p.global_position).slide(Vector3.UP)+a.velocity.slide(Vector3.UP)*.12
   if aim.length()>.01:p.forced={"move":aim.normalized()}
  if curse.state.active.has(2):
   var ok:bool=not curse.state.active.has(1) and curse.state.seconds_left(2)>89.0 and a.hit_poof_count==1 and a.sprite_audio.splat_count==1 and a.sprite_audio.voice_count>=2 and a.sprite_stamp_count>=2 and not a.sprite_visual.visible and a.sprite_fx.emitted_burst==40
   ok=ok and not curse.claim_actual_hit(a,1,a.incident) and not curse.claim_actual_hit(a,2,a.incident)
   print("SCOPE P2 HIT ",a.hit_poof_count," step ",a.sprite_stamp_count," burst ",a.sprite_fx.emitted_burst," splat ",a.sprite_audio.splat_count," state ",curse.state.active," verified ",ok)
   quit(0 if ok else 4);return
  if a.phase=="burrow":break
 print("SCOPE FINAL active ",curse.state.active)
 quit(1)

class ScopeHost extends Node3D:
 var players:Array=[]
 var net=null
 var guest:=false
 var in_cutscene:=false
 func is_playing()->bool:return true
 func menu_for(_slot:int):return null
 func dungeon_has_visit(_slot:int)->bool:return false
class ScopeSnow extends Node3D:
 var land:Node3D
 var zones:Dictionary={}
 func _away_from_checkpoint(_at:Vector3)->bool:return true
 func _lowland_snowy(at:Vector3)->bool:return load("res://scripts/lowland_snow_road.gd").snow_at(land,at)
