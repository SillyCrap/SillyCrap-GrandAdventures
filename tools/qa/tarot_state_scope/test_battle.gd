extends SceneTree
const CORE := preload("res://scripts/tarot_boss_battle.gd")
const WRAPPER := preload("res://scripts/tarot_boss_encounter.gd")
class Actor extends Pet:
	var controlled := true
	var puppet := false
	var prefix: String
	func _init(slot: int) -> void: prefix="p%d_"%slot
class PlayerMock:
	var slot: int
	var pet: Actor
	var remote := false
	var leaving := false
class MainMock extends Node:
	var guest := false
	var playing := true
	var players: Dictionary={}
	func player(slot: int):return players.get(slot)
	func is_playing()->bool:return playing
	func wrap(slot:int,actor:Actor)->PlayerMock:
		var p:=PlayerMock.new();p.slot=slot;p.pet=actor;players[slot]=p;return p
var passed:=0
var failed:=0
func check(ok: bool,label: String) -> void:
	if ok:passed+=1
	else:
		failed+=1
		push_error(label)
func _initialize()->void:call_deferred("_run")
func obs(pos:=Vector2(2,0),facing:=Vector2.LEFT,clear:=true)->Dictionary:
	return {"boss_pos":Vector2.ZERO,"player_pos":pos,"player_facing":facing,"clear_sight":clear}
func contains(events:Array,kind:String,attack:="")->bool:
	for e in events:
		if e.kind==kind and (attack.is_empty() or e.attack==attack):return true
	return false
func ticks(battle,n:int,observation:Dictionary)->Array:
	var events: Array=[]
	for i in range(n):events.append_array(battle.step(.25,observation))
	return events
func until_pattern(battle,pattern:String,observation:Dictionary)->Array:
	var events: Array=[]
	for i in range(40):
		var got: Array=battle.step(.25,observation);events.append_array(got)
		for e in got:
			if e.kind=="telegraph" and e.pattern==pattern:return events
	return events
func _run()->void:
	var core=CORE.new()
	check(not core.configure(16),"no invented #16")
	check(not core.configure(0),"no #0 boss")
	check(core.configure(1),"Moldfang profile")
	check(core.step(NAN,obs()).is_empty(),"invalid delta rejected")
	check(core.step(.3,obs()).is_empty(),"large delta rejected")
	check(core.step(.2,{}).is_empty(),"observation required")
	var start=core.step(0.0,obs())
	check(contains(start,"telegraph","toxic_brew"),"Moldfang uses brew first")
	var events=ticks(core,5,obs(Vector2(8,0)))
	check(contains(events,"spawn_pool","toxic_brew"),"Brew produces fixed pool")
	check(not contains(events,"player_hit_request","toxic_brew"),"pool can be dodged")
	events=core.step(.25,obs(Vector2(2,0)))
	check(contains(events,"player_hit_request","toxic_brew"),"pool contact hit")
	check(not contains(core.step(.25,obs(Vector2(2,0))),"player_hit_request","toxic_brew"),"no repeated hits per frame")
	events=until_pattern(core,"nearby_cloud",obs(Vector2(7,0)))
	check(contains(events,"telegraph","caustic_fumigation"),"Moldfang uses caustic cloud")
	events=ticks(core,6,obs(Vector2(7,0)))
	check(not contains(events,"player_hit_request","caustic_fumigation"),"outside cloud avoids damage")
	core.configure(1);core.step(0,obs());ticks(core,5,obs(Vector2(8,0)));until_pattern(core,"nearby_cloud",obs());events=ticks(core,6,obs())
	check(contains(events,"player_hit_request","caustic_fumigation"),"nearby cloud resolves")
	check(core.configure(2),"Serpent distinct profile")
	check(contains(core.step(0,obs()),"telegraph","venomous_gaze"),"Serpent gaze first")
	events=ticks(core,7,obs(Vector2(2,0),Vector2.RIGHT,true))
	check(not contains(events,"player_hit_request","venomous_gaze"),"looking away defends gaze")
	core.configure(2);core.step(0,obs());events=ticks(core,7,obs(Vector2(2,0),Vector2.LEFT,false))
	check(not contains(events,"player_hit_request","venomous_gaze"),"line of sight defends gaze")
	core.configure(2);core.step(0,obs());events=ticks(core,7,obs())
	check(contains(events,"player_hit_request","venomous_gaze"),"facing visible serpent triggers gaze")
	check(contains(until_pattern(core,"directed_lunge",obs()),"telegraph","toxic_serpent_strike"),"Serpent strike second")
	events=ticks(core,4,obs(Vector2(0,2)))
	check(not contains(events,"player_hit_request","toxic_serpent_strike"),"lateral strike dodge")
	core.configure(2);core.step(0,obs());ticks(core,7,obs());until_pattern(core,"directed_lunge",obs());events=ticks(core,4,obs())
	check(contains(events,"player_hit_request","toxic_serpent_strike"),"strike resolves frozen aim")
	check(not core.receive_verified_hit(NAN) and core.snapshot().health==100,"invalid hit rejected")
	check(not core.receive_verified_hit(30) and core.snapshot().health==70,"nonlethal hit")
	check(core.receive_verified_hit(70) and core.snapshot().phase==CORE.DEFEATED,"defeat only at zero HP")
	check(not core.receive_verified_hit(99) and core.step(.25,obs()).is_empty(),"no repeat after defeat")
	var game=root.get_node("Game")
	game.reset()
	var main:=MainMock.new();root.add_child(main)
	var a1:=Actor.new(1);main.add_child(a1);var p1:=main.wrap(1,a1)
	var a2:=Actor.new(2);main.add_child(a2);var p2:=main.wrap(2,a2)
	var chain=game.tarot_progression
	var encounter=WRAPPER.new()
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"missing acquired card prevented")
	check(chain.find_first(1,chain.FIRST_SOURCE,game),"actual #1 acquired")
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"missing activation prevented")
	check(chain.activate(1,1,chain.ACTIVATION_SOURCE,game),"actual activation")
	check(not encounter.begin(main,1,1,"invalid"),"wrong entrance prevented")
	main.guest=true
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"guest cannot start")
	main.guest=false
	main.playing=false
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"title/loading cannot begin")
	main.playing=true
	p1.remote=true
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"remote wrapper cannot begin")
	p1.remote=false
	p1.leaving=true
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"leaving wrapper cannot begin")
	p1.leaving=false
	a1.puppet=true
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"puppet cannot start")
	a1.puppet=false
	check(encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"approved chain #1 starts")
	check(not encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"duplicate start")
	check(not encounter.seal(a1),"cannot seal before real defeat")
	check(not encounter.hit_from_authoritative_collision(a2,999),"wrong seat damage rejected")
	check(encounter.snapshot().health==100,"wrong seat did not alter HP")
	check(not encounter.hit_from_authoritative_collision(a1,30),"nonlethal is not defeat")
	check(game.tarot_for(1)==[1] and chain.required_pot_entitlements(1).is_empty(),"nonlethal gives no reward")
	check(encounter.hit_from_authoritative_collision(a1,70),"real zero HP marks actual chain defeat")
	check(game.tarot_for(1)==[1] and chain.required_pot_entitlements(1).is_empty(),"defeat alone gives no reward")
	check(not encounter.seal(a2),"different seat cannot seal")
	check(encounter.seal(a1),"actual defeated encounter can seal")
	check(game.tarot_for(1)==[1,2] and chain.required_pot_entitlements(1)==[1],"existing transaction awards next key and entitlement once")
	check(game.tarot_for(2).is_empty() and game.honey==0,"other seat and ordinary honey unchanged")
	check(not encounter.seal(a1),"repeat seal blocked")
	check(chain.activate(1,2,chain.ACTIVATION_SOURCE,game),"next card activated")
	check(not encounter.begin(main,1,2,"unknown"),"#2 live entrance remains blocked by chain")
	game.reset();chain.find_first(1,chain.FIRST_SOURCE,game);chain.activate(1,1,chain.ACTIVATION_SOURCE,game)
	check(encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"retry encounter")
	a1.controlled=false
	check(encounter.step(.25,obs()).is_empty(),"leaving actor aborts encounter")
	a1.controlled=true
	check(encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"abandon releases chain")
	encounter.hit_from_authoritative_collision(a1,100)
	var progress=chain.save_state();chain.restore(progress,game)
	check(not encounter.seal(a1),"reloaded stale encounter cannot seal")
	encounter.abandon()
	check(game.tarot_for(1)==[1] and chain.required_pot_entitlements(1).is_empty(),"stale victory cannot award")
	# A separate arena instance for the same seat/card after reset must not
	# inherit stale authorizations, even if an old collision arrives late.
	game.reset();chain.find_first(1,chain.FIRST_SOURCE,game);chain.activate(1,1,chain.ACTIVATION_SOURCE,game)
	check(encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"old arena first generation")
	game.reset();chain.find_first(1,chain.FIRST_SOURCE,game);chain.activate(1,1,chain.ACTIVATION_SOURCE,game)
	var newer=WRAPPER.new()
	check(newer.begin(main,1,1,chain.FIRST_ENTRANCE),"new arena fresh generation")
	check(not encounter.hit_from_authoritative_collision(a1,100),"stale collision cannot defeat new generation")
	check(not encounter.seal(a1),"stale seal denied after new generation")
	encounter.abandon()
	check(newer.hit_from_authoritative_collision(a1,100),"stale abandon did not erase new fight")
	check(newer.seal(a1),"new generation seals only own legitimate victory")
	game.reset();chain.find_first(1,chain.FIRST_SOURCE,game);chain.activate(1,1,chain.ACTIVATION_SOURCE,game)
	check(encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"actual roster wrapper starts")
	p1.remote=true
	check(not encounter.hit_from_authoritative_collision(a1,100),"becoming remote aborts local collision")
	p1.remote=false
	check(encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"remote abort clears session")
	var replacement:=Actor.new(1);main.add_child(replacement);p1.pet=replacement
	check(not encounter.hit_from_authoritative_collision(a1,100),"old Pet after roster swap denied")
	check(encounter.begin(main,1,1,chain.FIRST_ENTRANCE),"replacement Pet same seat begins own encounter")
	check(encounter.hit_from_authoritative_collision(replacement,100) and encounter.seal(replacement),"replacement seat actual collision and seal")
	print("Tarot battle and chain adapter: ",passed," PASS; ",failed," FAIL")
	quit(1 if failed else 0)
