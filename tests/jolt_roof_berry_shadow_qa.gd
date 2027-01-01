extends SceneTree
## Native engine synchronization on three actual gameplay call sites.
class Host extends Node3D:
 var level=null
 var players:Array=[]
var checks:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
 checks+=1
 bad+=int(not ok)
 print("JOLT CONTACT ","PASS " if ok else "FAIL ",msg)
func run():
 var threaded:=bool(ProjectSettings.get_setting("physics/3d/run_on_separate_thread",false))
 var world:=Host.new();world.name="Main";root.add_child(world);current_scene=world
 var floor_:=StaticBody3D.new();floor_.position.y=2.;var collision:=CollisionShape3D.new();collision.shape=WorldBoundaryShape3D.new();floor_.add_child(collision);world.add_child(floor_)
 for i in 3:await physics_frame
 # Real imported dolphin, actual shadow geometry, actual native floor ray.
 var sky=load("res://scripts/sky_dolphins.gd").new().build();world.add_child(sky);sky.set_process(false)
 var row:Dictionary=sky.whales[0];sky._mount_whale(row)
 check(is_instance_valid(row.body) and is_instance_valid(row.anim),"original dolphin rig and flight animation mounted")
 await process_frame
 row.node.position=Vector3(0,110,60);row.node.show()
 for i in 3:await physics_frame
 await process_frame
 sky._step(.016)
 check(row.shadow.visible and absf(row.shadow.global_position.y-2.08)<.03,"original oval shadow rests on actual floor")
 check(not threaded or row.has("shadow_ground") and absf(row.shadow_ground-2.)<.03,"synchronized native ray recorded verified floor")
 # Actual PowerUp tumble calls from idle; no early pickup or incorrect height.
 var berry=load("res://scripts/props/power_up.gd").new().build(Vector3(20,4,0),null);world.add_child(berry);berry.set_process(false)
 berry.blow_in();berry.falling=.99
 await process_frame
 berry._tumble(.1)
 check(not threaded or berry._settle_pending and berry.falling>=1.,"idle completion remains uncollectable before physics floor transaction")
 for i in 3:await physics_frame
 await process_frame
 check(berry.falling<0. and absf(berry.global_position.y-2.)<.03 and not berry._settle_pending,"original landing reached native floor and released berry")
 # Actual roof-snow action from idle, including its native delayed timer.
 var house=load("res://scripts/buildings/building_body.gd").new();house.position=Vector3(40,4,0);house.state=PackedFloat32Array([0.]);world.add_child(house)
 var q={"id":0,"kind":"snow","row":0,"deep":.4,"at":Vector3.ZERO,"size":Vector2(2,2),"down":Vector3(0,-.5,1),"eave":Vector3.ZERO}
 house._slab(q)
 check(house.slides==1,"actual roof slab fired")
 for i in 150:
  if not get_nodes_in_group("fallen_snow").is_empty():break
  await physics_frame
 var heaps:=get_nodes_in_group("fallen_snow")
 check(heaps.size()==1 and absf(heaps[0].global_position.y-2.)<.03 and absf(heaps[0].much()-.72)<.1,"actual timer deposited original snow on native floor")
 print("JOLT ROOF BERRY SHADOW ",checks-bad,"/",checks," separate=",threaded)
 world.queue_free();await process_frame;quit(int(bad>0))
