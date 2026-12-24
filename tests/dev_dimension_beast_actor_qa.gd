extends SceneTree
var BEAST: Script
var PET: Script
class TestMain extends Node3D:
	var state := 1
	var guest := false
	var net: Variant = null
	var players: Array = []
	var open_slot := 0
	func menu_for(slot: int) -> Variant: return self if slot == open_slot else null
	func impact(_at: Vector3,_amount: float) -> void: pass
class TestSeat extends RefCounted:
	var slot := 0
	var remote := false
	var leaving := false
	var pet: Node3D
var passed := 0
var failed := 0
func check(ok: bool, msg: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print(("PASS " if ok else "FAIL ") + msg)
func _initialize() -> void: run.call_deferred()
func pet_at(m: Node3D, seat_id: int, at: Vector3) -> Node3D:
	var p = PET.new()
	p.setup("stiffles","p%d_"%seat_id)
	p.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	p.process_mode = Node.PROCESS_MODE_DISABLED
	m.add_child(p); p.global_position = at
	var seat := TestSeat.new(); seat.pet=p; seat.slot=seat_id
	m.players.append(seat)
	return p
func hit(p: Node3D, actor: Node3D) -> bool:
	p._snow_ram_begin("charge")
	p.charging = 1.0; p.facing = Vector3.FORWARD
	return actor.accept_player_ram(p,p.facing,1.4,p.snow_ram_epoch)
func run() -> void:
	PET = load("res://scripts/pet.gd"); BEAST = load("res://scripts/dev_dimension_beast_actor.gd")
	var main := TestMain.new(); main.name="Main"; root.add_child(main)
	var p = pet_at(main,1,Vector3(0,0,1.7))
	var p2 = pet_at(main,2,Vector3(2.0,0,1.7))
	var catalogue = BEAST.catalog()
	var game = root.get_node("Game")
	var progress_before: Dictionary = {"wallet":game.wallet_save(),"tarot":game.tarot_save(),"checkpoints":[]}
	for slot in range(1,6): progress_before.checkpoints.append(game.checkpoint_for(slot))
	check(catalogue.size()==5 and BEAST.source_for("not_a_beast").is_empty(),"five genuine sources, reject unknown ID")
	var ids := {}
	for row: Dictionary in catalogue:
		ids[row.id] = true
		check(ResourceLoader.exists(row.path) and row.preview_only and row.clips.size()>=2,"actual source and clips "+row.id)
		var actor = BEAST.new()
		check(actor.setup(main,p,row.id,3),"native actor setup "+row.id)
		if actor.model==null: actor.free(); continue
		main.add_child(actor); actor.position=Vector3.ZERO
		check(actor.arm() and actor.collision_layer==1 and actor.snapshot().role=="idle","active grounded body and source idle "+row.id)
		await physics_frame
		check(actor.skeleton.get_bone_count()>20 and actor.anim.has_animation(row.idle),"real fitted skeleton "+str(actor.skeleton.get_bone_count())+" and original animation "+row.id)
		var mesh := actor.model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		check(mesh.skin!=null and mesh.mesh!=null and mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()>100000,"actual weighted mesh triangles "+row.id)
		var bound = actor._bounds(actor.model,Transform3D.IDENTITY)
		check(absf(bound.position.y)<.0001 and actor.collider.position.y>0.0 and actor.body_radius>0.0,"native source geometry is foot-anchored "+row.id)
		actor.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		for role: String in row.clips.keys():
			check(actor.play_preview(role) and actor.anim.current_animation==str(row.clips[role]),"native playback role "+role+" / "+row.id)
			var clip = actor.anim.get_animation(actor.anim.current_animation)
			actor.anim.advance(.15);actor.anim.seek(.0,true);actor.anim.advance(0.0);actor.skeleton.force_update_all_bone_transforms()
			var initial: Array[Transform3D]=[]
			for i in actor.skeleton.get_bone_count():initial.append(actor.skeleton.get_bone_global_pose(i))
			actor.anim.seek(clip.length*.37,true);actor.anim.advance(0.0);actor.skeleton.force_update_all_bone_transforms()
			var moved := false
			for i in initial.size():
				if not actor.skeleton.get_bone_global_pose(i).is_equal_approx(initial[i]):moved=true;break
			check(moved,"actual animated source joints move "+role+" / "+row.id)
		actor.play_preview("action"); actor.anim.advance(.15)
		actor.anim.advance(actor.anim.get_animation(actor.anim.current_animation).length+.25)
		check(actor.snapshot().role=="idle","one-shot action returns to source idle "+row.id)
		actor.play_preview("idle")
		if row.id=="thunderhorn_bellwraith":
			var events: Array[String]=[]
			actor.motion_event.connect(func(role:String,marker:String):events.append(role+":"+marker))
			check(actor.start_attack_preview() and actor.snapshot().queued_attack,"Thunderhorn explicit warning→sweep rehearsal")
			actor.anim.advance(.60);actor._physics_process(0.)
			var n:=events.size();actor._physics_process(0.)
			check(n==2 and events.size()==n,"source warning markers emitted once at native animation time")
			actor.anim.advance(1.3)
			check(actor.snapshot().role=="attack" and not actor.snapshot().queued_attack,"warning completion starts actual horn sweep")
			actor.anim.advance(.90);actor._physics_process(0.);actor._physics_process(0.)
			actor.anim.advance(.90)
			check(events==["action:warning_anticipation","action:hoof_lift","action:stomp_contact","action:settle","attack:horn_windup","attack:horn_sweep","attack:recover"],"all seven native storyboard markers in order, no duplicates")
			check(actor.snapshot().role=="idle" and actor.life==3,"source preview returns to idle, private health untouched")
			check(actor.start_attack_preview(),"fresh sequence available for actual hit interruption")
		# Exercise real Pet contact branch once on every beast. A collision
		# alone and generic get_hit are not authorized damage.
		p.global_position=Vector3(0,0,1.7)
		p.snow_ram_kind="";p.charging=0.
		actor.get_hit(Vector3.FORWARD,1.4,p)
		check(actor.life==3 and not actor.demo_capture(p),"generic hit and premature capture rejected "+row.id)
		p._snow_ram_begin("charge");p.charging=1.;p.facing=Vector3.FORWARD
		var contact = p.move_and_collide(Vector3.FORWARD*1.7)
		check(contact != null and contact.get_collider()==actor,"real physics body contact "+row.id)
		if contact != null and contact.get_collider()==actor: p._hit_folk(contact.get_collider(),8.0)
		check(actor.life==2 and actor.last_ram==p.snow_ram_epoch,"actual Pet._hit_folk accepted "+row.id)
		if row.id=="thunderhorn_bellwraith":
			check(actor.snapshot().role=="hit" and not actor.snapshot().queued_attack,"real ram interrupts preview with source ram recoil")
		p._hit_folk(actor,8.0)
		check(actor.life==2,"duplicate gesture rejected "+row.id)
		p2._snow_ram_begin("charge");p2.charging=1.
		check(not actor.accept_player_ram(p2,Vector3.FORWARD,1.4,p2.snow_ram_epoch),"second seat rejected "+row.id)
		check(hit(p,actor) and hit(p,actor) and actor.snapshot().capturable,"private health exhausted by distinct gestures "+row.id)
		if row.id=="thunderhorn_bellwraith":
			check(actor.snapshot().role=="yield","last verified gesture plays source yielding kneel")
			actor.anim.advance(2.05)
			check(actor.snapshot().role=="yield" and actor.snapshot().capturable,"yield holds final source pose for private capture demo")
		check(not actor.demo_capture(p2),"nonowner cannot capture ready beast "+row.id)
		p.global_position=Vector3(0,0,9.); check(not actor.demo_capture(p),"distant capture rejected "+row.id)
		p.global_position=Vector3(0,0,1.7)
		p.menu_input_blocked=true;main.open_slot=1
		check(actor.demo_capture(p) and actor.snapshot().captured and not actor.model.visible and not actor.demo_capture(p),"one-time capture demonstration through open own menu "+row.id)
		main.open_slot=0;p.menu_input_blocked=false
		actor.queue_free();await process_frame;await physics_frame
	check(ids.size()==5,"stable unique source IDs")
	# Authority edge cases on a fresh actor.
	var a=BEAST.new();check(a.setup(main,p,catalogue[0].id,3),"fresh test actor")
	main.add_child(a);a.arm();await physics_frame
	p.global_position=Vector3(0,0,1.7);p._snow_ram_begin("charge");p.charging=1.
	check(not a.accept_player_ram(p,Vector3.BACK,1.4,p.snow_ram_epoch),"wrong heading rejected")
	check(not a.accept_player_ram(p,Vector3.FORWARD,NAN,p.snow_ram_epoch),"nonfinite force rejected")
	check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch+1),"foreign epoch rejected")
	p.charging=0.;check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"inactive gesture rejected")
	p.charging=1.;p.menu_input_blocked=true;check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"paused attack rejected");p.menu_input_blocked=false
	main.players[0].remote=true;check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"remote seat rejected");main.players[0].remote=false
	main.players[0].leaving=true;check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"leaving seat rejected");main.players[0].leaving=false
	p.controlled=false;check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"uncontrolled companion rejected");p.controlled=true
	p.prefix="p2_";check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"mismatched wallet seat rejected");p.prefix="p1_"
	main.guest=true;check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"online guest rejected");main.guest=false
	main.state=0;check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"title state rejected");main.state=1
	p.global_position=Vector3(0,0,10);check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"long distance rejected")
	p.global_position=Vector3(0,0,1.7)
	var wall := StaticBody3D.new();var c := CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(2,2,.12);c.shape=box;wall.add_child(c);main.add_child(wall);wall.global_position=Vector3(0,.6,.9)
	await physics_frame
	check(not a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"wall blocks hit")
	wall.queue_free();await process_frame;await physics_frame
	check(a.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch) and a.life==2,"actual authorized contact accepted after blocked attempts")
	var progress_after: Dictionary = {"wallet":game.wallet_save(),"tarot":game.tarot_save(),"checkpoints":[]}
	for slot in range(1,6):progress_after.checkpoints.append(game.checkpoint_for(slot))
	check(progress_before==progress_after,"all five seat wallets, Tarot ownership and checkpoints unchanged")
	main.queue_free(); await process_frame; await process_frame
	print("DEV_DIMENSION_BEAST_ACTOR_QA ",passed,"/",passed+failed)
	quit(1 if failed else 0)
