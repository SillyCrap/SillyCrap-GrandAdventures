extends SceneTree
const Provider = preload("res://scripts/world/jinx_anchor_asset.gd")
const Drop = preload("res://scripts/world/jinx_weighted_drop.gd")
var error_count:=0
var checks:=0
var hit_count:=0
var cleanup_count:=0
var impact_speed:=0.0
var impact_mass:=0.0
var impact_broke:=true
var impact_energy:=0.0
var collected:Array=[]
var world:Node3D
func check(c:bool,label:String):
 checks+=1
 if not c:error_count+=1
 print(("PASS " if c else "FAIL ")+label)
func _initialize():
 call_deferred("run")
func ray(a:Vector3,b:Vector3) -> Dictionary:
 var q=PhysicsRayQueryParameters3D.create(a*.65,b*.65,2)
 return world.get_world_3d().direct_space_state.intersect_ray(q)
func impact(k:String,speed:float,m:float,e:float,at:Vector3,broken:bool):
 hit_count+=1;impact_speed=speed;impact_mass=m;impact_broke=broken;impact_energy=e
 print("SOURCE IMPACT "+str([k,speed,m,e,at,broken]))
func cleanup(at:Vector3,pieces:Array):
 cleanup_count+=1;collected=pieces
func run():
 world=Node3D.new();root.add_child(world)
 var data=Provider.build()
 check(data.art is Node3D and data.shape is Array and data.shape.size()==21 and data.fragments.is_empty(),"production provider build() returned art, 21 shapes, zero fragments")
 check(data.ring_local.distance_to(Vector3(0,.6136,0))<.0001,"provider authentic ring_local")
 var test=StaticBody3D.new();test.collision_layer=2;test.collision_mask=0
 for item in data.shape:
  var col=CollisionShape3D.new();col.shape=item.shape;col.transform=item.pose;test.add_child(col)
 world.add_child(test)
 await physics_frame;await physics_frame
 check(ray(Vector3(0,.815,-1),Vector3(0,.815,1)).is_empty(),"ray through tow eye bore remains open")
 check(not ray(Vector3(0,.944,-1),Vector3(0,.944,1)).is_empty(),"metal at measured tow attachment")
 check(ray(Vector3(.33,-.05,-1),Vector3(.33,-.05,1)).is_empty(),"ray through arm opening remains open")
 check(not ray(Vector3(0,-.25,-1),Vector3(0,-.25,1)).is_empty(),"real shank collision")
 check(not ray(Vector3(.50,-.29,-1),Vector3(.50,-.29,1)).is_empty(),"real curved arm collision")
 check(not ray(Vector3(.4,.475,.50),Vector3(-.4,.475,.50)).is_empty(),"transverse stock collision")
 test.queue_free();await physics_frame;await physics_frame
 # Real compound solver collision on world mask 1 with native script.
 var ground=StaticBody3D.new();ground.collision_layer=1;ground.collision_mask=0
 var cs=CollisionShape3D.new();cs.shape=BoxShape3D.new();cs.shape.size=Vector3(20,1,20);ground.add_child(cs);ground.position.y=-.5;world.add_child(ground)
 var drop=Drop.new();drop.position=Vector3(0,5,0);world.add_child(drop)
 check(drop.configure("anchor",data.art,data.shape,null,data.fragments),"actual root compound source accepts production build")
 drop.center_of_mass_mode=RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM;drop.center_of_mass=data.center_of_mass
 drop.material_impact.connect(impact);drop.cleanup_ready.connect(cleanup)
 check(drop.mass==160.0 and drop.get_child_count()==22,"physics retains 160 kg and 21 collisions")
 for f in range(420):
  await physics_frame
  if cleanup_count>0:break
 check(hit_count==1 and impact_speed>1.5 and impact_energy>100.0 and impact_mass==160.0,"actual source impact records real speed, energy and mass")
 check(not impact_broke and drop.pieces.is_empty() and is_instance_valid(data.art) and data.art.visible,"anchor remains intact, no fragments")
 check(cleanup_count==1 and collected.size()==1 and collected[0]==drop,"actual source cleanup-ready contains original intact body")
 check(drop.collect(drop),"source accepts exact original body for eventual worker tow")
 await process_frame
 print("RESULT "+str(checks-error_count)+"/"+str(checks)+" errors="+str(error_count))
 quit(error_count)
