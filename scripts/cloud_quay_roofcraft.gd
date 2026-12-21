extends RefCounted
## Full-size visible roof crafts on the raised long wharf. The transfer
## awning and stores are sheltered from spill and wind; the lane is unchanged.

const ART := preload("res://scripts/dock_harbor_art.gd")
const CLOSED_MONITOR := preload("res://scripts/visual/closed_room.gd")
const WARM_SNOW := 0.22


static func transfer_canopy(body: Node3D, art: Node3D, oak: Material) -> void:
	# Existing two shore-side posts and cargo footprint retained. Swept
	# mainland gables and the raised paper clerestory are landmarks from sea.
	var red := Mats.lacquer()
	var brass := Mats.gold()
	var monitor:=CLOSED_MONITOR.new()
	var mat := _tile("red",0.16)
	var gold := _tile("gold",WARM_SNOW)
	var base := Vector3(0.10,2.67,0.0)
	_roof(body,base,2.22,3.55,0.65,0.40,0.29,mat)
	_roof(body,Vector3(0.16,3.78,0),1.47,2.31,0.59,0.34,0.21,gold)
	# Existing two posts on the uphill side take the cantilever. Rebuilt
	# beam pockets, under-eave rails and exposed ties give the tier a load path.
	for side: float in [-1.0,1.0]:
		var z := side*1.52
		var pier := Vector3(0.73,0,z)
		art.box(pier+Vector3.UP*1.98,Vector3(0.26,0.30,0.265),red)
		art.box(pier+Vector3.UP*2.46,Vector3(0.42,0.23,0.36),red)
		art.strut(pier+Vector3.UP*2.37,Vector3(-1.26,2.73,z),Vector2(0.20,0.25),oak)
		art.strut(Vector3(0.10,3.17,z),Vector3(0.10,3.85,z*0.69),Vector2(0.18,0.18),red)
		art.box(Vector3(-0.92,2.74,z),Vector3(0.12,0.15,0.19),brass)
		art.round_piece(Vector3(-1.44,2.44,side*1.70),0.029,0.32,oak)
		var lantern := HangingLantern.new().build(Vector3(-1.44,2.46,side*1.70),0.24,false)
		for part: GeometryInstance3D in lantern.find_children("*","GeometryInstance3D",true,false):
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(lantern)
	for side: float in [-1.0,1.0]:
		var x := 0.16 + side*0.56
		# Lower dark collar runs down behind the lower tiles; it is the
		# visible stacked wall, not a gap between two floating roof props.
		art.box(Vector3(x,3.18,0),Vector3(0.115,0.50,2.13),oak)
		for z: float in [-1.01,1.01]:
			art.box(Vector3(x,3.32,z),Vector3(0.13,0.76,0.11),red)
		monitor.pane(Vector3(x-side*.032,3.56,0.),1.99,.47,false,Basis(Vector3.UP,side*PI*.5))
		for z: float in [-1.01,-0.67,-0.33,0.0,0.33,0.67,1.01]:
			art.box(Vector3(x+side*0.045,3.56,z),Vector3(0.09,0.55,0.052),red)
		for y: float in [3.34,3.76]:
			art.box(Vector3(x,y,0),Vector3(0.14,0.12,2.18),red)
	for z: float in [-1.01,1.01]:
		art.box(Vector3(0.16,3.19,z),Vector3(1.19,0.49,0.115),oak)
	art.box(Vector3(0.12,4.45,0),Vector3(0.11,0.11,1.51),brass)
	monitor.furniture.box(Vector3(.16,3.33,0.),Vector3(1.04,.07,2.02),Color("#99744f"))
	monitor.furniture.box(Vector3(.16,3.78,0.),Vector3(1.05,.093,2.04),Color("#674634"))
	for z in [-.84,0.,.84]:
		monitor.furniture.box(Vector3(.16,3.55,z),Vector3(1.02,.091,.105),Color("#b58858"))
	monitor.install(body)


static func supply_canopy(parent: Node3D, foot: Vector3) -> void:
	# Low railside lean-to opposite the public line. The cantilever makes
	# the supply quay readable without pretending the third berth is boardable.
	var stand := Node3D.new()
	stand.name="CloudSupplyWeatherShelter"
	stand.position=foot
	parent.add_child(stand)
	var art:=ART.new()
	stand.add_child(art)
	var oak:=Mats.dark_wood()
	var lacquer:=Mats.lacquer()
	# Back posts sit at the landside rail; no posts are introduced into the deck.
	for x: float in [-1.76,1.76]:
		art.box(Vector3(x,0.10,0.33),Vector3(0.28,0.21,0.25),Mats.stone())
		art.box(Vector3(x,1.32,0.33),Vector3(0.19,2.55,0.20),oak)
		art.strut(Vector3(x,1.73,0.31),Vector3(x,2.71,-1.09),Vector2(0.13,0.16),oak)
		art.box(Vector3(x,2.44,0.33),Vector3(0.30,0.20,0.33),lacquer)
		art.box(Vector3(x,2.75,-1.0),Vector3(0.19,0.17,0.24),oak)
		art.round_piece(Vector3(x,2.52,-1.04),0.025,0.22,oak)
		stand.add_child(HangingLantern.new().build(Vector3(x,2.47,-1.04),0.20,false))
	for z: float in [-1.04,0.38]:
		art.box(Vector3(0,2.57,z),Vector3(3.93,0.16,0.18),lacquer)
	art.box(Vector3(0,2.13,-0.94),Vector3(1.78,0.36,0.10),oak)
	var plate:=Label3D.new()
	plate.text="SUPPLY & REPAIRS"
	plate.font_size=48
	plate.pixel_size=0.0024
	plate.outline_size=2
	plate.modulate=Color("#f1c677")
	plate.position=Vector3(0,2.12,-1.001)
	plate.rotation.y=PI
	stand.add_child(plate)
	# A pair of folded canvas windbreaks, not walls. Lower pack sheds have
	# blue slate in the concept, tied together by shared red shop beams.
	art.cloth_panel(Vector3(-1.68,2.47,0.31),Vector3(-0.96,2.47,0.31),0.42,Color("#b45332"))
	art.cloth_panel(Vector3(1.06,2.47,0.31),Vector3(1.69,2.47,0.31),0.55,Color("#517675"))
	art.flush("SupplyShedCedarAndCanvas")
	_roof(stand,Vector3(0,2.68,-0.38),3.71,1.52,0.61,0.43,0.31,_tile("grey",0.31))


static func _tile(kind:String, powder:float) -> ShaderMaterial:
	var material:=Mats.roof(kind).duplicate() as ShaderMaterial
	material.set_shader_parameter("snow",powder)
	material.set_shader_parameter("bump",0.78)
	material.set_shader_parameter("roughness",0.76)
	return material


static func _roof(owner:Node3D,at:Vector3,w:float,d:float,rise:float,over:float,lift:float,finish:Material) -> void:
	var roof:=Architecture.roof(w,d,rise,over,lift,finish)
	roof.position=at
	owner.add_child(roof)
	# Keep shadows on the curved top, not every ornamental rib or underside.
	for i in range(1,roof.get_child_count()):
		var mesh:=roof.get_child(i) as GeometryInstance3D
		if mesh:
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
