extends "res://tests/xianhe_native_hover_contact_qa.gd"
const FOX="res://scripts/story/huli_native_phantom_contact_review.gd"
const FOX_HEALTH=&"huli_native_phantom_contact_review"
func run():
 seed(42)
 scope=ReviewScope.new();scope.name="HuliNativePhantomScope";root.add_child(scope)
 floor_body=StaticBody3D.new();floor_body.name="DisposableNativeFoxFloor";floor_body.collision_layer=1;floor_body.collision_mask=0;scope.add_child(floor_body)
 var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(12.,.40,12.);c.shape=box;c.position.y=-.20;floor_body.add_child(c)
 space=scope.get_world_3d().direct_space_state;await frames(6)
 owner=make_pet("stiffles",1,Vector3(2.8,0.,1.4));passive=make_pet("larry",2,Vector3(-2.7,0.,1.5));await frames(24)
 if not is_instance_valid(owner) or not is_instance_valid(passive):check(false,"native real Pet load failed");await finish();return
 baseline=root.get_node("Game").wallet_save()
 check(owner.is_on_floor() and passive.is_on_floor() and root.get_node_or_null("Main")==null,"actual separate original native controlled owner and passive rig, no campaign")
 lease=RefCounted.new();var source=load(FOX) as Script
 if source==null or not source.can_instantiate():check(false,"actual native fox source compile");await finish();return
 actor=source.new();actor.name="HuliExplicitNativePhantomContactReviewOnly";scope.add_child(actor)
 var made:bool=actor.setup_review(scope,floor_body,owner,1,lease,valid_lease)
 check(made and actor.active and actor._native_hover_clear(),"actual original nonplanar weighted source stationary hover clearance")
 if not made:print("HULI SOURCE SETUP FAIL CLOSED ",actor.setup_failure," native hover gap ",actor.last_hover_gap," sole gaps ",actor.last_foot_gaps);await finish();return
 print("HULI ACTUAL SOURCE PHYSICAL PATCHES jaw ",actor.patches.bite_jaw.size()," right ",actor.patches.right_plume.size()," other ",actor.patches.other_plume.size()," paw gaps ",actor.last_foot_gaps," whole representative hover gap ",actor.last_hover_gap)
 check(not actor.begin_attack_review("sweep",passive,lease) and not actor.begin_attack_review("bite",owner,RefCounted.new()) and not actor.begin_attack_review("radial",owner,lease),"actual unrelated/foreign lease and fabricated broad role denied")
 var foreign=threat(passive,"bite",0.)
 check(not foreign.is_empty() and await walk(passive,foreign.at),"actual unrelated native Larry approaches genuine source weighted jaw lane")
 if foreign.is_empty():await finish();return
 check(actor.begin_attack_review("bite",owner,lease),"authentic source fox lunge warning starts")
 await until_age(.40)
 check(actor.actual_strikes==0 and not actor.contact_open and actor._cues[0].visible,"actual source warning telegraph, no early injury")
 await complete_attack()
 check(actor.active and actor.actual_ignored_nonowner_hits>0 and actor.actual_strikes==0 and owner.get_injury_health(FOX_HEALTH)==3 and passive.get_injury_health(FOX_HEALTH)==3,"actual passive native body overlaps true source jaw but no owner/passive injury")
 check(actor.actual_markers==["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"actual original native bite marker order")
 check(await walk(passive,Vector3(-2.7,0.,1.5)),"actual passive leaves real source strike lane")
 var bite_ground=threat(owner,"bite",0.)
 check(bite_ground.is_empty(),"actual standard grounded Stiffles does not reach high hovering source jaw")
 var bite=threat(owner,"bite",.52)
 check(not bite.is_empty() and await walk(owner,bite.at),"actual owner physically approaches verified mapped jump jaw lane")
 if bite.is_empty():await finish();return
 print("HULI ACTUAL WEIGHTED JAW THREAT ",bite)
 check(actor.begin_attack_review("bite",owner,lease),"actual fresh authored source jaw strike; normal grounded hero remains below")
 await complete_attack()
 check(actor.actual_strikes==0 and owner.get_injury_health(FOX_HEALTH)==3,"actual native grounded dodge below high source jaw")
 check(actor.begin_attack_review("bite",owner,lease),"actual fresh authored source jaw strike for mapped jump contact")
 await jump_during(.47,.85)
 await complete_attack()
 print("HULI ACTUAL PHYSICAL JAW ",actor.last_contact," owner floor ",actor.last_owner_floor_gap," patch ",actor.last_patch)
 check(actor.active and actor.actual_strikes==1 and actor.last_patch=="bite_jaw" and actor.last_attacked_role=="bite" and actor.last_owner_airborne and actor.last_owner_floor_gap>.18 and owner.get_injury_health(FOX_HEALTH)==2 and passive.get_injury_health(FOX_HEALTH)==3,"actual native weighted jaw injures only genuine mapped jumping owner once")
 if actor.actual_strikes!=1:await finish();return
 for i in 140:
  if owner.is_on_floor():break
  await physics_frame
 await frames(40)
 var counter=threat(owner,"sweep",0.,"other_plume");var counter_air=false
 if counter.is_empty():counter=threat(owner,"sweep",.52,"other_plume");counter_air=true
 if not counter.is_empty() and await walk(owner,counter.at):
  check(actor.begin_attack_review("sweep",owner,lease),"actual distinct counterbalance source lane sweep starts")
  if counter_air:await jump_during(.75,1.15)
  await complete_attack()
  check(actor.actual_strikes==1 and owner.get_injury_health(FOX_HEALTH)==2,"actual unrelated visible counterbalancing plume cannot invent a contact")
 else:check(false,"actual native body could not reach independent counterbalance witness")
 for i in 140:
  if owner.is_on_floor():break
  await physics_frame
 await frames(10)
 var sweep=threat(owner,"sweep",0.)
 var airborne=false
 if sweep.is_empty():sweep=threat(owner,"sweep",.74);airborne=true
 check(not sweep.is_empty(),"actual original weighted right plume physically has a clear native body target")
 if sweep.is_empty():await finish();return
 print("HULI ACTUAL SOURCE RIGHT PLUME THREAT ",sweep," airborne selected ",airborne)
 check(await walk(owner,sweep.at),"actual owner mapped walk to measured source plume threat")
 check(actor.begin_attack_review("sweep",owner,lease),"actual genuine original asymmetric plume sweep begins")
 if airborne:await jump_during(.76,1.15)
 await complete_attack()
 print("HULI ACTUAL PHYSICAL RIGHT PLUME ",actor.last_contact," patch ",actor.last_patch," airborne ",actor.last_owner_airborne," gap ",actor.last_owner_floor_gap)
 check(actor.active and actor.actual_strikes==2 and actor.last_patch=="right_plume" and actor.last_attacked_role=="sweep" and actor.last_owner_airborne==airborne and owner.get_injury_health(FOX_HEALTH)==1 and passive.get_injury_health(FOX_HEALTH)==3,"actual authored weighted right plume contact, genuine owner-only second injury")
 if actor.actual_strikes!=2:await finish();return
 check(actor.actual_markers==["telegraph","commit","contact_on","contact_peak","contact_off","recover"],"actual distinct native plume marker order")
 for i in 140:
  if owner.is_on_floor():break
  await physics_frame
 await frames(20)
 check(await walk(owner,bite.at),"actual owner reapproaches actual same native jaw lane")
 actor._pose(actor.roles.bite.clip,.70)
 var a:Vector3=actor.sk.to_global(actor.sk.get_bone_global_pose(actor.sk.find_bone("neck")).origin)
 var b:Vector3=actor.sk.to_global(actor.sk.get_bone_global_pose(actor.sk.find_bone("head")).origin)
 var center=(a+b)*.5
 actor._pose(actor.READY,0.)
 var wall=StaticBody3D.new();wall.name="DisposableNativeFoxNeckLOSBlocker";wall.collision_layer=8;wall.collision_mask=0;scope.add_child(wall)
 var wallc=CollisionShape3D.new();var wallbox=BoxShape3D.new();wallbox.size=Vector3(.34,.025,.34);wallc.shape=wallbox;wall.add_child(wallc);wall.global_position=center
 await frames(3)
 var rejected:int=actor.actual_los_rejections
 check(actor.begin_attack_review("bite",owner,lease),"actual source bite with genuine physical neck obstruction")
 await jump_during(.47,.85)
 await complete_attack()
 print("HULI ACTUAL PHYSICAL JAW LOS rejections ",actor.actual_los_rejections-rejected," strikes ",actor.actual_strikes," witness ",actor.last_obstruction)
 check(actor.actual_los_rejections>rejected and actor.actual_strikes==2 and actor.last_obstruction.get("collider","")==str(wall.get_path()),"actual narrow native physical neck blocker prevents injury")
 wall.queue_free();await frames(3)
 permitted=false;await frames(2)
 check(not actor.active and not actor.contact_open and actor.collision_layer==0 and owner.get_injury_health(FOX_HEALTH)==3 and passive.get_injury_health(FOX_HEALTH)==3,"actual revoked native owner closes source body/transient injury")
 check(root.get_node("Game").wallet_save()==baseline and root.get_node_or_null("Main")==null,"actual live wallet/quest/checkpoint/capture unchanged")
 await finish()

func jump_during(trigger:float,cutoff:float)->void:
 await until_age(trigger);owner.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
 for i in 40:
  if actor.motion=="" or actor.age>=cutoff:break
  await physics_frame
 owner.forced={"move":Vector3.ZERO,"hold":false}

func threat(p,role:String,raise:float,patch_override:String="")->Dictionary:
 # Search the actual narrow weighted source footprint for a body-clear
 # approach. The contact adapter is unchanged; this locator never injures.
 var keys=actor._role_patches(role) if patch_override.is_empty() else [patch_override]
 var times=[.54,.62,.70,.78,.84] if role=="bite" else [.57,.70,.82,.94,1.04,1.15]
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
   print("HULI ACTUAL NATIVE SOURCE SURFACE ",role," ",key," t ",t," bounds ",lo,"..",hi," actual body center ",actor._torso.global_position)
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
 print("HULI ACTUAL THREAT SEARCH ",role," radius ",raise," body ",p.col.shape.size," center ",p.col.position," candidate counts ",counts)
 if choices.is_empty():return {}
 choices.sort_custom(func(a,b):return a.distance<b.distance)
 for result in choices:
  var f=actor._native_floor(result.at)
  if not f.is_empty():result.at.y=f.position.y;return result
 return {}

func finish():
 print("HULI ACTUAL PHANTOM CONTACT SUMMARY ",good,"/",good+bad)
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(scope):scope.queue_free()
 owner=null;passive=null;actor=null;scope=null;floor_body=null;space=null;lease=null
 _finish_exit.call_deferred(int(bad>0))
