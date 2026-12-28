extends Node3D
const DIRECTOR=preload("res://scripts/dungeons/dungeon_enemy_encounter.gd")
const HALL=preload("res://dungeons/weaver_maidens_loom.tscn")
var passed:=0
var failed:=0
var room:Node3D
var d:Node3D
class ProbePet extends CharacterBody3D:
 var controlled=true
 var puppet=false
 var frozen=false
 var fainted=false
 var death_active=false
 var menu_input_blocked=false
 var shoved_t:=0.
 var gusts:=0
 var deaths:=0
 var injury:=3
 var checkpoint:=Vector3(12,5,7)
 var death_region:=""
 var hit_from:=Vector3.ZERO
 var push_distance:=0.
 var last_at:=Vector3.ZERO
 var moving:=true
 func _ready():
  var s=BoxShape3D.new();s.size=Vector3(.90,1.543586,.90)
  var c=CollisionShape3D.new();c.shape=s;c.position.y=s.size.y*.5;add_child(c)
  collision_layer=2;collision_mask=1|8;floor_snap_length=.6
 func can_return_to_checkpoint()->bool:return not death_active
 func set_injury_health(h:int,_source:StringName):injury=h
 func clear_injury_health(_source:StringName):pass
 # Exact finite Pet.gusted physical movement equations, scoped protocol
 # actor only. Real Pet rig/economy/checkpoint code not loaded.
 func gusted(dir:Vector3,fast:float):
  if death_active or frozen or fainted or puppet:return
  dir=(dir*Vector3(1,0,1)).normalized()
  if fast>5.4:push_error("Unbounded shove")
  elif is_on_floor():
   shoved_t=.15+.08*fast;velocity=dir*fast*1.4+Vector3.UP*minf(.5*fast,2.4)
  else:velocity+=dir*fast
  gusts+=1;hit_from=dir;last_at=global_position
 func die(_impact:Vector3,_hard:bool,region:String)->bool:
  if death_active:return false
  deaths+=1;death_region=region;death_active=true
  return true
 func _physics_process(dt):
  if not moving or death_active:return
  if not is_on_floor():velocity.y-=30.*dt
  else:velocity.y=minf(0.,velocity.y)
  if shoved_t>0.:shoved_t=maxf(0.,shoved_t-dt)
  else:velocity.x=0.;velocity.z=0.
  move_and_slide()
  if gusts>0:push_distance=maxf(push_distance,Vector2(global_position.x-last_at.x,global_position.z-last_at.z).length())
func check(v:bool,label:String):
 if v:passed+=1;print("PASS ",label)
 else:failed+=1;printerr("FAIL ",label)
func frame(n:int):
 for i in n:await get_tree().physics_frame
func _ready():
 room=HALL.instantiate();add_child(room)
 await frame(4)
 d=DIRECTOR.new();add_child(d)
 var p=ProbePet.new();add_child(p);p.global_position=room.entry_position()+Vector3.UP*.08
 var areas=DIRECTOR.reviewed_arenas("weaver_maidens_loom")
 check(d.begin_visit("weaver-edge","weaver_maidens_loom",true,room,{1:p},areas),"actual Weaver host visit")
 await frame(140)
 check(d.actors.is_empty(),"no enemies at entrance")
 # Place test probe on independently supported first workshop, far enough
 # from guardian spawn. No movement API or collision changes by adapter.
 p.global_position=room.to_global(Vector3(-15,0.08,5.0));await frame(30)
 check(d.actors.has(0),"real guardian spawns on Jade Workshop's stable floor")
 if not d.actors.has(0):finish();return
 var e=d.actors[0]
 # Player chooses to stand near the real exposed edge; the actual native
 # enemy pursues, winds up and strikes, gust velocity + gravity solve fall.
 p.global_position=room.to_global(Vector3(-15,.08,11.0));p.velocity=Vector3.ZERO
 await frame(3)
 var start=p.global_position
 var telegraph=false
 for i in 850:
  await get_tree().physics_frame
  if is_instance_valid(e) and (e.windup_until>0. or e._roll_live() or e.anim.assigned_animation=="attack"):telegraph=true
  if p.death_active:break
 check(telegraph,"real native enemy committed visible attack")
 check(p.gusts>0,"native strike reached actual edge player and applied bounded gust")
 check(p.global_position.z>12.0 and p.global_position.y<-2.5,"existing unguarded workshop lip physically crossed under shove and gravity")
 check(p.deaths==1 and p.death_region=="dungeon_weaver_maidens_loom","combat fall calls ordinary outside-kettle die callback")
 check(p.checkpoint==Vector3(12,5,7),"test outside checkpoint identity unchanged")
 if failed>0:print("diagnostic at ",p.global_position," start ",start," enemy ",e.global_position," gusts ",p.gusts," clock ",e.clock," status ",d.status())
 finish()
func finish():
 print("DUNGEON_WEAVER_REAL_EDGE_NATIVE ",passed,"/",passed+failed)
 get_tree().quit(0 if failed==0 else 1)
