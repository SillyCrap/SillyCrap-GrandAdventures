extends SceneTree
## Native actual Pet/Game/DolphinFerry and production board transition.
## Synthetic short flat ports isolate fare/custody; authored Main test
## separately checks an actual geographical port, actual Player records.
class Host extends Node3D:
	var pets:Array=[]
	var players:Array=[]
	var narrator=null
	var guest:=false
	var stiffles
	var larry
	var message:=""
	var offers:Dictionary={}
	func ferry_offer(boat,pet):
		offers[pet]=boat.fare_offer_id(pet);return true
	func ferry_close_offer(_boat,pet):offers.erase(pet)
	func is_playing():return true
	func all_pets():return pets
	func folk_note(text,_at):message=text
var count:=0
var failures:=0
var host:Host
var game
var f
var pets:Array=[]
const STOPS=[Vector3(0,0,0),Vector3(35,0,0),Vector3(35,0,35),Vector3(0,0,35)]
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	count+=1
	if not ok:failures+=1
	print("FARE ","PASS " if ok else "FAIL ",label)
func frames(n:int):
	for i in n:await physics_frame
func floor_at(at:Vector3):
	var body=StaticBody3D.new();var shape=CollisionShape3D.new();var slab=BoxShape3D.new();slab.size=Vector3(17,1,17);shape.shape=slab
	body.position=at+Vector3.DOWN*.5;body.add_child(shape);host.add_child(body)
func actor(slot:int):
	var p=load("res://scripts/pet.gd").new()
	p.setup(load("res://scripts/characters.gd").of(slot),"p%d_"%slot);p.controlled=true
	p.forced={"move":Vector3.ZERO};p.position=Vector3(100+slot,2,0)
	host.add_child(p);p.set_physics_process(false);host.pets.append(p);pets.append(p)
	host.players.append({"pet":p,"slot":slot,"leaving":false,"remote":slot==2})
	return p
func stage(p,spot:Vector3):
	p.global_position=spot;p.velocity=Vector3.ZERO;p.frozen=false
	if p.has_meta("dolphin_ride"):p.remove_meta("dolphin_ride")
func board(p,offset:Vector3):
	stage(p,f.global_transform*offset)
func wallet(values:Array):
	var data={}
	for i in values.size():data[str(i+1)]={"gold":values[i],"honey":i}
	game.restore_wallets(data)
func money()->Array:
	var result=[]
	for i in range(1,6):result.append(game.gold_for(i))
	return result
func dock(stop:int):
	f.at_stop=stop;f.flying=-1.;f.cooldown=0.;f.position=f.dock_saddle(stop);f.rotation=Vector3(0,f._dock_face(stop),0)
func accept_current(boat)->void:
	for p in pets:
		if not boat.fare_offer_id(p).is_empty():boat.accept_fare(p)

func clear_passengers():
	for p in pets:
		f._release_passenger(p);stage(p,Vector3(100,2,0)+Vector3.RIGHT*pets.find(p)*2.)
	f.riders.clear()
func run():
	game=root.get_node("Game")
	host=Host.new();root.add_child(host)
	var lands:=PackedVector3Array()
	for stop in STOPS:
		lands.append(stop+Vector3(0,0,-6));floor_at(lands[-1])
	f=load("res://scripts/props/dolphin_ferry.gd").new().build_circuit(host,PackedVector3Array(STOPS),lands,{"arc_heights":[10.,10.,10.,10.],"berth_yaws":[0.,0.,0.,0.],"dwell":4.})
	host.add_child(f);f.set_physics_process(false)
	for i in range(1,6):actor(i)
	host.stiffles=pets[0];host.larry=pets[1]
	await frames(6)
	wallet([6,5,12,0,6]);dock(0)
	for i in pets.size():board(pets[i],Vector3(-1.6+.8*i,.38,0))
	f._wait_at_dock(.02)
	check(f.flying<0. and f.riders.is_empty() and money()==[6,5,12,0,6] and host.offers.size()==5,"five independent offers require explicit consent before any fare")
	var offers=preload("res://scripts/ui/context_interaction_offers.gd")
	check(offers.choose(pets[0]).is_empty(),"pending fare modal has no duplicate context cue")
	accept_current(f)
	f._update_fare_offers(pets)
	check(offers.choose(pets[0]).get("verb","")=="Wait aboard for departure" and offers.choose(pets[0]).get("action","X")=="" and offers.choose(pets[1]).is_empty(),"funded consent produces AUTO departure hint only for accepted fare")
	check(money()==[6,5,12,0,6] and host.offers.is_empty(),"confirmation alone is not a premature debit")
	f._wait_at_dock(.02)
	check(f.flying>=0. and f.riders.size()==3 and f.rides==1,"real departure accepts only funded seats")
	check(money()==[0,5,6,0,0],"independent six-gold wallets, exact balance accepted, no debit to denied")
	check(pets[1].global_position.distance_to(f.dock_landing(0))<3. and not pets[1].frozen and not pets[3].has_meta("dolphin_ride"),"insufficient seats safely remain on same dock")
	check(host.message.contains("6 gold") and pets[1].speech.text.contains("5"),"explicit insufficient fare via replicated speech")
	check(f.riders.map(func(r):return r[1]).count(f.riders[0][1])==1 and f.riders.map(func(r):return r[1]).count(f.riders[1][1])==1 and pets[0].has_meta("dolphin_ride") and pets[2].frozen and pets[4].frozen,"native separate rider custody")
	f._take_off([pets[0],pets[2],pets[4]])
	check(money()==[0,5,6,0,0] and f.rides==1,"repeat call during departure cannot double charge")
	f._physics_process(f._ride_duration+.01)
	check(f.at_stop==1 and f.flying<0. and f.riders.is_empty() and not pets[2].frozen and pets[2].global_position.distance_to(f.dock_landing(1))<3.,"native physical transition and separate arrival")
	clear_passengers();dock(1)
	board(pets[0],Vector3(-.65,.38,0));board(pets[2],Vector3(.65,.38,0))
	f._wait_at_dock(.02);accept_current(f);f._wait_at_dock(.02)
	check(f.riders.size()==1 and f.riders[0][0]==pets[2] and game.gold_for(3)==0 and f.rides==2,"return/next leg costs another six only for accepted rider")
	f._physics_process(f._ride_duration+.01);clear_passengers();dock(2)
	wallet([8,8,0,0,0])
	var gate:=[false]
	f.set_travel_guard(func(phase,_boat,_from,_to,_riders):return gate[0] if phase=="reserve" else true)
	board(pets[0],Vector3(-.65,.38,0));board(pets[1],Vector3(.65,.38,0))
	f._wait_at_dock(.02);accept_current(f);f._wait_at_dock(.02)
	check(f.flying<0. and f.riders.is_empty() and money()==[8,8,0,0,0],"rejected destination reservation charges nobody")
	gate[0]=true;f._wait_at_dock(.02)
	check(f.riders.size()==2 and money()==[2,2,0,0,0],"successful retry debits local and remote seat once")
	f._physics_process(f._ride_duration+.01);clear_passengers();dock(3)
	# Synchronous wallet change after reservation: abort + refund earlier seat.
	wallet([6,6,0,0,0]);var cancelled:=[false]
	f.set_travel_guard(func(phase,_boat,_from,_to,_rows):
		if phase=="reserve":game.spend_gold(1,2)
		elif phase=="cancel":cancelled[0]=true
		return true)
	board(pets[0],Vector3(-.65,.38,0));board(pets[1],Vector3(.65,.38,0))
	f._wait_at_dock(.02);accept_current(f);f._wait_at_dock(.02)
	check(f.flying<0. and f.riders.is_empty() and money()==[6,5,0,0,0] and cancelled[0],"atomic abort rolls back prior debit and cancels reserved transport")
	f.set_travel_guard(Callable())
	# Explicit decline and leaving in time never cause a deduction or knock.
	f._close_all_fare_offers();clear_passengers();dock(0);wallet([6,6,0,0,0])
	f.cooldown=1.
	board(pets[0],Vector3(0,.38,0));f._wait_at_dock(.02)
	var old_id:String=f.fare_offer_id(pets[0])
	check(not old_id.is_empty() and f.decline_fare(pets[0]) and host.offers.is_empty(),"decline closes exact seat prompt without charge")
	f._wait_at_dock(.5)
	check(not pets[0].frozen and f.flying<0. and game.gold_for(1)==6,"decline grace permits voluntary dismount")
	stage(pets[0],f.dock_landing(0)+Vector3.UP*.6);f._wait_at_dock(.7)
	check(f.riders.is_empty() and game.gold_for(1)==6 and not pets[0].has_meta("ferry_fare_denial"),"voluntary leave in grace never whacked")
	if f.flying>=0.:f._physics_process(f._ride_duration+.01)
	f._close_all_fare_offers();clear_passengers();dock(0);f.cooldown=1.
	board(pets[0],Vector3(0,.38,0));f._wait_at_dock(.02)
	check(not f.fare_offer_id(pets[0]).is_empty() and f.fare_offer_id(pets[0])!=old_id,"new real boarding has a fresh offer nonce")
	f.decline_fare(pets[0]);f._wait_at_dock(2.5)
	check(not pets[0].frozen and pets[0].global_position.distance_to(f.dock_landing(0))<3. and game.gold_for(1)==6,"linger after decline falls back to safe denial while ordinary mayor source absent")
	if f.flying>=0.:f._physics_process(f._ride_duration+.01)
	f._close_all_fare_offers();clear_passengers();dock(0);wallet([6,0,0,0,0]);host.players=[host.players[0]]
	pets[1].controlled=false;pets[1].friend=pets[0]
	for p in pets.slice(2):p.roster_dormant=true
	board(pets[1],Vector3(0,.38,0));f._wait_at_dock(.02)
	check(f.flying>=0. and f.riders.is_empty() and game.gold_for(1)==6,"AI alone does not initiate a free occupied ride")
	f._physics_process(f._ride_duration+.01);clear_passengers();dock(1)
	board(pets[0],Vector3(-.65,.38,0));board(pets[1],Vector3(.65,.38,0));f._wait_at_dock(.02);accept_current(f);f._wait_at_dock(.02)
	check(f.riders.size()==2 and game.gold_for(1)==0 and pets[1].frozen,"solo AI accompanies paying hero with one six-gold debit")
	f._physics_process(f._ride_duration+.01);clear_passengers();dock(2)
	wallet([6,0,0,0,0]);host.guest=true;board(pets[0],Vector3(0,.38,0));f._take_off([pets[0]])
	check(f.flying<0. and game.gold_for(1)==6 and f.riders.is_empty(),"guest cannot initiate wallet mutation")
	host.guest=false
	var cargo=load("res://scripts/props/dolphin_ferry.gd").new().build(host,Vector3(60,0,0),Vector3(60,0,0),Vector3(60,0,0),Vector3(60,0,0))
	host.add_child(cargo);cargo._take_off([pets[0]])
	check(cargo.riders.is_empty() and not cargo.boards(cargo.global_position) and cargo.get_node_or_null("PassengerFare")==null and game.gold_for(1)==6,"scenic cargo remains non-passenger, no debit or fare sign")
	var legacy=load("res://scripts/props/dolphin_ferry.gd").new().build(host,Vector3(80,0,0),Vector3(120,0,0),Vector3(80,0,-6),Vector3(120,0,-6))
	host.add_child(legacy);legacy.set_physics_process(false);stage(pets[0],legacy.global_position+Vector3.UP*.38)
	legacy._wait_at_dock(.01);accept_current(legacy);legacy._wait_at_dock(.01)
	check(legacy.riders.size()==1 and game.gold_for(1)==0,"legacy two-stop genuine ferry also charges exactly six")
	legacy._physics_process(legacy._ride_duration+.01)
	check(legacy.at_stop==1 and not pets[0].frozen and not pets[0].has_meta("dolphin_ride"),"legacy real ride arrives without second fee")
	print("FARE SUMMARY ",count-failures,"/",count)
	quit(0 if failures==0 else 1)
