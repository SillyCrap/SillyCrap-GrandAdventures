extends SceneTree
## Convert frozen binary model/seed to export-safe native Image resources.
func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    assert(args.size()==2)
    var src:=args[0]
    var dst:=args[1]
    var noise:=FileAccess.get_file_as_bytes(src.path_join("noise.bin"))
    var weights:=FileAccess.get_file_as_bytes(src.path_join("weights.bin"))
    assert(noise.size()==64*64*64*4 and weights.size()==128*22*4)
    for i in range(8):
        var im:=Image.create_from_data(64,64*8,false,Image.FORMAT_RF,noise.slice(i*131072,(i+1)*131072))
        assert(ResourceSaver.save(im,dst.path_join("noise_%d.res"%i),ResourceSaver.FLAG_COMPRESS)==OK)
    var wi:=Image.create_from_data(128,22,false,Image.FORMAT_RF,weights)
    assert(ResourceSaver.save(wi,dst.path_join("weights.res"),ResourceSaver.FLAG_COMPRESS)==OK)
    print("Packed 8 native noise chunks and one exact trained weight Image")
    quit()
