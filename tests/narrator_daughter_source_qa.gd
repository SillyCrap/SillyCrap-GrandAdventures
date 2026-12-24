extends SceneTree
var failures:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var packed:=load("res://assets/models/characters/narrator_daughter/narrator_daughter.gltf") as PackedScene
 check(packed!=null,"actual narrator daughter static source PackedScene")
 if packed==null:quit(1);return
 var obj:=packed.instantiate();root.add_child(obj)
 var meshes:=obj.find_children("*","MeshInstance3D",true,false)
 check(meshes.size()==1,"single authentic sculpt mesh")
 check(obj.find_children("*","Skeleton3D",true,false).is_empty(),"no invented joints or rig")
 var faces:=0;var bb:=AABB();var first:=true
 var left:=Vector3.ZERO;var right:=Vector3.ZERO;var lc:=0;var rc:=0
 for mesh in meshes:
  var mi:=mesh as MeshInstance3D
  var box:=mi.global_transform*mi.get_aabb();bb=box if first else bb.merge(box);first=false
  for i in mi.mesh.get_surface_count():
   var a:=mi.mesh.surface_get_arrays(i);faces+=a[Mesh.ARRAY_INDEX].size()/3
   check(a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size(),"complete source-derived UVs")
   var mat:=mi.mesh.surface_get_material(i) as StandardMaterial3D
   check(mat!=null and mat.albedo_texture!=null,"original baked texture material")
   print("TEXTURE ",mat.albedo_texture.get_width()," x ",mat.albedo_texture.get_height())
   for raw in a[Mesh.ARRAY_VERTEX]:
    var p:Vector3=mi.global_transform*raw
    if p.x<-.70:left+=p;lc+=1
    if p.x>.70:right+=p;rc+=1
 check(faces==219970,"source high-detail native derivative triangles "+str(faces))
 check(absf(bb.position.y)<.006 and absf(bb.size.y-1.90378)<.008,"grounded neutral origin and height "+str(bb))
 check(absf(bb.size.x-1.5918)<.01 and absf(bb.size.z-.549)<.01,"source T-pose width/depth retained")
 check(lc>30 and rc>30,"both extended hands preserved "+str(lc)+"/"+str(rc))
 if lc>0 and rc>0:
  left/=lc;right/=rc;print("HAND ENDS ",left," / ",right)
  check(absf(left.y-right.y)<.05 and absf(left.x+right.x)<.025,"paired extended T-pose wrist/hand level")
 if OS.get_cmdline_user_args().has("render"):
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#293744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.58;root.add_child(env)
  var sunlight:=DirectionalLight3D.new();sunlight.rotation_degrees=Vector3(-35,-35,0);sunlight.light_energy=1.4;root.add_child(sunlight)
  var camera:=Camera3D.new();root.add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.current=true
  var shots=[["front",Vector3(0,0,4),bb.get_center(),2.12],["rear",Vector3(0,0,-4),bb.get_center(),2.12],["side",Vector3(4,0,0),bb.get_center(),2.12],["face",Vector3(0,.1,3),Vector3(0,1.65,0),.65],["left-hand",Vector3(0,.18,3),left,.30],["right-hand",Vector3(0,.18,3),right,.30]]
  for shot in shots:
   camera.position=shot[2]+shot[1];camera.look_at(shot[2]);camera.size=shot[3]
   await process_frame;await process_frame;await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png("user://daughter-"+shot[0]+".png")==OK,"native actual "+shot[0]+" render")
 print("NARRATOR_DAUGHTER_SOURCE_QA failures=",failures)
 quit(failures)
