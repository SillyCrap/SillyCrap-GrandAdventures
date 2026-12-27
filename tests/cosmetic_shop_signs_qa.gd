extends SceneTree
## Actual authored lowland market, native high-market porch collision, and authenticated ENet viewers.
var role:String
var sync_dir:String
var board
var net
var checks:=0
var failed:=0
class FlatHigh:
	extends Node3D
	func land_face_y(_x:float,_z:float)->float:return 0.
class Level:
	extends Node3D
	var ice
	var high:Node3D
	var campfires:Array=[]
	var mine
class Seat:
	var slot:int
	var pet:Node3D
	var remote:=false
	var leaving:=false
	var view:=Control.new()
	var cam
	var tag:=Label.new()
	var hold:=0.
	var device:=-1
class Cam:
	var yaw:=0.
	var pending_drag:=Vector2.ZERO
	var menu_input_blocked:=false
	func follow(_p):pass
class Swap:
	static func swap(_a,_b):pass
	static func stand_in(_p):return null
class SlugModel:
	extends Node3D
	var swig:=0.
	func pose(_a,_b,_c,_d):pass
class Board:
	extends Node3D
	const HONEY_SWAP=Swap
	var net
	var stiffles
	var players:Array=[]
	var extra_pets:Array=[]
	var state:=1
	var guest:=false
	var level:=Level.new()
	var exploration_map
	var narrator
	var hud
	var touch
	var weather
	var folk
	var story
	var quest_compass
	var quests
	var in_cutscene:=false
	func is_playing():return state==1
	func has_mirror_assignments():return false
	func menu_for(_slot):return null
	func _layout(_b):pass
	var fare_gate
	func _refresh_menu_pause():
		for seat in players:
			seat.pet.menu_input_blocked=ferry_input_blocked(seat.slot)
	func ferry_input_blocked(slot):return fare_gate and fare_gate.blocks(slot)
	func ferry_wire_offer(_p):return []
	func ferry_receive_offer(_row):pass
	func ferry_remote_reply(p,id,accept):return fare_gate.reply_remote(p,id,accept)
	func consume_menu_back(_slot):pass
	func _flash(_s):pass
	func all_pets():return players.map(func(s):return s.pet)+extra_pets
	func player(slot):
		for s in players:
			if s.slot==slot:return s
		return null
	func free_slot():
		for slot in range(1,6):
			if player(slot)==null:return slot
		return -1
	func make_pet(n:String,at:Vector3):
		var p=load("res://scripts/pet.gd").new()
		p.setup(load("res://scripts/characters.gd").named(n),"p1_")
		p.controlled=true
		add_child(p);p.global_position=at;p.set_physics_process(false)
		return p
	func join(slot:int,device:=0):
		var s:=Seat.new();s.slot=slot;s.remote=device>=300
		s.pet=make_pet(["Stiffles","Walter","Ralph"][mini(slot-1,2)],Vector3(100.,.025,-276.))
		s.pet.prefix="p%d_"%slot;s.cam=Cam.new()
		add_child(s.view);s.view.size=Vector2(640,400);add_child(s.tag);players.append(s)
		if slot==1:stiffles=s.pet
		return s
	func leave(s):
		players.erase(s);s.pet.queue_free()
	func puppet_pet(n:String):
		for p in all_pets():
			if p.char_name==n:return p
		var p=make_pet(n,Vector3(100.,.025,-276.));extra_pets.append(p);return p
	func become_guest(n):
		guest=true
		var seat=player(1)
		var previous=seat.pet
		var p=puppet_pet(n)
		if p!=previous:
			extra_pets.erase(p);previous.controlled=false;previous.puppet=true;extra_pets.append(previous);seat.pet=p
		p.puppet=true
	func stop_being_guest():guest=false
func _initialize():run.call_deferred()
func check(ok:bool,what:String):
	checks+=1
	if not ok:failed+=1;push_error("FAIL "+what)
	else:print("PASS "+what)
func mark(s:String):
	var f=FileAccess.open(sync_dir.path_join(s),FileAccess.WRITE);f.store_string(s)
func exists(s:String)->bool:return FileAccess.file_exists(sync_dir.path_join(s))
func wait_for(c:Callable,seconds:=18.):
	var start:=Time.get_ticks_msec()
	while not c.call() and Time.get_ticks_msec()-start<seconds*1000:
		await process_frame
	return c.call()
func make_board():
	board=Board.new();board.name="Board";root.add_child(board);board.add_child(board.level)
	var low:=Node3D.new();low.name="LanternTown";board.level.add_child(low)
	low.add_child(LAND.land().build())
	load("res://scripts/world/lantern_town.gd").build(low,LAND.ground_y)
	# Actual high-market porch geometry and exact native baked terrain in
	# the local scope. LAN scenario uses the actual Lantern site only.
	if role=="local":build_high()
	else:
		var high:=FlatHigh.new();board.add_child(high);board.level.high=high
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)
	var fixture:=GDScript.new()
	fixture.source_code="""extends "res://scripts/folk.gd"
func _ready():pass
"""
	assert(fixture.reload()==OK)
	board.folk=fixture.new().setup(board);board.add_child(board.folk);board.folk.set_process(false)
	var plan=load("res://scripts/high_lake_market_plan.gd")
	for name_ in ["Pipkin","Mittens McSpool"]:
		for j in plan.VENDORS.size():
			var spec=plan.VENDORS[j]
			if spec[0]!=name_:continue
			var index:int=plan.MARKET_SELLERS[j]
			var at:Vector3=plan.seller(index);at.y=plan.DECK_Y+.014
			var merchant=board.folk._add({"name":spec[0],"role":"keeper","model":spec[1],"voice":spec[2],"calls":spec[3],"height":spec[4],"at":at,"roam":.18,"speed":.72,"vary":false})
			merchant.set_process(false);merchant.set_physics_process(false)
	var noodles_at:Array=load("res://scripts/world/lantern_yard.gd").seller("noodles")
	var noodles=board.folk._add({"name":"Noodles","role":"keeper","model":"rat","height":.90,"at":noodles_at[0],"voice":"rat","pitch":.95,"roam":.12,"face":noodles_at[1],"calls":"noodles"})
	noodles.set_process(false);noodles.set_physics_process(false)
	board.story=load("res://scripts/story.gd").new().setup(board);board.add_child(board.story);board.story.set_process(false)
	var piece=board.story._piece(Vector3(120.,10.,-254.));piece.set_meta("map_index",0);board.add_child(piece);board.story.pieces.append(piece);board.story._guest_bear_initialized=true
	board.quest_compass=load("res://scripts/quest_compass.gd").new().setup(board);board.add_child(board.quest_compass)
	board.folk.cosmetic_signs.set_process(false);board.folk.cosmetic_signs.set_physics_process(false)






const SIG:=preload("res://scripts/cosmetic_shop_signs.gd")
const W:=preload("res://scripts/cosmetic_wardrobe.gd")
const LAND:=preload("res://scripts/world/lantern_land.gd")
const ROCK:=preload("res://scripts/world/mountain_rock.gd")
const SKIN:=preload("res://scripts/land/skin.gd")
const BALLOON:="lantern_party_balloon"
const HELMET:="walter_cloud_helmet"
const BOOTS:="ralph_squeak_boots"
const KEY:="Noodles::lantern_party_balloon"

func build_high():
	var high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";board.level.high=high;board.level.add_child(high)
	high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
	high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var body:=StaticBody3D.new();body.name="Ground";land.add_child(body);body.add_to_group("land")
	var it=high.rock.land();var count:=0
	var bounds:=Rect2(-90.,-880.,32.,40.)
	for q in high.rock.cells:
		var a:AABB=q[0].get_aabb()
		if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(bounds):continue
		SKIN.show(land,body,q,it.skin(),SKIN.CELL*high.rock.step);count+=1
	high.add_child(load("res://scripts/props/high_lake_shops.gd").new().build(high))
	print("ACTUAL HIGH SHOPS + ",count," NATIVE TERRAIN CELLS")

func actual_theft(ledger)->bool:
	var catalog:Dictionary=ledger._catalog.duplicate(true)
	var choices:Array[String]=[]
	for item in catalog:
		if catalog[item].stealable:choices.append(item)
	choices.sort()
	var seed_:int=1
	for i in range(1,10000):
		ledger.configure(catalog,i,100)
		if choices[ledger._roll(1,"choice")%choices.size()]==KEY:seed_=i;break
	ledger.configure(catalog,seed_,100)
	var out:Array=[]
	for i in 300:out.append_array(ledger.advance(1.,true,true))
	return out==[KEY] and ledger.status(KEY).cause=="thief"

func at_shop(p,id:String):
	var keeper=board.folk.by_name[W.CATALOG[id].vendor]
	p.global_position=keeper.global_position+Vector3(.45,0.,.45)
func row(id:String)->Dictionary:
	return board.folk.cosmetic_signs.live.get(id,{})
func poster(id:String):
	return row(id).get("notice")
func tick(t:float):
	board.folk.cosmetic_signs._process(t)
func poll():
	board.folk.cosmetic_signs.poll()

func local_checks(g):
	var signs=board.folk.cosmetic_signs
	var p=board.player(1).pet
	var ledger=board.folk.shop_stock
	var space:PhysicsDirectSpaceState3D=board.get_world_3d().direct_space_state
	# All three exact native locations tested on original ground/porches.
	for id in W.IDS:
		var site:Transform3D=SIG.location(id)
		var fit:Dictionary=SIG.supported(space,site)
		print("FIT ",id," ",site.origin," ",fit)
		check(not fit.is_empty(),"exact native supported and unobstructed sign site "+id)
		at_shop(p,id);poll()
		var r:=row(id)
		check(not r.is_empty() and r.root.find_children("*","MeshInstance3D",true,false).size()>0 and r.root.find_children("*","CollisionObject3D",true,false).is_empty(),"actual native 3D sign with no movement collider "+id)
		if not r.is_empty():
			check(r.marker.name=="PosterMount" and r.marker.get_parent()!=r.root and is_equal_approx(r.marker.position.y,.402),"real lower mount on sale sign "+id)
		p.global_position=Vector3(150,10,-250.);poll()
		check(not signs.live.has(id),"distant viewer releases sign meshes "+id)
		await process_frame
	at_shop(p,BALLOON);poll()
	check(not row(BALLOON).is_empty() and not is_instance_valid(poster(BALLOON)),"normal sign has no false wanted notice")
	ledger._empty(KEY,"sold_out");poll()
	check(not is_instance_valid(poster(BALLOON)),"ordinary sold-out never blames Thief Cat")
	check(actual_theft(ledger),"actual seeded global ledger theft selects this wearable")
	poll()
	var r:=row(BALLOON)
	var n=poster(BALLOON)
	check(is_instance_valid(n) and r.phase=="arrive" and n.position.length()>.5,"wind-driven paper appears off the sale sign")
	if is_instance_valid(n):
		check(n.get_meta("source_art")=="res://assets/scenery/two_spoons/thief_cat_wanted.jpg" and n.get_parent()==r.marker and n.find_child("WeatheredTimberBacking",true,false)==null,"authentic artist paper sticks to same integrated sign, no duplicate board")
		tick(SIG.ARRIVE*.45)
		check(n.position.length()>.08 and n.position.length()<1.2 and n.rotation.length()>.01,"paper flutters in through intermediate 3D pose")
		tick(SIG.ARRIVE)
		check(r.phase=="settled" and n.position.is_zero_approx() and is_equal_approx(n.rotation.z,float(r.angle)) and absf(n.rotation.z)>.08,"paper snaps flush and stays crooked")
		for i in 4:poll();tick(.15)
		check(poster(BALLOON)==n and r.phase=="settled","stable stock does not replay arrival")
	# Real 180s ledger expiry removes it.
	for i in 179:ledger.advance(1.,true,true)
	poll();check(r.phase=="settled","poster remains until actual restock deadline")
	ledger.advance(1.,true,true);poll()
	check(r.phase=="leave" and is_instance_valid(poster(BALLOON)),"restock peels paper off sale sign")
	tick(SIG.BLOW_AWAY*.48)
	check(poster(BALLOON).position.length()>.2,"paper blows away in 3D before disappearing")
	tick(SIG.BLOW_AWAY)
	check(not is_instance_valid(poster(BALLOON)) and r.phase=="","paper removed; permanent sale sign stays")
	# Thief Cat stole while unseen: should not replay a historical flourish.
	p.global_position=Vector3(150,10,-250.);poll()
	check(signs.live.is_empty(),"no distant lease")
	check(actual_theft(ledger),"unseen real theft")
	at_shop(p,BALLOON);poll()
	var late:=row(BALLOON)
	check(late.phase=="settled" and is_instance_valid(late.notice) and late.notice.position.is_zero_approx() and is_equal_approx(late.notice.rotation.z,float(late.angle)),"returning viewer sees settled crooked notice, never replays history")
	# Restore stock state while away; no stale poster on re-entry.
	p.global_position=Vector3(150,10,-250.);poll()
	for i in 180:ledger.advance(1.,true,true)
	at_shop(p,BALLOON);poll()
	check(not is_instance_valid(poster(BALLOON)),"unseen restock re-entry shows clean sign")

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	var g=root.get_node("Game");g.reset();make_board()
	for i in 6:await physics_frame
	var signs=board.folk.cosmetic_signs
	if role=="local":
		await local_checks(g)
	elif role=="host":
		check(net.host(),"actual ENet host");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"actual remote viewer")
		var p1=board.player(1).pet;var p2=board.player(2).pet;var ledger=board.folk.shop_stock
		p1.global_position=Vector3(150,10,-250.);at_shop(p2,BALLOON);poll()
		check(signs.live.is_empty(),"host doesn't lease visual for remote-only viewer")
		mark("ready")
		check(await wait_for(func():return exists("initial")),"guest sees initial clear sign")
		check(actual_theft(ledger),"host ledger real theft")
		mark("stolen")
		check(await wait_for(func():return exists("settled")),"guest displays and settles public poster")
		for i in 180:ledger.advance(1.,true,true)
		mark("restock")
		check(await wait_for(func():return exists("clear")),"guest receives actual restock and blows poster away")
		check(signs.live.is_empty() and not g.wardrobe.owns(2,BALLOON),"spectator display never grants ownership")
		mark("done")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"actual ENet connection")
		check(await wait_for(func():return net.is_guest() and exists("ready") and SIG.valid_stolen_state(net.guest_wardrobe_notices)),"authenticated public stock facts arrive")
		var p=board.player(1).pet
		check(await wait_for(func():return p.net_pos.is_finite() and p.net_pos.distance_to(SIG.location(BALLOON).origin)<5.),"real host snapshot places guest near sign")
		# Native fixture disables general puppet physics to isolate the
		# signage; use the host's already authenticated destination.
		p.global_position=p.net_pos;poll()
		check(not row(BALLOON).is_empty() and not is_instance_valid(poster(BALLOON)) and p.who=="walter","wrong-character local viewer sees real clear sale sign")
		check(not net.guest_wardrobe[0][1] and not net.guest_wardrobe[0][3],"private character-specific inventory remains separate")
		mark("initial")
		check(await wait_for(func():return exists("stolen") and net.guest_wardrobe_notices.get(BALLOON,false)),"authenticated public theft status")
		poll();var r:=row(BALLOON)
		check(r.phase=="arrive" and is_instance_valid(r.notice),"actual guest paper flies in")
		tick(SIG.ARRIVE);check(r.phase=="settled" and r.notice.position.is_zero_approx() and is_equal_approx(r.notice.rotation.z,float(r.angle)),"guest real paper sticks crooked to sale sign")
		mark("settled")
		check(await wait_for(func():return exists("restock") and not net.guest_wardrobe_notices.get(BALLOON,true)),"authenticated host restock status")
		poll();check(r.phase=="leave","guest notice blows away")
		tick(SIG.BLOW_AWAY);check(not is_instance_valid(r.notice),"guest paper gone; sign remains")
		mark("clear")
		check(await wait_for(func():return exists("done")),"host confirms no wallet/ownership changed")
	if role!="local":net.stop()
	print("GARAGE SIGN ",role," ",checks-failed,"/",checks)
	quit(1 if failed else 0)
