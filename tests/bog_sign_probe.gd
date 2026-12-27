extends SceneTree
var level
var space:PhysicsDirectSpaceState3D
func _initialize():run.call_deferred()
func surface(p:Vector3,up:=.7,down:=2.0)->Dictionary:
 var h=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*up,p-Vector3.UP*down,1))
 return h
func clear(p:Vector3,sz:=Vector3(.75,1.35,.75))->bool:
 var shape:=BoxShape3D.new();shape.size=sz
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*(sz.y*.5+.065));q.collision_mask=1
 return space.intersect_shape(q,4).is_empty()
func sample(label:String,p:Vector3):
 var h:=surface(p)
 if h.is_empty(): print("SITE ",label," MISS ",p);return
 var v:Vector3=h.position
 print("SITE ",label," ",v," normal=",h.normal.y," clear=",clear(v)," support ",h.collider.get_parent().name,"/",h.collider.name)
func inspect(name_:String,node:Node3D):
 print("BUILDING ",name_," ",node.global_transform," sockets=",node.get_meta("sockets",{}))
 var sockets:Dictionary=node.get_meta("sockets",{})
 for k in ["counter","seller","buyer","door"]:
  if not sockets.has(k):continue
  var source:Vector3=node.to_global(sockets[k])
  print("SOCKET ",k," ",source)
  for f in [-1.4,-.75,0.,.75,1.4,2.2,3.0]:
   for s in [0.,.85,-.85]:
    sample("%s:%s:%.2f:%.2f"%[name_,k,f,s],source+node.global_basis.z*f+node.global_basis.x*s)
func run():
 seed(42)
 level=load("res://scripts/level.gd").new();root.add_child(level)
 var now=Time.get_ticks_msec()
 level._build_base_paths();print("base ",Time.get_ticks_msec()-now)
 level._build_terrain({});print("terrain ",Time.get_ticks_msec()-now)
 level._build_lantern({});print("town ",Time.get_ticks_msec()-now)
 level._build_river()
 level._build_farm({})
 level._build_lower_approaches({})
 level._build_valley({})
 print("regions ",Time.get_ticks_msec()-now)
 for node in level.find_children("*","Node",true,false):node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 for q in [["TeaStall",level.valley.bog.made.TeaStall],["HoneyPotExchange",level.valley.bog.made.HoneyPotExchange]]:
  var node:Node3D=q[1]
  var sockets:Dictionary=node.get_meta("sockets",{})
  print("SITE ",q[0]," transform=",node.global_transform," sockets=",sockets)
  var buyer=node.to_global(sockets["customer"])
  for f in [-.5,0.,.5,1.,1.5]:
   for s in [-2.8,-2.2,-1.6,-1.2,1.2,1.6,2.2,2.8]:
    var p=buyer+node.global_basis.z*f+node.global_basis.x*s
    var h=surface(p)
    if h.is_empty():continue
    var v:Vector3=h.position
    if h.normal.y<.85 or not clear(v,Vector3(.78,1.0,.24)):continue
    var blocked=false
    for x in [-.34,.34]:
     var near=surface(v+node.global_basis.x*x)
     if near.is_empty() or abs(near.position.y-v.y)>.12:blocked=true
    if not blocked:print("SAFE ",q[0]," ",v," yaw ",node.rotation_degrees.y," local side/forward ",s," ",f," support ",h.collider.get_parent().name," n=",h.normal.y)
 level.queue_free();await process_frame;quit()
