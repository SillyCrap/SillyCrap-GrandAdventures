extends SceneTree
class MainStub extends Node3D:
	var guest:=false
	var level=null
	var quests=null
	var in_cutscene:=false
	var seats:Dictionary={}
	func is_playing()->bool:return true
	func player(slot:int):return seats.get(slot)
class Anti extends RefCounted:
	var enabled:=false
	var cargo:=0
	func collect_berry(_p:Pet,_b)->bool:
		if enabled:cargo+=1
		return enabled
class Quests extends Node:
	var anti:=Anti.new()
class Seat extends RefCounted:
	var remote:=false
	var leaving:=false
	var pet:Pet
var good:=0
var failures:=0
var main:=MainStub.new()
var p:=Pet.new()
func check(ok:bool,n:String)->void:
	if ok:good+=1;print("PASS ",n)
	else:failures+=1;push_error("FAIL "+n)
func _initialize()->void:call_deferred("run")
func berry(kind:="",fixed:=""):
	var pu=load("res://scripts/props/power_up.gd").new().build(Vector3.ZERO,main,fixed)
	main.add_child(pu)
	pu.drop_here(Vector3.ZERO,kind)
	return pu
func run()->void:
	var game=root.get_node("Game")
	main.name="Main";root.add_child(main)
	main.quests=Quests.new();main.add_child(main.quests)
	main.add_child(p);p.position=Vector3(0,0,0)
	var seat=Seat.new();seat.pet=p;main.seats[1]=seat
	game.reset()
	var pu=berry()
	pu._on_body(p)
	check(not pu.visible and pu.taken==1 and game.jui_conversions.berries(1)==1 and p.chews==0,"real PowerUp dispatch stores normal berry")
	pu._on_body(p)
	check(game.jui_conversions.berries(1)==1,"same hidden pickup cannot credit twice")
	pu=berry("gloves");pu._on_body(p)
	check(not pu.visible and p.power=="gloves" and p.grants==1 and game.jui_conversions.berries(1)==1,"wild bad berry grants immediate power, no stock")
	p.power=""
	pu=berry("giant","giant");pu._on_body(p)
	check(p.power=="giant" and p.grants==2 and game.jui_conversions.berries(1)==1,"fixed wild regional power not storage")
	p.power=""
	main.guest=true
	pu=berry();pu._on_body(p)
	check(pu.visible and game.jui_conversions.berries(1)==1,"guest replica cannot collect")
	main.guest=false
	p.controlled=false
	pu=berry();pu._on_body(p)
	check(pu.visible and game.jui_conversions.berries(1)==1,"sidekick can't steal player's harvest")
	p.controlled=true
	p.prefix="p2_"
	pu=berry();pu._on_body(p)
	check(game.jui_conversions.berries(2)==1 and game.jui_conversions.berries(1)==1,"physical pickup numbered seat ownership")
	p.prefix="p1_"
	main.quests.anti.enabled=true
	pu=berry();pu.grove_id="fixture_grove";pu._on_body(p)
	check(not pu.visible and main.quests.anti.cargo==1 and game.jui_conversions.berries(1)==1,"existing anti-job cargo priority, no double credit")
	main.quests.anti.enabled=false
	var npc=Npc.new();main.add_child(npc)
	pu=berry();pu._on_body(npc)
	check(not pu.visible and pu.eaten_plain==1 and game.jui_conversions.berries(1)==1,"ordinary town NPC eating remains isolated")
	npc.role="cop"
	pu=berry();pu._on_body(npc)
	check(not pu.visible and pu.confiscated==1 and game.jui_conversions.berries(1)==1,"Brock confiscation remains isolated")
	var saved=game.wallet_save()
	check(saved["1"].jui.berries==1 and saved["2"].jui.berries==1 and not saved["3"].has("jui"),"actual wallet save nests personal Jui row, omits empty")
	game.restore_wallets(JSON.parse_string(JSON.stringify(saved)))
	check(game.jui_conversions.berries(1)==1 and game.jui_conversions.berries(2)==1,"actual wallet JSON restores separate seats")
	game.restore_wallets({"1":{"gold":5,"honey":6}})
	check(game.jui_conversions.berries(1)==0 and game.gold_for(1)==5 and game.honey_for(1)==6,"legacy wallet restores gold/honey unchanged")
	check(InputMap.has_action("p1_jui") and InputMap.has_action("p5_jui"),"actual Game input setup provides all five seats")
	var keys=InputMap.action_get_events("p1_jui")
	check(keys.size()==1 and keys[0].physical_keycode==KEY_H,"keyboard H owns separate input")
	game.bind_pad(1,0)
	var found:=false
	for event in InputMap.action_get_events("p1_jui"):
		if event is InputEventJoypadButton and event.button_index==JOY_BUTTON_LEFT_SHOULDER:found=true
	check(found and InputMap.action_get_events("p1_signature").any(func(e):return e is InputEventJoypadButton and e.button_index==JOY_BUTTON_RIGHT_SHOULDER),"LB dedicated, signature RB retained")
	# Fixture-only dungeon completion/part; test the actual autoload input
	# polling entry without invoking a development grant in production.
	for i in 10:game.jui_conversions.store_berry(1)
	game.jui_conversions.award_part(1,"fixture_dungeon","honey")
	game.jui_conversions.convert(1,"honey")
	game.jui_conversions.equip(1,"honey")
	var grants_before=p.grants
	Input.action_press("p1_jui")
	await process_frame
	await process_frame
	Input.action_release("p1_jui")
	check(p.grants==grants_before+1 and p.power=="honey" and game.jui_conversions.row(1).converted.is_empty(),"actual Game automatic input loop consumes equipped charge once")
	print("JUI CONVERSION PICKUP/WALLET QA ",good,"/",good+failures)
	quit(1 if failures else 0)
