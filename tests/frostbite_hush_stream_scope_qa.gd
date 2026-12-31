extends "res://tests/boots_pants_labyrinth_scope_qa.gd"
class Host extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 var level=null
 func all_pets()->Array:return pets

func run()->void:
 var w:=Host.new();root.add_child(w)
 var mountain=load("res://scripts/high_mountain.gd").new();w.add_child(mountain)
 mountain.w=131;mountain.d=191;mountain.heights.resize(131*191)
 var values:=PackedFloat32Array()
 var x0:=-156;var z0:=-808;var ww:=31;var dd:=25
 for j in dd:
  for i in ww:
   var x:=x0+i*4;var z:=z0+j*4
   var y:float=mountain.height_at(x,z)
   values.append(y);mountain.heights[(z+1000)/4*131+(x+260)/4]=y
 var body:=StaticBody3D.new();body.name="NativeGround";body.position=Vector3(x0+(ww-1)*2,0,z0+(dd-1)*2)
 var shape:=HeightMapShape3D.new();shape.map_width=ww;shape.map_depth=dd;shape.map_data=values
 var col:=CollisionShape3D.new();col.shape=shape;col.scale=Vector3(4,1,4);body.add_child(col);mountain.add_child(body)
 var towns=load("res://scripts/climb_towns.gd").new();mountain.add_child(towns)
 towns._monastery(towns._pad("monastery"),mountain)
 var hall=towns.houses.filter(func(h):return h.has_node("ShelfHouse/QuietHallCenter"))[0]
 var at:Vector3=hall.to_global(Vector3(-1.85,.03,.38))
 var mend:Vector3=hall.to_global(Vector3(-1.85,.03,-.88))
 var folk=load("res://scripts/folk.gd").new();folk.main=w
 var mlocal=load("res://scripts/mountain_locals.gd")
 var monk=mlocal.Resident.new()
 # Same canonical def/routine as Folk._ready; explicit production stream
 # policy in this scoped host, because it deliberately does not build Main.
 monk.setup({"name":"Brother Hush","role":mlocal.RESIDENT_ROLE,"model":"goat","height":1.01,"at":at,"voice":"ram","speed":.65,"roam":0.,"vary":false,"stream_visual":true},folk)
 monk.lines.assign(["Silence, please. The honey can make as much noise as it wants.","I was meditating on the meaning of life. Turns out it's a honey pot."])
 monk.routine=[[at,"sit",9.,hall.rotation.y],[mend,"work",4.,hall.rotation.y+PI],[at,"sit",6.,hall.rotation.y]]
 monk.collision_layer=0
 w.add_child(monk);folk.all.append(monk);folk.by_name[monk.char_name]=monk
 var id:int=monk.get_instance_id()
 var manager=load("res://scripts/visual_stream.gd").new()
 manager.tick(w,0.,true);await process_frame
 if monk.has_visual() or monk.anim!=null or monk.collision_layer!=0 or monk.routine.size()!=3:
  print("HUSH SCOPE FAIL no-player persistent unmounted contract");quit(13);return
 print("HUSH SCOPE PASS no-player persistent actor, authentic asset ",monk.visual_path())
 var p=load("res://scripts/pet.gd").new()
 p.setup(load("res://scripts/characters.gd").of(1),"p1_")
 p.controlled=true;p.forced={"move":Vector3.ZERO};w.add_child(p)
 var court:=Vector3(-84.,mountain.land_face_y(-84.,-763.),-763.)
 p.position=court+Vector3.UP*.16;w.pets=[p];w.players=[{"pet":p}]
 var deadline:=Time.get_ticks_msec()+18000
 while Time.get_ticks_msec()<deadline and (not monk.has_visual() or not monk.is_on_floor()):
  manager.tick(w,.1,true)
  await physics_frame
 var rig=monk.model.find_children("*","Skeleton3D",true,false) if monk.has_visual() else []
 if not monk.has_visual() or monk.anim==null or not monk.anim.has_animation("idle") or not monk.anim.has_animation("sit") or rig.is_empty() or not monk.is_on_floor() or monk.get_instance_id()!=id or monk.collision_layer!=0:
  print("HUSH SCOPE FAIL actual lease/grounded rig ",monk.has_visual()," ",monk.is_on_floor()," ",monk.global_position);quit(13);return
 print("HUSH SCOPE PASS natural actual native import, animation, grounded, same identity ",rig[0].get_bone_count()," bones ",monk.cur_anim," ",hall.to_local(monk.global_position))
 var stair=hall.get_node("ShelfAccessRamp")
 var toe:Vector3=hall.to_global(stair.get_meta("toe"))
 var top:Vector3=hall.to_global(stair.get_meta("top"))
 var entry:Vector3=hall.to_global(Vector3(0,.015,3.12))
 var inside:Vector3=hall.get_node("ShelfHouse/QuietHallCenter").global_position
 var route:Array=[court,Vector3(toe.x+(toe.x-top.x)*.27,mountain.land_face_y(toe.x+(toe.x-top.x)*.27,toe.z+(toe.z-top.z)*.27),toe.z+(toe.z-top.z)*.27),toe,top,entry,inside,entry,top,toe,court]
 if not await walk(p,w,route,"HUSH SCOPE physical temple"):quit(3);return
 var q:Vector3=hall.to_local(monk.global_position)
 if not monk.is_on_floor() or absf(q.y)>.3 or absf(q.x)>4.1 or absf(q.z)>2.4 or monk.collision_layer!=0:
  print("HUSH SCOPE FAIL room ",q);quit(13);return
 print("HUSH SCOPE PASS authentic animated resident nonblocking throughout actual hall geometry ",q)
 w.queue_free();folk.free();await process_frame;quit()

