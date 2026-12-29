extends SceneTree
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const HEALTH=&"fengxi_native_tusk_contact_review"
class Seat extends RefCounted:
 var slot:int
 var pet
 var remote=false
 var leaving=false
class ReviewScope extends Node3D:
 var players:Array=[]
 func player(slot:int):
  for row in players:
   if row.slot==slot:return row
  return null
 func all_pets()->Array:return players.map(func(row):return row.pet)
 func menu_for(_slot:int):return null
 func is_playing()->bool:return true
 func impact(_at:Vector3,_force:float)->void:pass
 func _flash(_line:String)->void:pass
var site
var scope
var owner
var passive
var actor
var high
var lease:RefCounted
var permitted=true
var space:PhysicsDirectSpaceState3D
var before_wallet:Dictionary
var good=0
var bad=0
func _initialize():
 create_timer(500.).timeout.connect(quit.bind(2));call_deferred("run")
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("FENGXI ACTUAL CONTACT ","PASS " if ok else "FAIL ",label)
func run():
 seed(42)
 scope=ReviewScope.new();scope.name="FengxiNativeReviewScope";root.add_child(scope)
 high=load("res://scripts/high_mountain.gd").new();high.name="ActualOriginalHighMountainSource";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 site=load("res://scripts/story/fengxi_tabletop_mirror_review.gd").new();scope.add_child(site)
 check(site.build(high) and root.get_node_or_null("Main")==null and not is_instance_valid(scope.get_node_or_null("ActualNativeFengxiLiveBattleReview")),"actual exact source-derived native original tabletop scene, no campaign")
 if not is_instance_valid(site.native_arena):await finish();return
 await frames(6)
 space=site.get_world_3d().direct_space_state
 var center:Vector3=site.native_arena.global_position
 owner=make_pet("stiffles",1,center+Vector3(2.4,0.,2.2))
 passive=make_pet("larry",2,center+Vector3(-2.6,0.,2.4))
 before_wallet=root.get_node("Game").wallet_save()
 await frames(20)
 lease=RefCounted.new()
 actor=load("res://scripts/story/fengxi_native_tusk_contact_review.gd").new()
 actor.name="FengxiExplicitNativeContactReviewOnly";site.add_child(actor);actor.global_position=center
 var made=actor.setup_review(scope,site,owner,1,lease,valid_lease)
 check(made and actor.active and actor._native_grounded(),"actual original imported weighted boar body, original four hoof native floor contact and authenticated review lease")
 if not made:await finish();return
 print("FENGXI ACTUAL SOURCE CONTACT PATCHES ",actor.tusk_patches.keys()," native sample counts ",actor.tusk_patches["tusk.L"].size(),"/",actor.tusk_patches["tusk.R"].size()," support ",actor.last_support_gap)
 check(not actor.begin_review_attack(passive,lease) and not actor.begin_review_attack(owner,RefCounted.new()),"actual foreign local body or wrong lease cannot begin encounter source motion")
 var passive_threat=threat_for(passive,false)
 check(not passive_threat.is_empty(),"actual future native weighted tusk sweep has a physically reachable passive body contact pocket")
 if passive_threat.is_empty():await finish();return
 check(await walk(passive,passive_threat.at),"passive Larry physically walks into genuine original tusk site's real native contact pocket")
 check(actor.begin_review_attack(owner,lease),"genuine owner at clear near approach can begin authored telegraph")
 await until_age(.69)
 check(actor.actual_strikes==0 and actor.player_health==3 and not actor.contact_open,"no injury in authored windup/telegraph")
 await complete_attack()
 check(actor.actual_ignored_nonowner_hits>0 and actor.actual_strikes==0 and actor.player_health==3 and owner.get_injury_health(HEALTH)==3 and passive.get_injury_health(HEALTH)==3,"actual weighted native sweep overlap touches real unrelated Larry but no owner/passive health loss")
 check(actor.actual_markers==["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"actual live original authored ordered contact marker sequence and recovery")
 check(await walk(passive,center+Vector3(-2.6,0.,2.4)),"unrelated Larry physically leaves contact lane")
 var owner_threat=threat_for(owner,false)
 check(not owner_threat.is_empty(),"actual weighted native tusk source reaches an honest clear Stiffles native body footprint")
 if owner_threat.is_empty():await finish();return
 check(await walk(owner,owner_threat.at),"real Stiffles physically walks original tabletop native floor into actual tusk sweep")
 print("FENGXI ACTUAL OWNER THREAT ",owner.global_position," source patch ",owner_threat)
 check(actor.begin_review_attack(owner,lease),"fresh genuine attack from native body")
 await until_age(.69)
 check(actor.player_health==3 and actor.actual_strikes==0,"actual contact still closed until source marker")
 await complete_attack()
 var hit=actor.snapshot();print("FENGXI ACTUAL NATIVE STRIKE ",hit)
 check(hit.actual_strikes==1 and hit.player_health==2 and owner.get_injury_health(HEALTH)==2 and hit.actual_native_query_hits>0 and hit.last_contact.is_finite() and hit.last_tusk in ["tusk.L","tusk.R"],"one genuine authored weighted tusk-surface native overlap physically injures only actual owner")
 check(passive.get_injury_health(HEALTH)==3 and not hit.contact_open and actor.last_support_gap<=actor.MAX_HOOF_GAP and hit.source_audio_events>=2,"unrelated health unchanged, contact closed, actual native hoof support and source local cue")
 await frames(12)
 check(await walk(owner,owner_threat.at),"actual injured owner physically recovers and reapproaches real native threat")
 var strikes=actor.actual_strikes
 check(actor.begin_review_attack(owner,lease),"actual fresh distinct second source attack")
 await until_age(.70)
 owner.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 await until_age(.94)
 var f=actor._floor_xz(owner.global_position);var air_gap=owner.global_position.y-f.position.y if not f.is_empty() else -INF
 print("FENGXI ACTUAL MAPPED JUMP DODGE ",owner.global_position," actual native floor gap ",air_gap," age ",actor.age)
 check(not owner.is_on_floor() and air_gap>.85,"actual existing mapped native jump airborne during true tusk contact")
 await until_age(1.18)
 owner.forced={"move":Vector3.ZERO,"hold":false}
 await complete_attack()
 check(actor.actual_strikes==strikes and actor.player_health==2 and owner.get_injury_health(HEALTH)==2,"actual mapped native jump evades authored real sweep, no second damage")
 for i in 120:
  if owner.is_on_floor():break
  await physics_frame
 var shallow=threat_for(owner,true)
 check(not shallow.is_empty(),"actual shallow true native weighted contact-footprint pocket for external physical LOS test")
 if not shallow.is_empty():
  check(await walk(owner,shallow.at),"actual owner walks to measured shallow native body contact position")
  var rear:float=owner.col.global_position.z-owner.col.shape.size.z*.5
  var wall=StaticBody3D.new();wall.name="DisposableNativeTuskLOSObstruction";wall.collision_layer=8;wall.collision_mask=0
  var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(2.,1.5,.016);col.shape=shape;wall.add_child(col)
  wall.position=Vector3(owner.global_position.x,owner.global_position.y+.75,rear-.018);site.add_child(wall)
  await frames(2)
  var rejected=actor.actual_los_rejections;var old_strikes=actor.actual_strikes
  check(actor.begin_review_attack(owner,lease),"actual authored sweep with real isolated native obstruction")
  await complete_attack()
  print("FENGXI ACTUAL LOS WITNESS ",actor.actual_los_rejections-rejected," actual real strikes delta ",actor.actual_strikes-old_strikes," wall ",wall.global_position," owner ",owner.global_position," actual native anatomy ",actor.last_anatomy," actual ray obstruction ",actor.last_obstruction)
  check(actor.actual_los_rejections>rejected and actor.actual_strikes==old_strikes and actor.player_health==2 and actor.last_obstruction.get("collider","")==str(wall.get_path()),"native real obstruction ray hits the actual blocking body along the source anatomical chain, no through-wall injury")
  wall.queue_free();await frames(2)
 permitted=false;await frames(2)
 check(not actor.active and not actor.contact_open and actor.collision_layer==0 and not actor.begin_review_attack(owner,lease),"real fixture lease revocation closes contact, releases native body collision and prevents stale attack")
 check(root.get_node("Game").wallet_save()==before_wallet and not actor.snapshot().awarded and not actor.campaign_authorized,"no actual game wallet/receipt/device or campaign grant from independent review")
 await finish()

func valid_lease(p:Node,token:RefCounted)->bool:return permitted and p==owner and token==lease
func make_pet(who:String,number:int,at:Vector3):
 var p=load("res://scripts/pet.gd").new();p.setup(who,"p%d_"%number);p.controlled=true;scope.add_child(p)
 var row=Seat.new();row.slot=number;row.pet=p;scope.players.append(row)
 var g=site.ground_y(at.x,at.z);p.global_position=Vector3(at.x,g+.12,at.z);p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO};return p
func frames(n:int):
 for i in n:await physics_frame
func until_age(t:float):
 for i in 240:
  if not actor.active or actor.motion=="" or actor.age>=t:return
  await physics_frame
func complete_attack():
 for i in 240:
  if not actor.active or actor.motion=="":return
  await physics_frame
func walk(p,at:Vector3)->bool:
 var best=INF;var stalled=0
 for i in 480:
  var d=(at-p.global_position).slide(Vector3.UP)
  if d.length()<.075 and p.is_on_floor():p.forced={"move":Vector3.ZERO};return true
  p.forced={"move":d.normalized()*clampf(d.length()*.7,.08,.68)}
  if d.length()<best-.009:best=d.length();stalled=0
  else:stalled+=1
  if stalled>120:break
  await physics_frame
 print("FENGXI REAL PET APPROACH STALL ",p.who," ",p.global_position," -> ",at)
 p.forced={"move":Vector3.ZERO};return false
func threat_for(p,shallow:bool)->Dictionary:
 # Test-only native source pose sampling chooses an actual physically
 # clear owner footprint near actual native weighted tusk surface.
 # No scripted damage or player relocation; mapped walk is separate.
 actor._pose(actor.roles.attack.clip,1.02)
 var surface=actor.native_tusk_surfaces();var found={}
 var cand:Array=[]
 for name in surface:
  for point:Vector3 in surface[name]:
   if point.z<actor.global_position.z+.40:continue
   var floor=actor._floor_xz(point+Vector3(0,0,p.col.shape.size.z*.5))
   if floor.is_empty():continue
   var at=Vector3(point.x,floor.position.y,point.z+p.col.shape.size.z*.5+(.025 if shallow else -.12))
   var body=PhysicsShapeQueryParameters3D.new();body.shape=p.col.shape;body.collision_mask=p.collision_mask;body.exclude=[p.get_rid(),site.native_ground.get_rid()]
   body.transform=Transform3D(p.col.global_transform.basis,at+p.col.position+Vector3.UP*.035)
   if not space.intersect_shape(body,1).is_empty():continue
   var half_y=p.col.shape.size.y*.5;var cy=at.y+p.col.position.y
   if absf(point.y-cy)>half_y-.06:continue
   cand.append({"at":at,"surface":point,"tusk":name,"distance":at.distance_to(p.global_position)})
 if not cand.is_empty():
  cand.sort_custom(func(a,b):return a.distance<b.distance);found=cand[0]
 actor._pose(actor.READY,0.)
 return found
func finish():
 print("FENGXI ACTUAL CONTACT SUMMARY ",good,"/",good+bad)
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(scope):scope.queue_free()
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(bad>0))
