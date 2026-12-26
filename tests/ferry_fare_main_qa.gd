extends SceneTree
## Actual assembled Main, actual Cloud passenger circuit, actual local
## Player plus host-side remote Player record. Remote transport/speech
## is delegated to existing NetCoop; this is not a two-process LAN test.
var tests:=0
var failed:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
	tests+=1
	if not ok:failed+=1
	print("MAIN FARE ","PASS " if ok else "FAIL ",label)
func frames(n:int):
	for i in n:await physics_frame
func stage(p,spot:Vector3):
	p.global_position=spot;p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
func prepare(boat):
	boat.flying=-1.;boat.at_stop=0;boat.cooldown=1000.
	boat.position=boat.dock_saddle(0);boat.rotation=Vector3(0,boat._dock_face(0),0)
func run():
	var m=load("res://scenes/main.tscn").instantiate()
	m.force_mobile_budget=true;root.add_child(m);current_scene=m
	while m.pause==null or not m.is_processing():await process_frame
	m.start(0,0)
	var p1=m.player(1).pet
	var remote=m.join(2,302)
	if remote==null:check(false,"actual host-side remote seat admission");quit(1);return
	var p2=remote.pet
	check(remote.remote and p2.controlled and not p2.puppet and m.player(2)==remote,"actual host-side remote player identity")
	var g=root.get_node("Game")
	g.restore_wallets({"1":{"gold":6,"honey":8},"2":{"gold":5,"honey":7}})
	var boat=m.level.ridge.ferry
	var other=m.level.gloom.ferry
	other.set_physics_process(false)
	prepare(boat)
	stage(p1,boat.dock_saddle(0)+Vector3(-.75,.38,0))
	stage(p2,boat.dock_saddle(0)+Vector3(.75,.38,0))
	await frames(24)
	check(p1.is_on_floor() and p2.is_on_floor(),"two real players stand on actual Cloud saddle")
	check(not boat.fare_offer_id(p1).is_empty() and not boat.fare_offer_id(p2).is_empty(),"actual independent local and remote fare offers")
	boat.accept_fare(p1);boat.accept_fare(p2)
	boat.cooldown=.02
	await frames(12)
	check(boat.riders.size()==1 and boat.riders[0][0]==p1 and p1.frozen and not p2.frozen,"actual ferry admits local player and ejects unfunded remote")
	check(g.gold_for(1)==0 and g.gold_for(2)==5 and g.honey_for(1)==8 and g.honey_for(2)==7,"exact six from local wallet only")
	check(p2.speech.text.contains("6 gold") and p2.global_position.distance_to(boat.dock_landing(0))<3.,"remote-facing denial speech and real Cloud safe dismount")
	boat._take_off([p1,p2])
	check(g.gold_for(1)==0 and g.gold_for(2)==5,"same physical departure not charged twice")
	# Drive the actual production controller to its arrival, then restore
	# the Cloud staging point for a separate remote-player departure.
	boat._physics_process(boat._ride_duration+.01)
	check(boat.at_stop==1 and boat.riders.is_empty() and not p1.frozen,"actual West arrival ends custody without another charge")
	g.add_gold(1,2)
	prepare(boat)
	stage(p1,boat.dock_saddle(0)+Vector3(-.75,.38,0))
	stage(p2,boat.dock_saddle(0)+Vector3(.75,.38,0))
	await frames(24)
	boat.accept_fare(p1);boat.accept_fare(p2)
	boat.cooldown=.02;await frames(12)
	check(boat.riders.size()==1 and boat.riders[0][0]==p2 and p2.frozen and not p1.frozen,"funded remote now actually boards, unfunded host remains")
	check(g.gold_for(1)==0 and g.gold_for(2)==0,"remote charged from its own seat purse")
	check(boat.get_node_or_null("PassengerFare").text.contains("6 GOLD"),"actual physical fare signage")
	boat._physics_process(boat._ride_duration+.01)
	check(boat.at_stop==1 and not p2.frozen and p2.global_position.distance_to(boat.dock_landing(1))<3.,"actual remote passenger lands at West")
	print("MAIN FARE SUMMARY ",tests-failed,"/",tests)
	quit(0 if failed==0 else 1)
