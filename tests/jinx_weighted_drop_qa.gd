extends SceneTree
const DROP=preload("res://scripts/world/jinx_weighted_drop.gd")
var good:=0
var bad:=0
var hits: Dictionary={}
var contacts: Dictionary={}
var cleaning: Dictionary={}
func ck(ok:bool,label:String)->void:
 if ok:good+=1
 else:bad+=1
 print("JINX PHYSICS ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")

## Simple review collision shapes, NOT substitutes for final piano/anchor art.
func mesh_box(size:Vector3)->BoxMesh:
 var mesh:=BoxMesh.new();mesh.size=size
 return mesh
func shape_box(size:Vector3)->BoxShape3D:
 var shape:=BoxShape3D.new();shape.size=size
 return shape
func art_box(size:Vector3)->Node3D:
 var n:=MeshInstance3D.new();n.mesh=mesh_box(size)
 return n
func floor_body(parent:Node3D,at:Vector3,size:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new()
 b.collision_layer=1
 var sh:=CollisionShape3D.new();sh.shape=shape_box(size);b.add_child(sh)
 parent.add_child(b);b.position=at
 return b
func specs()->Array:
 var arr: Array=[]
 for x in [-.25,.25]:
  for z in [-.25,.25]:
   var size:=Vector3(.49,.5,.49)
   arr.append({"mesh":mesh_box(size),"shape":shape_box(size),"pose":Transform3D(Basis.IDENTITY,Vector3(x,0,z)),"fraction":.25})
 return arr

func make(parent:Node3D,key:String,kind:String,at:Vector3,target:Node3D,frags:Array)->RigidBody3D:
 var d:=DROP.new()
 if not d.configure(kind,art_box(Vector3(1.,.5,1.)),shape_box(Vector3(1.,.5,1.)),target,frags):
  d.free();return null
 hits[key]=[];contacts[key]=[];cleaning[key]=[]
 d.material_impact.connect(func(k,s,m,e,p,b):hits[key].append({"kind":k,"speed":s,"mass":m,"energy":e,"at":p,"broke":b}))
 d.actual_target_contact.connect(func(t,s,m):contacts[key].append([t,s,m]))
 d.cleanup_ready.connect(func(p,parts):cleaning[key].append({"at":p,"parts":parts}))
 parent.add_child(d);d.position=at
 return d

func run():
 var world:=Node3D.new();root.add_child(world)
 floor_body(world,Vector3(50,-.3,60),Vector3(100,.6,100))
 var target:=floor_body(world,Vector3(30,.75,40),Vector3(1,1.5,1))
 var other:=floor_body(world,Vector3(40,.75,40),Vector3(1,1.5,1))
 var invalid:=DROP.new()
 var a:=art_box(Vector3.ONE)
 ck(not invalid.configure("piano",a,shape_box(Vector3.ONE),target,[]),"breakable production config rejects missing fragment geometry")
 a.free();invalid.free()
 invalid=DROP.new();a=art_box(Vector3.ONE)
 ck(not invalid.configure("anchor",a,shape_box(Vector3.ONE),target,specs()),"metal anchor refuses ceramic-style fracture setup")
 a.free();invalid.free()
 var wood:=make(world,"piano","piano",Vector3(30,7,40),target,specs())
 var metal:=make(world,"anchor","anchor",Vector3(40,7,40),target,[])
 var clay:=make(world,"pot","pot",Vector3(50,7,40),target,specs())
 var soft:=make(world,"soft","piano",Vector3(60,.42,40),target,specs())
 ck(wood!=null and metal!=null and clay!=null and soft!=null,"three material profiles and real rigid bodies built")
 if wood==null or metal==null or clay==null or soft==null:quit(1);return
 ck(wood.mass==120.0 and metal.mass==160.0 and clay.mass==6.0 and metal.mass>wood.mass,"actual native mass differentiation")
 ck(wood.continuous_cd and metal.continuous_cd and wood.contact_monitor,"real continuous collision enabled")
 for i in 450:
  await physics_frame
  if hits.piano.size()>0 and hits.anchor.size()>0 and hits.pot.size()>0 and hits.soft.size()>0 and cleaning.piano.size()>0 and cleaning.anchor.size()>0 and cleaning.pot.size()>0 and cleaning.soft.size()>0:break
 ck(hits.piano.size()==1 and hits.anchor.size()==1 and hits.pot.size()==1 and hits.soft.size()==1,"actual physical contact events, no repeated impact")
 if hits.piano.is_empty() or hits.anchor.is_empty() or hits.pot.is_empty() or hits.soft.is_empty():print("missing contacts ",hits);quit(1);return
 ck(hits.piano[0].speed>5.0 and hits.anchor[0].speed>5.0 and hits.piano[0].energy>1000.0,"gravity-driven falling speed and measured incoming kinetic energy")
 print("IMPACTS ",hits, " pieces ", wood.pieces.size(),"/",metal.pieces.size(),"/",clay.pieces.size(),"/",soft.pieces.size())
 ck(hits.piano[0].broke and hits.pot[0].broke and not hits.anchor[0].broke and not hits.soft[0].broke,"material-specific break only after sufficiently energetic impacts")
 ck(contacts.piano.size()==1 and contacts.piano[0][0]==target and contacts.anchor.is_empty() and contacts.pot.is_empty(),"only actual intended collider triggers personal hit, not another actor or ground")
 ck(absf(hits.piano[0].at.x-30)<1.0 and absf(hits.piano[0].at.z-40)<1.0 and absf(hits.piano[0].at.y-1.5)<.6,"physical impact point is true global contact, not shifted by actor origin")
 ck(wood.pieces.size()==4 and clay.pieces.size()==4 and metal.pieces.is_empty() and metal.visible,"real native debris for wood and clay; metal remains intact")
 var total:=0.0
 for part in wood.pieces:total+=part.mass
 ck(is_equal_approx(total,wood.mass),"fracture preserves real mass budget")
 ck(cleaning.piano.size()==1 and cleaning.pot.size()==1 and cleaning.anchor.size()==1 and cleaning.soft.size()==1,"settle/timeout hands one cleanup batch per actual drop")
 ck(not wood.collect(other) and not wood.collect(metal),"cleanup rejects unrelated body or another drop")
 var wood_ref:WeakRef=weakref(wood);var metal_ref:WeakRef=weakref(metal)
 var owned:Array=wood.pieces.duplicate()
 for part in owned:ck(wood.collect(part),"rat cleanup interface collects one owned debris piece")
 ck(metal.collect(metal),"intact heavy object explicitly collectible")
 await process_frame;await process_frame
 ck(wood_ref.get_ref()==null and metal_ref.get_ref()==null and is_instance_valid(other),"owned cleanup leaves unrelated world objects untouched")
 world.queue_free();await process_frame
 print("JINX PHYSICS QA ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
