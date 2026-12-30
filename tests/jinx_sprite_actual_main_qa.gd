extends SceneTree
## Real Main/Pet/terrain/Jinx service integration. Deterministic test-only
## encounter opportunity, actual production route admission and body contact.
## No private receipt injection or curse state seeding.
const ACTOR=preload("res://scripts/world/jinx_encounter.gd")
const PLAN=preload("res://scripts/world/jinx_path_plan.gd")
const LOW=preload("res://scripts/lowland_snow_road.gd")
var main
var service
var snow
var p1
var p2
var failures:=0
var passed:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:String)->bool:
 passed+=int(ok);failures+=int(not ok)
 print("JINX MAIN ","PASS " if ok else "FAIL ",label)
 return ok
func frames(n:int)->void:
 for i in n:await physics_frame
func wait_for(predicate:Callable,n:int)->bool:
 for i in n:
  if predicate.call():return true
  await physics_frame
 return predicate.call()
func finish()->void:
 print("JINX ACTUAL MAIN QA ",passed,"/",passed+failures)
 if is_instance_valid(main):main.queue_free();await process_frame
 quit(0 if failures==0 else 1)
func floor_query(at:Vector3)->Dictionary:return snow._surface_near(at)
func ground_pet(p,at:Vector3)->bool:
 p.global_position=at+Vector3.UP*.10
 p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 await frames(15)
 return p.is_on_floor() and p.global_position.distance_to(at)<.8
func find_cross(row:Dictionary)->Dictionary:
 var q:Callable=floor_query
 var allow:Callable=func(at:Vector3):return service._allowed(row,at)
 var axis:Vector2=row.axis.normalized()
 var omit:Array[RID]=[p1.get_rid(),p2.get_rid()]
 var b:Rect2=row.bounds
 for x in range(1,ceili(b.size.x/.6)):
  for z in range(1,ceili(b.size.y/.6)):
   var at:=b.position+Vector2(x*.6,z*.6)
   var g:=floor_query(Vector3(at.x,0.,at.y))
   if g.is_empty() or not allow.call(g.position):continue
   for dir:Vector2 in [axis,-axis,axis.orthogonal(),-axis.orthogonal(),(axis+axis.orthogonal()*.5).normalized(),(-axis-axis.orthogonal()*.5).normalized()]:
    var travel:=Vector3(dir.x,0.,dir.y)*4.0
    var route:=PLAN.choose(root.world_3d.direct_space_state,g.position,travel,b,q,allow,omit,.19,.56,1.)
    if not route.is_empty():
     var mid:Vector3=route.points[route.points.size()/2]
     print("JINX MAIN native opportunity ",g.position," heading ",travel," route ",route.points[0]," -> ",route.points[-1])
     return {"origin":g.position,"travel":travel,"path":route,"mid":mid}
 return {}
func find_native_row()->Dictionary:
 for id in [LOW.KEY,LOW.CAMP_KEY]:
  for row:Dictionary in snow.available_stretches.get(id,[]):
   if not snow._native_window_ready(id,row):
    if not await wait_for(func():return snow._native_window_ready(id,row),360):continue
   var plan:=find_cross(row)
   if not plan.is_empty():
    return {"id":id,"window":row,"sample":plan}
 return {}
func run()->void:
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true
 root.add_child(main);current_scene=main;await process_frame
 if not await wait_for(func():return not main.startup_world_pending() and main.pause!=null,1800):
  ck(false,"actual Main finished boot");await finish();return
 main.start(true);await frames(25)
 if not ck(main.is_playing() and main.players.size()==2,"two genuine native local players on actual Main"):
  await finish();return
 p1=main.player(1).pet;p2=main.player(2).pet
 service=main.get_node_or_null("JinxEncounterService")
 if not ck(is_instance_valid(service) and ACTOR.verified_asset().get("visual","")=="directional_sprite","Main enabled verified WebP directional sprite asset"):
  await finish();return
 snow=main.get_node("SnowEnemyEncounters")
 # Avoid a random ordinary pack interfering with repeatability of this
 # selected encounter; don't modify the real native snow policy predicates.
 snow.set_physics_process(false)
 # Let the real service gate run when entering actual authored zone, but
 # make test's one opportunity explicit rather than walking 100 random meters.
 service.set_physics_process(false)
 var seed_at:=Vector3(-48.,-9.3,-5.)
 p2.global_position=seed_at;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO}
 p1.forced={"move":Vector3.ZERO}
 await frames(80)
 print("JINX MAIN player states ",p1.global_position," / ",p2.global_position," eligible ", service.curse._eligible(1,p1),"/",service.curse._eligible(2,p2)," available ",snow.available_stretches.keys())
 var found:=await find_native_row()
 if not ck(not found.is_empty(),"actual authored native route admits a cross-path Jinx"):
  await finish();return
 var row:Dictionary=found.window
 var plan:Dictionary=found.sample
 var origin:Vector3=plan.origin
 var unit:Vector3=plan.travel.normalized()
 var start_g:=floor_query(origin-unit*.9)
 if start_g.is_empty():start_g=floor_query(origin)
 if not ck(not start_g.is_empty() and await ground_pet(p2,start_g.position),"P2 actually stands on native terrain"):
  await finish();return
 # Real physical input gives the service a real grounded moving sample.
 # Follow the selected corridor and check the actual service's _collect output.
 p2.forced={"move":unit}
 var offer:=false
 for i in 50:
  await physics_frame
  var samples:Array=service._collect()
  for s:Dictionary in samples:
   if s.body.get_ref()!=p2:continue
   if service._offer([s]):offer=true;break
  if offer:break
 if not ck(offer and is_instance_valid(service.actor),"production service admits real moving P2 sample"):
  await finish();return
 var a=service.actor
 var id:int=a.incident
 ck(a.sprite_visual!=null and a.phase=="emerge" and a._shape.disabled,"real imported sprite and real capsule emerge")
 ck(not service.curse.claim_actual_hit(a,1,id) and not service.curse.claim_actual_hit(a,2,id),"outside receipt rejected")
 # Preserve P2's genuine movement through the emergence interval.
 if not await wait_for(func():return is_instance_valid(a) and a.phase=="run",60):
  ck(false,"physical emergence reached native run");await finish();return
 ck(not a._shape.disabled and a.is_visible_in_tree(),"solid run and visible sprite")
 # Drive the actual Pet through its ordinary mapped motion toward the
 # crossing actor. A genuine move_and_slide collision invokes _hit_folk.
 var real_hit:=false
 var max_steps:=0
 for i in 160:
  if not is_instance_valid(a):break
  if service.curse.state.active.has(2):
   real_hit=true;break
  if a.phase!="run":print("JINX MAIN actor left run ",a.phase," at ",a.global_position," player ",p2.global_position," route end ",a.points[-1]);break
  var target:Vector3=(a.global_position-p2.global_position).slide(Vector3.UP)+a.velocity.slide(Vector3.UP)*.12
  if target.length()>.01:p2.forced={"move":target.normalized()}
  max_steps=maxi(max_steps,int(a.sprite_stamp_count))
  if i%10==0:print("JINX MAIN live tick ",i," actor ",a.global_position," p2 ",p2.global_position," phase ",a.phase," ground ",a.is_on_floor()," steps ",a.sprite_stamp_count)
  await physics_frame
 p2.forced={"move":Vector3.ZERO}
 ck(real_hit,"P2 mapped physical movement actually hits Jinx")
 if real_hit:
  ck(not service.curse.state.active.has(1) and service.curse.state.seconds_left(2)>88.,"only P2 receives original 90-second curse")
  var c:Dictionary=service.curse.state.active[2]
  ck(c.incident==id and c.times.size() in [4,5],"native randomized four/five mishaps bound to same incident")
  ck(is_instance_valid(a) and a.hit_poof_count==1 and not a.sprite_visual.visible and a.sprite_audio.splat_count==1,"one actual sparkle poof and one splat on genuine hit")
  ck(not service.curse.claim_actual_hit(a,1,id) and not service.curse.claim_actual_hit(a,2,id),"replay cannot curse another seat or refresh")
 ck(max_steps>=2,"actual production path generated paired paw prints")
 print("JINX MAIN final actor ",is_instance_valid(a)," native steps ",max_steps," active ",service.curse.state.active)
 await finish()
