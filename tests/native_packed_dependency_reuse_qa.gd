extends SceneTree
## Check that authored scene packs use the canonical engine-cached scripts
## and shaders while the mutable pack contents themselves are fresh.
const BODY=preload("res://scripts/buildings/building_body.gd")
const DOOR=preload("res://scripts/buildings/swing_door.gd")
const STIR=preload("res://scripts/buildings/stir.gd")
const SHADER=preload("res://shaders/building.gdshader")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures+=1;print("DEPENDENCY FAIL ",label)
func inspect(scene:PackedScene):
 var node:=scene.instantiate()
 if node==null:check(false,"actual native instance");return
 var before:Array=STIR.materials.duplicate()
 STIR.register_native_scene(node)
 root.add_child(node)
 var first:Array=STIR._packed_materials.keys().duplicate()
 var twin:=scene.instantiate()
 STIR.register_native_scene(twin)
 root.add_child(twin)
 check(first.all(func(m):return STIR.materials.has(m)), "packed materials registered in existing stir")
 if not first.is_empty():
  STIR.poke(Vector3.ZERO,Vector3.RIGHT)
  STIR._me._physics_process(.016)
  check(first.all(func(m):return m.get_shader_parameter("stirred")==true),"real native stir poke updates packed shaders")
 twin.free()
 check(first.all(func(m):return STIR.materials.has(m)),"shared materials survive sibling exit")
 for body in [node]+node.find_children("*","Node",true,false):
  var script:Script=body.get_script()
  if script==null:continue
  if script.resource_path=="res://scripts/buildings/building_body.gd":
   check(script==BODY and body.has_method("trod"),str(body.name)+" canonical native BuildingBody")
   if script==BODY:body.trod(Vector3(90000,90000,90000))
  elif script.resource_path=="res://scripts/buildings/swing_door.gd":
   check(script==DOOR,str(body.name)+" canonical SwingDoor")
 for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null:continue
  for s in mesh.mesh.get_surface_count():
   var mat:=mesh.get_active_material(s)
   if mat is ShaderMaterial and mat.shader!=null and mat.shader.resource_path==SHADER.resource_path:
    check(mat.shader==SHADER,str(mesh.name)+" canonical building shader")
 node.free()
 check(STIR.materials==before and STIR._packed_materials.is_empty(),"packed materials released after final owner")
func run():
 STIR.wake(self)
 await process_frame
 var paths:=["user://jade_wall_native_pilot.scn","user://jade_houses_native_pilot.res","user://bog_native_town_pilot.res"]
 var deep:bool="--deep" in OS.get_cmdline_user_args()
 var cache:=ResourceLoader.CACHE_MODE_IGNORE_DEEP if deep else ResourceLoader.CACHE_MODE_IGNORE
 for path in paths:check(ResourceLoader.load_threaded_request(path,"",false,cache)==OK,path+" native request")
 for path in paths:
  while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:await process_frame
  var r:=ResourceLoader.load_threaded_get(path)
  check(r!=null,path+" native decoded")
  if r is PackedScene:inspect(r)
  elif r!=null:
   var scenes:Dictionary=r.get_meta("qa_houses",r.get_meta("qa_bog_scenes",{}))
   if scenes.is_empty():
    for key in r.get_meta_list():
     var val=r.get_meta(key)
     if val is Dictionary and not val.is_empty() and val.values().all(func(v):return v is PackedScene):scenes=val
   check(not scenes.is_empty(),path+" native packed entries")
   for scene:PackedScene in scenes.values():inspect(scene)
 await process_frame
 print("PACKED DEPENDENCIES ",checks-failures,"/",checks," deep=",deep)
 quit(int(failures>0))
