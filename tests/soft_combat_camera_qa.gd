extends SceneTree
## Real Pet, PetCamera, SnowEnemy and the actual ordinary/guest director.
## Compact deterministic flat fixture; no fabricated campaign unlocks.
var PET:Script
var CAMERA:Script
var ENEMY:Script
var DIRECTOR:Script
var FOCUS:Script
class Seat extends RefCounted:
	var slot:int
	var pet:Node3D
	var remote:=false
	var leaving:=false
class Board extends Node3D:
	var players:Array=[]
	var state:=1
	var guest:=false
	var net
	var in_cutscene:=false
	var menus:Array=[]
	func is_playing():return state==1
	func menu_for(slot):return self if menus.has(slot) else null
var passed:=0
var failed:=0
var board:Board
var d:Node3D
var pets:Array[Node3D]=[]
var views:Array[Node3D]=[]

func ck(ok:bool,label:String)->void:
	passed+=int(ok);failed+=int(not ok)
	print("SOFT COMBAT ", "PASS " if ok else "FAIL ",label)
func _initialize():run.call_deferred()
func box(at:Vector3,size:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new();body.position=at
	var col:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;col.shape=sh;body.add_child(col);board.add_child(body)
	return body
func seat(slot:int,at:Vector3)->void:
	var p=PET.new();p.setup("stiffles" if slot%2==1 else "larry","p%d_"%slot)
	board.add_child(p);p.global_position=at;p.set_physics_process(false)
	var s:=Seat.new();s.slot=slot;s.pet=p;board.players.append(s);pets.append(p)
	var vp:=SubViewport.new();vp.size=Vector2i(320,180);vp.world_3d=board.get_world_3d();vp.render_target_update_mode=SubViewport.UPDATE_DISABLED;board.add_child(vp)
	var c=CAMERA.new().setup(p,"p%d_"%slot);vp.add_child(c);c.active=true;c.cam.current=true;c.set_process(false);c.set_physics_process(false);c.snap();views.append(c)
func enemy(zone:String,slot:int,at:Vector3)->Node3D:
	var a=ENEMY.new().build(d,zone,at,false,1)
	d.add_child(a);a.set_physics_process(false);a.emerge_left=0.;a.global_position=at
	d.zones[zone]={"active":true,"occupants":{slot:pets[slot-1]},"pack":[a],"health":{}}
	return a
func tick(c:Node3D,n:int,steer:=Vector2.ZERO,manual:=false,blocked:=false)->void:
	for _i in n:
		c.yaw+=c._combat_focus.step(c.target,1./60.,c.yaw,steer,manual,blocked)
func run()->void:
	FOCUS=load("res://scripts/combat/soft_focus.gd")
	DIRECTOR=load("res://scripts/snow_enemy_encounters.gd")
	ENEMY=load("res://scripts/snow_enemy.gd")
	CAMERA=load("res://scripts/pet_camera.gd")
	PET=load("res://scripts/pet.gd")
	board=Board.new();board.name="Main";root.add_child(board);box(Vector3(0,-.5,0),Vector3(150,1,150))
	d=DIRECTOR.new();d.main=board;d.name="SnowEnemyEncounters";board.add_child(d);d.set_physics_process(false)
	for slot in range(1,6):seat(slot,Vector3(16.*(slot-3),.02,0))
	var a:=enemy("focus1",1,pets[0].global_position+Vector3(5,0,0))
	var b:=enemy("focus2",2,pets[1].global_position+Vector3(-5,0,0))
	var e:=enemy("focus5",5,pets[4].global_position+Vector3(5,0,0))
	await physics_frame
	var yaws:=views.map(func(c):return c.yaw)
	# P3 and P4 have no encounter membership; position a foreign actor
	# close to P3 but keep its authoritative membership tied to P1.
	var foreign:=enemy("foreign",1,pets[2].global_position+Vector3(4,0,0))
	await physics_frame
	for c in views:tick(c,60)
	ck(views[0]._combat_focus.current()==a and absf(angle_difference(yaws[0],views[0].yaw))>.6,"P1 soft camera turns towards its real admitted Pom-Eye")
	ck(views[1]._combat_focus.current()==b and absf(angle_difference(yaws[1],views[1].yaw))>.6,"P2 independently frames its own enemy")
	ck(views[4]._combat_focus.current()==e,"P5 independently acquires its own enemy")
	ck(views[2]._combat_focus.current()==null and views[3]._combat_focus.current()==null and views[2].yaw==yaws[2] and views[3].yaw==yaws[3],"uninvolved P3/P4 never pulled into another player's fight")
	ck(a.life==2 and b.life==2 and e.life==2 and foreign.life==2,"focus changes no enemy health")
	# Real PetCamera._process applies the same helper to its actual yaw.
	var start:float=views[4].yaw
	views[4].yaw=yaws[4]
	views[4]._combat_focus.reset(pets[4])
	for _i in 30:views[4]._process(1./60.)
	ck(absf(angle_difference(yaws[4],views[4].yaw))>.15 and absf(angle_difference(pets[4].view_yaw,views[4].yaw))<.001,"actual P5 render camera writes the assisted yaw to its own view")
	views[4].yaw=start
	var before:float=views[0].yaw
	tick(views[0],30,Vector2.ZERO,true)
	ck(views[0].yaw==before,"manual look temporarily suppresses automatic yaw")
	tick(views[0],100)
	ck(views[0].yaw==before,"manual hold timeout is independent of input release")
	tick(views[0],80)
	ck(absf(angle_difference(before,views[0].yaw))>.05,"hands-free camera gently resumes after manual grace")
	before=views[1].yaw;tick(views[1],30,Vector2(0,.9))
	ck(views[1].yaw==before and views[1]._combat_focus.current()==null,"rear steering immediately disengages instead of turning controls")
	tick(views[1],60)
	ck(views[1].yaw==before,"short retreat hold prevents instant unwanted reacquisition")
	before=views[4].yaw;tick(views[4],30,Vector2(.9,0))
	ck(views[4].yaw==before,"lateral movement is not steered by soft focus")
	# A nearby eligible actor must still be visible through the floor layer.
	var blocker:=box(pets[0].global_position+Vector3(2.5,1,0),Vector3(.5,4,4))
	await physics_frame
	views[0]._combat_focus.reset(pets[0]);tick(views[0],25)
	ck(views[0]._combat_focus.current()==null,"solid masonry blocks target acquisition")
	blocker.queue_free();await physics_frame
	tick(views[0],25)
	ck(views[0]._combat_focus.current()==a,"target can reacquire after real wall clearance")
	a.life=0;tick(views[0],20)
	ck(views[0]._combat_focus.current()==null,"defeated actors stop assist without resurrection")
	board.menus=[2];tick(views[1],20)
	ck(views[1]._combat_focus.current()==null,"per-seat menu clears camera assist")
	board.menus=[];board.in_cutscene=true;tick(views[4],20)
	ck(views[4]._combat_focus.current()==null,"story cutscene suppresses auto framing")
	board.in_cutscene=false
	# Genuine accepted charge contact uses the existing Pet contact helper.
	var p1=pets[0];var p2=pets[1]
	p1.global_position=p2.global_position+Vector3(3,0,0);p1.facing=Vector3.LEFT
	var serial:int=p2.combat_contact_serial
	p1._charge_hit(p2,9.)
	ck(p2.combat_contact_serial==serial+1 and p2.combat_aggressor()==p1,"real Pet charge contact records exact attacker for victim only")
	ck(p1.combat_contact_serial==0,"attacker does not manufacture its own incoming-contact receipt")
	var stored:int=p2.combat_contact_serial
	p2.knocked(Vector3.FORWARD,false)
	ck(p2.combat_contact_serial==stored,"generic environmental knock creates no PvP focus")
	# Camera never preserves player-specific contact across a view rebase.
	views[1].snap()
	ck(views[1]._combat_focus._pvp(p2)==null,"camera rebase rejects previous incoming PvP contact")
	# Guest replica receives actual host row. No host damage or membership writes.
	board.guest=true;pets[4].puppet=true;views[4]._combat_focus.reset(pets[4])
	var row:Array=e.network_row();e.make_network_replica()
	ck(e.apply_network_row(row,1,true),"authentic guest actor row and seat-private membership admitted")
	tick(views[4],30)
	ck(views[4]._combat_focus.current()==e,"guest view can frame only a fresh host-fed enemy replica")
	e._combat_camera_received_ms=Time.get_ticks_msec()-2000;tick(views[4],20)
	ck(views[4]._combat_focus.current()==null,"stale guest replica ceases to be a camera target")
	ck(e.collision_layer==0 and e.life==2,"guest focus does not enable physical enemy authority")
	views[4]._combat_focus.reset(pets[4])
	ck(e.apply_network_row(row,2,false),"host revokes camera membership without removing visual actor")
	tick(views[4],20)
	ck(views[4]._combat_focus.current()==null,"guest cannot focus a visible but unrelated enemy")
	print("SOFT COMBAT TOTAL ",passed,"/",passed+failed)
	quit(0 if failed==0 else 1)
