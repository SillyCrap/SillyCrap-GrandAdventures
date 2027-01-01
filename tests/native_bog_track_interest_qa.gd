extends SceneTree
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const LAND=preload("res://scripts/world/jade_land.gd")
var checks:=0
var fails:=0
func test(ok:bool,label:String):
 checks+=1;fails+=int(not ok);print("ROUTE INTEREST ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var jade:=AABB(Vector3(LAND.BOX.position.x,-45,LAND.BOX.position.y),Vector3(LAND.BOX.size.x,120,LAND.BOX.size.y))
 var bog:=AABB(Vector3(-222,-45,-141),Vector3(79,106,118))
 var observed:=Vector3(-252.8962,-26.53737,-18.28859)
 var v:=Vector3(5.006017,0.,-4.146059)
 test(not TARGET.approach("jade",jade,observed,v),"actual hitch route does not prefetch unrelated Jade from enclosed track")
 test(TARGET.approach("bog",bog,observed,v),"actual recorded step still requests Bog")
 test(TARGET.approach("jade",jade,observed+Vector3.UP*15.,v),"elevated traversal remains eligible")
 var entrance:=Vector3(-198.4775,-31.98576,-37.01095)
 var east:=Vector3(6.227313,0.,-1.862948)
 test(not TARGET.approach("jade",jade,entrance,east),"Bog entrance movement does not begin whole Jade activation")
 test(TARGET.approach("jade",jade,entrance,east,false,true),"Bog entrance can fetch native assets without scene attachment")
 test(TARGET.approach("jade",jade,Vector3(-185,-31.9,-59.5),Vector3(5.,0.,1.7)),"authored eastbound village lane begins Jade activation")
 test(not TARGET.approach("jade",jade,Vector3(-185,-31.9,-59.5),Vector3(-1.,0.,-6.)),"walking around Bog is not an eastbound route")
 test(TARGET.approach("jade",jade,Vector3(-164,-31.9,-80.),Vector3.RIGHT*5),"near cross-country approach remains eligible")
 test(TARGET.approach("jade",jade,Vector3(-149,-30,-50),Vector3.ZERO),"direct physical proximity preserved")
 test(TARGET.inside_owner(jade,Vector3(-119,-30,-80),1.),"direct physical destination preserved")
 print("ROUTE INTEREST RESULT ",checks-fails,"/",checks)
 await process_frame
 quit(0 if fails==0 else 1)
