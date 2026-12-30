extends SceneTree
## Probe exact actual 1.1m Pet collision shape against real static visible
## corner bases at original authored diagonal bridge landings. Optional
## before-source argument is the unmodified source script saved externally.
var count:=0
func _initialize()->void:run.call_deferred()
func frames(n:int)->void:
 for i in n:await physics_frame
func run()->void:
 var room=load("res://dungeons/weaver_maidens_loom.tscn").instantiate()
 var old:=OS.get_environment("WEAVER_PRE_CLEARANCE_SCRIPT")
 if not old.is_empty():room.set_script(load(old))
 room.transform=load("res://scripts/dungeons/dungeon_catalog.gd").approved_site("weaver_maidens_loom").interior_world_transform;root.add_child(room)
 var pet=load("res://scripts/pet.gd").new();pet.setup("larry","p1_");pet.controlled=true;root.add_child(pet);pet.global_position=room.entry_position()+Vector3.UP*.1;pet.forced={"move":Vector3.ZERO};await frames(25)
 var shapes:=[]
 for index:int in [0,3]:
  var a:Vector3=room.START[index];var b:Vector3=room.FINISH[index];var d:Vector3=(b-a).slide(Vector3.UP).normalized()
  for side:int in [0,1]:
   var edge:=a if side==0 else b
   for dist:float in [-.65,-.35,0.,.35,.65]:
    var base:=edge+d*dist;var t:=clampf((base-a).slide(Vector3.UP).dot(d)/(b-a).slide(Vector3.UP).length(),0.,1.);base.y=lerpf(a.y,b.y,t)
    var q:=PhysicsShapeQueryParameters3D.new();q.shape=pet.col.shape;q.transform=pet.col.global_transform;q.transform.origin=room.to_global(base)+Vector3.UP*(pet.col.position.y+.045);q.collision_mask=1;q.exclude=[pet.get_rid()]
    for hit:Dictionary in pet.get_world_3d().direct_space_state.intersect_shape(q,32):
     var ob=hit.collider
     if not str(ob.get_path()).contains("StoneWorkshop_"):continue
     var own=ob.shape_find_owner(int(hit.shape));var sh=ob.shape_owner_get_shape(own,0)
     if sh is BoxShape3D and sh.size.is_equal_approx(Vector3(.75,.30,.75)):
      print("WEAVER LANDING native pedestal overlap bridge=",index," side=",side," offset=",dist," actor_root=",base," actual=",room.to_local(ob.global_position)," size=",sh.size)
      shapes.append(Vector2i(index,side));count+=1
 print("WEAVER LANDING source_before=",not old.is_empty()," native Pet=",pet.col.shape.size," count=",count," edges=",shapes)
 var success:= count>0 if not old.is_empty() else count==0
 room.queue_free();pet.queue_free();await frames(12);quit(0 if success else 1)
