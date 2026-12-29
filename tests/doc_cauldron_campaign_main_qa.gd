extends SceneTree
## Actual Main native receipt test for the later Old Survey Walk lateral
## Cauldron candidate. Do not run until native exact compact aperture,
## two body traversal and source placement are certified. Test-only start
## at actual Gloom public wharf and later Doc's authentic courtyard.
const PLAN:=preload("res://scripts/rider_waite_guide_plan.gd")
var JUI
const POLICY:=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
const GUARD_DRIVER:=preload("res://tests/cauldron_native_fight_driver.gd")
var main
var p1
var p2
var passed:=0
var failures:=0
var public_near_side:=false
var actual_walk_contact:Dictionary={}
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 passed+=int(ok);failures+=int(not ok);print(("DOC MAIN PASS " if ok else "DOC MAIN FAIL ")+label)
func frames(n:int)->void:
 for i in n:await physics_frame
func wait(pred:Callable,n:=600)->bool:
 for i in n:
  if pred.call():return true
  await physics_frame
 return pred.call()
func golden_native_checkpoint():
 for fire in main.level.campfires:
  if is_instance_valid(fire) and fire.get_meta("checkpoint_site","")=="golden_chasm":return fire
 return null

func native_golden_checkpoint_bear(p)->bool:
 var d=main.story.checkpoint_bear
 if d.site!="golden_chasm" or d.receipts.has("golden_chasm"):return true
 var b=main.story.bear
 if not is_instance_valid(b) or p.global_position.distance_to(d.anchor)>24.:return false
 # Existing authored fight is on the actual native Chasm upper ledge.
 # Approach/retreat along its real centerline; no collision, contact,
 # health or damage callbacks are replaced by this test controller.
 var golden:Node3D=main.level.get_node("GoldenHoneyRoute")
 var path:PackedVector3Array=golden.cavern.far_strip
 for f in 1800:
  await physics_frame
  if d.receipts.has("golden_chasm"):
   p.forced={"move":Vector3.ZERO}
   await frames(120)
   print("GOLDEN ordinary native checkpoint Bear genuine unique receipt won; original site now=",d.site)
   return true
  if p.death_active or p.fainted or d.site!="golden_chasm":break
  if not d.landed:p.forced={"move":Vector3.ZERO};continue
  var delta:Vector3=(b.global_position-p.global_position).slide(Vector3.UP)
  var reach:float=p.global_position.distance_to(b.global_position)
  var aim:Vector3=delta.normalized()
  var move:=Vector3.ZERO
  if reach>3.10:move=aim*.34
  elif reach<2.86:move=-aim*.38
  if d.tell>=0. and reach<2.98:move=-aim*.46
  if move.length()>.05:
   var pi:=0;var best:=INF
   for i in path.size():
    var dd:float=(golden.cavern.to_global(path[i])-p.global_position).slide(Vector3.UP).length_squared()
    if dd<best:pi=i;best=dd
   # Actual source ledge ends at the station; not all world-space
   # retreat vectors are walkable. Stop before the last 3 source
   # segments, rather than fleeing through the open end over the chasm.
   var safe_min:=2;var safe_max:=path.size()-4
   var c0:Vector3=golden.cavern.to_global(path[clampi(pi,safe_min,safe_max)])
   var c1:Vector3=(golden.cavern.to_global(path[clampi(pi+2,safe_min,safe_max)])-p.global_position).slide(Vector3.UP)
   var c2:Vector3=(golden.cavern.to_global(path[clampi(pi-2,safe_min,safe_max)])-p.global_position).slide(Vector3.UP)
   var dir:Vector3=c1.normalized() if c1.normalized().dot(move)>c2.normalized().dot(move) else c2.normalized()
   var back_to_center:Vector3=(c0-p.global_position).slide(Vector3.UP)
   if back_to_center.length()>.60:dir=back_to_center.normalized()
   elif dir.dot(move)<.10:dir=Vector3.ZERO
   move=dir*move.length()
   # Real physics support for proposed next step (both feet samples).
   # Genuine player input may hold ground and take an honest hit if
   # retreat cannot stay on native stone, rather than falling over it.
   if move.length()>.05:
    var future:Vector3=p.global_position+move.normalized()*.78
    var lateral:=Vector3(-move.z,0,move.x).normalized()*.36
    var space:=root.get_world_3d().direct_space_state
    for at:Vector3 in [future,future+lateral,future-lateral]:
     var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.65,at-Vector3.UP*.8,1,[p.get_rid()]))
     if h.is_empty() or h.normal.y<.78 or h.collider.name!="UpperGloomApproachSolidRamp":move=Vector3.ZERO;break
  # Fresh mapped native action attack. CheckpointBear itself consumes the
  # actual Pet's physical input stamp, validates reach/LOS/hit cooldown and
  # records the real unique receipt if the authentic opponent is defeated.
  var attack:bool=f%45==0 and reach<3.19
  p.forced={"move":move,"action":attack,"action_held":attack}
  if f%60==0:print("GOLDEN native checkpoint Bear tick=",f," real hp=",d.hp," owner hp=",p.get_injury_health(&"checkpoint_bear")," actual gap=",reach," tell=",d.tell," pos=",p.global_position)
 p.forced={"move":Vector3.ZERO}
 print("GOLDEN native checkpoint Bear failed actual route owner fight site=",d.site," hp=",d.hp," player=",p.global_position)
 return false

func walk(p,points:Array,tol:=.13,max_speed:=1.0)->bool:
 actual_walk_contact={}
 for dst:Vector3 in points:
  var best:=INF;var stale:=0
  for f in 550:
   await physics_frame
   if main.story.checkpoint_bear.site=="golden_chasm" and not main.story.checkpoint_bear.receipts.has("golden_chasm"):
    if not await native_golden_checkpoint_bear(p):return false
    best=INF;stale=0
   var move:Vector3=(dst-p.global_position).slide(Vector3.UP)
   if move.length()<tol and p.is_on_floor():p.forced={"move":Vector3.ZERO};break
   p.forced={"move":move.normalized()*clampf(move.length()*.65,.22,max_speed)}
   for i in p.get_slide_collision_count():
    var c=p.get_slide_collision(i)
    if absf(c.get_normal().y)<.70:actual_walk_contact={"collider":str(c.get_collider().get_path()),"normal":str(c.get_normal()),"at":str(c.get_position())}
   if move.length()<best-.015:best=move.length();stale=0
   else:stale+=1
   if stale>100 or f==549:
    print("BLOCK ",p.char_name," goal ",dst," actual ",p.global_position," floor=",p.is_on_floor()," vel=",p.velocity,". gone=",p.death_active," metadata=",p.get_meta_list());return false
 p.forced={"move":Vector3.ZERO}
 await frames(4)
 return true
func walk_native_source(p,points:Array,tol:=.16)->bool:
 for where:Vector3 in points:
  if not await walk(p,[where],tol):return false
  if absf(p.global_position.y-where.y)>.72:
   print("CAULDRON original source approach wrong native elevation ",where," actual ",p.global_position)
   return false
 return true
func tap(slot:int,action:String)->void:
 main.player(slot).pet.forced={}
 var a:="p%d_%s"%[slot,action];Input.action_press(a)
 await physics_frame;await physics_frame;Input.action_release(a)
 await frames(6)
func fight_guard(room:Node3D,encounter:Node,index:int)->bool:
 return await GUARD_DRIVER.run(room,p1,encounter,index,func():return main.dungeon_has_visit(1))
func world_points(room:Node3D,local:Array)->Array:
 var out:Array=[]
 for dst:Vector3 in local:out.append(room.to_global(dst))
 return out
func quiet_native(n:Node,records:Dictionary)->void:
 records[n]=[n.is_processing(),n.is_physics_processing()]
 n.set_process(false);n.set_physics_process(false)
 for c in n.get_children():quiet_native(c,records)
func restore_native(records:Dictionary)->void:
 for node in records:
  if is_instance_valid(node):
   node.set_process(records[node][0]);node.set_physics_process(records[node][1])
func cart_hop(p,where:Vector3,mounting:bool,cart:AnimatableBody3D)->bool:
 var surface_y:=where.y
 if not mounting:
  var q:=PhysicsRayQueryParameters3D.create(where+Vector3.UP*1.,where-Vector3.UP*.7,1,[p.get_rid(),cart.get_rid()])
  var h:=root.get_world_3d().direct_space_state.intersect_ray(q)
  if h.is_empty() or not h.collider is StaticBody3D:return false
  surface_y=h.position.y
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":false}
 await physics_frame
 for tick in 105:
  var delta:Vector3=(where-p.global_position).slide(Vector3.UP)
  var vel:Vector3=p.velocity.slide(Vector3.UP)
  p.forced={"move":(delta*.85-vel*.075).limit_length(.82),"hold":false}
  if tick>16 and p.is_on_floor() and delta.length()<(.105 if mounting else .43) and (p.global_position.y<where.y+.87 if mounting else absf(p.global_position.y-surface_y)<.42 and p.global_position.distance_to(cart.global_position)>1.72):
   p.forced={"move":Vector3.ZERO};await frames(2);return true
  await physics_frame
 p.forced={"move":Vector3.ZERO};return false
func rail_note(ok:bool,label:String,certify:bool)->void:
 if certify:check(ok,label)
 else:print(("WEST RAIL DIAGNOSTIC PASS " if ok else "WEST RAIL DIAGNOSTIC FAIL ")+label)
func native_secret_cart(p,line,from_public:bool=true,certify:bool=true)->bool:
 var wagon=line.get_meta("wagon")
 var a:Vector3=line.get_meta("boarding_a")
 var b:Vector3=line.get_meta("boarding_b")
 if not is_instance_valid(wagon) or wagon._distance>8.:return false
 var rec:Dictionary={}
 # Exact native original rail test uses these original Pet/Wagon actors
 # with non-relevant scenery processes suspended. Fixture-only optimization
 # (no physics collision disabled, source wagon speed unchanged).
 quiet_native(main,rec)
 p.set_physics_process(true);wagon.set_physics_process(true)
 if not from_public:
  # Separate aborted-west-branch diagnostic only. This is not used as a
  # legitimate Cauldron route. Re-enter via a real public rail approach.
  p.revive(a+Vector3.UP*.08);p.global_position=a+Vector3.UP*.08
 elif xz_delta(p.global_position,a)>.50 or absf(p.global_position.y-a.y)>.6:
  if not public_near_side or not p.is_on_floor() or p.global_position.distance_to(wagon._cart.global_position)>3.1:
   restore_native(rec);return false
  var stance:Vector3=p.global_position
  var native:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(stance+Vector3.UP*.5,stance-Vector3.UP*.7,1,[p.get_rid()]))
  if native.is_empty() or native.collider.name!="SecretWharfWalkup":
   restore_native(rec);return false
 p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 await frames(15)
 var ok:bool=p.is_on_floor() and await cart_hop(p,wagon._cart.global_position,true,wagon._cart)
 rail_note(ok,"actual native mapped jump physically boards original secret cart",certify)
 if ok:
  var prev:Vector3=p.global_position
  var start_y:float=prev.y
  var max_step:=0.
  var initial_trips:int=wagon.trips
  ok=false
  for tick in 11500:
   await physics_frame
   max_step=maxf(max_step,p.global_position.distance_to(prev));prev=p.global_position
   if p.global_position.distance_to(wagon._cart.global_position)>2.18 or p.fainted or p.has_meta("passing"):
    print("CAULDRON AUTHENTIC CART LOST CONTACT tick=",tick," rail distance=",wagon._distance," speed=",wagon._speed," floor=",p.is_on_floor()," native platform velocity=",p.get_platform_velocity()," cart rider count=",wagon.passenger_count," travel=",wagon.is_traveling," hero=",p.global_position," cart=",wagon._cart.global_position," seat=",wagon._cart.to_local(p.global_position)," fainted=",p.fainted," passing=",p.has_meta("passing")," velocity=",p.velocity)
    for i in p.get_slide_collision_count():
     var c=p.get_slide_collision(i)
     print("CAULDRON CART native collision ",c.get_collider()," normal ",c.get_normal()," hit ",c.get_position())
    break
   if wagon.trips>initial_trips and wagon._locked_at_arrival:
    ok=max_step<1.25 and absf(start_y-p.global_position.y)>270.
    break
   if tick%2100==0 or tick<360 and tick%30==0:print("CAULDRON authentic hidden cart tick ",tick," native distance ",wagon._distance," speed ",wagon._speed," passengers ",wagon.passenger_count," actual hero ",p.global_position," seat ",wagon._cart.to_local(p.global_position)," floor ",p.is_on_floor()," platform ",p.get_platform_velocity())
  rail_note(ok,"actual continuous original hidden cart ride",certify)
  if ok:ok=await cart_hop(p,b,false,wagon._cart)
  rail_note(ok,"actual mapped native dismount onto authentic hidden source platform",certify)
 restore_native(rec);await frames(8)
 return ok
func public_approach(p,secret:Node3D,line,index:int)->bool:
 var from:Vector3;var tip:Vector3
 if index==0:
  var c=secret.mine.line_hub.cliff
  from=c.lower_board+c.outer[0]*1.1
  tip=c.lower_board+c.outer[0]*6.
 else:
  var face:Vector3=secret.gloom.facing
  var side:=face.cross(Vector3.UP)
  var at:Vector3=secret.gloom.arrive+face*14.
  from=at+side*1.15+Vector3.UP*.84
  tip=at+side*3.60+Vector3.UP*.53
 # Explicit independent fixture start at the original public source
 # platform, not at the hidden cavern or portal. Both subsequent legs
 # use only grounded native player movement.
 p.revive(from+Vector3.UP*.08);p.global_position=from+Vector3.UP*.08;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
 await frames(15)
 var dock:Vector3=line.get_meta("boarding_a")
 public_near_side=false
 var first:bool=await walk(p,[tip],.26)
 var near_tip:bool=absf(p.global_position.y-tip.y)<.6 and p.is_on_floor()
 var second:bool=false
 if first and near_tip:second=await walk(p,[dock],.26)
 var ok:bool=first and near_tip and second and absf(p.global_position.y-dock.y)<.6 and p.is_on_floor()
 print("CAULDRON NATIVE PUBLIC ROUTE branch=",index," start=",from," tip=",tip," dock=",dock," real final=",p.global_position," grounded=",p.is_on_floor()," pass=",ok)
 if not ok and index==1 and first and near_tip and p.is_on_floor() and not p.death_active and str(actual_walk_contact.get("collider","")).ends_with("/RollingOreWagon"):
  var wagon=line.get_meta("wagon")
  var stance:Vector3=p.global_position
  var h:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(stance+Vector3.UP*.5,stance-Vector3.UP*.7,1,[p.get_rid()]))
  public_near_side=is_instance_valid(wagon) and wagon.current_stop==0 and not wagon.is_traveling and stance.distance_to(wagon._cart.global_position)<3.1 and not h.is_empty() and h.collider.name=="SecretWharfWalkup"
  print("CAULDRON genuine original near-side public walk/parked wagon obstruction ",actual_walk_contact," native board stance=",public_near_side," actual=",stance)
 return ok or public_near_side
func chasm_to_survey(secret:Node3D)->Array:
 var chasm:Node3D=secret.cavern
 var result:Array=[chasm.to_global(Vector3(24,14.2,-57))]
 # Production native source path strips preserve existing original bridge
 # and main ledge, never cut across honey or touch the separate Slug ring.
 for strip in [chasm.far_strip,chasm.bridge_strip,chasm.main_strip]:
  var reversed:PackedVector3Array=strip.duplicate();reversed.reverse()
  for i in range(0,reversed.size(),2):result.append(chasm.to_global(reversed[i]))
  result.append(chasm.to_global(reversed[-1]))
 result.append(secret.survey.to_global(Vector3(3.8,12.5,-88.55)))
 return result
func native_ledge_landing(p,target:Vector3,chasm:Node3D,secret:Node3D,inward:bool=true)->Dictionary:
 var space:=root.get_world_3d().direct_space_state
 var h:=space.intersect_ray(PhysicsRayQueryParameters3D.create(target+Vector3.UP*1.,target-Vector3.UP*.75,1,[p.get_rid()]))
 if h.is_empty() or h.normal.y<.81 or absf(h.position.y-target.y)>.50:return {}
 if inward:
  if not chasm.is_ancestor_of(h.collider) or h.collider.name!="UpperGloomApproachSolidRamp":return {}
 else:
  if h.collider.get_parent()!=secret or not h.collider is StaticBody3D:return {}
  var deck:=false
  for col in h.collider.get_children():
   if col is CollisionShape3D and col.shape is BoxShape3D:deck=true
  if not deck:return {}
 var query:=PhysicsShapeQueryParameters3D.new()
 query.shape=p.col.shape;query.collision_mask=1|8|(1<<22);query.exclude=[p.get_rid()]
 query.transform=Transform3D(Basis.IDENTITY,h.position+Vector3.UP*(p.col.shape.size.y*.5+.10))
 if not space.intersect_shape(query,1).is_empty():return {}
 return h
func native_guard_jump(p,target:Vector3,chasm:Node3D,secret:Node3D,inward:bool=true)->Dictionary:
 var h:=native_ledge_landing(p,target,chasm,secret,inward)
 if h.is_empty() or not p.is_on_floor() or p.death_active:return {"ok":false,"reason":"original ledge or current dock not supported"}
 var original:Vector3=p.global_position
 var from_y:float=original.y
 var peak:=from_y;var max_step:=0.;var prev:=original;var saw_air:=false
 p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 await physics_frame
 for i in 165:
  var delta:Vector3=(target-p.global_position).slide(Vector3.UP)
  var vel:Vector3=p.velocity.slide(Vector3.UP)
  p.forced={"move":(delta*.90-vel*.075).limit_length(.84),"hold":i<25}
  await physics_frame
  peak=maxf(peak,p.global_position.y);max_step=maxf(max_step,p.global_position.distance_to(prev));prev=p.global_position
  if not p.is_on_floor() and p.global_position.y>from_y+.15:saw_air=true
  if i%12==0:print("GLOOM CHASM NATIVE JUMP ",p.char_name," frame ",i," feet ",p.global_position," velocity ",p.velocity," target gap ",delta.length()," grounded ",p.is_on_floor())
  if p.death_active or p.fainted or p.global_position.y<target.y-1.35:break
  if saw_air and i>18 and p.is_on_floor():
   if delta.length()<.38 and absf(p.global_position.y-h.position.y)<.48:
    p.forced={"move":Vector3.ZERO};await frames(3)
    var actual:=native_ledge_landing(p,p.global_position,chasm,secret,inward)
    var ok:=not actual.is_empty() and max_step<.75 and peak-from_y>.75
    return {"ok":ok,"origin":original,"end":p.global_position,"peak":peak-from_y,"max_step":max_step,"floor":str(actual.get("collider"))}
   break
 p.forced={"move":Vector3.ZERO}
 return {"ok":false,"origin":original,"end":p.global_position,"peak":peak-from_y,"max_step":max_step,"air":saw_air}
func traverse_original_chasm(p,secret:Node3D)->bool:
 # A genuine cart dismount can settle near either edge; first walk to the
 # exact authored arrival deck center, then enter the real open end of
 # the guarded ledge along the approach already certified for both Pet bodies.
 var arrival:Vector3=secret.secret_lines[1].get_meta("boarding_b")
 var arrived:bool=await walk(p,[arrival],.07,.65)
 print("CAULDRON actual authored arrival deck center ",p.char_name," target=",arrival," actual=",p.global_position," floor=",p.is_on_floor()," pass=",arrived)
 if not arrived or absf(p.global_position.y-arrival.y)>.6:return false
 # The existing actual native connector intersects the last three
 # east-side guard samples. Their minimal source aperture is verified
 # by exact native body graphs with a genuine parked original cart.
 # Follow the common conservative larger-body connector path.
 var connector:Array=[Vector3(307.68,-194.5,-338.44),Vector3(307.56,-194.5,-338.08),Vector3(306.72,-194.5,-338.08),Vector3(306.72,-194.5,-337.96),Vector3(306.48,-194.5,-337.96),Vector3(306.48,-194.5,-337.84),Vector3(305.64,-194.5,-337.84),Vector3(305.28,-194.585,-337.84),Vector3(305.28,-194.572,-337.96),Vector3(303.60,-194.676,-337.96),Vector3(303.60,-194.8058,-336.76)]
 var crossed:bool=await walk(p,connector,.075,.55)
 print("CAULDRON actual source repaired original guarded deck crossing ",p.char_name," grounded=",p.is_on_floor()," native final=",p.global_position," pass=",crossed)
 if not crossed:return false
 var route:=chasm_to_survey(secret)
 # Join the real source centerline at our already physically reached
 # native ledge point, not backtrack to the closed far end.
 var nearest:=0;var best:=INF
 for i in range(mini(route.size(),8)):
  var d:float=p.global_position.distance_to(route[i])
  if d<best:nearest=i;best=d
 return await walk_native_source(p,route.slice(nearest),.20)
func survey_route(source:Node3D,pad:Node3D,gate:Node3D,from_chasm:bool=false)->Array:
 var result:Array=[source.to_global(Vector3(3.8,12.5,-88.55) if from_chasm else Vector3(0,0,-.64))]
 var target:=source.to_local(pad.global_position)
 var middle:=Vector3.ZERO
 var best:=INF
 var points:PackedVector4Array=source.points.duplicate()
 if from_chasm:points.reverse()
 for q:Vector4 in points:
  var p:=Vector3(q.x,q.y,q.z)
  if (from_chasm and p.z>-88.5 and p.z<target.z+.4) or (not from_chasm and p.z<-.7 and p.z>target.z-.4):result.append(source.to_global(p))
  var distance:=absf(p.z-target.z)
  if distance<best:best=distance;middle=p
 result.append(source.to_global(middle));result.append(pad.global_position);result.append(gate.to_global(Vector3(0,0,1.25)))
 return result
func physical_bell(room:Node3D,slot:int,index:int,expected:int)->bool:
 var before:int=room._step
 await tap(slot,"interact")
 print("CAULDRON bell ",index," previous ",before," actual ",room._step," opened ",room._opened)
 return room._step==expected or expected==3 and room._opened
func xz_delta(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()
func run()->void:
 JUI=load("res://scripts/jui_conversion_runtime.gd")
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet
 var game=root.get_node("Game")
 var cp:Vector3=game.checkpoint_for(1);var cp2:Vector3=game.checkpoint_for(2)
 var ordinary_receipt_count:int=main.story.checkpoint_bear.receipts.size()
 var manor:Node3D=main.level.get_node("ScaryMansion")
 var doc=main.folk.by_name.get(PLAN.SPECS[0].name)
 check(is_instance_valid(doc),"authentic Doc in resident Main")
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO
 p1.forced={"move":Vector3.ZERO};await frames(20)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"actual native approach to authentic Doc")
 check(JUI.request(main,game,1,"","accept_doc")=="ok","actual personal Doc acceptance")
 check(game.jui_conversions.row(1).doc_quest and not game.jui_conversions.row(2).doc_quest,"Doc acceptance is personal")
 var secret:Node3D=main.level.get_node("GoldenHoneyRoute")
 var source:Node3D=secret.survey
 var line=secret.secret_lines[0]
 var original_rails:Array=secret.secret_lines.duplicate()
 var original_cavern:Node3D=secret.cavern
 var original_wall:Node3D=source.kit.get_node("CleavedCavernSidesCollision")
 var original_floor:MeshInstance3D=source.kit.get_node("ContinuousWalkFloor")
 var original_props:Array=source.find_children("PitProps","Node3D",true,false)
 check(is_instance_valid(line) and is_instance_valid(source) and original_rails.size()==2 and is_instance_valid(original_cavern) and is_instance_valid(original_wall) and is_instance_valid(original_floor),"actual existing hidden native rails, original cavern, source floor/wall")
 check(is_instance_valid(original_cavern.keeper),"actual original unrelated Slug island keeper remains present")
 # The independently confirmed broken original west Cliffworks leg is
 # not used to qualify this quest. Original Gloom public rail is an
 # existing legitimate alternate entrance to the same hidden cave.
 var from_chasm:=true;line=secret.secret_lines[1]
 check(await public_approach(p1,secret,line,1),"actual original Gloom public wharf walk reaches genuine native boarding stance")
 var rode:bool=await native_secret_cart(p1,line,true,true)
 if not rode:quit(2);return
 check(await traverse_original_chasm(p1,secret),"actual continuous original Golden Chasm guard jump/bridge/ledge to Old Survey Walk")
 if not p1.is_on_floor() or p1.global_position.distance_to(source.to_global(Vector3(3.8,12.5,-88.55)))>.65:quit(9);return
 var golden_fire=golden_native_checkpoint()
 check(is_instance_valid(golden_fire) and main.story.checkpoint_bear.receipts.has("golden_chasm"),"actual original Golden Chasm ordinary Bear checkpoint genuinely won")
 cp=game.checkpoint_for(1)
 check(cp.distance_to(golden_fire.checkpoint_position())<.05,"actual earned pre-dungeon Golden Chasm ordinary kettle")
 check(main.story.checkpoint_bear.receipts.size()==ordinary_receipt_count+1,"actual original ordinary Bear gives exactly one unique honey receipt before dungeon")
 var owner=main.get_node("DungeonSurfaceOwner")
 check(await wait(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("cauldron_of_reincarnation"),1200),"actual owner mounts verified lateral source gate")
 if not main.dungeon_campaign.sites.has("cauldron_of_reincarnation"):quit(3);return
 check(secret.secret_lines==original_rails and secret.cavern==original_cavern and source.kit.get_node("CleavedCavernSidesCollision")==original_wall and source.kit.get_node("ContinuousWalkFloor")==original_floor and source.find_children("PitProps","Node3D",true,false)==original_props,"actual portal mount preserves original rail/Chasm/wall/floor/prop source identity")
 var site:Dictionary=main.dungeon_campaign.sites.cauldron_of_reincarnation
 var gate:Node3D=site.surface.get_node("Threshold")
 var pad:Node3D=site.surface.get_node("ReturnPad")
 var room:Node3D=site.room
 var route:Array=survey_route(source,pad,gate,from_chasm)
 check(await walk_native_source(p1,route.slice(0,-2),.22),"actual native controlled full Old Survey Walk route from hidden cart")
 check(await walk_native_source(p1,route.slice(-2),.12),"actual physical lateral approach to authentic compact gate")
 check(POLICY.in_front(gate,p1,site.row.aperture),"actual native aperture before mapped input")
 var cam_mask:int=main.player(1).cam.cam.cull_mask
 await tap(1,"interact")
 check(main.dungeon_has_visit(1),"mapped B enters actual Cauldron source room")
 if not main.dungeon_has_visit(1):quit(4);return
 check(main.player(1).cam.cam.cull_mask==(1<<6) and p1.has_meta("dungeon_visual_lease"),"actual room-specific private camera and actor lease")
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2,"no dungeon checkpoint")
 var enc=main.dungeon_campaign.session._encounters.cauldron_of_reincarnation
 # Start on source dry entry and follow the authored ring around the real
 # solid cauldron core, then genuine bridge to each separate guardian.
 var front_right:Array=[Vector3(0,0,7),Vector3(2.5,0,9),Vector3(4.4,0,11),Vector3(5.2,0,13),Vector3(8.5,0,13),Vector3(9.4,0,13)]
 check(await walk(p1,world_points(room,front_right),.18),"native dry ring and actual right bell bridge")
 var right_won:bool=await fight_guard(room,enc,1)
 check(right_won,"actual right bell guardian defeated by mapped native attack")
 if not right_won:quit(10);return
 check(await walk(p1,world_points(room,[Vector3(10.5,0,11.7)]),.14),"native right bell interaction range")
 check(await physical_bell(room,1,1,1),"actual first right bell rings correct source sequence")
 var back_right:Array=[Vector3(9,0,13),Vector3(8.5,0,13),Vector3(5.2,0,13),Vector3(4.4,0,11),Vector3(2.5,0,9),Vector3(0,0,6.0)]
 check(await walk(p1,world_points(room,back_right),.18),"actual return across right bridge and dry front ring")
 check(await physical_bell(room,1,2,2),"actual center bell rings second source sequence")
 var left:Array=[Vector3(0,0,7),Vector3(-2.5,0,9),Vector3(-4.4,0,11),Vector3(-5.2,0,13),Vector3(-8.5,0,13),Vector3(-9.4,0,13)]
 check(await walk(p1,world_points(room,left),.18),"native dry ring and actual left bell bridge")
 var left_won:bool=await fight_guard(room,enc,0)
 check(left_won,"actual left bell guardian defeated by mapped native attack")
 if not left_won:quit(11);return
 check(await walk(p1,world_points(room,[Vector3(-10.5,0,11.7)]),.14),"native left bell interaction range")
 check(await physical_bell(room,1,0,3),"actual final left bell opens source physical gate")
 check(await wait(func():return room._gate.position.y>=4.1,240),"actual animated collision gate opens")
 check(enc.defeated.size()==2 and enc.status().complete,"real two guarded bell islands cleared")
 var rear:Array=[Vector3(-9,0,13),Vector3(-8.5,0,13),Vector3(-4.65,0,13),Vector3(-4.65,0,15.5),Vector3(-4.4,0,17),Vector3(-3,0,18.7),Vector3(-1.8,0,19.4),Vector3(0,0,21),Vector3(0,0,25.5)]
 check(await walk(p1,world_points(room,rear),.15),"physical dry back-ring route to original Reincarnation Bell")
 var tool:="cauldron_trial_bell"
 await tap(1,"interact")
 check(game.jui_conversions.row(1).tools.get(tool)=="carried","actual source Reincarnation Bell collected under personal Doc quest")
 check(not game.jui_conversions.row(2).tools.has(tool),"other seat receives no unearned tool")
 await tap(1,"interact")
 check(game.jui_conversions.row(1).tools.get(tool)=="carried","repeat native pickup does not mint extra receipt")
 var ret_path:Array=[Vector3(0,0,21),Vector3(-1.8,0,19.4),Vector3(-3,0,18.7),Vector3(-4.4,0,17),Vector3(-4.65,0,15.5),Vector3(-4.65,0,13),Vector3(-4.4,0,11),Vector3(-2.5,0,9),Vector3(0,0,7),Vector3(0,0,1.25)]
 check(await walk(p1,world_points(room,ret_path),.15),"actual physical return to Cauldron exit")
 var ret:Vector3=pad.global_position+Vector3.UP*.065
 await tap(1,"interact")
 check(not main.dungeon_has_visit(1) and p1.global_position.distance_to(ret)<.5,"actual completed tool route exact physical return pad")
 check(main.player(1).cam.cam.cull_mask==cam_mask and not p1.has_meta("dungeon_visual_lease"),"actual original camera and actor lease restored")
 check(game.checkpoint_for(1)==cp,"no dungeon checkpoint after actual completion")
 # The real first return occupies the single shared pad. Ordinary native
 # movement clears it before the second hero's independently traveled route.
 # The occupied-denial/fresh-retry itself is tested in the genuine saved
 # continuation fixture, not bypassed with a collision exemption.
 var source_center:=Vector3.ZERO;var wait_center:=Vector3.ZERO;var closest_center:=INF;var closest_wait:=INF
 for q:Vector4 in source.points:
  if absf(q.z+50.)<closest_center:closest_center=absf(q.z+50.);source_center=source.to_global(Vector3(q.x,q.y,q.z))
  if absf(q.z+46.)<closest_wait:closest_wait=absf(q.z+46.);wait_center=source.to_global(Vector3(q.x,q.y,q.z))
 check(await walk_native_source(p1,[source_center,wait_center],.13),"actual P1 physically clears native first return pad before second arrival")
 # Separate Larry starts at the authentic already-verified arrival platform;
 # no private quest or tool implied. P1 already rode the full original rail.
 p2.global_position=line.get_meta("boarding_b")+Vector3.UP*.08;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO};await frames(15)
 if from_chasm:check(await traverse_original_chasm(p2,secret),"actual Larry original native Golden Chasm crossing from verified arrival platform")
 check(await walk_native_source(p2,route,.16),"real Larry physical Old Survey Walk and lateral gate approach")
 check(POLICY.in_front(gate,p2,site.row.aperture),"real Larry aperture")
 cp2=game.checkpoint_for(2)
 check(cp2.distance_to(golden_fire.checkpoint_position())<.05,"Larry actual own ordinary already-won Golden Chasm kettle after physical crossing")
 check(main.story.checkpoint_bear.receipts.size()==ordinary_receipt_count+1,"actual second seat physical ordinary crossing does not mint duplicate Bear honey receipt")
 var spawn2:Vector3=game.checkpoint_spawn_for(2)
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"second actual local seat enters without borrowing Doc quest")
 if not main.dungeon_has_visit(2):quit(5);return
 check(await walk(p2,world_points(room,[Vector3(0,0,1.25)]),.14),"real Larry physical exit threshold")
 await tap(2,"interact")
 check(not main.dungeon_has_visit(2) and p2.global_position.distance_to(ret)<.5,"real Larry exact native surface return")
 check(game.checkpoint_for(2)==cp2 and not game.jui_conversions.row(2).tools.has(tool),"real Larry original checkpoint and no fake tool")
 # The actual normal through-route must still work with the portal mounted,
 # not just the short lateral branch. Traverse beyond the gateway and
 # return through original narrow/broad source marks before second visit.
 var source_pad:=source.to_local(pad.global_position)
 var through:Array=[]
 var closest:=INF;var central:=Vector3.ZERO
 for q:Vector4 in source.points:
  if absf(q.z-source_pad.z)<closest:
   closest=absf(q.z-source_pad.z);central=source.to_global(Vector3(q.x,q.y,q.z))
 through.append(central)
 for q:Vector4 in source.points:
  if q.z<source_pad.z-.2 and q.z>-55.:
   through.append(source.to_global(Vector3(q.x,q.y,q.z)))
 check(await walk_native_source(p2,through,.16),"actual original native through-lane still clear beyond lateral gate")
 through.reverse();through.append(pad.global_position);through.append(gate.to_global(Vector3(0,0,1.25)))
 check(await walk_native_source(p2,through,.14),"real Larry physical native through-lane return and re-entry front")
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"actual Larry revisits source Cauldron")
 if not main.dungeon_has_visit(2):quit(8);return
 var obstacle:=StaticBody3D.new();obstacle.collision_layer=1;main.add_child(obstacle)
 var obstacle_col:=CollisionShape3D.new();var obstacle_shape:=BoxShape3D.new();obstacle_shape.size=Vector3(.4,2.2,.4);obstacle_col.shape=obstacle_shape
 obstacle.add_child(obstacle_col);obstacle.global_position=pad.global_position+Vector3.UP*1.1
 await frames(3)
 check(await walk(p2,world_points(room,[Vector3(0,0,1.25)]),.14),"native Larry exit threshold with obstructed surface")
 var recovery_events:Array=[]
 p2.respawned.connect(func():recovery_events.append({"actual":p2.global_position,"registered":game.checkpoint_spawn_for(2)}))
 await tap(2,"interact");await frames(24)
 var actual_floor:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p2.global_position+Vector3.UP*.30,p2.global_position-Vector3.UP*.50,1,[p2.get_rid()]))
 check(not main.dungeon_has_visit(2) and recovery_events.size()==1 and recovery_events[0].actual.distance_to(spawn2)<.05 and recovery_events[0].registered.distance_to(spawn2)<.05,"actual obstructed return uses exact native original ordinary Larry kettle respawn signal")
 check(p2.is_on_floor() and not actual_floor.is_empty() and actual_floor.normal.y>.78 and absf(actual_floor.position.y-p2.global_position.y)<.10 and xz_delta(p2.global_position,spawn2)<.40 and absf(actual_floor.position.y-(spawn2.y-1.))<.24,"actual native Larry gravity settles on original floor beneath elevated source seat pad")
 check(game.checkpoint_for(2)==cp2 and not p2.has_meta("dungeon_visual_lease") and not game.jui_conversions.row(2).tools.has(tool),"blocked recovery preserves original checkpoint/camera and grants no tool")
 obstacle.queue_free();await frames(3)
 # Test-only initial position in actual established Doc courtyard as in
 # other cross-region native quest QA; real physical Doc approach follows.
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO;await frames(20)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"physical authentic Doc approach carrying actual earned Bell")
 main.open_menu(1);await process_frame
 var inventory=main.menu_for(1)
 if not is_instance_valid(inventory):quit(6);return
 inventory._show("inventory");await process_frame
 var give:Button=inventory._jui_tool_buttons.get(tool)
 check(is_instance_valid(give) and give.visible and not give.disabled,"actual personal inventory Give Doc payment-free button")
 if not is_instance_valid(give):quit(7);return
 give.pressed.emit();await process_frame
 check(game.jui_conversions.row(1).tools.get(tool)=="delivered" and game.jui_conversions.row(1).parts.is_empty(),"actual Bell delivered to Doc, no unapproved recipe")
 var wallet=JSON.parse_string(JSON.stringify(game.wallet_save()));game.restore_wallets(wallet)
 check(game.jui_conversions.row(1).tools.get(tool)=="delivered" and not game.jui_conversions.row(2).tools.has(tool),"actual wallet preserves only authentic earning seat")
 print("DOC CAULDRON ACTUAL MAIN ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(0 if failures==0 else 1)
