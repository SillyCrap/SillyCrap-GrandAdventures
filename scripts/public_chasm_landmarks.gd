extends RefCounted
## Walk-in survey rooms beside the original chasm bridge. The central
## glide puzzle and its rewards, the original crossing, and walls are untouched.
const SIGNAL_ROOM := preload("res://scripts/visual/closed_room.gd")
const ANCHORS := [Vector3(-9.85,8.36,-110.15),Vector3(-9.85,8.36,-128.35)]
const FINISHES := preload("res://scripts/chasm_survey_finishes.gd")
const COLORS := ["#a2744e","#43291d","#3f5154","#c8b88e","#b46a3f","#476b6d","#616669","#e6ba70"]
const STONE := 6
const SLOTS := ["planks","joinery","tile","lime","russet_wool","teal_wool","footing","paper"]
const PLANK := 0
const BEAM := 1
const ROOF := 2
const PLASTER := 3
const CLOTH := 4
const SHADE := 5
const LIGHT := 7
const DOOR := .83
static var _shape := BoxMesh.new()

static func install(level: Node3D) -> Node3D:
	var group := Node3D.new()
	group.name = "PublicChasmSurveyHouses"
	level.add_child(group)
	for i in ANCHORS.size():
		_house(group, i)
		var snow = level.get("snow_ground")
		if snow:
			for x in range(6):
				for z in range(6):
					snow.sweep(ANCHORS[i]+Vector3(lerpf(-1.58,1.19,x/5.),0.,lerpf(-1.24,1.24,z/5.)),.71)
	level.add_child(preload("res://scripts/chasm_bell_tower.gd").new().build())
	return group

static func _house(group:Node3D, i:int) -> void:
	var house := StaticBody3D.new()
	house.name = "SouthBankLookout" if i == 0 else "NorthBankLookout"
	house.position = ANCHORS[i]
	house.collision_layer = 1
	house.collision_mask = 0
	group.add_child(house)
	var batch: Array[SurfaceTool] = []
	for kind in SLOTS:
		var t:=SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		t.set_material(FINISHES.get_finish(kind))
		batch.append(t)
	# Thin sill over the existing snow slab. Porch steps out onto the stock shoulder.
	_solid(house,"ContinuousFloor",Vector3(-.534,.159,0),Vector3(2.48,.24,2.80))
	var sill := Vector3(1.233,.113,0)
	var sill_size := Vector3(1.11,.092,1.47)
	var sill_pitch := -.217
	_solid(house,"PorchRamp",sill,sill_size,sill_pitch)
	_block(batch[PLANK],sill,sill_size,sill_pitch)
	for k in 13:
		_block(batch[PLANK],Vector3(-1.68+k*.19,.165,0),Vector3(.187,.227,2.80))
	for z in [-1.27,1.27]:
		_block(batch[STONE],Vector3(-.22,-.075,z),Vector3(2.94,.17,.32))
	# Hollow timber room. Leave the center of its east face wholly open.
	_panel(house,batch,"WestWall",Vector3(-1.53,1.27,0),Vector3(.18,2.44,2.72))
	for z in [-1.30,1.30]:
		_panel(house,batch,"SideWall",Vector3(-.385,1.27,z),Vector3(2.19,2.44,.15))
	for side:float in [-1.,1.]:
		_panel(house,batch,"DoorJambWall",Vector3(.70,1.27,side*1.06),Vector3(.18,2.44,.46))
		for x in [-1.53,.70,1.16]:
			_block(batch[BEAM],Vector3(x,1.27,side*1.26),Vector3(.13,2.44,.13))
		_block(batch[BEAM],Vector3(.70,1.10,side*DOOR),Vector3(.135,2.17,.105))
	_solid(house,"DoorHead",Vector3(.70,2.31,0),Vector3(.19,.23,2.65))
	_block(batch[BEAM],Vector3(.70,2.31,0),Vector3(.24,.23,2.74))
	_solid(house,"Ceiling",Vector3(-.32,2.52,0),Vector3(2.35,.18,2.73))
	_block(batch[PLANK],Vector3(-.32,2.52,0),Vector3(2.35,.18,2.73))
	_roof(batch,Vector3(-.43,2.67,0),1.46,1.57,.61)
	# Shelter the doorstep with a second shallow eave and a hanging cloth on one side.
	_block(batch[ROOF],Vector3(1.01,2.41,0),Vector3(.81,.12,2.80),-.08)
	_block(batch[BEAM],Vector3(1.35,2.35,0),Vector3(.13,.14,2.90))
	var tag := SHADE if i==0 else CLOTH
	_block(batch[tag],Vector3(1.30,2.06,-1.16),Vector3(.043,.67,.35),-.053)
	_block(batch[PLASTER],Vector3(1.33,1.92,-1.16),Vector3(.046,.075,.37))
	_lamp(batch,Vector3(.93,1.85,1.02))
	_lamp(batch,Vector3(-1.20,1.71,-.99))
	# Survey table tucked against the back and a low box off the access lane.
	_solid(house,"SurveyTable",Vector3(-1.18,.65,-.88),Vector3(.57,.80,.54))
	_block(batch[PLANK],Vector3(-1.18,1.04,-.88),Vector3(.60,.095,.58))
	for z in [-1.07,-.67]:
		_block(batch[BEAM],Vector3(-1.18,.65,z),Vector3(.47,.78,.12))
	_block(batch[PLASTER],Vector3(-1.18,1.101,-.89),Vector3(.40,.020,.44),.004)
	_block(batch[BEAM],Vector3(-1.055,1.123,-.84),Vector3(.19,.027,.034),-.033)
	_block(batch[BEAM],Vector3(-1.416,1.53,-.23),Vector3(.062,.55,.84))
	_block(batch[LIGHT],Vector3(-1.378,1.54,-.23),Vector3(.026,.45,.74))
	for k in 4:
		_block(batch[SHADE],Vector3(-1.36,1.40+k*.065,-.25+k*.045),Vector3(.011,.012,.22-k*.036))
	_solid(house,"SupplyChest",Vector3(-1.24,.49,.95),Vector3(.43,.43,.42))
	_block(batch[PLANK],Vector3(-1.24,.49,.95),Vector3(.43,.43,.42))
	for z in [.80,1.11]:
		_block(batch[BEAM],Vector3(-1.24,.50,z),Vector3(.44,.44,.053))
	# North bank has an upper signal room, closed scenery over a real lower room.
	# Keep the skyline landmark on solid land, away from the puzzle pillar.
	if i==1:
		for x in [-1.2,.26]:
			for z in [-.82,.82]:
				_block(batch[BEAM],Vector3(x,3.52,z),Vector3(.13,1.97,.13))
		for z in [-.78,.78]:
			_block(batch[PLASTER],Vector3(-.46,3.89,z),Vector3(1.38,1.39,.136))
		_block(batch[PLASTER],Vector3(-1.15,3.89,0),Vector3(.125,1.39,1.54))
		for z in [-.58,.58]:
			_block(batch[PLASTER],Vector3(.25,3.89,z),Vector3(.12,1.39,.42))
		# The upper signal box stays closed to player entry. Glaze the
		# actual opening behind the mullions, not an illuminated solid.
		for end:float in [-1.,1.]:
			_block(batch[PLASTER],Vector3(.25,3.89+end*.5075,0.),Vector3(.12,.385,.744))
		var room:=SIGNAL_ROOM.new()
		room.pane(Vector3(.223,3.89,0.),.748,.62,false,Basis(Vector3.UP,PI*.5))
		room.furnish(Vector3(-.45,3.89,0.),Vector3(1.23,1.36,1.40),2)
		room.install(house)
		for z in [-.25,0.,.25]:
			_block(batch[BEAM],Vector3(.30,3.89,z),Vector3(.07,.64,.050))
		_roof(batch,Vector3(-.43,4.60,0),1.09,1.19,.51)
		_block(batch[BEAM],Vector3(-.44,5.68,-.35),Vector3(.075,1.17,.077))
		_block(batch[CLOTH],Vector3(-.44,5.92,.002),Vector3(.049,.29,.72))
	var mesh:=ArrayMesh.new()
	for surf in batch:
		surf.index()
		surf.commit(mesh)
	var model:=MeshInstance3D.new()
	model.name="SurveyLodgeTimberAndPlaster"
	model.mesh=mesh
	house.add_child(model)

static func _lamp(batch:Array[SurfaceTool],p:Vector3) -> void:
	_block(batch[BEAM],p+Vector3.UP*.235,Vector3(.058,.23,.047))
	_block(batch[LIGHT],p,Vector3(.18,.24,.19))
	for y in [-.13,.13]:
		_block(batch[BEAM],p+Vector3.UP*y,Vector3(.23,.026,.25))

static func _roof(batch:Array[SurfaceTool],p:Vector3,rx:float,rz:float,rise:float) -> void:
	for side:float in [-1.,1.]:
		for j in 4:
			var a:=float(j)/4.
			var b:=float(j+1)/4.
			var one:=Vector3(side*rx*a,rise*pow(1.-a,1.50),0)
			var two:=Vector3(side*rx*b,rise*pow(1.-b,1.50),0)
			var dir:=two-one
			var pitch:=atan2(dir.y,dir.x) if side>0. else atan2(-dir.y,-dir.x)
			_block(batch[ROOF],p+(one+two)*.50,Vector3(dir.length()+.065,.127,2.*rz),pitch)
			for row in 9:
				_block(batch[ROOF],p+(one+two)*.50+Vector3(0,.063,lerpf(-rz+.04,rz-.04,row/8.0)),Vector3(dir.length()+.066,.040,.047),pitch)
	_block(batch[BEAM],p+Vector3.UP*(rise+.053),Vector3(.108,.119,2.*rz+.074))

static func _panel(house:StaticBody3D,t:Array[SurfaceTool],n:String,at:Vector3,sz:Vector3) -> void:
	_solid(house,n,at,sz)
	_block(t[PLASTER],at,sz)
	for y in [-.91,.78]:
		_block(t[BEAM],at+Vector3.UP*y,Vector3(sz.x+.030,.075,sz.z+.030))

static func _solid(body:StaticBody3D,n:String,at:Vector3,size:Vector3,tilt:=0.0) -> void:
	var cs:=CollisionShape3D.new()
	cs.name=n
	var box:=BoxShape3D.new()
	box.size=size
	cs.shape=box
	cs.position=at
	cs.rotation.z=tilt
	body.add_child(cs,true)

static func _block(out:SurfaceTool, at:Vector3, size:Vector3, tilt:=0.0) -> void:
	var axes:=Basis(Vector3.BACK,tilt).scaled_local(size)
	out.append_from(_shape,0,Transform3D(axes,at))
