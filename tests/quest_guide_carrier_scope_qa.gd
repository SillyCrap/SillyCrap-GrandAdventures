extends "res://tests/context_interaction_prompt_qa.gd"
## Real quest carrier policy, purchased guide, authored delivery actors,
## live journal projection, and native completion with disposable wallets.
class GuestNet extends Node:
	func is_guest()->bool:return true
var JOURNAL:Script
func run():
	JOURNAL=load("res://scripts/pause_adventure.gd")
	var board:=Board.new();board.name="Main";root.add_child(board);board.level=Level.new();board.add_child(board.level)
	var game=root.get_node("Game");game.bind_pad(1,-1);game.bind_pad(2,-1);game.restore_wallets({});game.add_gold(6,1)
	var s1:=create_seat(board,1,Vector3(0,0,0));var p1=s1.pet
	board.folk=load("res://tests/bear_cheeks_lan_fixture_folk.gd").new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	var abbot=board.folk._add({"name":"Abbot Gyal","role":"monk","model":"belton","height":1.35,"at":Vector3(20.,0.,0.),"voice":"belton","vary":false});abbot.set_physics_process(false)
	var bo=board.folk._add({"name":"Innkeeper Bo","role":"pass","model":"ram","height":1.1,"at":Vector3(10.,0.,0.),"voice":"ram","vary":false});bo.set_physics_process(false)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	board.quests=load("res://scripts/quests.gd").new().setup(board);board.add_child(board.quests);board.quests.set_process(false)
	var q=board.quests
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass);board.quest_compass.set_process(false)
	var c=board.quest_compass
	await process_frame;await physics_frame
	q.restore({"delivery":{"stage":"on","seat":2}});q._sync_carriers()
	var r:Dictionary=JOURNAL.ordinary_jobs_projection(board,1)
	check(q._job_pet("delivery")==p1 and r.jobs.size()==1 and r.jobs[0].detail.contains("covering Player 2") and r.cargo.has("Bo's honey crate"),"actual fallback authority and journal cargo agree with P1 covering absent P2")
	check(not c.can_track(1,"delivery"),"guide stock still purchase only")
	c.credit_purchase(1);c.credit_purchase(1)
	check(c.can_track(1,"delivery") and not c.can_track(1,"hat"),"actual fallback carrier can buy guide for accepted delivery, not unknown job")
	var selected:bool=c.select_quest(1,"delivery")
	check(selected and c.available_fragments(1)==1 and c.available_fragments(2)==0,"purchase spends exactly one of owning P1 stock")
	check(c.selected_quest(1)=="delivery" and c.target_position(1,"delivery").is_equal_approx(abbot.global_position),"paid guide points at genuine original Abbot")
	var saved_before:Dictionary=c.to_save()
	check(saved_before.get("covering",{}).get("1")==2,"paid cover save records original assigned seat, not ownership transfer")
	board.folk.remove_child(abbot);c._process(.016)
	check(c.selected_quest(1).is_empty() and c.saved_quest(1)=="delivery" and c.available_fragments(1)==1,"temporarily unloaded real receiver keeps paid reservation")
	board.folk.add_child(abbot);c._process(.016)
	check(c.selected_quest(1)=="delivery" and c.available_fragments(1)==1,"receiver returns without repurchase")
	var s2:=create_seat(board,2,Vector3(10,0,1));var p2=s2.pet
	await process_frame;await physics_frame
	q._sync_carriers();c._process(.016)
	check(q._job_pet("delivery")==p2 and c.selected_quest(1).is_empty() and not c.target_position(1,"delivery").is_finite(),"returning P2 regains actual crate; P1 guide stops revealing objective")
	check(c.saved_quest(1)=="delivery" and c.available_fragments(1)==1 and not c.can_track(1,"delivery"),"paid P1 cover guide waits instead of disappearing or charging again")
	var saved_waiting:Dictionary=c.to_save()
	var malformed:Dictionary=saved_waiting.duplicate(true);malformed.covering["1"]="2"
	c.restore(malformed,0);c._process(.016)
	check(c.saved_quest(1).is_empty() and c.available_fragments(1)==1,"malformed cover metadata cannot reserve another seat's active objective")
	c.restore(saved_waiting,0);c._process(.016)
	check(c.saved_quest(1)=="delivery" and c.selected_quest(1).is_empty() and c.available_fragments(1)==1,"waiting paid cover survives save/restore")
	board.players.erase(s2);p2.controlled=false;q._sync_carriers();c._process(.016)
	check(q._job_pet("delivery")==p1 and c.selected_quest(1)=="delivery" and c.available_fragments(1)==1,"same paid guide resumes automatically when P1 covers again")
	# Use actual existing native Quest press and reward, not a guide callback.
	p1.global_position=abbot.global_position+Vector3(.6,0,0);q._sync_carriers();q._update_offer_art()
	check(OFFERS.choose(p1).get("verb","")=="Finish quest: Abbot Gyal","actual delivery return has step-specific interaction")
	p1.power_t+=1.;Input.action_press("p1_interact");await physics_frame
	var input:Dictionary=p1._read_input();load("res://scripts/powers.gd").steer(p1,input,.016);q._local_press(p1);Input.action_release("p1_interact")
	c._process(.016);var after:Dictionary=JOURNAL.ordinary_jobs_projection(board,1)
	check(input.interact and q.state.delivery=="done" and game.gold_for(1)==10 and game.gold_for(2)==0,"actual original quest completion pays only genuine finishing seat once")
	check(after.jobs.size()==1 and after.jobs[0].status=="Completed" and after.cargo.is_empty() and JOURNAL.ordinary_jobs_projection(board,2).jobs.is_empty(),"actual journal marks reward collected for the finishing seat and clears cargo")
	check(c.saved_quest(1).is_empty() and c.selected_quest(1).is_empty() and c.available_fragments(1)==1,"completed objective clears guide without refund or duplicate purchase")
	q.restore({"delivery":{"stage":"on","seat":2,"remote":true}});q._sync_carriers();c._process(.016)
	check(q._job_pet("delivery")==null and not c.can_track(1,"delivery") and not c.select_quest(1,"delivery") and c.available_fragments(1)==1,"remote claim cannot be inherited or revealed by local fallback")
	# Old assigned-seat saves remain supported independently of cover metadata.
	q.restore({"delivery":{"stage":"on","seat":1}});q._sync_carriers();c.restore({"stocks":{"1":1},"purchased":{"1":2},"tracked":{"1":"delivery"},"purchase_only":true},0);c._process(.016)
	check(c.selected_quest(1)=="delivery" and c.available_fragments(1)==1,"legacy assigned paid guide reattaches without second debit")
	# Other fallback job targets use the same real carrier policy; neither
	# strict remote nor unaccepted objectives reveal their locations.
	c.clear_quest(1)
	var wen=board.folk._add({"name":"Old Wen","role":"pass","model":"ram","height":1.1,"at":Vector3(32.,0.,0.),"voice":"ram","vary":false});wen.set_physics_process(false)
	q.restore({"hat":{"stage":"on","seat":3,"recovered":true}});q._sync_carriers()
	check(q._job_pet("hat")==p1 and c.can_track(1,"hat") and c.target_position(1,"hat").is_equal_approx(wen.global_position),"recovered hat cover points at actual Old Wen")
	var rocco=board.folk._add({"name":"Ringside Rocco","role":"pass","model":"ram","height":1.15,"at":Vector3(42.,0.,0.),"voice":"ram","vary":false});rocco.set_physics_process(false)
	q.rocco_job.referee=rocco;q.rocco_job.restore(2,3)
	check(c.can_track(1,"rocco") and c.target_position(1,"rocco").is_equal_approx(rocco.global_position),"Rocco fallback return points at actual registered referee")
	q.rocco_job.remote_claim=true;check(not c.can_track(1,"rocco") and not c.target_position(1,"rocco").is_finite(),"remote referee claim remains private")
	board.guest=true;board.net=GuestNet.new();board.add_child(board.net);p1.puppet=true
	c.apply_remote_view({"chosen":"story","target":Vector3(50,1,0),"count":1});c._process(.016)
	check(is_instance_valid(c._guest_marker) and c._guest_marker.visible,"native authenticated guest presentation shows supplied target")
	s1.leaving=true;c._process(.016)
	check(not c._guest_marker.visible,"leaving guest seat immediately hides stale compass marker")
	print("QUEST GUIDE CARRIER SCOPE ",passed,"/",passed+failed)
	board.queue_free();await process_frame;await process_frame;quit(int(failed>0))
