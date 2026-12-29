extends "res://tests/xianhe_native_hover_contact_qa.gd"
const RAM="res://scripts/story/yang_native_grounded_contact_review.gd"
const RAM_HEALTH=&"yang_native_grounded_contact_review"
func run():
 seed(42)
 scope=ReviewScope.new();scope.name="YangNativeGroundedScope";root.add_child(scope)
 floor_body=StaticBody3D.new();floor_body.name="DisposableNativeRamFloor";floor_body.collision_layer=1;floor_body.collision_mask=0;scope.add_child(floor_body)
 var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(12.,.40,12.);c.shape=box;c.position.y=-.20;floor_body.add_child(c)
 space=scope.get_world_3d().direct_space_state;await frames(6)
 owner=make_pet("stiffles",1,Vector3(2.8,0.,1.4));passive=make_pet("larry",2,Vector3(-2.7,0.,1.5));await frames(24)
 if not is_instance_valid(owner) or not is_instance_valid(passive):check(false,"native real Pet load failed");await finish();return
 baseline=root.get_node("Game").wallet_save()
 check(owner.is_on_floor() and passive.is_on_floor() and root.get_node_or_null("Main")==null,"actual separate original native controlled owner and passive rig, no campaign")
 lease=RefCounted.new();var source=load(RAM) as Script
 if source==null or not source.can_instantiate():check(false,"actual native ram source compile");await finish();return
 actor=source.new();actor.name="YangExplicitNativeGroundedContactReviewOnly";scope.add_child(actor)
 var made:bool=actor.setup_review(scope,floor_body,owner,1,lease,valid_lease)
 check(made and actor.active and actor._native_support(false),"actual original grounded four supported native source hoof patches")
 if not made:await finish();return
 print("YANG ACTUAL SOURCE PHYSICAL PATCHES hoof ",actor.patches.stomp_hoof.size()," horns ",actor.patches.horn_left.size(),"/",actor.patches.horn_right.size()," original hoof gaps ",actor.last_foot_gaps)
 check(not actor.begin_attack_review("horn",passive,lease) and not actor.begin_attack_review("stomp",owner,RefCounted.new()) and not actor.begin_attack_review("radial",owner,lease),"actual unrelated/foreign lease and fabricated broad role denied")
 var foreign=threat(passive,"stomp",0.)
 check(not foreign.is_empty() and await walk(passive,foreign.at),"actual unrelated native Larry approaches genuine source weighted stomp lane")
 if foreign.is_empty():await finish();return
 check(actor.begin_attack_review("stomp",owner,lease),"authentic source ram warning stomp begins")
 await until_age(.50)
 check(actor.actual_strikes==0 and not actor.contact_open and actor._cues[0].visible,"actual source warning telegraph, no early injury")
 await complete_attack()
 check(actor.active and actor.actual_ignored_nonowner_hits>0 and actor.actual_strikes==0 and owner.get_injury_health(RAM_HEALTH)==3 and passive.get_injury_health(RAM_HEALTH)==3,"actual passive native body overlaps true source hoof but no owner/passive injury")
 check(actor.actual_markers==["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"actual original native stomp marker order")
 check(await walk(passive,Vector3(-2.7,0.,1.5)),"actual passive leaves real source strike lane")
 var stomp=threat(owner,"stomp",0.)
 check(not stomp.is_empty() and await walk(owner,stomp.at),"actual owner grounded physically approaches authored source hoof contact")
 if stomp.is_empty():await finish();return
 print("YANG ACTUAL WEIGHTED FOOT THREAT ",stomp)
 check(actor.begin_attack_review("stomp",owner,lease),"actual fresh authored source hoof strike")
 await complete_attack()
 print("YANG ACTUAL PHYSICAL STOMP ",actor.last_contact," owner floor ",actor.last_owner_floor_gap," patch ",actor.last_patch)
 check(actor.active and actor.actual_strikes==1 and actor.last_patch=="stomp_hoof" and actor.last_attacked_role=="stomp" and not actor.last_owner_airborne and owner.get_injury_health(RAM_HEALTH)==2 and passive.get_injury_health(RAM_HEALTH)==3,"actual native weighted stomp injures only grounded owner once")
 if actor.actual_strikes!=1:await finish();return
 await frames(40)
 var horn=threat(owner,"horn",0.)
 var airborne=false
 if horn.is_empty():
  horn=threat(owner,"horn",.74);airborne=true
 check(not horn.is_empty(),"actual original weighted horn physically has a clear native body target")
 if horn.is_empty():await finish();return
 print("YANG ACTUAL SOURCE HORN THREAT ",horn," airborne selected ",airborne)
 check(await walk(owner,horn.at),"actual owner mapped walk to measured source horn threat")
 check(actor.begin_attack_review("horn",owner,lease),"actual genuine original horn sweep begins")
 if airborne:
  await until_age(.72);owner.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
  for i in 28:
   if actor.motion=="" or actor.age>=1.06:break
   await physics_frame
  owner.forced={"move":Vector3.ZERO,"hold":false}
 await complete_attack()
 print("YANG ACTUAL PHYSICAL HORN ",actor.last_contact," patch ",actor.last_patch," airborne ",actor.last_owner_airborne," gap ",actor.last_owner_floor_gap)
 check(actor.active and actor.actual_strikes==2 and actor.last_patch in ["horn_left","horn_right"] and actor.last_attacked_role=="horn" and actor.last_owner_airborne==airborne and owner.get_injury_health(RAM_HEALTH)==1 and passive.get_injury_health(RAM_HEALTH)==3,"actual original weighted horn contact, genuine owner-only second injury")
 if actor.actual_strikes!=2:await finish();return
 check(actor.actual_markers==["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"actual distinct native horn marker order")
 for i in 140:
  if owner.is_on_floor():break
  await physics_frame
 await frames(20)
 check(await walk(owner,stomp.at),"actual owner reapproaches actual same native hoof lane")
 # Place a thin wall in the actual source forelimb chain at its current
 # peak pose; not in the player's own physical movement corridor.
 actor._pose(actor.roles.stomp.clip,.94)
 var a:Vector3=actor.sk.to_global(actor.sk.get_bone_global_pose(actor.sk.find_bone("fore_near_upper")).origin)
 var b:Vector3=actor.sk.to_global(actor.sk.get_bone_global_pose(actor.sk.find_bone("fore_near_lower")).origin)
 var center=(a+b)*.5
 actor._pose(actor.READY,0.)
 var wall=StaticBody3D.new();wall.name="DisposableNativeRamForelimbLOSBlocker";wall.collision_layer=8;wall.collision_mask=0;scope.add_child(wall)
 var wallc=CollisionShape3D.new();var wallbox=BoxShape3D.new();wallbox.size=Vector3(1.2,.025,1.2);wallc.shape=wallbox;wall.add_child(wallc);wall.global_position=center
 await frames(3)
 var rejected:int=actor.actual_los_rejections
 check(actor.begin_attack_review("stomp",owner,lease),"actual source hoof attack with genuine physical forelimb obstruction")
 await complete_attack()
 print("YANG ACTUAL PHYSICAL FORELIMB LOS rejections ",actor.actual_los_rejections-rejected," strikes ",actor.actual_strikes," witness ",actor.last_obstruction)
 check(actor.actual_los_rejections>rejected and actor.actual_strikes==2 and actor.last_obstruction.get("collider","")==str(wall.get_path()),"actual narrow native physical source forelimb blocker prevents injury")
 wall.queue_free();await frames(3)
 permitted=false;await frames(2)
 check(not actor.active and not actor.contact_open and actor.collision_layer==0 and owner.get_injury_health(RAM_HEALTH)==3 and passive.get_injury_health(RAM_HEALTH)==3,"actual revoked native owner closes source body/transient injury")
 check(root.get_node("Game").wallet_save()==baseline and root.get_node_or_null("Main")==null,"actual live wallet/quest/checkpoint/capture unchanged")
 await finish()

func threat(p,role:String,raise:float)->Dictionary:
 # Search the actual narrow weighted source footprint for a body-clear
 # approach. The contact adapter is unchanged; this locator never injures.
 var keys=actor._role_patches(role)
 var times=[.84,.90,.94,1.02] if role=="stomp" else [.70,.76,.86,.94,1.02]
 var choices:Array=[];var counts={"surface":0,"near":0,"target_fit":0,"ground_fit":0,"vertical_fit":0}
 var excluded:Array[RID]=[p.get_rid(),floor_body.get_rid()]
 var h=p.col.shape.size*.5;var basis=p.col.global_transform.basis
 var q=PhysicsShapeQueryParameters3D.new();q.shape=p.col.shape;q.collision_mask=p.collision_mask;q.exclude=excluded
 for t in times:
  actor._pose(actor.roles[role].clip,t)
  for key in keys:
   var samples:PackedVector3Array=actor.native_surface(key)
   var lo=Vector3.INF;var hi=-Vector3.INF
   for point in samples:
    lo=lo.min(point);hi=hi.max(point)
   print("YANG ACTUAL NATIVE SOURCE SURFACE ",role," ",key," t ",t," bounds ",lo,"..",hi," actual body center ",actor._torso.global_position)
   for point in samples:
    counts.surface+=1
    for i in 16:
     var angle=TAU*i/16.;var direction=Vector3(cos(angle),0.,sin(angle))
     for distance in [.02,minf(h.x,h.z)*.38,minf(h.x,h.z)*.80,maxf(h.x,h.z),maxf(h.x,h.z)+.025]:
      var at=Vector3(point.x,0.,point.z)+direction*distance
      # Source floor is actual native disposable slab, confirm chosen point only.
      var posed=Transform3D(basis,at+p.col.position+Vector3.UP*(raise+.022))
      var p0=posed.affine_inverse()*point
      var outside=Vector3(maxf(absf(p0.x)-h.x,0.),maxf(absf(p0.y)-h.y,0.),maxf(absf(p0.z)-h.z,0.))
      if outside.length()>.052:continue
      counts.near+=1
      q.shape=p.col.shape;q.transform=posed
      if not space.intersect_shape(q,1).is_empty():continue
      counts.target_fit+=1
      q.transform=Transform3D(basis,at+p.col.position+Vector3.UP*.035)
      if not space.intersect_shape(q,1).is_empty():continue
      counts.ground_fit+=1
      if raise>.1:
       var roomy=BoxShape3D.new();roomy.size=p.col.shape.size+Vector3(.10,.02,.10);q.shape=roomy
       var clear=true
       for y in [.04,.18,.34,.52,.74,1.0,1.25]:
        q.transform=Transform3D(basis,at+p.col.position+Vector3.UP*float(y))
        if not space.intersect_shape(q,1).is_empty():clear=false;break
       if not clear:continue
      counts.vertical_fit+=1
      choices.append({"at":at,"surface":point,"patch":key,"time":t,"distance":at.distance_to(p.global_position)})
 actor._pose(actor.READY,0.)
 print("YANG ACTUAL THREAT SEARCH ",role," radius ",raise," body ",p.col.shape.size," center ",p.col.position," candidate counts ",counts)
 if choices.is_empty():return {}
 choices.sort_custom(func(a,b):return a.distance<b.distance)
 for result in choices:
  var f=actor._native_floor(result.at)
  if not f.is_empty():result.at.y=f.position.y;return result
 return {}

func finish():
 print("YANG ACTUAL GROUNDED CONTACT SUMMARY ",good,"/",good+bad)
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(scope):scope.queue_free()
 owner=null;passive=null;actor=null;scope=null;floor_body=null;space=null;lease=null
 _finish_exit.call_deferred(int(bad>0))
