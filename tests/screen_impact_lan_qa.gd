extends "res://tests/snow_enemy_lan_wire_qa.gd"
## Native two-process ENet with unmodified actual Pet rigs and private guest
## SubViewport camera; surveyed flat ground instead of two full mountains.
const FIX=preload("res://tests/snow_enemy_lan_wire_qa.gd")
class LensBoard extends FIX.Board:
	func make_pet(n:String,at:Vector3):
		var p:Node3D=load("res://scripts/pet.gd").new()
		p.setup("larry" if n=="Larry" else "stiffles","p1_")
		p.position=at;p.controlled=true;p.puppet=guest
		p.forced={"move":Vector3.ZERO,"action":false,"action_held":false}
		add_child(p);p.set_physics_process(guest)
		return p
	func become_guest(n):
		guest=true
		var seat=player(1)
		if not seat:return
		var old:Node3D=seat.pet
		if old.char_name!=n:
			var at:=old.global_position
			old.queue_free()
			seat.pet=make_pet(n,at)
		else:
			old.puppet=true
			old.set_physics_process(true)
		# Main's actual guest switched seat may not be flagged controlled.
		seat.pet.controlled=false
		var view:=SubViewport.new();view.size=Vector2i(800,450);add_child(view)
		var c:Node3D=load("res://scripts/pet_camera.gd").new().setup(seat.pet,"p1_")
		view.add_child(c);c.cam.current=true
		seat.cam=c

func make_board():
	board=LensBoard.new();board.name="Board";root.add_child(board)
	var high:=FIX.FlatHigh.new();board.add_child(high);board.level.high=high
	var land:=Node3D.new();land.name="Land";high.add_child(land)
	var ground:=StaticBody3D.new();ground.name="Ground";var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new();box.size=Vector3(80.,2.,110.);shape.shape=box;ground.add_child(shape)
	ground.position=Vector3(100.,-1.,-275.);land.add_child(ground)
	board.join(1)
	net=load("res://scripts/net_coop.gd").new().setup(board);board.net=net;board.add_child(net)

func run():
	role=OS.get_environment("SNOW_LAN_ROLE");sync_dir=OS.get_environment("SNOW_LAN_SYNC")
	var game=root.get_node("Game");game.reset()
	make_board();await physics_frame
	if role=="host":
		check(net.host(),"actual ENet host binds");mark("server")
		check(await wait_for(func():return board.player(2)!=null),"remote seat admitted")
		if board.player(2)==null:quit(1);return
		var p:Node3D=board.player(2).pet
		var p1:Node3D=board.player(1).pet
		p1.global_position=Vector3(94.,.025,-279.)
		var p1_at:=p1.global_position
		game.set_checkpoint(Vector3(110.,.10,-280.),2)
		check(await wait_for(func():return exists("ready")),"guest camera initialized")
		var id:int=net.guests.keys()[0]
		# Only local host character receives this normal hard signal; no guest packet.
		p1.knocked(Vector3.BACK,true)
		check(net._lens_snapshot(id,p).is_empty(),"host hero hard hit never targets guest")
		p1.rig.stop_now()
		# Guest's ordinary following camera remains active. Launch away from its
		# lens so the host event is consumed, but no screen hit occurs.
		p.knocked(Vector3.FORWARD,true)
		check(net.guests[id].has("lens_event"),"victim's actual host hard hit raises one event")
		check(await wait_for(func():return exists("saw_away")),"guest verified own event with no false lens crack")
		p.rig.stop_now();p.velocity=Vector3.ZERO
		p.global_position=Vector3(100.,.025,-276.)
		mark("reset")
		check(await wait_for(func():return exists("braced")),"guest braced real camera for positive contact")
		# Actual death creates host-only physics + host world gag, not screen authority.
		var began:bool=p.die(Vector3.BACK*1.4,true,"snow")
		p.set_physics_process(true)
		check(began and p.death_active and is_instance_valid(p.death_rig),"host hard death creates actual ragdoll")
		check(await wait_for(func():return exists("saw_contact")),"guest camera observed actual replicated lens contact")
		check(await wait_for(func():return p.death_impact_shown),"host world gag stays authoritative despite guest lens effect")
		check(await wait_for(func():return not p.death_active),"host checkpoint recovered")
		check(p.global_position.distance_to(game.checkpoint_spawn_for(2))<1.5 and p1.global_position.distance_to(p1_at)<.02,"only actual victim seat respawns")
		mark("done")
		check(await wait_for(func():return exists("saw_return")),"guest private crack fades on real checkpoint")
	else:
		check(await wait_for(func():return exists("server")),"host ready")
		check(net.join("127.0.0.1"),"actual ENet guest joins")
		check(await wait_for(func():return net.is_guest() and board.player(1)!=null and "_screen_impact" in board.player(1).cam),"guest actual PetCamera")
		if not net.is_guest():quit(1);return
		var pl=board.player(1)
		var p:Node3D=pl.pet
		var cam:Node3D=pl.cam
		var fx=cam._screen_impact
		check(p.puppet and not p.controlled,"guest local seat is a puppet, not host authority")
		check(await wait_for(func():return p.net_pos.is_finite() and p.global_position.distance_to(p.net_pos)<.03),"initial authoritative snapshot converged")
		cam.yaw=0.;cam.pitch=-.1;cam.place_now()
		mark("ready")
		check(await wait_for(func():return net._lens_last_seen>0),"authenticated own event received")
		var seq:int=net._lens_last_seen
		await create_timer(.40).timeout
		check(fx.impacts==0 and not fx.visible,"real following camera receives no false crack from away hit")
		mark("saw_away")
		check(await wait_for(func():return exists("reset") and p.net_pos.distance_to(Vector3(100.,.025,-276.))<.05 and p.global_position.distance_to(p.net_pos)<.03),"ordinary authoritative reset fully converges")
		# Stand-in for shot braced by world geometry. Same native Camera3D
		# and actual visible replicated physics poses; never move target.
		cam.set_process(false)
		var eye:Camera3D=cam.cam
		eye.reparent(cam.get_viewport());eye.current=true
		var torso:Vector3=fx._torso()
		eye.global_position=torso+Vector3(0,.1,.76);eye.look_at(torso);eye.force_update_transform()
		mark("braced")
		check(await wait_for(func():return net._lens_last_seen>seq and p.death_active and is_instance_valid(p.death_rig)),"actual victim hard death event and replicated corpse")
		check(p.death_rig.replica and p.death_rig.bodies.is_empty() and p.death_rig.joints.is_empty(),"guest has zero physical death bodies")
		check(await wait_for(func():return fx.impacts==1 and fx.lethal and fx.remote_impact),"replicated moving torso meets actual braced lens; one private crack")
		check(fx.visible and fx.impacts==1,"exactly one effect despite repeated snapshot delivery")
		mark("saw_contact")
		check(await wait_for(func():return exists("done") and not p.death_active and not is_instance_valid(p.death_rig)),"authoritative respawn clears replica")
		check(await wait_for(func():return not fx.visible),"private fatal fade clears after actual host checkpoint")
		mark("saw_return")
	print("SCREEN IMPACT LAN ",role," ",checks-failed,"/",checks)
	net.stop();quit(1 if failed else 0)
