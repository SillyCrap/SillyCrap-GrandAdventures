extends SceneTree
## Native QA: genuine collision/continuous walking; no position writes except
## entry/fall tests and deliberately malicious interaction tests.
var dungeon:Node3D
var actor:CharacterBody3D
var other:CharacterBody3D
var pass_count:=0
var fail_count:=0
var receipt_count:=0
var t:=0.
class Walker extends CharacterBody3D:
 var last_interact_t:float=0.
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:pass_count+=1;print("PASS ",label)
 else:fail_count+=1;push_error(label)
func make_walker(at:Vector3)->CharacterBody3D:
 var a:=Walker.new();a.collision_layer=8;a.collision_mask=1;root.add_child(a);a.position=at;a.floor_snap_length=.4
 var c:=CollisionShape3D.new();var q:=CapsuleShape3D.new();q.height=1.24;q.radius=.31;c.shape=q;c.position.y=.63;a.add_child(c);return a
func walk(target:Vector3,label:String)->bool:
 var grounded:=0
 for tick in range(420):
  await physics_frame
  var d:=target-actor.position;d.y=0
  if d.length()<.14:
   actor.velocity=Vector3.ZERO;actor.move_and_slide();check(absf(actor.position.y-target.y)<.42 and grounded>5,label+" walked on real collision");return true
  var v:=d.normalized()*minf(4.4,d.length()*12.)
  actor.velocity.x=v.x;actor.velocity.z=v.z
  if actor.is_on_floor():grounded+=1;actor.velocity.y=-.1
  else:actor.velocity.y-=19./60.
  actor.move_and_slide()
  if actor.position.y< -1.6:break
 check(false,label+" blocked or fell at "+str(actor.position));return false
func stop_at(a:CharacterBody3D)->void:
 for i in range(18):
  await physics_frame;a.velocity.y-=19./60.;a.move_and_slide()
func push(seat:int,a:CharacterBody3D)->String:
 t+=1.;a.last_interact_t=t;return dungeon.interact(seat,a)
func wait_for_bridge(i:int)->void:
 var before:float=dungeon._gear_drives[i][0].rotation.x
 for tick in range(130):await physics_frame
 check(absf(dungeon._gear_drives[i][0].rotation.x-before)>.2 and dungeon._routes[i].visible and not dungeon._idle_routes[i].visible,"moving gear and redirected silk "+str(i))
 check(dungeon._amount[i]>.98 and absf(dungeon._bridges[i].rotation.x-dungeon._pitch[i])<.01,"bridge "+str(i)+" actual hinged deck reached detent")
func deck_hit(i:int)->bool:
 var mid:Vector3=(dungeon.START[i]+dungeon.FINISH[i])*.5
 var rq:=PhysicsRayQueryParameters3D.create(mid+Vector3.UP*1.5,mid-Vector3.UP*.7,1)
 var h:=dungeon.get_world_3d().direct_space_state.intersect_ray(rq)
 return not h.is_empty() and h.collider==dungeon._bridges[i]
func run()->void:
 dungeon=load("res://dungeons/weaver_maidens_loom.tscn").instantiate();root.add_child(dungeon)
 dungeon.dungeon_finished.connect(func(_seat:int,_receipt:String):receipt_count+=1)
 check(dungeon.begin(1),"admit seat1")
 check(not dungeon.begin(2) and not dungeon.begin(0),"seat ownership enforced")
 actor=make_walker(dungeon.entry_position());other=make_walker(dungeon.entry_position()+Vector3(2.,0,0))
 await stop_at(actor);await stop_at(other)
 check(actor.is_on_floor(),"entry dry solid")
 check(push(2,actor)=="","wrong seat blocked")
 var non_player:=Node3D.new();check(dungeon.interact(1,non_player)=="","non-player rejected");non_player.free()
 check(push(1,actor)=="","remote selector rejected")
 for i in range(4):check(not deck_hit(i),"stowed bridge "+str(i)+" has no walkable crossing")
 if not await walk(Vector3(-2,0,16.3),"entry selector approach"):quit(1);return
 check(push(1,actor)=="strand_redirected_1","gold lever redirects amber warp")
 check(dungeon.interact(1,actor)=="","duplicate timestamp rejected")
 check(dungeon._routes[0].visible==false or dungeon._amount[0]<.12,"starts as real transition")
 other.position=actor.position+Vector3(.3,0,0);await stop_at(other)
 check(push(1,other)=="","seat-bound different actor rejected")
 await wait_for_bridge(0);check(deck_hit(0),"gold physical bridge collision")
 # Real toggle back/stowed and redeploy from source, no arbitrary counters.
 check(push(1,actor)=="strand_released_1","source lever reverses route")
 for i in range(130):await physics_frame
 check(not deck_hit(0),"released bridge no crossing")
 check(push(1,actor)=="strand_redirected_1","redeploy from dry platform")
 await wait_for_bridge(0)
 if not await walk(Vector3(-3.85,0,15.13),"gold hinge approach"):quit(1);return
 if not await walk(Vector3(-10.1,0,9.9),"cross gold bridge"):quit(1);return
 if not await walk(Vector3(-11.7,0,6.2),"jade lever approach"):quit(1);return
 check(push(1,actor)=="strand_redirected_2","jade selector redirects weft")
 await wait_for_bridge(1);check(deck_hit(1),"jade physical bridge collision")
 if not await walk(Vector3(-9.7,0,5.6),"jade hinge approach"):quit(1);return
 if not await walk(Vector3(-4.15,1,-2.05),"cross rising jade bridge"):quit(1);return
 if not await walk(Vector3(-4.25,1,1.9),"central loom west aisle"):quit(1);return
 if not await walk(Vector3(3.8,1,1.9),"central loom front aisle"):quit(1);return
 if not await walk(Vector3(3.8,1,-.2),"violet lever approach"):quit(1);return
 check(push(1,actor)=="strand_redirected_3","violet selector powers upper bridge")
 await wait_for_bridge(2);check(deck_hit(2),"violet physical bridge collision")
 if not await walk(Vector3(5.1,1,-3),"violet hinge approach"):quit(1);return
 if not await walk(Vector3(11.9,2,-3),"cross rising violet bridge"):quit(1);return
 if not await walk(Vector3(12.8,2,-5.0),"last gallery selector approach"):quit(1);return
 check(push(1,actor)=="strand_redirected_4","final selector powers shuttle route")
 await wait_for_bridge(3);check(deck_hit(3),"last bridge actual collision")
 if not await walk(Vector3(11.9,2,-6.4),"last hinge approach"):quit(1);return
 if not await walk(Vector3(5.15,3,-14.6),"cross last inclined bridge"):quit(1);return
 if not await walk(Vector3(0,3,-15.65),"shuttle altar approach"):quit(1);return
 check(push(1,actor)==dungeon.RECEIPT and receipt_count==1 and not dungeon._shuttle.visible,"physical arrival yields one review-only shuttle receipt")
 check(push(1,actor)=="" and receipt_count==1,"duplicate completion rejected")
 # Full return route traverses all four real decks before end.
 if not await walk(Vector3(5.15,3,-14.6),"return altar path"):quit(1);return
 if not await walk(Vector3(11.9,2,-6.4),"walk back shuttle bridge"):quit(1);return
 if not await walk(Vector3(12.3,2,-3),"east aisle return"):quit(1);return
 if not await walk(Vector3(5.1,1,-3),"walk back violet bridge"):quit(1);return
 if not await walk(Vector3(4.9,1,1.9),"main loom return aisle east"):quit(1);return
 if not await walk(Vector3(-4.25,1,1.9),"main loom return aisle west"):quit(1);return
 if not await walk(Vector3(-4.15,1,-2.05),"jade bridge return approach"):quit(1);return
 if not await walk(Vector3(-9.7,0,5.6),"walk back jade bridge"):quit(1);return
 if not await walk(Vector3(-10.1,0,9.9),"west workshop return"):quit(1);return
 if not await walk(Vector3(-3.85,0,15.13),"walk back gold bridge"):quit(1);return
 if not await walk(Vector3(-3.5,0,17.4),"gold bridge exit aisle"):quit(1);return
 if not await walk(Vector3(0,0,17.7),"native rear exit approach"):quit(1);return
 if not await walk(dungeon.exit_position(),"return to entry exit"):quit(1);return
 check(not dungeon.end(2),"wrong seat cannot reset")
 check(dungeon.end(1) and dungeon._shuttle.visible,"authentic owner ends and resets")
 check(dungeon.begin(2),"new admitted seat begins fresh")
 for i in range(4):check(not dungeon._deployed[i] and dungeon._amount[i]==0.,"fresh bridge "+str(i)+" reset")
 actor.position=Vector3(0,-4,17);actor.velocity=Vector3.ZERO
 check(dungeon.fall_recovery_position(1,actor)==null,"fall recovery wrong seat rejected")
 var recovery:Variant=dungeon.fall_recovery_position(2,actor)
 check(recovery is Vector3 and recovery.distance_to(dungeon.entry_position())<.7,"authenticated fall recoveries return to dry entry")
 check(dungeon.end(2),"second seat exits")
 print("VISUAL BATCH ",dungeon.visual_batch_stats)
 print("WEAVER NATIVE QA: ",pass_count," passed, ",fail_count," failed");quit(1 if fail_count else 0)
