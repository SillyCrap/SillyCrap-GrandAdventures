extends SceneTree
const PRIVACY=preload("res://scripts/world/stump_privacy.gd")
const WOOD=preload("res://scripts/world/stump_wood.gd")
var checks:=0
var failures:=0
func _check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;push_error("FAIL "+label)
func _initialize()->void:
	_check(not PRIVACY.foot_allowed("walter",WOOD.HOUSE),"Walter cannot enter house")
	_check(not PRIVACY.foot_allowed("cat",Vector3(-240,-31,-36)),"outsider cannot enter wooded track")
	_check(not PRIVACY.foot_allowed("cop",Vector3(-205,-31,-36)),"private mouth denied")
	_check(PRIVACY.foot_allowed("ratkid",WOOD.HOUSE),"kids may enter")
	_check(PRIVACY.foot_segment_allowed("ratkid",Vector3.ZERO,WOOD.HOUSE,1.),"kids may cross")
	_check(PRIVACY.foot_allowed("cop",Vector3(-195,-31,-36),.5),"public bog remains allowed")
	_check(PRIVACY.foot_allowed("cop",Vector3(-206,-31,-15),.5),"public seam outside crack allowed")
	_check(not PRIVACY.foot_segment_allowed("cat",Vector3(-445,-20,-40),Vector3(-180,-20,-40),.4),"outside endpoints cannot skip private crossing")
	_check(PRIVACY.foot_segment_allowed("cop",Vector3(-195,-30,-90),Vector3(-195,-30,90),.5),"public route remains allowed")
	_check(not PRIVACY.air_allowed(WOOD.HOUSE+Vector3.UP*500.),"all altitude private air blocked")
	_check(not PRIVACY.air_segment_allowed(Vector3(-450,100,0),Vector3(-150,100,0)),"flight crossing blocked even if endpoints outside")
	_check(not PRIVACY.air_segment_allowed(Vector3(-500,100,-122),Vector3(-300,100,-122)),"tangent at edge blocked")
	_check(not PRIVACY.air_allowed(Vector3(-182,100,0),4.),"hull margin prevents clipping inside")
	_check(PRIVACY.air_allowed(Vector3(-170,100,0),4.),"normal flight outside margin remains allowed")
	_check(PRIVACY.air_segment_allowed(Vector3(-150,100,-100),Vector3(-140,100,50),4.),"ordinary eastern flight remains allowed")
	print("HOME PRIVACY SUMMARY ",checks-failures,"/",checks)
	quit(1 if failures else 0)
