extends SceneTree
## Actual authored Bog retail sign art and ordinary/Thief Cat stock transitions.
var FROGS
var LAND
var TOWN
var FINE
var good:=0
var bad:=0
class Seat:
	var slot:=1
	var pet
	var remote:=false
	var leaving:=false
	var cam
class Board:
	extends Node3D
	var guest:=false
	var state:=1
	var folk
	var players:Array=[]
	var stiffles
	var level
	var quests
	var quest_compass
	var net
	func all_pets()->Array:return [stiffles]
	func player(_slot:int):return players[0]
	func is_playing()->bool:return true
	func ferry_input_blocked(_slot):return false
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+what)
func run()->void:
	LAND=load("res://scripts/world/bog_land.gd");TOWN=load("res://scripts/world/bog_town.gd")
	var BOG=load("res://scripts/bog_retail_sites.gd");var SIG=load("res://scripts/cosmetic_shop_signs.gd")
	var board:=Board.new();root.add_child(board)
	var scope=load("res://scripts/honey_bog.gd").new();scope.name="HoneyBog";board.add_child(scope);board.level=scope
	scope.land=LAND.land().build();scope.add_child(scope.land)
	scope.made=TOWN.build(scope,LAND.ground_y)
	var fixture:=GDScript.new()
	fixture.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
"""
	assert(fixture.reload()==OK)
	board.folk=fixture.new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	var pet=load("res://scripts/pet.gd").new();pet.setup(load("res://scripts/characters.gd").named("Stiffles"),"p1_");pet.controlled=true
	board.add_child(pet);pet.set_physics_process(false);board.stiffles=pet
	var seat:=Seat.new();seat.pet=pet;board.players.append(seat)
	var signs=board.folk.cosmetic_signs;signs.set_physics_process(false)
	var ledger=board.folk.shop_stock
	scope.pads=load("res://scripts/liquid/lily_pads.gd").new().build({"level":LAND.HONEY,"patches":[],"big":scope.BIG_PADS,"free":scope._room,"seed":6});scope.add_child(scope.pads)
	var cast=load("res://scripts/world/frogs.gd").on(board.folk,scope);cast.set_process(false)
	var rows:Array=cast._to_make.duplicate();cast._to_make.clear()
	for row in rows:
		if row[0] in BOG.SITES:cast._make(row)
	check(cast.frogs.size()==2,"both authentic original shop residents live on this detail profile")
	var G=root.get_node("Game");G.add_gold(80,1)
	for i in 8:await physics_frame
	var space:PhysicsDirectSpaceState3D=scope.get_world_3d().direct_space_state
	for id in BOG.SIGN_IDS:
		var vendor:String=BOG.SIGN_IDS[id];var data:Dictionary=BOG.SITES[vendor];var key:String=vendor+"::"+data.product
		pet.global_position=data.customer
		var resident=cast.frogs.filter(func(n):return n.char_name==vendor)[0]
		var gold:int=G.gold_for(1);var sales:int=board.folk.sales;var qty:int=ledger.status(key).quantity
		pet.power_t+=.1;pet.last_interact_t=pet.power_t
		for i in 9:await physics_frame
		check(resident.has_visual() and BOG.authentic_actor(board,resident,data.product) and board.folk.sales==sales+1 and G.gold_for(1)==gold-board.folk.SHOP[data.product].price and ledger.status(key).quantity==qty-1,vendor+" original real B purchase, exact existing product price and stock")
		check(not board.folk.sell_as(resident,"market_map",pet) and not board.folk.sell_as(resident,"market_tea" if data.product!="market_tea" else "market_rice_cake",pet),vendor+" no arbitrary product or map authorization")
		var fit:Dictionary=SIG.supported(space,SIG.location(id),true)
		check(BOG.owner_ready(board,vendor) and BOG.near(board,pet,vendor) and not fit.is_empty(),vendor+" actual original site and native supported clear sign")
		signs.poll()
		var row:Dictionary=signs.live.get(id,{})
		check(not row.is_empty() and row.marker.position.is_equal_approx(Vector3(0,.325,.057)) and row.root.find_children("*","MeshInstance3D",true,false).size()>0 and row.root.find_children("*","CollisionObject3D",true,false).is_empty(),vendor+" actual little rustic sign model/marker and no obstruction")
		if row.is_empty():continue
		ledger._empty(key,"sold_out");signs.poll()
		check(not is_instance_valid(row.notice),vendor+" ordinary sold-out never blames Thief Cat")
		ledger._empty(key,"thief");signs.poll()
		check(is_instance_valid(row.notice) and row.phase=="arrive",vendor+" actual theft on sign")
		signs._animate(row,1.)
		check(row.phase=="settled" and absf(row.notice.rotation.z)>.09 and row.notice.position.length()<.001,vendor+" authentic crooked wanted notice fixed flush")
		for i in 180:ledger.advance(1.,true,true)
		signs.poll();check(row.phase=="leave",vendor+" actual restock triggers blow-away")
		signs._animate(row,1.1);check(not is_instance_valid(row.notice),vendor+" only paper disappears; sign retained")
		pet.global_position=Vector3(0,5,0);signs.poll()
		check(not signs.live.has(id),vendor+" released when distant")
	print("BOG_RETAIL_SIGNS_QA ",good,"/",good+bad);quit(int(bad>0))
