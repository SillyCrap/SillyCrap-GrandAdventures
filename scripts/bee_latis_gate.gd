extends "res://scripts/grand_bee_latis_overlook.gd"
## Live gate on the Old Hive shelf. The development scene keeps its own
## sealed threshold and never changes the campaign or substitutes a portal.
const ROUTE := preload("res://scripts/bee_latis_path.gd")
var road: Node3D
var plaque: Label3D

func _ready() -> void:
	_rock = _surface()
	_built = _surface()
	_warm = _surface()
	_gate_metal = _surface()
	# The slab overlaps the walkable shelf. Keep both downhill legs free.
	_solid_box("Sill",Vector3(0,-0.32,-2.35),Vector3(4.32,0.64,3.4))
	_beam(_built,Vector3(-2.15,-0.15,-2.35),Vector3(2.15,-0.15,-2.35),3.4,0.30,BRONZE)
	_gate_body = _solid_box("RoyalSeal", Vector3(0,2.65,-2.47),Vector3(4.56,5.65,0.42))
	_beam(_gate_metal,Vector3(-2.27,2.6,-2.51),Vector3(2.27,2.6,-2.51),0.34,5.32,Color("#381c18"))
	for k in range(-6,7):
		var x := k * 0.34
		_beam(_gate_metal, Vector3(x,0,-2.3),Vector3(x,4.3,-2.3),0.13,0.13,BRONZE)
	for h: float in [0.29,1.07,2.79,3.56]:
		_beam(_gate_metal,Vector3(-2.13,h,-2.19),Vector3(2.13,h,-2.19),0.13,0.12,GOLD)
	_hex_badge(Vector3(0,1.94,-2.06),0.76,GOLD)
	_hex_badge(Vector3(0,1.94,-1.98),0.52,Color("#77381e"))
	for k in 6:
		_hex_badge(Vector3(0.29*cos(k*PI/3),1.94+0.29*sin(k*PI/3),-1.91),0.15,GOLD)
	for side: float in [-1,1]:
		var x := side*2.14
		_solid_box("StoneJamb",Vector3(x,2.6,-3.45),Vector3(0.45,5.5,3.5))
		_beam(_built,Vector3(x,-0.3,-1.94),Vector3(x,4.8,-1.94),0.43,0.43,Color("#983c24"))
		for h: float in [0.20,0.46,3.01,3.69]:
			_shaft(_warm,Vector3(x,h,-1.94),Vector2.ONE*0.34,0.13,GOLD,0.98,8)
		for i in 6:
			_shaft(_rock,Vector3(side*(3.46+0.21*sin(i)),i-0.88,-3.62),Vector2(1.51,2.75),1.91,STONE,0.89,7)
		add_child(HangingLantern.new().build(Vector3(side*1.77,3.3,-1.46),0.36,false))
	_beam(_built,Vector3(-2.98,3.63,-1.86),Vector3(2.98,3.63,-1.86),0.66,0.66,BRONZE.darkened(0.47))
	_beam(_built,Vector3(-3.2,4.31,-2.8),Vector3(3.2,4.31,-2.8),3.3,0.66,TILE)
	_solid_box("Lintel",Vector3(0,4.92,-2.32),Vector3(4.24,3.17,1.76))
	_finish(_gate_metal,"SealedComb",0.61)
	_gate_mesh = get_node("SealedComb")
	_finish(_rock,"FlankingSpurs",0.95)
	_finish(_built,"OldHivePortico",0.83)
	_finish(_warm,"GiltCaps",0.5,0.26)
	preload("res://scripts/bee_latis_stone_inscription.gd").install(self,Vector3(0,3.63,-1.51))
	plaque = _sign("Feed the bear at the summit",Vector3(0,0.71,-2.0),0.0041)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0,2.92,0.51)
	glow.light_color = Color("#ffcb82")
	glow.light_energy = 3.35
	glow.omni_range = 7.5
	add_child(glow)
	for child in get_children():
		if child is VisualInstance3D:
			child.layers = 2
	# The inscription is nested masonry, but belongs to the cave layer.
	for visual:VisualInstance3D in get_node("BeeLantisStoneInscription").find_children("*","VisualInstance3D",true,false):
		visual.layers=2

func _sign(title: String, at: Vector3, scale_: float) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.pixel_size = scale_
	label.font_size = 38
	label.position = at
	label.modulate = Color("#ffe7af")
	label.outline_size = 8
	label.visibility_range_end = 22.0
	add_child(label)
	return label

func _process(_dt: float) -> void:
	var game := get_tree().root.get_node_or_null("Main")
	if not game or not game.get("story"):
		return
	var allowed: bool = game.story.beaten
	if allowed == is_instance_valid(road):
		return
	if allowed:
		road = preload("res://scripts/bee_latis_road.gd").new()
		road.name = "RoyalAscent"
		add_child(road)
	else:
		remove_child(road)
		road.queue_free()
		road = null
	_gate_body.collision_layer = 0 if allowed else 1
	_gate_mesh.visible = not allowed
	plaque.visible = not allowed
