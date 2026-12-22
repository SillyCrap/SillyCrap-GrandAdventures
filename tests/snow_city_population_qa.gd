extends SceneTree
class Host extends Node:
 var players:Array=[]
 func is_playing()->bool:return true
class Visitor extends Node3D:
 var roster_dormant:=false
class LocalFactory extends Node:
 var main:Node
 func _add(def:Dictionary)->Node:
  var n=load("res://scripts/npc.gd").new().setup(def,null);add_child(n);return n
func _initialize():run.call_deferred()
func run():
 var high=load("res://scripts/high_mountain.gd").new()
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1;high.heights.resize(high.w*high.d)
 for j in range(int((-494.-high.Z0)/high.STEP),int((-294.-high.Z0)/high.STEP)+2):
  for i in range(int((-98.-high.X0)/high.STEP),int((162.-high.X0)/high.STEP)+2):high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
 root.add_child(high)
 var terrain:=StaticBody3D.new();var cs:=CollisionShape3D.new();var hm:=HeightMapShape3D.new();hm.map_width=high.w;hm.map_depth=high.d;hm.map_data=high.heights;cs.shape=hm;cs.scale=Vector3(high.STEP,1,high.STEP);terrain.position=Vector3((high.X0+high.X1)*.5,0,(high.Z0+high.Z1)*.5);terrain.add_child(cs);high.add_child(terrain)
 var city=load("res://scripts/snow_city.gd").new().build(high);high.add_child(city)
 var host:=Host.new();root.add_child(host)
 var p1:=Visitor.new();var p2:=Visitor.new();root.add_child(p1);root.add_child(p2)
 host.players=[{"pet":p1,"leaving":false},{"pet":p2,"leaving":false}]
 var factory:=LocalFactory.new();factory.main=host;root.add_child(factory)
 var local=load("res://scripts/snow_city_locals.gd").new().build(factory,city,high);factory.add_child(local)
 for n in local.residents:
  if n.find_children("*","Skeleton3D",true,false).is_empty():
   printerr("MISSING RIG ",n.char_name);quit(1);return
 if local.awake or local.meditators.size()!=4 or local.residents.size()!=city.shops+49 or not local.residents.all(func(n):return not n.visible and not n.anim.active and n.collision_layer==0):
  printerr("Bad sleeping roster");quit(2);return
 p2.position=Vector3(85.,49.,-335.)
 for i in 60:await physics_frame
 if not local.awake:printerr("P2 did not activate city");quit(3);return
 var starts:Dictionary={};var moved:Dictionary={};var animated:Dictionary={};var bones:Dictionary={}
 for n in local.residents:
  starts[n]=n.global_position
  var rig:Skeleton3D=n.find_children("*","Skeleton3D",true,false)[0]
  bones[n]=[rig,pose(rig)]
 for f in 3600:
  await physics_frame
  for n in local.residents:
   if not local.vendors.has(n) and not local.meditators.has(n) and n.global_position.distance_to(starts[n])>.8:moved[n]=true
   var data:Array=bones[n];var rig:Skeleton3D=data[0]
   if f%9==0:
    var now:=pose(rig)
    if change(data[1],now)>.021:animated[n]=true
    data[1]=now
  if moved.size()>=45 and animated.size()>=local.residents.size():break
 for n in local.meditators:
  if n.state!="sit" or not n.anim.has_animation("sit") or n.global_position.distance_to(starts[n])>.6:
   printerr("Meditation not seated/stationary ",n.char_name," ",n.state," ",n.global_position);quit(7);return
  print("MEDITATION PASS ",n.char_name," actual sit clip, stationary ",n.global_position)
 if moved.size()!=45 or animated.size()!=local.residents.size():
  for n in local.residents:
   if not local.vendors.has(n) and not moved.has(n):print("STUCK ",n.char_name," at ",n.global_position," goal ",n.routine[n.routine_i])
  printerr("Walker movements ",moved.size()," pose changes ",animated.size());quit(4);return
 p1.position=p2.position;p2.position=Vector3.ZERO
 for i in 50:await physics_frame
 if not local.awake:quit(5);return
 p1.position=Vector3.ZERO
 for i in 50:await physics_frame
 if local.awake or not local.residents.all(func(n):return not n.visible and not n.anim.active):quit(6);return
 print("CITY POPULATION PASS ",local.residents.size()," rigs, 45/45 moving walkers, ",animated.size()," visible skeletal pose changes, P2 wake, P1 handoff, sleep")
 quit(0)

func pose(rig:Skeleton3D)->Array:
 var result:Array=[]
 for i in rig.get_bone_count():result.append(rig.get_bone_pose_rotation(i))
 return result
func change(a:Array,b:Array)->float:
 var result:=0.
 for i in a.size():result=maxf(result,a[i].angle_to(b[i]))
 return result
