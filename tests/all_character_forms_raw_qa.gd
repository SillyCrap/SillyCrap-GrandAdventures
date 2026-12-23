extends SceneTree
## Clean raw glTF import/skin fixture. Uses GLTFDocument directly, never a cached imported .scn.
## Every known authored character form is generated from actual GLB bytes; not a gameplay or hardware test.
func _initialize()->void: run.call_deferred()
const FORMS = {
 "assets/models/stiffles.glb": 31,
 "assets/models/larry.glb": 32,
 "assets/models/folk/alf.glb": 22,
 "assets/models/folk/carl.glb": 17,
 "assets/models/folk/yak.glb": 18,
 "assets/models/folk/casey.glb": 25,
 "assets/models/folk/casey_overdrive.glb": 75,
 "assets/models/folk/cheeks.glb": 18,
 "assets/models/folk/cheeks_playable_airhorn.glb": 18,
 "assets/models/folk/chick.glb": 21,
 "assets/models/folk/belton.glb": 26,
 "assets/models/folk/ralph.glb": 22,
 "assets/models/folk/gomez.glb": 27,
 "assets/models/folk/rat.glb": 27,
 "assets/models/folk/ratkid.glb": 27,
 "assets/models/folk/cat_frantic.glb": 28,
 "assets/models/folk/cat_honey.glb": 27,
 "assets/models/folk/bear.glb": 22,
 "assets/models/folk/badger.glb": 24,
 "assets/models/folk/ram.glb": 23,
 "assets/models/folk/jui_herder.glb": 26,
 "assets/models/folk/walter.glb": 24,
 "assets/models/folk/walter_playable.glb": 24,
 "assets/models/folk/walter_mini_rigged.glb": 13,
 "assets/models/sky/dolphin_angelwing.glb": 17,
 "assets/models/sky/dolphin_seraphic.glb": 15,
 "assets/models/props/mine_bee_rigged.glb": 30,
 "assets/models/props/turtle_rigged.glb": 17,
 "assets/models/folk/medusa.glb": 70,
 "assets/models/folk/queenbee.glb": 43,
 "assets/models/folk/mountain_snail.glb": 24,
 "assets/models/folk/super_slug.glb": 42,
 "assets/models/props/stiffles_guru.glb": 0,
}
var failures:=0
func check(ok:bool,why:String)->void:
 if not ok:
  failures+=1
  push_error(why)
func run()->void:
 var dynamic_count:=0
 for p in FORMS:
  var document=GLTFDocument.new()
  var state=GLTFState.new()
  var err=document.append_from_file("res://"+p,state)
  check(err==OK,p+" raw GLTF imported: "+str(err))
  if err!=OK: continue
  var actor:Node=document.generate_scene(state)
  check(actor!=null,p+" generated raw scene")
  if actor==null:continue
  root.add_child(actor)
  var rigs=actor.find_children("*","Skeleton3D",true,false)
  var expected:int=FORMS[p]
  var bones:=0
  for rig:Skeleton3D in rigs: bones+=rig.get_bone_count()
  check((bones==0 if expected==0 else bones>=expected),p+" expected baseline "+str(expected)+" actual "+str(bones))
  var drawn:=0
  var textured:=0
  var weighted:=0
  var influenced:Dictionary={}
  var worst_weight_error:=0.
  for mi:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
   if mi.mesh==null: continue
   for si in mi.mesh.get_surface_count():
    var arr=mi.mesh.surface_get_arrays(si)
    var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
    var mat=mi.get_active_material(si)
    drawn+=verts.size()
    if mat is BaseMaterial3D and mat.albedo_texture!=null: textured+=verts.size()
    var w=arr[Mesh.ARRAY_WEIGHTS]
    var js=arr[Mesh.ARRAY_BONES]
    if w==null or w.is_empty(): continue
    check(mi.skin!=null,p+" weighted surface has actual native skin")
    var stride:int=w.size()/verts.size()
    check(stride==4 or stride==8,p+" supported weight count")
    if stride!=4 and stride!=8:continue
    weighted+=verts.size()
    for i in verts.size():
     var total:=0.
     for k in stride:
      var val:float=w[i*stride+k]
      total+=val
      if val>.02:influenced[js[i*stride+k]]=true
     worst_weight_error=maxf(worst_weight_error,absf(total-1.))
  check(drawn>0,p+" visible source geometry")
  check(textured>0,p+" actual authored albedo imported")
  if expected>0:
   dynamic_count+=1
   check(weighted>0 and influenced.size()>=ceili(float(bones)*.78),p+" most anatomical controls carry real skin; root/morph controls may be intentionally unweighted")
   check(worst_weight_error<.003,p+" normalized weights")
  else:
   check(weighted==0,p+" intended static sculpture")
  print("FORM ",p," bones=",bones," weighted=",weighted," textured=",textured," used=",influenced.size()," sum_error=",worst_weight_error)
  actor.queue_free()
  await process_frame
 check(dynamic_count==32,"32 live source models, one deliberate static sculpture")
 print("ALL CHARACTER FORMS ", "PASS" if failures==0 else "FAIL")
 quit(failures)
