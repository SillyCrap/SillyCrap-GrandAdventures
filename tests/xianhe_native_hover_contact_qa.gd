extends SceneTree
## Actual source-native physical detached review. This box floor is a
## disposable laboratory fixture, NOT an authored bridge or playable room.
## Real original Pet bodies, mapped movement, actual weighted hit markers.
const ACTOR="res://scripts/story/xianhe_native_hover_contact_review.gd"
const HEALTH=&"xianhe_native_hover_contact_review"
class Seat extends RefCounted:
 var slot:int
 var pet
 var remote=false
 var leaving=false
class ReviewScope extends Node3D:
 var players:Array=[]
 func player(n:int):
  for row in players:
   if row.slot==n:return row
  return null
var good=0
var bad=0
var scope:ReviewScope
var floor_body:StaticBody3D
var actor:Node3D
var owner
var passive
var lease:RefCounted
var space:PhysicsDirectSpaceState3D
var permitted=true
var baseline={}
func _initialize():
 create_timer(300.).timeout.connect(quit.bind(2));call_deferred("run")
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("XIANHE NATIVE CONTACT ","PASS " if ok else "FAIL ",label)
func run():
 seed(42)
 scope=ReviewScope.new();scope.name="XianheNativeHoverScope";root.add_child(scope)
 floor_body=StaticBody3D.new();floor_body.name="DisposableNativeHoverFloor";floor_body.collision_layer=1;floor_body.collision_mask=0;scope.add_child(floor_body)
 var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(12.,.40,12.);c.shape=box;c.position.y=-.20;floor_body.add_child(c)
 space=scope.get_world_3d().direct_space_state;await frames(6)
 owner=make_pet("stiffles",1,Vector3(2.8,0.,1.4));passive=make_pet("larry",2,Vector3(-2.7,0.,1.5));await frames(20)
 if not is_instance_valid(owner) or not is_instance_valid(passive):check(false,"actual deferred native Pet source did not instantiate");await finish();return
 baseline=root.get_node("Game").wallet_save()
 check(root.get_node_or_null("Main")==null and owner.is_on_floor() and passive.is_on_floor(),"actual separate native laboratory floor and two original controllable Pet bodies; no campaign/source site")
 lease=RefCounted.new();actor=load(ACTOR).new();actor.name="XianheExplicitNativeHoverContactReviewOnly";scope.add_child(actor)
 var made=actor.setup_review(scope,floor_body,owner,1,lease,valid_lease)
 check(made and actor.active and actor._native_hover_clear() and actor.last_hover_gap>=actor.MIN_HOVER_GAP,"actual native original suspended source body and genuine weighted talon physical floor clearance")
 if not made:await finish();return
 print("XIANHE ACTUAL WEIGHTED SOURCE PATCH COUNTS upper ",actor.patches.upper_beak.size()," lower ",actor.patches.lower_beak.size()," left wing ",actor.patches.left_wing.size()," right wing ",actor.patches.right_wing.size()," weighted hover gap ",actor.last_hover_gap," native owner body ",owner.col.shape.size," offset ",owner.col.position)
 check(actor.patches.left_wing.size()>actor.patches.upper_beak.size() and actor.patches.right_wing.size()>actor.patches.lower_beak.size(),"actual original weighted anatomical beak/wing surfaces not generic attack radius")
 check(not actor.begin_attack_review("wing",passive,lease) and not actor.begin_attack_review("beak",owner,RefCounted.new()) and not actor.begin_attack_review("radial",owner,lease),"foreign native owner, wrong lease and un-authored broad role denied")
 var foreign=threat_for(passive,"wing",0.)
 check(not foreign.is_empty(),"actual future left-wing weighted source touches clear grounded Larry native body shape")
 if foreign.is_empty():await finish();return
 check(await walk(passive,foreign.at),"actual unrelated Larry physically approaches true weighted left-wing lane")
 check(actor.begin_attack_review("wing",owner,lease),"actual owner starts authored left-wing telegraph while passive occupies actual source sweep")
 await until_age(.48)
 check(actor.actual_strikes==0 and not actor.contact_open and actor._cues[0].visible,"actual visible weighted left-wing telegraph before contact marker, no arbitrary damage")
 await complete_attack()
 check(actor.actual_ignored_nonowner_hits>0 and actor.actual_strikes==0 and owner.get_injury_health(HEALTH)==3 and passive.get_injury_health(HEALTH)==3,"actual real unrelated Pet overlaps native wing sweep but no owner or passive injury")
 check(actor.actual_markers==["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"actual original wing native contact marker order and recovery")
 check(await walk(passive,Vector3(-2.7,0.,1.5)),"actual unrelated Pet physically clears source wing lane")
 var right=threat_for(owner,"wing",0.,"right_wing")
 check(not right.is_empty() and await walk(owner,right.at),"actual owner reaches real counterbalance right-wing source geometry")
 if right.is_empty():await finish();return
 check(actor.begin_attack_review("wing",owner,lease),"actual separate left-wing sweep with owner on visual counterbalance side")
 await complete_attack()
 check(actor.actual_strikes==0 and owner.get_injury_health(HEALTH)==3,"actual right counterbalance wing is not a fabricated second attack shape")
 var left=threat_for(owner,"wing",0.)
 check(not left.is_empty() and await walk(owner,left.at),"actual grounded owner physically reaches real left-wing native contact pocket")
 if left.is_empty():await finish();return
 print("XIANHE ACTUAL WING THREAT ",left," actual owner ",owner.global_position)
 check(actor.begin_attack_review("wing",owner,lease),"actual fresh true authored left wing attack")
 await complete_attack()
 print("XIANHE ACTUAL GROUNDED WING CONTACT source ",actor.last_contact," patch ",actor.last_patch," owner airborne ",actor.last_owner_airborne," floor gap ",actor.last_owner_floor_gap," native hits ",actor.native_query_hits)
 check(actor.actual_strikes==1 and actor.last_attacked_role=="wing" and actor.last_patch=="left_wing" and not actor.last_owner_airborne and actor.player_health==2 and owner.get_injury_health(HEALTH)==2 and passive.get_injury_health(HEALTH)==3,"actual weighted authored left wing physically injures only grounded owner once")
 if actor.actual_strikes!=1:await finish();return
 await frames(30)
 var air=threat_for(owner,"beak",.82)
 check(not air.is_empty(),"actual future original weighted forward beak reaches a native airborne Stiffles body position")
 if air.is_empty():await finish();return
 check(await walk(owner,air.at),"actual owner physically walks to native ground below original high beak threat")
 check(actor.begin_attack_review("beak",owner,lease),"actual authentic high beak attack on current low grounded owner")
 await complete_attack()
 check(actor.actual_strikes==1 and owner.get_injury_health(HEALTH)==2,"grounded owner naturally passes below actual high beak source sweep")
 check(actor.actual_markers==["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"actual separate native beak marker order")
 check(await walk(owner,air.at),"actual owner reapproaches native vertically clear beak launch site")
 check(actor.begin_attack_review("beak",owner,lease),"actual fresh source anti-air beak attack")
 await until_age(.60)
 print("XIANHE REAL LAUNCH BEFORE INPUT ",owner.global_position," velocity ",owner.velocity," grounded ",owner.is_on_floor()," clear candidate ",air)
 owner.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 var max_gap=0.;var actual_air=false
 for tick in 35:
  if actor.motion=="" or actor.age>=.82:break
  await physics_frame
  max_gap=maxf(max_gap,owner.global_position.y);actual_air=actual_air or not owner.is_on_floor()
 print("XIANHE ACTUAL AIRBORNE WITNESS current ",owner.global_position," actual mapped jump airborne ",actual_air," native max floor gap ",max_gap," chosen source ",air," strikes ",actor.actual_strikes," native last patch ",actor.last_patch)
 if not actual_air:
  for i in owner.get_slide_collision_count():print("XIANHE ACTUAL VERTICAL BLOCK ",owner.get_slide_collision(i).get_collider().get_path()," ",owner.get_slide_collision(i).get_normal())
 check(actual_air and max_gap>.35,"actual mapped source-owner jump truly airborne within authored source contact window")
 owner.forced={"move":Vector3.ZERO,"hold":false}
 await complete_attack()
 print("XIANHE ACTUAL BEAK CONTACT source ",actor.last_contact," patch ",actor.last_patch," owner airborne ",actor.last_owner_airborne," floor gap ",actor.last_owner_floor_gap," native hits ",actor.native_query_hits)
 check(actor.actual_strikes==2 and actor.last_attacked_role=="beak" and actor.last_patch in ["upper_beak","lower_beak"] and actor.last_owner_airborne and actor.last_owner_floor_gap>.18 and actor.player_health==1 and owner.get_injury_health(HEALTH)==1 and passive.get_injury_health(HEALTH)==3,"actual mapped jumping owner meets genuine high weighted beak once, no passive injury")
 if actor.actual_strikes!=2:await finish();return
 for i in 160:
  if owner.is_on_floor():break
  await physics_frame
 await frames(15)
 var shallow=threat_for(owner,"wing",0.,"left_wing",true)
 check(not shallow.is_empty() and await walk(owner,shallow.at),"actual native owner reaches measured shallow left wing contact pocket for real obstruction")
 if shallow.is_empty():await finish();return
 var inner=owner.col.global_position.x-owner.col.shape.size.x*.5
 var wall=StaticBody3D.new();wall.name="DisposableNativeWingLOSObstruction";wall.collision_layer=8;wall.collision_mask=0;scope.add_child(wall)
 var wallc=CollisionShape3D.new();var wallbox=BoxShape3D.new();wallbox.size=Vector3(.016,1.9,1.8);wallc.shape=wallbox;wall.add_child(wallc);wall.global_position=Vector3(inner-.018,.95,owner.global_position.z)
 await frames(3)
 var rejected=actor.actual_los_rejections;var before=actor.actual_strikes
 check(actor.begin_attack_review("wing",owner,lease),"actual blocked original weighted left-wing source attack starts")
 await complete_attack()
 print("XIANHE ACTUAL PHYSICAL LOS ",actor.actual_los_rejections-rejected," strikes delta ",actor.actual_strikes-before," witness ",actor.last_obstruction," native wall ",wall.get_path())
 check(actor.actual_los_rejections>rejected and actor.actual_strikes==before and actor.last_obstruction.get("collider","")==str(wall.get_path()) and owner.get_injury_health(HEALTH)==1,"actual thin native wall intersects genuine wing anatomy chain, absolutely no through-wall injury")
 wall.queue_free();await frames(3)
 permitted=false;await frames(2)
 check(not actor.active and not actor.contact_open and actor.collision_layer==0 and not actor.begin_attack_review("wing",owner,lease) and owner.get_injury_health(HEALTH)==3 and passive.get_injury_health(HEALTH)==3,"actual detached owner lease revocation closes contact, body and transient source health")
 check(root.get_node("Game").wallet_save()==baseline and root.get_node_or_null("Main")==null,"no actual live wallet, capture, location, ordinary checkpoint or campaign change")
 await finish()
func valid_lease(p:Node,token:RefCounted)->bool:return permitted and p==owner and token==lease
func make_pet(who:String,slot:int,at:Vector3):
 var source=load("res://scripts/pet.gd") as Script
 if source==null or not source.can_instantiate():return null
 var p=source.new()
 if not p.has_method("setup"):p.free();return null
 p.setup(who,"p%d_"%slot);p.controlled=true;scope.add_child(p)
 var seat=Seat.new();seat.slot=slot;seat.pet=p;scope.players.append(seat)
 p.global_position=at+Vector3.UP*.12;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO};return p
func frames(n:int)->void:
 for i in n:await physics_frame
func until_age(t:float)->void:
 for i in 240:
  if not actor.active or actor.motion=="" or actor.age>=t:return
  await physics_frame
func complete_attack()->void:
 for i in 240:
  if not actor.active or actor.motion=="":return
  await physics_frame
func walk(p,at:Vector3)->bool:
 var best=INF;var stalled=0
 for i in 480:
  var d=(at-p.global_position).slide(Vector3.UP)
  if d.length()<.036 and p.is_on_floor():p.forced={"move":Vector3.ZERO};return true
  p.forced={"move":d.normalized()*clampf(d.length()*.72,.09,.68)}
  if d.length()<best-.009:best=d.length();stalled=0
  else:stalled+=1
  if stalled>120:break
  await physics_frame
 print("XIANHE REAL PET APPROACH STALL ",p.who," ",p.global_position," -> ",at)
 p.forced={"move":Vector3.ZERO};return false
func threat_for(p,role:String,raise:float,side:="",shallow:=false)->Dictionary:
 # Test source pose query merely locates a physically clear *approach*;
 # all actor contact and injury still require subsequent real native Pet
 # movement and actual source marker playback. No direct health change.
 var keys=actor._role_patches(role) if side.is_empty() else [side]
 var times=[.70,.75,.82] if role=="beak" else [.77,.84,.91,1.0]
 var options:Array=[]
 for t in times:
  actor._pose(actor.roles[role].clip,t)
  for key in keys:
   for point in actor.native_surface(key):
    var d=(point-actor.global_position).slide(Vector3.UP)
    if d.length()<.35:continue
    var direction=d.normalized()
    if shallow:
     if point.x<.55:continue
     direction=Vector3.RIGHT
    var h=p.col.shape.size*.5
    var distance=(h.x+.015) if shallow else minf(h.x,h.z)*.43
    var at=Vector3(point.x,0.,point.z)+direction*distance
    var f=actor._native_floor(at)
    if f.is_empty():continue
    at.y=f.position.y
    var basis=p.col.global_transform.basis
    var posed=Transform3D(basis,at+p.col.position+Vector3.UP*(raise+.022))
    var relative=posed.affine_inverse()*point
    if absf(relative.x)>h.x+.031 or absf(relative.y)>h.y-.045 or absf(relative.z)>h.z+.031:continue
    var body=PhysicsShapeQueryParameters3D.new();body.shape=p.col.shape;body.collision_mask=p.collision_mask;body.exclude=[p.get_rid(),floor_body.get_rid()];body.transform=posed
    if not space.intersect_shape(body,1).is_empty():continue
    body.transform=Transform3D(basis,at+p.col.position+Vector3.UP*.035)
    if not space.intersect_shape(body,1).is_empty():continue
    # The first native jumping witness physically clipped the original
    # suspended torso between ground and sampled contact height. Require
    # an actual clear vertical approach for the full current body, with
    # conservative horizontal margin for the genuine mapped controller.
    if raise>.1:
     var roomy=BoxShape3D.new();roomy.size=p.col.shape.size+Vector3(.13,.02,.13);body.shape=roomy
     var clear_vertical=true
     for lift:float in [.04,.17,.32,.48,.64,.82,1.00,1.18,1.36,1.54]:
      body.transform=Transform3D(basis,at+p.col.position+Vector3.UP*lift)
      if not space.intersect_shape(body,1).is_empty():clear_vertical=false;break
     if not clear_vertical:continue
    options.append({"at":at,"surface":point,"patch":key,"sample_time":t,"distance":at.distance_to(p.global_position)})
 actor._pose(actor.READY,0.)
 if options.is_empty():return {}
 options.sort_custom(func(a,b):return a.distance<b.distance)
 return options[0]
func finish()->void:
 print("XIANHE NATIVE CONTACT SUMMARY ",good,"/",good+bad)
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(scope):scope.queue_free()
 owner=null;passive=null;actor=null;scope=null;floor_body=null;space=null;lease=null
 _finish_exit.call_deferred(int(bad>0))
func _finish_exit(status:int)->void:
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 20:await process_frame
 quit(status)
