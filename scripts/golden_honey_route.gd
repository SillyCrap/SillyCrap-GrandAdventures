extends Node3D
## Optional foot route: Cliffworks -> Old Survey Walk -> Golden Honey Chasm -> Mount Gloom.
## Do not replace the standard mine exit or remove the cart-side footway.
const SURVEY := preload("res://scripts/golden_survey_room.gd")
const CHASM := preload("res://scripts/golden_chasm_room.gd")
const CHASM_OFFSET := Vector3(16.80,7.30,-107.90)
const POCKET := Vector3(264.0,-216.0,-174.0)
var mine
var gloom
var survey: Node3D
var cavern: Node3D
var stops := {}
var events: Array[Array] = []


func build(level) -> Node3D:
	name = "GoldenHoneyRoute"
	position = POCKET
	mine = level.mine
	gloom = level.gloom
	survey = SURVEY.new().build()
	add_child(survey)
	cavern = CHASM.new().build()
	cavern.position = CHASM_OFFSET
	add_child(cavern)
	_box(Vector3(3.8,12.30,-88.04),Vector3(2.82,.34,1.62),Mats.dark_wood()).collision_layer = 0
	call_deferred("_connect_landings")
	return self


func _connect_landings() -> void:
	var cliff = mine.line_hub.cliff
	var c_side:Vector3 = cliff.outer[0]
	var c_base:Vector3 = cliff.lower_board
	var g_face:Vector3 = gloom.facing
	var g_side:=g_face.cross(Vector3.UP)
	var g_base:Vector3 = gloom.arrive + g_face*14.0
	var c_turn := c_base+c_side*6.0
	var g_turn := g_base+g_side*6.0
	_landing(c_base+c_side*.75,c_turn+c_side*1.0)
	_landing(g_base+g_side*1.0,g_turn+g_side*1.0)
	var inside := POCKET+Vector3(0,0,-1.9)
	var survey_out := POCKET+Vector3(0,0,-.64)
	var chasm_tip := POCKET+CHASM_OFFSET+Vector3(24,14.20,-57)
	var chasm_back := POCKET+CHASM_OFFSET+Vector3(21.0,13.45,-51.75)
	_door("FromCliffworks",c_turn,c_side,inside,Vector3.FORWARD,"OLD SURVEY WALK")
	_door("ToCliffworks",survey_out,Vector3.BACK,c_base+c_side*2.05,-c_side,"CLIFFWORKS")
	_door("ToMountGloom",chasm_tip,Vector3(.49,0,-.87).normalized(),g_base+g_side*2.2,-g_side,"MOUNT GLOOM")
	_door("FromMountGloom",g_turn,g_side,chasm_back,Vector3(-.49,0,.87).normalized(),"OLD SURVEY WALK")
	_failsafe()
	cavern.aim(Vector3(-6.0,0.4,-16.5))
	print("GOLDEN_ROUTE fitted from ",c_base," and ",g_base)


func _landing(a:Vector3,b:Vector3) -> void:
	var deck:=_box(to_local((a+b)*.5)-Vector3.UP*.13,Vector3(3.45,.26,a.distance_to(b)),Mats.dark_wood())
	var forward:=(b-a).normalized()
	deck.rotation.y=atan2(forward.x,forward.z)
	# Flat wooden threshold; the rock shell/setting is intentionally unbuilt.
	var post:=_box(to_local(b)-Vector3.UP*.35,Vector3(3.52,.70,.26),Mats.dark_wood())
	post.rotation.y=deck.rotation.y


func _box(at:Vector3,size:Vector3,finish:Material) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.position=at
	var collider:=CollisionShape3D.new()
	var bounds:=BoxShape3D.new()
	bounds.size=size
	collider.shape=bounds
	body.add_child(collider)
	var visual:=MeshInstance3D.new()
	var hull:=BoxMesh.new()
	hull.size=size
	visual.mesh=hull
	visual.material_override=finish
	body.add_child(visual)
	add_child(body)
	return body


func _door(tag:String,world_floor:Vector3,out:Vector3,to:Vector3,face:Vector3,caption:String) -> void:
	var a:=Area3D.new()
	a.name=tag
	a.position=to_local(world_floor)+Vector3.UP*1.32
	a.rotation.y=atan2(out.x,out.z)
	a.collision_layer=0
	a.collision_mask=1
	var col:=CollisionShape3D.new()
	var door:=BoxShape3D.new()
	door.size=Vector3(2.8,2.7,.83)
	col.shape=door
	a.add_child(col)
	a.body_entered.connect(func(b):_transfer(b,tag,to,face))
	add_child(a)
	var label_:=Label3D.new()
	label_.text=caption
	label_.position=Vector3(0,1.05,0)
	label_.pixel_size=.006
	label_.font_size=44
	label_.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	label_.modulate=Color("#efbc62")
	a.add_child(label_)
	stops[tag]={"trigger":world_floor,"arrival":to,"look":face}


func _transfer(b,tag:String,to:Vector3,face:Vector3) -> void:
	if not b is Pet or b.puppet or b.has_meta("passing"):
		return
	if b.has_meta("dolphin_ride") or b.has_meta("jade_cart_ride"):
		return
	events.append([tag,b.char_name])
	if events.size()>24:
		events.pop_front()
	var arrival:=to+Vector3.UP*.22
	# Keep independently controlled players on separate lanes at simultaneous crossings.
	if b.char_name=="Larry":
		arrival+=face.cross(Vector3.UP)*.54
	mine._through(b,arrival,face)


func _failsafe() -> void:
	var a:=Area3D.new()
	a.name="ChasmFallRecovery"
	a.position=Vector3(3,-12,-112)
	a.collision_layer=0
	a.collision_mask=1
	var c:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=Vector3(146,2,219)
	c.shape=b
	a.add_child(c)
	a.body_entered.connect(func(p):
		_transfer(p,"SurveyRecovery",POCKET+Vector3(0,0,-3.0),Vector3.FORWARD))
	add_child(a)
