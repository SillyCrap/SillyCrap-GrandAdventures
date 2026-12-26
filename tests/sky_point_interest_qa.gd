extends SceneTree
const INTEREST=preload("res://scripts/world/sky_point_interest.gd")
var pass_count:=0
var fail_count:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 if ok:pass_count+=1
 else:fail_count+=1
 print("SKY POINT ","PASS " if ok else "FAIL ",label)
func run()->void:
 var a:=Camera3D.new();a.fov=62.;a.far=1000.;root.add_child(a);a.current=true
 var vp:=SubViewport.new();vp.size=Vector2i(800,600);vp.world_3d=root.world_3d;root.add_child(vp)
 var b:=Camera3D.new();b.fov=62.;b.far=120.;vp.add_child(b);b.current=true;b.rotation.y=PI
 await process_frame
 check(INTEREST.sees(a,Vector3(0,0,-100),5.,800.),"front point in actual camera")
 check(not INTEREST.sees(a,Vector3(0,0,100),5.,800.),"behind camera stays cold within old distance")
 check(not INTEREST.sees(a,Vector3(0,0,-900),5.,800.),"artistic distance horizon")
 check(not INTEREST.sees(b,Vector3(0,0,200),5.,800.),"camera far plane wins")
 check(INTEREST.any_view([a,b],Vector3(0,0,100),5.,800.),"second independent camera admits point")
 check(not INTEREST.any_view([a,b],Vector3(300,0,-30),5.,800.),"outside both independent frusta stays cold")
 check(INTEREST.sees(a,Vector3(67,0,-100),45.,800.),"wing bounds conservatively admit just outside edge")
 check(not INTEREST.sees(a,Vector3(300,0,-100),10.,800.),"large lateral offset remains cold")
 print("SKY POINT SUMMARY ",pass_count,"/",pass_count+fail_count)
 quit(1 if fail_count else 0)
