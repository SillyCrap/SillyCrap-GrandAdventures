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
	var exchange=cast.frogs.filter(func(n):return n.char_name==BOG.EXCHANGE)[0]
	var auntie=cast.frogs.filter(func(n):return n.char_name==BOG.TEA)[0]
	var rice:String=BOG.EXCHANGE+"::market_rice_cake";var tea:String=BOG.TEA+"::market_tea"
	pet.global_position=BOG.SITES[BOG.TEA].customer
	var before:int=G.gold_for(1);var sales:int=board.folk.sales
	pet.power_t+=.1;pet.last_interact_t=pet.power_t
	for i in 15:await physics_frame
	check(auntie.has_visual() and auntie.doing()=="tend" and not board.folk.sell_as(auntie,"market_tea",pet) and not board.folk.buy_counter_item(1,BOG.TEA,"market_tea") and G.gold_for(1)==before and board.folk.sales==sales,"original Auntie visible and conversational; former outlet cannot checkout")
	signs.poll();check(not signs.live.has("bog_honey_tea"),"no second retail sign at old tea stall")
	pet.global_position=BOG.SITES[BOG.EXCHANGE].customer
	pet.power_t+=.1;pet.last_interact_t=pet.power_t
	for i in 9:await physics_frame
	check(G.gold_for(1)==before-2 and ledger.status(rice).quantity==3,"real B buys original rice at sole active outlet")
	check(board.folk.buy_counter_item(1,BOG.TEA,"market_tea") and G.gold_for(1)==before-3 and ledger.status(tea).quantity==5,"original tea SKU explicitly bought at same physical outlet")
	check(not board.folk.sell_as(exchange,"market_map",pet) and not board.folk.buy_counter_item(1,BOG.EXCHANGE,"market_tea"),"no forged SKU or map")
	var id:="bog_honey_exchange"
	var fit:Dictionary=SIG.supported(space,SIG.location(id),true)
	signs.poll();var row:Dictionary=signs.live.get(id,{})
	check(not fit.is_empty() and not row.is_empty() and row.marker.position.is_equal_approx(Vector3(0,.325,.057)) and row.root.find_children("*","CollisionObject3D",true,false).is_empty() and signs.live.size()==1,"only authentic modest sign supported, no obstacle")
	ledger._empty(tea,"sold_out");signs.poll()
	check(not is_instance_valid(row.notice) and board.folk.buy_counter_item(1,BOG.EXCHANGE,"market_rice_cake"),"ordinary sold-out tea does not close rice")
	ledger._empty(tea,"thief");signs.poll()
	var qty:int=ledger.status(rice).quantity;var gold:int=G.gold_for(1)
	check(is_instance_valid(row.notice) and row.phase=="arrive","actual tea theft blows paper onto sole sign")
	check(not board.folk.buy_counter_item(1,BOG.EXCHANGE,"market_rice_cake") and ledger.status(rice).quantity==qty and G.gold_for(1)==gold,"theft closure blocks other stocked ordinary product")
	var items=load("res://scripts/cosmetic_wardrobe.gd")
	check(G.wardrobe.request(board,G,1,"bog_honey_medallion","buy")=="sold_out" and G.gold_for(1)==gold,"theft closure also blocks stocked wardrobe")
	var saved:Dictionary=ledger.to_save();check(ledger.restore(saved),"actual stock save restored during closure")
	check(not board.folk.buy_counter_item(1,BOG.EXCHANGE,"market_rice_cake"),"closure persists after stock save restore")
	signs._animate(row,1.);check(row.phase=="settled" and absf(row.notice.rotation.z)>.09,"authentic note lands crooked")
	for i in 179:ledger.advance(1.,true,true)
	check(not board.folk.buy_counter_item(1,BOG.EXCHANGE,"market_rice_cake"),"site closed until actual restock deadline")
	ledger.advance(1.,true,true);signs.poll()
	check(row.phase=="leave" and board.folk.buy_counter_item(1,BOG.TEA,"market_tea"),"actual restock reopens all products and peels note")
	signs._animate(row,1.1);check(not is_instance_valid(row.notice),"note blows away")
	check(G.wardrobe.request(board,G,1,"bog_honey_medallion","buy")=="ok","unowned genuine item purchasable again")
	var spent:int=G.gold_for(1)
	var owned_save:Dictionary=G.wardrobe.to_save();G.wardrobe.restore(owned_save)
	check(G.wardrobe.request(board,G,1,"bog_honey_medallion","buy")=="already_owned" and G.gold_for(1)==spent,"permanent owned item stays nonrepurchasable after save and reopen")
	ledger._empty(tea,"thief");check(G.wardrobe.request(board,G,1,"bog_honey_medallion","toggle")=="ok" and G.gold_for(1)==spent,"free owned equip/remove works even in closed shop")
	# A genuine local viewport and on-camera passage qualifies once;
	# repeated polling or remote-only body cannot retrigger cooldown.
	var camera:=Camera3D.new();board.add_child(camera);camera.current=true
	var at:Vector3=SIG.location(id).origin
	camera.global_position=at+Vector3(0,3,-5);camera.look_at(at+Vector3.UP*.65)
	await process_frame
	signs._passage.clear();signs._gag_next.clear();signs._closed_passage(id,at,true)
	var deadline:int=int(signs._gag_next.get(id,0))
	var clip:AudioStream=SIG.gag_clip()
	check(clip is AudioStreamWAV and absf(clip.get_length()-1.151)<.02,"actual original short shop voice decodes natively")
	signs._closed_passage(id,at,true)
	check(deadline>Time.get_ticks_msec() and signs._gag_next.get(id,0)==deadline,"on-camera nearby local closed-shop passage gets one bounded gag attempt")
	seat.remote=true;signs._passage.clear();signs._gag_next.clear();signs._closed_passage(id,at,true);seat.remote=false
	check(signs._gag_next.is_empty(),"remote-only passer cannot trigger local gag")
	pet.global_position=Vector3(0,5,0);signs.poll();check(signs.live.is_empty(),"distant sign lease released")
	print("BOG_RETAIL_SIGNS_QA ",good,"/",good+bad);quit(int(bad>0))
