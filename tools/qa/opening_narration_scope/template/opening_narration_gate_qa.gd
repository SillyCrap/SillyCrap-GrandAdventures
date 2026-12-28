extends Node
const GATE=preload("res://scripts/story/voice_scene_gate.gd")
const CHAPTER=preload("res://scripts/opening_chapter_state.gd")
const ROUTE=preload("res://scripts/opening_chapter_route.gd")
const NARRATOR=preload("res://scripts/narrator.gd")
const MAIN=preload("res://fixture_main.gd")
const NET=preload("res://fixture_net.gd")
const HERO=preload("res://fixture_hero.gd")
const SPEECH=preload("res://fixture_speech.gd")
const QUEEN_ACTOR=preload("res://scripts/npc.gd")
class Seat extends Node:
	var slot=1
	var remote=false
	var leaving=false
	var pet
	var view
	var cam=null
class Folk extends Node:
	var by_name:Dictionary={}
var checks=0
var failed=0
@onready var root=get_tree().root
func _ready():run.call_deferred()
func check(ok:bool,title:String):
	checks+=1
	if ok:print("PASS ",title)
	else:failed+=1;push_error(title)
func advance(stage:String):
	Game.opening_chapter.restore({"version":1,"stage":stage,"route_leg":0})
func make_main(parent:Node,guest:=false):
	var m=MAIN.new();m.name="Main";m.guest=guest;parent.add_child(m)
	var net=NET.new();net.name="Net";m.add_child(net);net.main=m;m.net=net
	var hud=CanvasLayer.new();m.add_child(hud)
	var n=NARRATOR.new().setup(m,hud);m.add_child(n);n.set_process(false)
	var s=Seat.new();m.add_child(s)
	s.pet=HERO.new();m.add_child(s.pet)
	s.pet.speech=SPEECH.new();s.pet.add_child(s.pet.speech)
	s.view=Control.new();hud.add_child(s.view)
	m.players.append(s);m.stiffles=s.pet;m.larry=s.pet
	return [m,n,s]
func run():
	AudioServer.add_bus();AudioServer.set_bus_name(AudioServer.bus_count-1,"Voice")
	var setup=make_main(root)
	var m=setup[0];var n=setup[1];var seat=setup[2]
	Game.opening_chapter.reset()
	check(not GATE.quest_narration_ready(m,Game.opening_chapter),"fresh dormant closes spoiler narration")
	for stage in [CHAPTER.AMBUSH,CHAPTER.QUEEN]:
		advance(stage)
		for b in ["start","honey1","bear","bearwin","cat","heist","bee_cave","pot1","honey_bog","mine","job_delivery","job_hat","hint_nudge","map1","at_golden_chasm"]:
			check(not n.beat(b) and not n.said.has(b) and not n.voiced.has(b),stage+" blocks "+b+" without consuming")
	check(n.beat("home_out") and n.beat("terrace"),"ordinary home and travel banter remain")
	n.queue.clear()
	check(n.beat("power_honey") and n.beat("hint_puzzle_size"),"active pickup and actual puzzle feedback remain")
	n.queue.clear()
	n.lost_t=555.;n.hints=4;n._guide(99.)
	check(n.lost_t==0. and n.hints==0 and n.queue.is_empty(),"pre-intro guide resets cadence and never queues")
	m.split=true
	check(not n._seat_beat("job_delivery",seat.pet,"") and n.local_queue.is_empty() and n.local_panels.is_empty(),"split direct seat path cannot flash spoiler")
	m.split=false
	# Simulate a stale accepted earlier save's queue and active caption before
	# this chapter's state is observed again; unrelated queued banter survives.
	n.queue=[["spoiler",null,"","honey1","honey1"],["ordinary",null,"","terrace","terrace"]]
	n.local_queue=[{"beat":"job_hat"},{"beat":"home_out"}]
	n.local_panels[1]={"panel":PanelContainer.new(),"until":20.,"beat":"job_hat"}
	seat.view.add_child(n.local_panels[1].panel)
	n.bar.show();n._active_beat="honey1";n.busy_until=100
	n._discard_blocked_story()
	check(n.queue.size()==1 and n.queue[0][4]=="terrace" and n.local_queue.size()==1 and n.local_queue[0].beat=="home_out","purge queued story only")
	check(not n.bar.visible and not n.local_panels[1].panel.visible and n.busy_until==n.clock,"purge stale active shared and seat captions")
	n.queue.clear();n.local_queue.clear()
	# Real chapter completion endpoint used by normal finish and explicit skip.
	# Actor is a narrow fixture at the exact authored gate, no full-world claim.
	var chapter=Game.opening_chapter
	m.play=true
	seat.pet.position=ROUTE.QUEEN_ANCHOR
	var queen=QUEEN_ACTOR.new();m.add_child(queen);queen.position=ROUTE.QUEEN_ANCHOR
	m.folk=Folk.new();m.add_child(m.folk);m.folk.by_name["Queen Bee"]=queen
	var token=chapter._new_claim(m,CHAPTER.QUEEN,seat.pet)
	chapter._claim.presenter=queen.get_instance_id()
	m.in_cutscene=true
	check(not n.beat("honey1") and not n.beat("home_again"),"existing cinematic mute still blocks all ambient")
	check(chapter.complete_scene(m,Game,queen,CHAPTER.QUEEN,token) and chapter.stage()==CHAPTER.MAYOR,"native Queen completion/skip endpoint enters Mayor")
	check(not n.beat("honey1"),"completed stage cannot speak while cinematic releases")
	m.in_cutscene=false;m.play=false
	check(n.queue.is_empty() and n.local_queue.is_empty(),"no stale pre-intro queue replays at finish")
	check(n.beat("honey1"),"fresh honey event is eligible after intro")
	n._process(.01)
	check(n.recorded==1 and is_instance_valid(n.player) and n.player.stream!=null and n.bar.visible,"actual recorded honey OGG plays with subtitle")
	n._answer("honey1",seat.pet,.07)
	advance(CHAPTER.QUEEN);n._process(.01)
	check(not n.bar.visible and n.player.stream==null,"load unfinished intro stops current spoiler playback")
	advance(CHAPTER.MAYOR)
	await get_tree().create_timer(.12).timeout
	check(seat.pet.speech.answers.is_empty(),"previous in-flight answer cannot leak after intro")
	check(not n.beat("start"),"resuming an enrolled campaign does not replay old title exposition")
	# A previously voiced local line can schedule an answer without occupying
	# the shared audio lane. Invalidate just this story answer after relock.
	n._active_beat="terrace"
	n._answer("honey1",seat.pet,.07)
	n._answer("terrace",seat.pet,.07)
	advance(CHAPTER.QUEEN);n._discard_blocked_story()
	advance(CHAPTER.MAYOR)
	await get_tree().create_timer(.12).timeout
	check(seat.pet.speech.answers==["I climb with dignity."],"unvoiced story answer cannot leak while independent banter remains")
	for stage in [CHAPTER.MAYOR,CHAPTER.JOURNEY,CHAPTER.REVEAL,CHAPTER.COMPLETE]:
		advance(stage)
		check(GATE.quest_narration_ready(m,Game.opening_chapter),"saved "+stage+" restores eligible")
	Game.opening_chapter.restore(null)
	check(Game.opening_chapter.stage()==CHAPTER.LEGACY and GATE.quest_narration_ready(m,Game.opening_chapter),"old save explicitly legacy remains playable")
	check(n.beat("start"),"legacy title exposition remains available")
	# Actual authoritative ENet RPC over two SceneMultiplayer roots. The
	# receiving functions are copied byte-for-byte from staged NetCoop.
	var host_root=Node.new();host_root.name="HostWire";root.add_child(host_root)
	var client_root=Node.new();client_root.name="GuestWire";root.add_child(client_root)
	var hs=make_main(host_root);var gs=make_main(client_root,true)
	var hn=hs[0].net;var gn=gs[0].net;var guest_n=gs[1]
	var api1=SceneMultiplayer.new();var api2=SceneMultiplayer.new()
	get_tree().set_multiplayer(api1,host_root.get_path());get_tree().set_multiplayer(api2,client_root.get_path())
	var server=ENetMultiplayerPeer.new();var client=ENetMultiplayerPeer.new()
	check(server.create_server(29763,1)==OK,"actual ENet host opens")
	api1.multiplayer_peer=server
	check(client.create_client("127.0.0.1",29763)==OK,"actual ENet guest connects")
	api2.multiplayer_peer=client
	for i in 500:
		if api1.get_peers().size()==1:break
		await get_tree().process_frame
	check(api1.get_peers().size()==1,"real guest authenticated on host")
	check(not guest_n.beat("honey1"),"guest fails closed despite legacy local Game")
	if api1.get_peers().size()==1:
		var peer=api1.get_peers()[0]
		advance(CHAPTER.QUEEN)
		hn.rpc_id(peer,"_opening_state",1,{"status":"2 / 5","quest_narration_ready":GATE.quest_narration_stage_ready(Game.opening_chapter)},[],[])
		for i in 100:
			if gn._opening_revision==1:break
			await get_tree().process_frame
		check(gn._opening_revision==1 and not gn.guest_quest_narration_ready and not guest_n.beat("honey1"),"actual pre-intro authority packet stays closed")
		advance(CHAPTER.MAYOR)
		hn.rpc_id(peer,"_opening_state",2,{"status":"3 / 5","quest_narration_ready":GATE.quest_narration_stage_ready(Game.opening_chapter)},[],[])
		for i in 100:
			if gn._opening_revision==2:break
			await get_tree().process_frame
		check(gn._opening_revision==2 and gn.guest_opening=={"status":"3 / 5"} and guest_n.beat("honey1"),"actual post-intro authority packet unlocks guest and strips UI field")
		hn.rpc_id(peer,"_opening_state",1,{"quest_narration_ready":false},[],[])
		for i in 10:await get_tree().process_frame
		check(gn.guest_quest_narration_ready,"stale older revision cannot relock guest")
		hn.rpc_id(peer,"_opening_state",3,{"quest_narration_ready":"true"},[],[])
		for i in 100:
			if gn._opening_revision==3:break
			await get_tree().process_frame
		check(not gn.guest_quest_narration_ready,"malformed permission fails closed")
		Game.opening_chapter.restore(null)
		hn.rpc_id(peer,"_opening_state",4,{"quest_narration_ready":GATE.quest_narration_stage_ready(Game.opening_chapter)},[],[])
		for i in 100:
			if gn._opening_revision==4:break
			await get_tree().process_frame
		check(gn.guest_quest_narration_ready and gn.guest_opening.is_empty(),"legacy host explicit permission without fake UI journal")
		gn._clear_opening_guest()
		check(not gn.guest_quest_narration_ready and gn.guest_opening.is_empty(),"disconnect resets permission")
	client.close();server.close()
	print("OPENING NARRATION QA ",checks-failed,"/",checks)
	get_tree().quit(1 if failed else 0)
