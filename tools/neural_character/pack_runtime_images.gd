extends SceneTree
func _initialize():
 var args:=OS.get_cmdline_user_args()
 var input:String=args[0];var output:String=args[1]
 for name in ["full_weights","bare_weights","latent_a","latent_b"]:
  var latent:bool=name.begins_with("latent")
  var size:=Vector2i(128,896) if latent else Vector2i(97,195)
  var fmt:=Image.FORMAT_RGBAF if latent else Image.FORMAT_RF
  var bytes:=FileAccess.get_file_as_bytes(input.path_join(name+".bin"))
  assert(bytes.size()==size.x*size.y*(16 if latent else 4))
  if latent:
   var joined:=PackedByteArray()
   var stride:=128*128*16
   for i in 7:
    var chunk:=bytes.slice(i*stride,(i+1)*stride)
    var image:=Image.create_from_data(128,128,false,fmt,chunk)
    assert(image.get_data()==chunk)
    var path:=output.path_join("%s_%d.res"%[name,i])
    assert(ResourceSaver.save(image,path,ResourceSaver.FLAG_COMPRESS)==OK)
    var saved:=load(path) as Image
    joined.append_array(saved.get_data())
    assert(FileAccess.get_file_as_bytes(path).size()<=450*1024)
   assert(joined==bytes)
   print("Packed ",name," as seven 128x128 exact float chunks. Verified ",joined.size()," bytes")
  else:
   var image:=Image.create_from_data(size.x,size.y,false,fmt,bytes)
   assert(image.get_data()==bytes)
   assert(ResourceSaver.save(image,output.path_join(name+".res"),ResourceSaver.FLAG_COMPRESS)==OK)
   print("Packed ",name," ",size," bytes ",bytes.size())
 quit()
