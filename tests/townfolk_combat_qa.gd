extends SceneTree
## Actual Npc attack/Power methods and imported Pet rig on an isolated floor.
## Host seat adapter supplies the same authenticated local-seat contract.
class Seat extends RefCounted:
	var slot:=1
	var pet:Node3D
	var remote:=false
	var leaving:=false
class FolkFixture extends RefCounted:
	var all:Array=[]
	var main:Node
	func pecked(_mark):pass
	func witness(_n,_kind):pass
class Host extends Node3D:
	var players:Array=[]
	var folk:=FolkFixture.new()
	var guest:=false
	var net=null
	var level:Node3D
	var in_cutscene:=false
	var story=null
	func is_playing()->bool:return true
	func menu_for(_slot:int):return null
	func all_pets()->Array:return players.map(func(s):return s.pet)
	func feel(_pos,_force,_radius):pass
	func powered_step_rumble(_actor):pass
	func impact(_pos,_force):pass
class NetFixture extends Node:
	var mode:=1
	var guests:Dictionary={7:{"slot":2}}
	var seat_ready:=false
	func snow_remote_ready(_slot:int)->bool:return seat_ready
class BearFixture extends RefCounted:
	const RANGE:=24.
	var site:="active"
	var anchor:=Vector3(0,50.03,-21.1)
class StoryFixture extends RefCounted:
	var checkpoint_bear:=BearFixture.new()
class TarotFixture extends Node3D:
	var player:Node3D
	var defeated:=false
class OtherEncounter extends Node:
	var active:=true
	func can_body_check(_pet):return active
var passed:=0
var failed:=0
var host:Host
var a
var b
var first:Seat
var second:Seat
var combat
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if ok:passed+=1
	else:failed+=1
	print("PASS: " if ok else "FAIL: ",msg)
func ticks(n:int)->void:
	for i in n:await physics_frame
func slab(at:Vector3,size_:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=size_;shape.shape=box
	body.add_child(shape);body.position=at;host.add_child(body)
	return body
func new_pet(slot:int,at:Vector3):
	var p=load("res://scripts/pet.gd").new()
	p.setup("stiffles" if slot==1 else "larry","p%d_"%slot)
	p.position=at;p.controlled=true;p.forced={"move":Vector3.ZERO}
	host.add_child(p);p.set_physics_process(false)
	return p
func new_npc(label:String,at:Vector3):
	var n=load("res://scripts/npc.gd").new().setup({"name":label,"role":"belton","model":"bear","height":1.0,"at":at,"voice":"","roam":0.,"speed":0.},host.folk)
	host.add_child(n);n.global_position=at;n.set_physics_process(false)
	host.folk.all.append(n)
	return n
func health(p)->int:return p.get_injury_health(&"townfolk")
func recover_pose(p,at:Vector3)->void:
	if p.rig:p.rig.stop_now()
	p.global_position=at;p.velocity=Vector3.ZERO
func grudge(n,p)->void:
	n.power="";n.state="fight";n.extra["grudge"]=p;n.extra["grudge_until"]=n.clock+30.
func reset_hit(p,seat)->void:
	p.clear_injury_health(&"townfolk")
	seat.remove_meta(&"town_combat_health")
	recover_pose(p,Vector3(0.,50.03,-21.1) if seat.slot==1 else Vector3(4.,50.03,-21.1))
func run()->void:
	host=Host.new();host.name="Main";root.add_child(host);host.folk.main=host
	host.level=Node3D.new();host.add_child(host.level)
	var game=root.get_node("Game")
	game.set_checkpoint(Vector3(0,50.1,0),1);game.set_checkpoint(Vector3(4,50.1,0),2)
	slab(Vector3(0,49.5,0),Vector3(100,1,100))
	first=Seat.new();first.pet=new_pet(1,Vector3(0.,50.03,-21.1));host.players.append(first)
	second=Seat.new();second.slot=2;second.pet=new_pet(2,Vector3(4.,50.03,-21.1));host.players.append(second)
	a=new_npc("Retaliating villager",Vector3(0.,50.03,-22.));b=new_npc("Another villager",Vector3(4.,50.03,-22.))
	combat=load("res://scripts/townfolk_combat.gd")
	var p=first.pet;var q=second.pet
	await ticks(4)
	if not p.has_method("get_injury_health"):
		check(false,"requires shared production Pet injury API");quit(1);return
	check(health(p)==3 and health(q)==3,"both seats start at full health")
	check(not a.townfolk_damage(p,Vector3.BACK,.45,"grudge") and health(p)==3,"peaceful idle contact never injures")
	grudge(a,p)
	var wall:=slab(Vector3(0,50.45,-21.55),Vector3(.5,.7,.15))
	await ticks(4)
	a._town_punch(p,Vector3.BACK,false)
	check(health(p)==3,"solid intervening wall blocks committed punch")
	wall.queue_free();await ticks(3)
	a._town_punch(p,Vector3.LEFT,false)
	check(health(p)==3,"dodged out of committed aim cone")
	p.global_position.y=51.1
	a._town_punch(p,Vector3.BACK,false)
	check(health(p)==3,"other floor does not take contact")
	recover_pose(p,Vector3(0,50.03,-21.1));await ticks(3)
	a.role="queenbee";a._town_punch(p,Vector3.BACK,false)
	check(health(p)==3,"protected story role cannot debit health");recover_pose(p,Vector3(0,50.03,-21.1))
	a.role="belton"
	host.in_cutscene=true;a._town_punch(p,Vector3.BACK,false)
	check(health(p)==3,"cutscene blocks health debit");host.in_cutscene=false;recover_pose(p,Vector3(0,50.03,-21.1))
	var encounter:=OtherEncounter.new();encounter.name="SnowEnemyEncounters";host.add_child(encounter)
	a._town_punch(p,Vector3.BACK,false)
	check(health(p)==3,"authored route combat owns injury while active");encounter.queue_free();recover_pose(p,Vector3(0,50.03,-21.1));await ticks(3)
	host.story=StoryFixture.new()
	a._town_punch(p,Vector3.BACK,false)
	check(health(p)==3,"authoritative active checkpoint Bear owns local combat")
	host.story=null;recover_pose(p,Vector3(0,50.03,-21.1))
	var manor:=Node3D.new();manor.name="ScaryMansion";host.level.add_child(manor)
	var tarot:=TarotFixture.new();tarot.name="MoldfangMansionBoss";tarot.player=p;manor.add_child(tarot)
	a._town_punch(p,Vector3.BACK,false)
	check(health(p)==3,"live mansion Tarot owner excluded from town injury")
	manor.queue_free();recover_pose(p,Vector3(0,50.03,-21.1));await ticks(3)
	# Drive the ordinary AI attack entry; HP is unchanged during tell and
	# changes only when its committed animation contact actually lands.
	a.clock=10.;a.extra["next_punch"]=0.
	a._powered(.1)
	await ticks(8)
	check(health(p)==3,"AI wind-up does not hurt at scheduling time")
	await ticks(15)
	check(health(p)==2 and health(q)==3,"real delayed retaliation debits only the struck seat")
	recover_pose(p,Vector3(0,50.03,-21.1))
	a._town_punch(p,Vector3.BACK,false)
	check(health(p)==2,"rapid repeated swing does not double debit")
	grudge(b,q)
	second.remote=true
	host.net=NetFixture.new();host.add_child(host.net)
	b._town_punch(q,Vector3.BACK,false)
	check(health(q)==3,"unready remote seat is not injured")
	recover_pose(q,Vector3(4,50.03,-21.1));host.net.seat_ready=true
	b._town_punch(q,Vector3.BACK,false)
	check(health(q)==2 and health(p)==2,"authenticated ready remote seat has independent cooldown")
	second.remote=false;host.net.queue_free();host.net=null
	await ticks(132)
	recover_pose(p,Vector3(0,50.03,-21.1))
	a.power="gloves";a.power_t=0.;a.power_until=8.;a.extra["foe"]=p
	a._town_punch(p,Vector3.BACK,true)
	check(health(p)==1 and not p.death_active,"committed gloved punch takes second HP")
	await ticks(132)
	recover_pose(p,Vector3(0,50.03,-21.1));a.power="giant";a.velocity=Vector3.BACK*2.;a.power_t=0.;a.power_until=8.
	load("res://scripts/powers.gd").stomp(a)
	check(p.death_active and is_instance_valid(p.death_rig) and p.death_serial==1,"third accepted giant stomp causes native lethal ragdoll")
	check(not q.death_active and health(q)==2,"other seat remains alive at its own injury count")
	recover_pose(q,Vector3(4,50.03,-21.1));reset_hit(q,second)
	b.power="honey";b.power_t=0.;b.power_until=10.;b.velocity=Vector3.ZERO;b.clock=10.
	b._powered(.1)
	check(health(q)==3,"idle honey contact cannot debit health")
	recover_pose(q,Vector3(4,50.03,-21.1));b.extra["bump"]=0.;b.velocity=Vector3.BACK*3.
	b._powered(.1)
	check(health(q)==2,"actual moving honey rush debits health")
	await ticks(1260)
	check(health(q)==3 and not second.has_meta(&"town_combat_health"),"20 seconds of active recovery restores town injury")
	b.power="";grudge(b,q)
	var old_checkpoint:Vector3=game.checkpoint_for(2)
	var new_checkpoint:=Vector3(4.,50.1,-21.1)
	game.set_checkpoint(new_checkpoint,2)
	recover_pose(q,game.checkpoint_spawn_for(2));b.global_position=q.global_position-Vector3.BACK*.9
	await ticks(3)
	b._town_punch(q,Vector3.BACK,false)
	check(health(q)==3,"actual last-checkpoint shelter excludes injury")
	game.set_checkpoint(old_checkpoint,2)
	recover_pose(q,Vector3(4.,50.03,-21.1));b.global_position=Vector3(4.,50.03,-22.)
	await ticks(3)
	b._town_punch(q,Vector3.BACK,false)
	check(health(q)==2,"same contact away from shelter causes injury")
	game.set_checkpoint(Vector3(6.,50.1,0.),2)
	await ticks(18)
	check(health(q)==3 and not second.has_meta(&"town_combat_health"),"checkpoint change clears stale injury")
	host.free();print("TOWNFOLK RESULT ",passed,"/",passed+failed);quit(1 if failed else 0)
