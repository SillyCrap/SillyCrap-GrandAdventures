extends SceneTree
## Actual original cave, exact native compact gate, actual Pet boxes and
## production session .065m physical clearance query, before/after a
## genuine source-textured flat stone footing candidate. No fake lift.
const POLICY=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
var stage:Node3D
var cave:Node3D
var gate_root:Node3D
var gate:Marker3D
var pad:Marker3D
var good:=0
var bad:=0
const OPENING:=Vector2(1.50,2.25)
const ORIGIN:=Vector3(-9.5,6.7990942,-50.)
const OLD_PAD:=Vector3(-7.15,7.1121912,-50.)
const RAISE:=.155
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 good+=int(ok);bad+=int(not ok);print("CAULDRON NATIVE PAD ","PASS " if ok else "FAIL ",label)
func frames(n:int)->void:
 for i in n:await physics_frame
func fit(p,at:Vector3)->Dictionary:
 var space:=stage.get_world_3d().direct_space_state
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=p.col.shape;q.collision_mask=POLICY.BODY_MASK;q.exclude=[p.get_rid()]
 q.transform=p.col.global_transform;q.transform.origin+=at+Vector3.UP*.065-p.global_position
 var hits:=space.intersect_shape(q,8);var out:Array=[]
 for h in hits:out.append({"source":str(h.collider.get_path()),"shape":h.shape})
 return {"fit":hits.is_empty(),"contacts":out,"box":p.col.shape.size,"offset":p.col.position}
func walk(p,points:Array,tol:=.11)->bool:
 for dst:Vector3 in points:
  var reached:=false
  for f in 450:
   await physics_frame
   var d:Vector3=(dst-p.global_position).slide(Vector3.UP)
   if d.length()<tol and p.is_on_floor():reached=true;break
   p.forced={"move":d.normalized()*clampf(d.length()*.65,.22,.60)}
  if not reached:print("CAULDRON PAD native walk BLOCK ",p.char_name," target=",dst," actual=",p.global_position);p.forced={"move":Vector3.ZERO};return false
 p.forced={"move":Vector3.ZERO};await frames(4);return true
func native_heroes()->Array:
 var out:Array=[]
 for who in ["stiffles","larry"]:
  var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet);pet.global_position=Vector3(0,50,0);pet.set_physics_process(false);out.append(pet)
 await frames(4);return out
func original_center(z:float)->Vector3:
 var diff:=INF;var center:=Vector3.ZERO
 for q:Vector4 in cave.points:
  if absf(q.z-z)<diff:diff=absf(q.z-z);center=Vector3(q.x,q.y,q.z)
 return center
func run()->void:
 stage=Node3D.new();root.add_child(stage)
 cave=load("res://scripts/golden_survey_room.gd").new().build();stage.add_child(cave)
 gate_root=Node3D.new();stage.add_child(gate_root);gate_root.transform=Transform3D(Basis(Vector3.UP,PI/2.),ORIGIN)
 var art=(load("res://assets/models/dungeons/hidden_paifang/compact_paifang.gltf") as PackedScene).instantiate();gate_root.add_child(art);art.scale=Vector3.ONE*.75
 for mesh:MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh!=null:mesh.create_trimesh_collision()
 gate=Marker3D.new();gate_root.add_child(gate);gate.position=Vector3(0,.38250494,0)
 pad=Marker3D.new();gate_root.add_child(pad);pad.global_position=OLD_PAD
 await frames(4)
 var people:Array=await native_heroes();var p1=people[0];var p2=people[1]
 var old_data:=POLICY.inspect_landing(pad);check(not old_data.is_empty() and POLICY.face_clear(gate,old_data,OPENING),"old native general envelope resolves genuine source planar slope")
 var old1:=fit(p1,old_data.floor);var old2:=fit(p2,old_data.floor);print("CAULDRON NATIVE exact original .065 body fit Stiffles=",old1," Larry=",old2)
 check(old1.fit and not old2.fit,"original genuine 14.22-percent planar slope intersects exact larger native Larry body at actual transport height")
 # Existing production footing helper, real stone texture and physical box
 # floor. Top is raised on actual source slope, not a body/marker-only offset.
 var top:=OLD_PAD+Vector3.UP*RAISE;pad.global_position=top
 var owner=load("res://scripts/dungeons/dungeon_surface_owner.gd").new();owner._stone_step(gate_root,pad.position,Vector3(1.80,.43,1.60));owner.free()
 await frames(4)
 var landing:=POLICY.inspect_landing(pad);check(not landing.is_empty() and POLICY.face_clear(gate,landing,OPENING),"new genuine flat native footing has unchanged nine-ray and front clearance")
 if landing.is_empty():quit(3);return
 print("CAULDRON NATIVE actual footing new landing ",landing," source original height ",old_data.floor)
 var new1:=fit(p1,landing.floor);var new2:=fit(p2,landing.floor);print("CAULDRON NATIVE flat stone .065 body fits Stiffles=",new1," Larry=",new2)
 check(new1.fit and new2.fit,"actual unchanged native .065 transport body query fits both real Pet boxes on physical flat footing")
 var c:=original_center(-50.);var past:=original_center(-54.);var before:=original_center(-46.)
 for pet in people:
  pet.global_position=before+Vector3.UP*.1;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO};pet.set_physics_process(true);await frames(20)
  var ok:bool=pet.is_on_floor() and await walk(pet,[c,pad.global_position,gate.to_global(Vector3(0,0,1.25))],.12)
  check(ok and POLICY.in_front(gate,pet,OPENING),"actual "+pet.char_name+" real central path/flat footing/compact gate aperture")
  ok=await walk(pet,[pad.global_position,c,past,c,before],.14)
  check(ok,"actual "+pet.char_name+" physical native return and ordinary through-lane both directions")
  pet.set_physics_process(false);pet.global_position=Vector3(0,50,0)
  await frames(3)
 print("CAULDRON NATIVE PAD SUMMARY ",good,"/",good+bad)
 for pet in people:pet.queue_free()
 stage.queue_free();await frames(12);quit(int(bad>0))
