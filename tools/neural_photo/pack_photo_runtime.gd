extends SceneTree
func digest(bytes:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
func _initialize():
 var a:=OS.get_cmdline_user_args()
 var input:String=a[0];var output:String=a[1]
 var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(input.path_join("tensors.json")))
 var largest:=0
 for name:String in info.tensors:
  var meta:Dictionary=info.tensors[name]
  var bytes:=FileAccess.get_file_as_bytes(input.path_join(name+".bin"))
  assert(digest(bytes)==meta.sha256)
  var latent:=name in ["e_a","e_b","f_a","f_b"]
  if latent:
   var joined:=PackedByteArray();var stride:=128*128*16
   for i in 5:
    var chunk:=bytes.slice(i*stride,(i+1)*stride)
    var image:=Image.create_from_data(128,128,false,Image.FORMAT_RGBAF,chunk)
    var file:=output.path_join("%s_%d.res"%[name,i])
    assert(ResourceSaver.save(image,file,ResourceSaver.FLAG_COMPRESS)==OK)
    joined.append_array((load(file) as Image).get_data())
    largest=maxi(largest,FileAccess.get_file_as_bytes(file).size())
   assert(joined==bytes)
  else:
   var shape:Array=meta.shape
   var im:=Image.create_from_data(shape[1],shape[0],false,Image.FORMAT_RF,bytes)
   assert(im.get_data()==bytes)
   var file:=output.path_join(name+".res")
   assert(ResourceSaver.save(im,file,ResourceSaver.FLAG_COMPRESS)==OK)
   largest=maxi(largest,FileAccess.get_file_as_bytes(file).size())
 # Real downsampled linear HDR image, packed 9-bit shared exponent to
 # avoid duplicating 4K original. Split derived packed bytes losslessly.
 var sky:=Image.create_from_data(1024,512,false,Image.FORMAT_RGBF,FileAccess.get_file_as_bytes(input.path_join("sky_rgbf.bin")))
 sky.convert(Image.FORMAT_RGBE9995)
 var sky_bytes:=sky.get_data()
 assert(sky_bytes.size()==1024*512*4)
 var joined:=PackedByteArray()
 var stride:=1024*64*4
 for i in 8:
  var chunk:=sky_bytes.slice(i*stride,(i+1)*stride)
  var small:=Image.create_from_data(1024,64,false,Image.FORMAT_RGBE9995,chunk)
  var file:=output.path_join("sky_%d.res"%i)
  assert(ResourceSaver.save(small,file,ResourceSaver.FLAG_COMPRESS)==OK)
  joined.append_array((load(file) as Image).get_data())
  largest=maxi(largest,FileAccess.get_file_as_bytes(file).size())
 assert(joined==sky_bytes and largest<=450*1024)
 info["sky"]={"size":[1024,512],"format":"RGBE9995","sha256":digest(sky_bytes),"bytes":sky_bytes.size(),"chunks":8}
 var f:=FileAccess.open(input.path_join("packed_manifest.json"),FileAccess.WRITE);f.store_string(JSON.stringify(info,"\t"));f.close()
 print("All lossless tensor/sky chunks packed. Largest ",largest," bytes. Derived sky SHA ",info.sky.sha256)
 quit()
