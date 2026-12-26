extends SceneTree
## Actual dolphin mesh, saddle, Player collision/rig, Game wallets and
## timed offer controller. Mayor Ping's ordinary ram asset is an explicit
## isolated fixture stand-in only; never selected by the production provider.
class Host extends Node3D:
	var pets:Array=[]
	var players:Array=[]
	var narrator=null
	var guest:=false
	var stiffles
	var larry
	var offers:Dictionary={}
	var message:=""
	func is_playing():return true
	func all_pets():return pets
	func folk_note(text,_at):message=text
	func ferry_offer(boat,p):
		offers[p]=boat.fare_offer_id(p);return true
	func ferry_close_offer(_boat,p):offers.erase(p)
var checks:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	checks+=1
	if not ok:failed+=1
	print("GAG ","PASS " if ok else "FAIL ",label)
func run():
	var host=Host.new();root.add_child(host)
	var game=root.get_node("Game")
	# Runtime-loaded test override: this fixture cannot cause Main to
	# mistake Mayor Ping for the owner-authenticated neutral Chuanshan.
	var type:=GDScript.new()
	type.source_code="""extends "res://scripts/props/dolphin_ferry.gd"
func _denial_spec():
 return {"path":"res://assets/models/folk/ram.glb","height":1.10,"turn":0.0,"identity":"QA Mayor Ping stand-in ONLY"}
"""
	assert(type.reload()==OK)
	var stops=PackedVector3Array([Vector3.ZERO,Vector3(40,0,0),Vector3(40,0,40),Vector3(0,0,40)])
	var lands=PackedVector3Array()
	for at:Vector3 in stops:
		var dock:=at+Vector3(0,0,-6);lands.append(dock)
		var floor_=StaticBody3D.new();var cs=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(9,1,7.2)
		cs.shape=box;floor_.position=dock+Vector3.DOWN*.5;floor_.add_child(cs);host.add_child(floor_)
	var f=type.new().build_circuit(host,stops,lands,{"berth_yaws":[0.,0.,0.,0.],"dwell":4.,"arc_heights":[10.,10.,10.,10.]})
	host.add_child(f);f.set_physics_process(false);f.cooldown=0.
	var pets:Array=[]
	# Distinct actual P1/P2/P3 imported characters. P1 has a fare; the
	# two other seats explicitly accept without funds, so one combined
	# shake/cameo must handle them, not duplicate the fee or choreography.
	for i in 3:
		var p=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").of(i+1),"p%d_"%(i+1))
		p.controlled=true;p.forced={"move":Vector3.ZERO}
		p.position=Vector3([1.1,-.8,-.8][i],.12,[.25,-.12,-1.2][i])
		host.add_child(p);p.set_physics_process(false);pets.append(p);host.pets.append(p)
		host.players.append({"pet":p,"slot":i+1,"leaving":false,"remote":false})
	host.stiffles=pets[0];host.larry=pets[1]
	game.restore_wallets({"1":{"gold":6},"2":{"gold":0},"3":{"gold":2}})
	for i in 5:await physics_frame
	var actual=load("res://scripts/props/dolphin_ferry.gd").new()
	actual.main=host;check(actual._denial_spec().is_empty(),"ordinary production provider refuses absent authentic Mayor")
	actual.free()
	f._wait_at_dock(.016)
	check(host.offers.size()==3 and f.riders.is_empty() and game.gold_for(1)==6,"real per-seat prompts before departure")
	for p in pets:f.accept_fare(p)
	f._wait_at_dock(.016)
	var gag=f._fare_gag
	check(is_instance_valid(gag) and f.flying<0. and f.riders.is_empty(),"funded departure held for one bounded denial scene")
	if not is_instance_valid(gag):
		print("GAG failed to start: active body ",is_instance_valid(f.body)," denied positions ",pets.map(func(p):return p.global_position))
		quit(1);return
	check(gag.actor_identity=="QA Mayor Ping stand-in ONLY" and gag._rows.size()==2,"explicit fixture identity with two denied seats, no runtime identity swap")
	check(pets[1].frozen and pets[2].frozen and not pets[0].frozen and game.gold_for(1)==6,"denied actors have cosmetic movement lease; funded player not charged/frozen prematurely")
	pets[1].knocked(Vector3.FORWARD*4.,true)
	pets[2].rig.ragdoll(Vector3.DOWN*3.)
	check(not pets[1].rig.ragdolling and not pets[2].rig.ragdolling,"unrelated attacks cannot detach frozen denial presentation")
	var start_deck:Transform3D=f.get_node("Saddle").global_transform
	var shake:=0.
	var seen_pop:=false
	var seen_bubble:=false
	var peak=[0.,0.]
	var recorded_strikes:=0
	for i in 300:
		await physics_frame
		f._wait_at_dock(.016667)
		if is_instance_valid(gag):
			shake=maxf(shake,absf(f.body.rotation.z))
			seen_pop=seen_pop or gag.performer.visible and gag.performer.position.y>0.
			seen_bubble=seen_bubble or is_instance_valid(gag._bubble) and gag._bubble.get_meta("emote","")=="cop_tsk"
			recorded_strikes=maxi(recorded_strikes,gag.strikes)
		for j in 2:peak[j]=maxf(peak[j],pets[j+1].global_position.y)
		if f.flying>=0.:break
	check(shake>.005 and start_deck.origin.distance_to(f.get_node("Saddle").global_transform.origin)<.05,"small animated dolphin shake without moving physical deck")
	check(seen_pop and seen_bubble and recorded_strikes==2,"mayor pops from below, two real clip strikes, silent cop-face reaction")
	check(peak[0]>1. and peak[1]>1. and not pets[1].frozen and not pets[2].frozen,"both whacked in visible safe arcs and unfrozen")
	check(pets[1].global_position.distance_to(f.lands[0])<3. and pets[2].global_position.distance_to(f.lands[0])<3. and pets[1].global_position.distance_to(pets[2].global_position)>.4,"two distinct same-dock safe landings")
	check(not pets[1].fainted and not pets[2].fainted and not pets[1].death_active and not pets[2].death_active and not pets[1].rig.ragdolling and not pets[2].rig.ragdolling,"no damaging combat/ragdoll/death state")
	check(f.flying>=0. and f.riders.size()==1 and f.riders[0][0]==pets[0] and game.gold_for(1)==0 and game.gold_for(2)==0 and game.gold_for(3)==2,"funded player now boards once, denials never charged")
	f._physics_process(f._ride_duration+.01)
	check(f.at_stop==1 and not pets[0].frozen and game.gold_for(1)==0,"regular service completes normal arrival")
	# Explicit decline is a separate route: a prompt closes, rider may
	# voluntarily get off for 2.4s; lingering triggers the SAME verified
	# show, with no fare and no whack until grace has elapsed.
	game.restore_wallets({"1":{"gold":6},"2":{"gold":6},"3":{"gold":6}})
	f.at_stop=0;f.flying=-1.;f.cooldown=1.;f.position=f.dock_saddle(0);f.rotation=Vector3.ZERO
	pets[0].global_position=Vector3(1.1,.12,.25);pets[1].global_position=Vector3(-.8,.12,-.12)
	pets[2].global_position=Vector3(12.,.1,0)
	f._wait_at_dock(.016)
	check(f.decline_fare(pets[1]) and f.accept_fare(pets[0]) and host.offers.is_empty(),"decline releases modal immediately, paid neighbor consent separate")
	for i in 95:
		await physics_frame;f._wait_at_dock(.016667)
	check(f.flying<0. and not is_instance_valid(f._fare_gag) and not pets[1].frozen and game.gold_for(1)==6 and game.gold_for(2)==6,"grace before whack: no input freeze and no fee")
	for i in 65:
		await physics_frame;f._wait_at_dock(.016667)
		if is_instance_valid(f._fare_gag):break
	check(is_instance_valid(f._fare_gag) and pets[1].frozen and not pets[0].frozen,"declined rider who stays after grace triggers genuine gag")
	var second=f._fare_gag
	var count_second:=0
	for i in 180:
		await physics_frame;f._wait_at_dock(.016667)
		if is_instance_valid(second):count_second=maxi(count_second,second.strikes)
		if f.flying>=0.:break
	check(count_second==1 and not pets[1].frozen and pets[1].global_position.distance_to(f.lands[0])<3. and game.gold_for(2)==6 and game.gold_for(1)==0,"late declined rider whacked once at source; paying neighbor departs")
	print("GAG SUMMARY ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
