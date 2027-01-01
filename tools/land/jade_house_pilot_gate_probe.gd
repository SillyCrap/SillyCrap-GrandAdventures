extends SceneTree
func _initialize():run.call_deferred()
func run():
 var fine=load("res://scripts/visual/how_fine.gd")
 fine.lite=false;load("res://scripts/mats.gd").set_handheld_materials(false)
 var land=load("res://scripts/world/jade_land.gd")
 var lower=load("res://scripts/world/lower_slopes.gd")
 land.old=func(x:float,z:float)->float:return lower.ground_y(x,z)
 var plan=land.land()
 var town=load("res://scripts/world/jade_town.gd")
 var pack=load("user://jade_houses_native_pilot.res")
 if pack==null:quit(2);return
 var scenes:Dictionary=pack.get_meta("qa_houses",{})
 print("GATE metadata ",pack.get_meta("qa_wall_profile",{})," actual ",load("res://scripts/world/native_bound_owner_review.gd").profile()," height ",pack.get_meta("qa_wall_height")==load("res://scripts/buildings/assembly_bake.gd")._digest([plan.g.w,plan.g.d,plan.g.from,plan.g.step,plan.g.h]))
 for h in town.HOUSES:
  if not scenes.has(h[0]):continue
  var b:Node3D=scenes[h[0]].instantiate()
  var placement:Dictionary=town.house_order(h,land.ground_y)
  var o:Dictionary=placement.order
  var roll:Dictionary=town.MAKER.roll(o)
  var p:Dictionary=b.get_meta("order",{})
  print("GATE ",h[0]," name=",b.name==h[0]," pos=",b.position.is_equal_approx(Vector3(placement.at.x,placement.y,placement.at.y))," yaw=",b.rotation.y," expected=",placement.turn," match=",p==roll)
  if p!=roll:
   for k in p:
    if p[k]!=roll.get(k):print("GATE FIELD ",k," stored=",p[k]," roll=",roll.get(k))
  b.free()
  var container:=Node3D.new();var made:Dictionary={}
  town._house(container,land.ground_y,{},made,h,scenes[h[0]])
  if not made[h[0]].get_meta("qa_native_house_scene",false):printerr("GATE ACTUAL ENTRY FAIL ",h[0]);container.free();quit(1);return
  print("GATE ACTUAL ENTRY PASS ",h[0]);container.free()
 quit(0)
