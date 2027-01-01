extends SceneTree
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const LAND=preload("res://scripts/world/jade_land.gd")
var checks:=0
var fails:=0
func test(ok:bool,label:String):
 checks+=1;fails+=int(not ok);print("ROUTE INTEREST ","PASS " if ok else "FAIL ",label)
func _initialize():
 var jade:=AABB(Vector3(LAND.BOX.position.x,-45,LAND.BOX.position.y),Vector3(LAND.BOX.size.x,120,LAND.BOX.size.y))
 var bog:=AABB(Vector3(-222,-45,-141),Vector3(79,106,118))
 var observed:=Vector3(-252.8962,-26.53737,-18.28859)
 var v:=Vector3(5.006017,0.,-4.146059)
 test(not TARGET.approach("jade",jade,observed,v),"actual hitch route does not prefetch unrelated Jade from enclosed track")
 test(TARGET.approach("bog",bog,observed,v),"actual recorded step still requests Bog")
 test(TARGET.approach("jade",jade,observed+Vector3.UP*15.,v),"elevated traversal remains eligible")
 test(TARGET.approach("jade",jade,Vector3(-198,-31.9,-36.5),Vector3.RIGHT*5),"normal approach beyond authored exit remains eligible")
 test(TARGET.approach("jade",jade,Vector3(-149,-30,-50),Vector3.ZERO),"direct physical proximity preserved")
 test(TARGET.inside_owner(jade,Vector3(-119,-30,-80),1.),"direct physical destination preserved")
 print("ROUTE INTEREST RESULT ",checks-fails,"/",checks);quit(0 if fails==0 else 1)
