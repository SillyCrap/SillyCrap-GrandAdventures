extends "res://tests/doc_cauldron_campaign_main_qa.gd"
## Focused continuation from the byte-exact REAL autosave produced by the
## actual native full Gloom→Bear→Cauldron→carried Bell run. No receipt or
## checkpoint fabricated. Main.start() loads that original save normally.
## The explicit fixture starts at previously actual-Main-proven physical
## source approach and Doc courtyard; the visits themselves use mapped B.
const EARNED_SHA:="81c401e72ff446b5276f35e50c900ce8887aecd8ae1cd8e2639470702764093f"
func actual_fit_contacts(session:Node,p,at:Vector3)->Array:
 var out:Array=[]
 if not at.is_finite():return out
 for node in p.get_children():
  if not node is CollisionShape3D or node.disabled or node.shape==null:continue
  var q:=PhysicsShapeQueryParameters3D.new();q.shape=node.shape;q.collision_mask=POLICY.BODY_MASK;q.exclude=[p.get_rid()]
  q.transform=node.global_transform;q.transform.origin+=at+Vector3.UP*.065-p.global_position
  for h in p.get_world_3d().direct_space_state.intersect_shape(q,8):out.append({"collider":str(h.collider.get_path()),"shape":h.shape})
 return out
func denial_diagnostic(site:Dictionary,pad:Node3D,gate:Node3D,room:Node3D,slot:int)->void:
 var p=main.player(slot).pet;var runtime=main.dungeon_campaign;var session=runtime.session;var controller=session.controller
 var entry:=room.get_node("EntryMarker") as Node3D;var exit:=room.get_node("ExitGate") as Node3D
 var ret_data:=POLICY.inspect_landing(pad,[p.get_rid()]);var en_data:=POLICY.inspect_landing(entry,[p.get_rid()]);var r:Vector3=ret_data.get("floor",Vector3.INF);var e:Vector3=en_data.get("floor",Vector3.INF)
 print("CAULDRON actual P",slot," native diagnostic notice=",main.player(slot).map_notice.text," owner=",root.get_node("Game").wallet_owner(p)," local eligible=",POLICY.local_actor(main,slot)==p," native network=",runtime.network_ready()," native front=",POLICY.in_front(gate,p,site.row.aperture)," actor power=",p.power_t," public stamp=",p.last_interact_t," private edge=",controller._seen_interaction.get(slot)," input frame=",runtime._input_frames.get(slot)," shared allowed=",controller.shared_admission_allowed("cauldron_of_reincarnation",slot,p)," lease=",controller.visits.active_visit(slot)," pending=",controller.visits.pending_visit(slot)," recovery=",session._needs_recovery.has(slot)," actor position=",p.global_position," camera/current=",main.player(slot).vp.get_camera_3d()==main.player(slot).cam.cam)
 print("CAULDRON actual P",slot," native pad=",ret_data," entry=",en_data," front clear=",POLICY.face_clear(gate,ret_data,site.row.aperture,[p.get_rid()])," exit clear=",POLICY.face_clear(exit,en_data,site.row.aperture,[p.get_rid()])," actual return body fit=",session._actual_body_fits(p,r)," actual entry body fit=",session._actual_body_fits(p,e)," native return contacts=",actual_fit_contacts(session,p,r)," native entry contacts=",actual_fit_contacts(session,p,e)," native view=",runtime._view_contract(slot,site)," actual source residency=",runtime._keep_surface(site,p,"enter"))
 # If either starter body fails the actual return shape at the original
 # native pad, survey a small nearby candidate only; no production change.
 if r.is_finite() and not session._actual_body_fits(p,r):
  var probe:=Marker3D.new();site.surface.add_child(probe)
  var best:=INF;var candidate:=Vector3.INF;var fits:=0
  for ix in range(-8,9):
   for iz in range(16,38):
    var where:Vector3=gate.to_global(Vector3(float(ix)*.10,0,float(iz)*.10))
    var h:Dictionary=p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(where+Vector3.UP*.6,where-Vector3.UP*.65,1,[p.get_rid(),p1.get_rid()]))
    if h.is_empty():continue
    probe.global_position=h.position
    var a:=POLICY.inspect_landing(probe,[p.get_rid(),p1.get_rid()])
    if a.is_empty() or not POLICY.face_clear(gate,a,site.row.aperture,[p.get_rid(),p1.get_rid()]):continue
    if not session._actual_body_fits(p,a.floor,[p1.get_rid()]) or not session._actual_body_fits(p1,a.floor,[p.get_rid()]):continue
    fits+=1
    var d:float=pad.global_position.distance_to(a.floor)
    if d<best:best=d;candidate=a.floor
  print("CAULDRON exact actual both-Pet native alternate return marker candidates=",fits," best=",candidate," shift=",best," source local=",main.level.get_node("GoldenHoneyRoute").survey.to_local(candidate) if candidate.is_finite() else Vector3.INF)
  probe.queue_free()
func run()->void:
 check(FileAccess.get_sha256("user://save.json")==EARNED_SHA,"byte-exact actual previously earned native Main autosave")
 if failures>0:quit(1);return
 JUI=load("res://scripts/jui_conversion_runtime.gd")
 main=load("res://scenes/main.tscn").instantiate()
 main.force_mobile_budget=true;root.add_child(main);current_scene=main;await process_frame;main.start(true);await frames(25)
 p1=main.player(1).pet;p2=main.player(2).pet
 var game=root.get_node("Game")
 var tool:="cauldron_trial_bell"
 check(main.loaded and game.jui_conversions.row(1).doc_quest and game.jui_conversions.row(1).tools.get(tool)=="carried" and not game.jui_conversions.row(2).tools.has(tool),"ordinary Main.start actual persisted earned Bell/Doc quest and independent P2 loaded")
 var fire=golden_native_checkpoint();var cp:Vector3=game.checkpoint_for(1);var cp2:Vector3=game.checkpoint_for(2)
 var spawn2:Vector3=game.checkpoint_spawn_for(2)
 var unique_count:int=main.story.checkpoint_bear.receipts.size()
 check(main.story.checkpoint_bear.receipts.has("golden_chasm") and unique_count==1,"actual original campaign Bear receipt loaded without any duplicate")
 check(is_instance_valid(fire) and cp.distance_to(fire.checkpoint_position())<.05 and cp2.distance_to(fire.checkpoint_position())<.05,"real actual loaded prior personal original Golden Chasm kettles")
 var secret:Node3D=main.level.get_node("GoldenHoneyRoute");var source:Node3D=secret.survey
 var center:=Vector3.ZERO;var other:=Vector3.ZERO;var best:=INF;var best2:=INF
 for q:Vector4 in source.points:
  if absf(q.z+50.)<best:best=absf(q.z+50.);center=source.to_global(Vector3(q.x,q.y,q.z))
  if absf(q.z+46.)<best2:best2=absf(q.z+46.);other=source.to_global(Vector3(q.x,q.y,q.z))
 # Explicit focused starting geography, both previously native-proven source
 # floor, distinct from room entry or rewards. No relocation during visit.
 p1.global_position=center+Vector3.UP*.1;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO}
 p2.global_position=other+Vector3.UP*.1;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO};await frames(18)
 check(p1.is_on_floor() and p2.is_on_floor(),"actual focused initial native original source corridor floor")
 check(await wait(func():return is_instance_valid(main.dungeon_campaign) and main.dungeon_campaign.sites.has("cauldron_of_reincarnation"),1200),"actual owner mounts same previously verified compact native gate")
 if not main.dungeon_campaign.sites.has("cauldron_of_reincarnation"):quit(2);return
 var site:Dictionary=main.dungeon_campaign.sites.cauldron_of_reincarnation
 var gate:Node3D=site.surface.get_node("Threshold");var pad:Node3D=site.surface.get_node("ReturnPad");var room:Node3D=site.room
 var ret:Vector3=pad.global_position+Vector3.UP*.065
 var cam2:int=main.player(2).cam.cam.cull_mask
 # Recheck the first real Pet's complete native ingress/direct return
 # on the corrected physical textured footing, without minting another tool.
 var cam1:int=main.player(1).cam.cam.cull_mask
 var stand:Vector3=gate.to_global(Vector3(0,0,1.25))
 check(await walk_native_source(p1,[pad.global_position,stand],.12),"actual P1 physically walks corrected native flat stone footing/compact aperture")
 check(POLICY.in_front(gate,p1,site.row.aperture),"actual P1 corrected surface aperture")
 await tap(1,"interact")
 check(main.dungeon_has_visit(1),"actual P1 fresh B entry with corrected real footing")
 if not main.dungeon_has_visit(1):denial_diagnostic(site,pad,gate,room,1);quit(7);return
 check(await walk(p1,world_points(room,[Vector3(0,0,1.25)]),.14),"actual P1 physically walks native chamber exit")
 await tap(1,"interact")
 check(not main.dungeon_has_visit(1) and p1.global_position.distance_to(ret)<.5,"actual P1 naturally occupies exact corrected physical return pad after valid B exit")
 check(game.checkpoint_for(1)==cp and game.jui_conversions.row(1).tools.get(tool)=="carried" and main.player(1).cam.cam.cull_mask==cam1 and not p1.has_meta("dungeon_visual_lease"),"actual corrected P1 return keeps earned Bell, original checkpoint and camera")
 # P2 focused start at the previously actual-Main-proven portal front;
 # separate native body settles on genuine floor, outside the chamber.
 p2.global_position=stand+Vector3.UP*.065;p2.velocity=Vector3.ZERO;p2.forced={"move":Vector3.ZERO};await frames(16)
 check(POLICY.in_front(gate,p2,site.row.aperture),"actual Larry focused native aperture despite occupied return")
 var blocked:=POLICY.inspect_landing(pad,[p2.get_rid()]).is_empty()
 check(blocked,"actual conservative return body preflight sees P1 occupying real pad")
 await tap(2,"interact")
 check(not main.dungeon_has_visit(2),"mapped B correctly rejects entering when actual teammate obstructs return")
 check(await walk_native_source(p1,[center,other],.13),"P1 physically clears original native central corridor/return pad")
 var now_clear:=POLICY.inspect_landing(pad,[p2.get_rid()])
 check(not now_clear.is_empty() and POLICY.face_clear(gate,now_clear,site.row.aperture,[p2.get_rid()]),"actual clear native return pad after teammate walked away")
 check(POLICY.in_front(gate,p2,site.row.aperture),"Larry still at real native aperture")
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"actual fresh mapped B enters after safe physical return cleared, no borrowed Doc quest")
 if not main.dungeon_has_visit(2):denial_diagnostic(site,pad,gate,room,2);quit(3);return
 check(main.player(2).cam.cam.cull_mask==(1<<6) and p2.has_meta("dungeon_visual_lease"),"Larry actual chamber-only camera/body lease")
 check(await walk(p2,world_points(room,[Vector3(0,0,1.25)]),.14),"real Larry physical exit threshold")
 await tap(2,"interact")
 check(not main.dungeon_has_visit(2) and p2.global_position.distance_to(ret)<.5,"real Larry direct exact physical native return pad")
 check(game.checkpoint_for(2)==cp2 and not game.jui_conversions.row(2).tools.has(tool) and main.player(2).cam.cam.cull_mask==cam2 and not p2.has_meta("dungeon_visual_lease"),"Larry original ordinary checkpoint/camera restored and no fake tool")
 var source_pad:=source.to_local(pad.global_position)
 var through:Array=[center]
 for q:Vector4 in source.points:
  if q.z<source_pad.z-.2 and q.z>-55.:through.append(source.to_global(Vector3(q.x,q.y,q.z)))
 check(await walk_native_source(p2,through,.16),"actual original native through-lane still clear beyond lateral gate")
 through.reverse();through.append(pad.global_position);through.append(gate.to_global(Vector3(0,0,1.25)))
 check(await walk_native_source(p2,through,.14),"real Larry physical native through-lane return and re-entry front")
 await tap(2,"interact")
 check(main.dungeon_has_visit(2),"actual Larry revisits source Cauldron")
 if not main.dungeon_has_visit(2):quit(4);return
 var obstacle:=StaticBody3D.new();obstacle.collision_layer=1;main.add_child(obstacle)
 var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.4,2.2,.4);col.shape=shape;obstacle.add_child(col);obstacle.global_position=pad.global_position+Vector3.UP*1.1
 await frames(3)
 check(POLICY.inspect_landing(pad,[p2.get_rid()]).is_empty(),"native obstructed surface return detected")
 check(await walk(p2,world_points(room,[Vector3(0,0,1.25)]),.14),"native Larry exit threshold with obstructed surface")
 # Existing authored upper checkpoint seat pads intentionally spawn a
 # full 1m ABOVE their native ground and let real gravity settle. Capture
 # actual native respawned signal immediately, then independently verify
 # the actual physical grounded floor, rather than compare settled feet
 # to the original elevated spawn transform.
 var respawn_events:Array=[]
 p2.respawned.connect(func():respawn_events.append({"actual":p2.global_position,"registered":game.checkpoint_spawn_for(2),"checkpoint":game.checkpoint_for(2)}))
 await tap(2,"interact");await frames(24)
 var registered:Vector3=game.checkpoint_spawn_for(2)
 var native_floor:=root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p2.global_position+Vector3.UP*.30,p2.global_position-Vector3.UP*.50,1,[p2.get_rid()]))
 print("CAULDRON actual ordinary blocked-return witness expected spawn=",spawn2," current registered=",registered," authored fire pad=",fire.seat_pads[1]," actual native respawned event=",respawn_events," final settled=",p2.global_position," floor=",native_floor.get("position")," source collider=",native_floor.get("collider")," grounded=",p2.is_on_floor()," lease=",p2.has_meta("dungeon_visual_lease"))
 var event_ok:bool=respawn_events.size()==1 and respawn_events[0].actual.distance_to(registered)<.05 and respawn_events[0].registered.distance_to(spawn2)<.05 and registered.distance_to(fire.seat_pads[1])<.05
 check(not main.dungeon_has_visit(2) and event_ok,"actual obstructed return uses exact real saved ordinary Larry kettle respawn signal")
 var settle_ok:bool=p2.is_on_floor() and not native_floor.is_empty() and native_floor.normal.y>.78 and absf(native_floor.position.y-p2.global_position.y)<.10 and xz_delta(p2.global_position,registered)<.40 and absf(native_floor.position.y-(registered.y-1.))<.24
 check(settle_ok,"actual ordinary Larry respawn physically settles on original native floor beneath elevated authored seat pad")
 check(game.checkpoint_for(2)==cp2 and not p2.has_meta("dungeon_visual_lease") and main.player(2).cam.cam.cull_mask==cam2 and not game.jui_conversions.row(2).tools.has(tool),"blocked recovery restores original checkpoint/camera and never grants tool")
 obstacle.queue_free();await frames(3)
 var manor:Node3D=main.level.get_node("ScaryMansion")
 # Explicit fixture starts on real courtyard as prior actual source test;
 # this is not the tool source and cannot create the already-earned tool.
 p1.global_position=manor.to_global(Vector3(0,0,-6))+Vector3.UP*.12;p1.velocity=Vector3.ZERO;p1.forced={"move":Vector3.ZERO};await frames(20)
 check(await walk(p1,[manor.to_global(Vector3(-4,0,-8))]),"physical authentic Doc approach carrying actual persisted earned Bell")
 main.open_menu(1);await process_frame
 var inventory=main.menu_for(1)
 if not is_instance_valid(inventory):quit(5);return
 inventory._show("inventory");await process_frame
 var give:Button=inventory._jui_tool_buttons.get(tool)
 check(is_instance_valid(give) and give.visible and not give.disabled,"actual personal inventory Give Doc payment-free button")
 if not is_instance_valid(give):quit(6);return
 give.pressed.emit();await process_frame
 check(game.jui_conversions.row(1).tools.get(tool)=="delivered" and game.jui_conversions.row(1).parts.is_empty(),"actual persisted earned Bell delivered to Doc; no unapproved recipe")
 check(game.checkpoint_for(1)==cp and game.checkpoint_for(2)==cp2 and main.story.checkpoint_bear.receipts.size()==unique_count,"actual ordinary checkpoints and original unique Bear receipt unchanged after delivery")
 var wallet=JSON.parse_string(JSON.stringify(game.wallet_save()));game.restore_wallets(wallet)
 check(game.jui_conversions.row(1).tools.get(tool)=="delivered" and not game.jui_conversions.row(2).tools.has(tool),"actual wallet roundtrip preserves only authentic earning seat")
 var disk=load("res://scripts/save_game.gd")
 check(disk.save(main),"actual ordinary SaveGame writes earned Doc delivered wallet")
 var raw=FileAccess.get_file_as_string("user://save.json");var row=JSON.parse_string(raw)
 check(row.wallets["1"].jui.tools.get(tool)=="delivered" and not row.wallets["2"].get("jui",{}).get("tools",{}).has(tool),"actual persisted native disk delivered personal receipt without another seat grant")
 print("DOC CAULDRON SAVED CONTINUATION ",passed,"/",passed+failures)
 main.queue_free();await process_frame;quit(0 if failures==0 else 1)
