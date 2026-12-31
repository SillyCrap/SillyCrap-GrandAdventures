extends SceneTree
const DIR="res://assets/building_parts/yard/"
const FILES=["g3d_coiled_rope_fishing-net_body_basecolor.jpg","g3d_crab_trap_crab-trap_body_basecolor.jpg","g3d_crab_trap_crab-trap_lid_basecolor.jpg","g3d_lobster_pot_lobster-pot_body_basecolor.jpg","g3d_lobster_pot_lobster-pot_lid_basecolor.jpg","ph_rocking_chair_Rockingchair_01_diff.jpg"]
var bad:=0
var checks:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func errors(a:Image,b:Image)->Dictionary:
	a.convert(Image.FORMAT_RGB8);b.convert(Image.FORMAT_RGB8)
	var x:=a.get_data();var y:=b.get_data();var hist:Array[int]=[];hist.resize(256);hist.fill(0);var sum:=0;var squares:=0;var count:=0
	# A deterministic coprime stride samples all image regions and channels;
	# only base mip bytes are compared against the exact original RGB JPEG.
	for i in range(0,a.get_width()*a.get_height()*3,17):
		var d:=absi(int(x[i])-int(y[i]));hist[d]+=1;sum+=d;squares+=d*d;count+=1
	var p99:=255;var partial:=0
	for i in 256:
		partial+=hist[i]
		if partial>=count*.99:p99=i;break
	return {"mean":float(sum)/maxi(1,count),"p99":p99,"psnr":10.*log(65025./maxf(0.000001,float(squares)/maxi(1,count)))/log(10.)}
func run():
	for file in FILES:
		var original:=Image.load_from_file(DIR+file);var cfg:=ConfigFile.new();var ok:=cfg.load(DIR+file+".import")==OK
		if not ok or original==null:check(false,file+" source/import available");continue
		for platform in ["path.bptc","path.astc"]:
			var p:String=cfg.get_value("remap",platform,"")
			var t:=CompressedTexture2D.new()
			if p.is_empty() or t.load(p)!=OK:check(false,file+" "+platform+" actual imported payload");continue
			var decoded:=t.get_image()
			if decoded==null:check(false,file+" "+platform+" decoded image");continue
			var expected_format:=Image.FORMAT_BPTC_RGBA if platform=="path.bptc" else Image.FORMAT_ASTC_4x4
			var valid:bool=decoded.get_format()==expected_format and decoded.get_size()==Vector2i(2048,2048) and decoded.has_mipmaps()
			if decoded.is_compressed():valid=valid and decoded.decompress()==OK
			if not valid or decoded.detect_alpha()!=Image.ALPHA_NONE:check(false,file+" "+platform+" 4x4 full mip opaque decode");continue
			var quality:=errors(original.duplicate(),decoded)
			print("YARD PAYLOAD ",file," ",platform," ",quality)
			check(quality.mean<=2.0 and quality.p99<=9 and quality.psnr>=38.,file+" "+platform+" RGB quality across entire base mip")
	print("YARD NATIVE PLATFORM PAYLOAD QA ",checks-bad,"/",checks);quit(int(bad>0))