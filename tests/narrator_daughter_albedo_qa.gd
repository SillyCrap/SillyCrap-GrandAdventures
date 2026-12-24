extends SceneTree
const DIR="res://assets/models/characters/narrator_daughter/"
var passed:=0
var failed:=0
func check(ok:bool,msg:String):
 if ok:passed+=1;print("PASS "+msg)
 else:failed+=1;push_error(msg)
func _initialize():run.call_deferred()
func run():
 var neutral=(load(DIR+"narrator_daughter.gltf") as PackedScene).instantiate()
 var motion=(load(DIR+"narrator_daughter_motion.gltf") as PackedScene).instantiate()
 root.add_child(motion)
 var base=neutral as MeshInstance3D if neutral is MeshInstance3D else neutral.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var body:MeshInstance3D
 var lids:MeshInstance3D
 for mesh:MeshInstance3D in motion.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh.get_aabb().size.y>1.5:body=mesh
  elif mesh.mesh.get_blend_shape_count()==2:lids=mesh
 var base_tex=(base.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture
 var body_tex=(body.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture
 var lid_tex=(lids.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture
 print("source paths ",base_tex.resource_path," ",body_tex.resource_path," ",lid_tex.resource_path)
 check(base_tex.resource_path.ends_with("narrator_daughter_original_albedo.png"),"static owner original source texture remains applied")
 check(body_tex.resource_path.ends_with("narrator_daughter_face_polished_albedo.png"),"motion body uses source-local seam derivative")
 check(lid_tex.resource_path.ends_with("narrator_daughter_source_eyelid_atlas.png"),"actual fitted eyelid source material unaffected")
 check(FileAccess.get_sha256(DIR+"narrator_daughter_original_albedo.png")=="98f52877ac58de9e4d24ec91b188e3677a6b8c4d809a8c712ff2c4f1a234bd32","original owner atlas exact SHA256")
 check(FileAccess.get_sha256(DIR+"narrator_daughter_face_polished_albedo.png")=="6450baba1c5f38dfa59f9c898ed44bc4e1a0b9a48e5c0720da5d1c94a1861090","motion derivative exact SHA256")
 check(FileAccess.get_sha256(DIR+"narrator_daughter_source_eyelid_atlas.png")=="1aac6276f9452058a9ab02301e1d98da90bbb56e43ede5776af5fff910302594","same original fitted lid atlas exact SHA256")
 var a=Image.load_from_file(DIR+"narrator_daughter_original_albedo.png")
 var b=Image.load_from_file(DIR+"narrator_daughter_face_polished_albedo.png")
 a.convert(Image.FORMAT_RGB8);b.convert(Image.FORMAT_RGB8)
 check(a.get_size()==Vector2i(2048,2048) and a.get_size()==b.get_size(),"same actual 2K original/detail dimensions")
 var ar=a.get_data();var br=b.get_data();var different:=0;var peak:=0
 for k in range(0,ar.size(),3):
  var e=maxi(absi(int(ar[k])-int(br[k])),maxi(absi(int(ar[k+1])-int(br[k+1])),absi(int(ar[k+2])-int(br[k+2]))))
  if e>0:different+=1
  peak=maxi(e,peak)
 check(different==8174 and peak==24,"exact localized changed texel count/max delta "+str(different)+" / "+str(peak))
 neutral.free()
 print("NARRATOR_DAUGHTER_ALBEDO_NATIVE ",passed,"/",passed+failed);quit(1 if failed else 0)
