extends SceneTree
## Actual isolated Dragon King's Vault collision/seat/receipt regression.
## Uses a capsule adapter to test the real scene; no campaign traversal or rewards.
const VAULT=preload("res://dungeons/dragon_kings_vault.tscn")
class Hero extends CharacterBody3D:
 var drive:=Vector3.ZERO
 var request_jump:=false
 var last_interact_t:=0.
 func _physics_process(delta:float)->void:
  velocity.x=drive.x*4.0;velocity.z=drive.z*4.0
  if request_jump and is_on_floor():velocity.y=5.8
  elif not is_on_floor():velocity.y-=9.8*delta
  else:velocity.y=-.07
  request_jump=false
  move_and_slide()
var vault:Node3D
var hero:Hero
var count_receipts:=0
var entered:=false
var fall_count:=0
func _initialize()->void:
 _build.call_deferred()
func _build()->void:
 vault=VAULT.instantiate();root.add_child(vault);vault.dungeon_finished.connect(func(_seat:int,_receipt:String):count_receipts+=1)
 hero=Hero.new();root.add_child(hero);hero.collision_layer=8;hero.collision_mask=1
 var col:=CollisionShape3D.new();var cs:=CapsuleShape3D.new();cs.radius=.30;cs.height=1.25;col.shape=cs;hero.add_child(col);col.position.y=.63
 spawn_surface()
 physics_frame.connect(_recover)
 run_qa.call_deferred()
func _recover()->void:
 if not entered:return
 var p:Variant=vault.fall_recovery_position(1,hero)
 if p is Vector3:
  hero.position=p+Vector3.UP*.04;hero.velocity=Vector3.ZERO;fall_count+=1
func spawn_surface()->void:
 hero.position=Vector3(0,.02,-.9);hero.velocity=Vector3.ZERO;entered=false
func enter()->bool:
 if entered or not vault.begin(1):return false
 entered=true;hero.position=vault.entry_position()+Vector3.UP*.025;hero.velocity=Vector3.ZERO
 return true
func action()->String:
 hero.last_interact_t+=1.
 if not entered and hero.position.distance_to(vault.exit_position())<1.7:
  return "entered" if enter() else ""
 if entered and hero.position.distance_to(vault.exit_position())<1.5:
  if vault.end(1):spawn_surface();return "early_exit"
 if entered:return vault.interact(1,hero)
 return ""
func _frames(n:int)->void:
 for i in n:await physics_frame
func _walk(to:Vector3,limit:=1100)->bool:
 for i in limit:
  var p:=to-hero.position;p.y=0.
  if p.length()<.12:
   hero.drive=Vector3.ZERO;await _frames(3);return hero.is_on_floor()
  hero.drive=p.normalized();await physics_frame

 hero.drive=Vector3.ZERO;print("WALK FAIL at ",hero.position," target ",to," on floor ",hero.is_on_floor()," fall count ",fall_count);return false
var checks:=0
var fails:=0
func _check(ok:bool,key:String)->void:
 checks+=1
 if not ok:fails+=1
 print("PASS " if ok else "FAIL ",key)
func run_qa()->void:
 await _frames(6)
 _check(hero.is_on_floor(),"entry dry floor")
 _check(action()=="entered","fresh explicit portal action")
 await _frames(5)
 _check(not vault.begin(2),"second seat denied")
 _check(vault.interact(2,hero)=="","foreign seat denied")
 _check(action()=="","far interaction does not activate sluice")
 # Unopened route physically leads into water and recovery, not a scripted success.
 hero.drive=Vector3(0,0,1)
 var prior:=fall_count
 await _frames(175)
 hero.drive=Vector3.ZERO
 _check(fall_count>prior and hero.position.z<6.95,"closed submerged route cannot be walked; actual fall recovery")
 _check(await _walk(Vector3(4.2,0,3.4)),"walk continuously to intake")
 _check(action()=="vault_intake_open","deliberate physical sluice I")
 _check(vault.interact(1,hero)=="","same B timestamp cannot consume twice")
 _check(not vault.spillway and not vault.complete,"no artificial second completion")
 await _frames(265)
 for z in [7.2,8.,10.,12.,13.2]:
  var hit=vault.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,3,z),Vector3(0,-4,z),1))
  _check(not hit.is_empty() and absf(hit.position.y)<.025 and hit.collider==vault.float_deck,"native raft collision at z="+str(z))
 _check(absf(vault.water_height+.32)<.02 and absf(vault.float_deck.position.y)<.025,"water and collision raft rise into alignment")
 _check(await _walk(Vector3(0,0,4.8)),"walk back to central embarkation")
 _check(await _walk(Vector3(0,0,15.1)),"continuous grounded walk across risen bamboo/stone raft to island")
 var bridge_ray=vault.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1.,22.16),Vector3(0,-2.,22.16),1))
 _check(bridge_ray.is_empty(),"raised bridge has actual empty walk corridor")
 _check(await _walk(Vector3(-3.65,0,15.2)),"walk island to sluice II")
 _check(action()=="vault_spillway_released","release hydraulic bridge")
 _check(not vault.complete and count_receipts==0,"no reward from switches")
 await _frames(310)
 _check(absf(vault.bridge.position.y)<.025,"physical bridge lowers into alignment")
 var bridge_hit=vault.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,1.,22.16),Vector3(0,-2.,22.16),1))
 _check(not bridge_hit.is_empty() and bridge_hit.collider==vault.bridge and absf(bridge_hit.position.y)<.025,"actual lowered bridge floor ray")
 _check(await _walk(Vector3(0,0,17.5)),"reach lowered crossing")
 _check(await _walk(Vector3(0,0,31.8)),"continuous actual walk across second bridge and arch")
 _check(await _walk(Vector3(0,0,32.9)),"approach physical pearl")
 _check(action()==vault.RECEIPT and count_receipts==1 and not vault.pearl.visible,"one explicit preview receipt")
 _check(action()=="" and count_receipts==1,"repeat pickup denied")
 _check(await _walk(Vector3(0,0,-.8)),"walk both bridges back to entry")
 _check(action()=="early_exit" and vault.owner_seat==0,"explicit early/finished exit resets visit")
 await _frames(6)
 _check(action()=="entered" and not vault.intake and not vault.spillway and not vault.complete,"reentry resets physical puzzle")
 _check(vault.end(2)==false,"foreign exit denied")
 print("DRAGON_NATIVE ",checks-fails,"/",checks)
 quit(1 if fails else 0)
