extends StaticBody3D
## The sellers and inventories still belong to Folk. Each porch sits on an
## existing walkable surface, with the open sides facing the pedestrian routes.
const Fittings := preload("res://scripts/dock_harbor_art.gd")
const LANE := Vector3(-4.85,2.4,-34.4)
const PASS := Vector3(-71.4,99.93,-571.4)      # outside Lantern Pass's East Gate (scripts/world/lantern_pass.gd GOMEZ)

var art := Fittings.new()
var indigo := Fittings._finish(Color("514779"),.94)
var linen := Fittings._finish(Color("ffe3ac"),.93)
var teal := Fittings._finish(Color("218580"),.93)
var scarlet := Fittings._finish(Color("c94239"),.93)
var brass := Fittings._finish(Color("e9ae42"),.42,.43)
var chimes: Node3D
var swing: Tween
const CHIME_BANK_X := [-1.456,0.0,1.456]
var chime_banks: Array[Node3D] = []
var bank_swing: Array[Tween] = [null,null,null]
var bank_rings := [0,0,0]


static func install(level: Node3D) -> void:
	var lane = new()
	level.add_child(lane)
	lane._porch("GrannyRamCharmLane", LANE, PI*.5, "red")
	lane._wool_shop()
	lane.art.flush("WoolAndCharms")
	level.snow_ground.walkway([Vector3(-1,2.4,-27), Vector3(-4.25,2.4,-30.6),
		Vector3(-4.25,2.4,-37.8), Vector3(-2,2.4,-39), Vector3(3.6,2.4,-40.2)],2.7)
	var stop = new()
	level.add_child(stop)
	stop._porch("GomezWarmingStop", PASS, 0., "green")
	stop._roast_house()
	stop.art.flush("SledAndRoaster")


func _solid(p: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position = p
	add_child(collision)


# Local +Z faces the street. Broad eaves let the passage stay open all
# the way through the stall. Both ends are clear for the taller llama.
func _porch(label: String, at: Vector3, yaw: float, tile: String) -> void:
	name = label
	position = at
	rotation.y = yaw
	add_child(art)
	art.set_process(false)
	var roof := Architecture.roof(5.25,3.15,1.44,.7,.54,Mats.roof(tile))
	roof.position.y = 3.87
	add_child(roof)
	_solid(Vector3(0,3.88,0),Vector3(5.8,.27,3.84))
	for x: float in [-2.5,2.5]:
		art.box(Vector3(x,3.68,0),Vector3(.24,.26,3.86),Mats.dark_wood())
		for z: float in [-1.51,1.51]:
			var foot := Vector3(x,0,z)
			_solid(foot+Vector3.UP*1.8,Vector3(.32,3.8,.32))
			art.box(foot+Vector3.UP*.15,Vector3(.45,.54,.45),Mats.stone())
			art.round_piece(foot+Vector3.UP*1.97,.143,3.42,Mats.lacquer())
			for h in [.47,3.19,3.48]:
				art.round_piece(foot+Vector3.UP*h,.18,.087,brass)
			art.strut(foot+Vector3.UP*2.94,foot+Vector3(-signf(x)*.78,3.58,0),Vector2(.14,.16),Mats.dark_wood())
	for z: float in [-1.51,1.51]:
		art.box(Vector3(0,3.63,z),Vector3(5.98,.24,.27),Mats.dark_wood())
		art.box(Vector3(0,3.52,z+.145),Vector3(5.69,.046,.035),brass)
	_solid(Vector3(0,1.72,-1.52),Vector3(5.,3.6,.19))
	for i in 17:
		art.box(Vector3((i-8)*.29,1.7,-1.52),Vector3(.284,3.72,.15),Mats.wood())
	for i in 3:
		var x := (i-1)*1.52
		art.box(Vector3(x,2.51,-1.42),Vector3(1.28,1.42,.09),Mats.paper(.93))
		for j in 5:
			art.box(Vector3(x+(j-2)*.313,2.51,-1.36),Vector3(.046,1.48,.06),Mats.dark_wood())
			art.box(Vector3(x,2.51+(j-2)*.354,-1.35),Vector3(1.29,.044,.06),Mats.dark_wood())
	add_child(HangingLantern.new().build(Vector3(2.52,3.55,1.97),.65,true))


func _wool_shop() -> void:
	var dyes := [indigo,scarlet,teal,linen]
	_solid(Vector3(0,.48,-.95),Vector3(4.78,1.08,1.))
	art.box(Vector3(0,.41,-.95),Vector3(4.74,1.02,.92),Mats.dark_wood())
	art.box(Vector3(0,.94,-.95),Vector3(4.79,.12,1.04),Mats.wood())
	# Fold the long panels across the edge of the counter, with a diamond
	# border, fringe and the end of each bolt visible to the passing player.
	for i in 7:
		var x := (i-3)*.655
		var wool: Material = dyes[i%4]
		var trim: Material = dyes[(i+2)%4]
		art.box(Vector3(x,1.02,-.72),Vector3(.62,.04,.68),wool)
		art.box(Vector3(x,.65,-.39),Vector3(.62,.78,.045),wool)
		art.box(Vector3(x,.38,-.35),Vector3(.62,.06,.028),trim)
		art.box(Vector3(x,.69,-.35),Vector3(.255,.255,.03),trim,Basis(Vector3.BACK,PI/4))
		art.box(Vector3(x,.69,-.33),Vector3(.13,.13,.03),wool,Basis(Vector3.BACK,PI/4))
		for j in 7:
			art.box(Vector3(x+(j-3)*.088,.23,-.39),Vector3(.042,.14,.04),trim)
		for j in (2 if i%3 else 3):
			var p := Vector3(x,1.175+j*.276,-.91)
			art.round_piece(p,.145,.76,dyes[(i+j+1)%4],1.,Basis(Vector3.RIGHT,PI*.5))
			art.round_piece(p+Vector3.BACK*.39,.057,.04,linen,1.,Basis(Vector3.RIGHT,PI*.5))
	# Preserve all eleven original bells, hanging threads and materials at
	# their exact authored locations. Split the visual batch into three
	# local pivot banks so the actual sets can be tested independently.
	chimes = Node3D.new()
	add_child(chimes)
	chimes.name = "LintelChimes"
	chimes.position = Vector3(0,3.52,1.64)
	for i in 3:
		var bank:=Fittings.new()
		bank.name=["SouthChimes","MiddleChimes","NorthChimes"][i]
		bank.position.x=CHIME_BANK_X[i]
		chimes.add_child(bank)
		bank.set_process(false)
		chime_banks.append(bank)
	for i in 11:
		var group:=0 if i<4 else (1 if i<7 else 2)
		var bank=chime_banks[group]
		var x:float = (i-5)*.416-CHIME_BANK_X[group]
		var y := -.28-.22*absf((i-5)*.416)
		bank.box(Vector3(x,y*.5,0),Vector3(.022,-y,.022),scarlet)
		if i%2:
			bank.box(Vector3(x,y,0),Vector3(.19,.19,.055),scarlet,Basis(Vector3.BACK,PI/4))
			bank.round_piece(Vector3(x,y,.033),.065,.045,brass,1.,Basis(Vector3.RIGHT,PI/2))
		else:
			bank.round_piece(Vector3(x,y,0),.132,.174,brass,.48)
			bank.round_piece(Vector3(x,y-.103,0),.052,.09,Mats.dark_wood())
		bank.round_piece(Vector3(x,y-.204,0),.035,.18,dyes[i%3],.5)
	for bank in chime_banks:bank.flush("LuckyKnots")
	var sensor := Area3D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 0xffff
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(4.4,2.2,2.3)
	shape.shape = volume
	sensor.position = Vector3(0,1.24,.88)
	sensor.add_child(shape)
	add_child(sensor)
	sensor.body_entered.connect(_ring)


func _ring(body: Node3D) -> void:
	if not body is Pet or (swing and swing.is_running()):
		return
	Sfx.play_stream(Folk.voice("chime"),chimes.global_position,-12.,1.12)
	swing = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for angle in [.33,-.24,.14,-.07,0.]:
		swing.tween_property(chimes,"rotation:x",angle,.32)


# The real local approach below each existing bank remains on the same
# surveyed walkable porch. No new collider or floating marker geometry.
func chime_job_point(index:int)->Vector3:
	if index<0 or index>=chime_banks.size() or not is_instance_valid(chime_banks[index]):return Vector3.INF
	return to_global(Vector3(CHIME_BANK_X[index],.03,.70))

func ring_job_bank(index:int)->bool:
	if index<0 or index>=chime_banks.size() or not is_instance_valid(chime_banks[index]):return false
	var bank:=chime_banks[index]
	if is_instance_valid(bank_swing[index]) and bank_swing[index].is_running():return false
	bank_rings[index]+=1
	Sfx.play_stream(Folk.voice("chime"),bank.global_position,-12.,[.95,1.05,1.18][index])
	var tween:=bank.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bank_swing[index]=tween
	for angle in [.34,-.23,.13,-.06,0.]:
		tween.tween_property(bank,"rotation:x",angle,.23)
	return true


func _roast_house() -> void:
	# A loaded delivery sledge and a pair of curved skis against the back wall.
	var sled := Vector3(-.84,0,-.92)
	_solid(sled+Vector3.UP*.49,Vector3(2.92,1.13,1.03))
	for z: float in [-.39,.39]:
		art.box(sled+Vector3(0,.12,z),Vector3(2.72,.16,.09),Mats.dark_wood())
		art.strut(sled+Vector3(1.33,.12,z),sled+Vector3(1.64,.44,z),Vector2(.12,.11),brass)
		for x in [-1.,.87]:
			art.box(sled+Vector3(x,.3,z),Vector3(.16,.39,.13),Mats.lacquer())
	for j in 6:
		art.box(sled+Vector3(0,.51,(j-2.5)*.17),Vector3(2.79,.13,.16),Mats.wood())
	for j in 3:
		var p := sled+Vector3((j-1)*.78,.86,0)
		art.box(p,Vector3(.74,.56,.8),[scarlet,teal,linen][j])
		for x in [-.23,.23]:
			art.box(p+Vector3.RIGHT*x,Vector3(.057,.58,.82),Mats.dark_wood())
	for i in 2:
		var p := Vector3(1.1+i*.31,.04,-.7)
		var tip := p+Vector3(.42,2.59,-.51)
		art.strut(p,tip,Vector2(.2,.083),scarlet)
		art.strut(tip,tip+Vector3(.026,.23,.14),Vector2(.2,.08),linen)
		art.box(p+Vector3(.19,1.14,-.17),Vector3(.21,.19,.11),Mats.dark_wood())
	var barrel := Vector3(1.49,0,.35)
	var iron := Fittings._finish(Color("44373c"),.54,.56)
	_solid(barrel+Vector3.UP*.55,Vector3(1.08,1.19,1.08))
	art.round_piece(barrel+Vector3.UP*.42,.49,1.,iron,1.09)
	for h in [.15,.68,.92]:
		art.round_piece(barrel+Vector3.UP*h,.55,.056,brass)
	art.round_piece(barrel+Vector3.UP*.94,.5,.036,Mats.lantern_paper())
	for side in [-1.,1.]:
		art.box(barrel+Vector3(.37*side,1.,0),Vector3(.065,.3,.64),iron)
	art.round_piece(barrel+Vector3.UP*1.15,.4,.1,iron,1.18)
	art.box(barrel+Vector3(-.56,1.19,0),Vector3(.55,.09,.09),Mats.wood())
	for j in 12:
		var nut := barrel+Vector3(sin(j*2.4),0,cos(j*2.4))*.102*sqrt(j)+Vector3.UP*1.236
		art.round_piece(nut,.086,.096,Mats.wood(),.61)
		art.box(nut+Vector3.UP*.05,Vector3(.068,.014,.023),linen)
	add_child(Smoke.new().build(barrel+Vector3.UP*.95,"campfire_sparks"))
	add_child(Smoke.new().build(barrel+Vector3.UP*1.24,"incense"))
	var glow := OmniLight3D.new()
	glow.position = barrel+Vector3(-.1,1.29,.22)
	glow.light_color = Color("ff8944")
	glow.light_energy = 1.65
	glow.omni_range = 4.2
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 21.
	add_child(glow)
