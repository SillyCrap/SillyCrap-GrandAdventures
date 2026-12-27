extends SceneTree
func _initialize()->void:
    var args:=OS.get_cmdline_user_args()
    assert(args.size()==2)
    var src:=args[0]
    var dst:=args[1]
    var config:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(src.path_join("resource_map.json")))
    for key:String in config.shapes:
        var shape:Array=config.shapes[key]
        var fmt:=Image.FORMAT_RGBAF if shape[2]=="RGBAF" else Image.FORMAT_RGBA8
        var bytes:=FileAccess.get_file_as_bytes(src.path_join(key+".bin"))
        var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(bytes)
        assert(ctx.finish().hex_encode()==config.hashes[key])
        var image:=Image.create_from_data(int(shape[0]),int(shape[1]),false,fmt,bytes)
        assert(ResourceSaver.save(image,dst.path_join(key+".res"),ResourceSaver.FLAG_COMPRESS)==OK)
    print("Packed exact cardboard model, three photos and global descriptors")
    quit()
