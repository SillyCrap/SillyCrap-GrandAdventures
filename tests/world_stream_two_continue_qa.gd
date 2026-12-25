extends "res://tests/world_stream_combined_main_qa.gd"
## Separate actual two-seat Continue from the completed combined native
## fresh adventure. That prior fixture saved the actual previously traversed
## registered WestPassTurnout/BearPeakTrail identities. Never invent a save.
func settled(p:CharacterBody3D)->bool:
 var exclusions:Array[RID]=[]
 for actor in pets:exclusions.append(actor.get_rid())
 var ray:=PhysicsRayQueryParameters3D.create(p.global_position+Vector3.UP*.4,p.global_position-Vector3.UP*1.1,1,exclusions)
 var hit:=space.intersect_ray(ray)
 return p.is_on_floor() and absf(p.velocity.y)<.25 and not hit.is_empty() and hit.normal.y>=.65 and absf(p.global_position.y-hit.position.y)<.45
func run()->void:
 seed(42)
 var save=load("res://scripts/save_game.gd")
 var saved:Array=save.list_slots().filter(func(row):return row.name=="World Stream Native QA" and row.has_save)
 if saved.size()!=1:printerr("TWO CONTINUE actual prior adventure unavailable");await finish(2);return
 var id:String=saved[0].id
 var path:="user://adventures/"+id+".json"
 var source_sha:=FileAccess.get_sha256(path)
 var draft=ResourceLoader.load("user://world_stream_checkpoint_registry.draft.res")
 if draft==null:printerr("TWO CONTINUE actual prior native registry unavailable");await finish(2);return
 var registry:Dictionary=draft.get_meta("checkpoint_registry_v1",{})
 game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
 game.world_stream_candidate=config()
 var cert={"schema":1,"host_contract":"physical_xyz_terrain_scatter_transport_and_checkpoint_v1","tested_seats":[2],"supported_modes":["offline_continue"],"unsupported_modes":["lan_host","lan_guest","unknown_checkpoint"],"tested_mode_seats":{"offline_continue":[2]}}
 game.world_stream_selection={"verified":true,"certificate":cert,"registry":registry}
 game.world_stream_candidate.building_options={"runtime_admission":true,"expanded_admission":true,"jade_admission":true,"bog_admission":true}
 game.world_stream_candidate.cave_artifact=ResourceLoader.load("user://queen_cave_stream_exact.res");game.world_stream_candidate.cave_host_verified=true
 root.add_child(game);current_scene=game
 if not await wait_for(func():return is_instance_valid(game._title_front) and game._title_front.visible and not game._title_loading,120.):printerr("TWO CONTINUE actual title unavailable");await finish(2);return
 game._title_front.skip_intro()
 for device in [1,2]:pad(device,JOY_BUTTON_A)
 if game._title_devices.size()!=2:printerr("TWO CONTINUE two actual title devices missing");await finish(2);return
 game._title_front.load_button.pressed.emit();await process_frame
 var button:Button
 for node in game._title_picker.find_children("*","Button",true,false):
  if node.text=="World Stream Native QA":button=node;break
 if not is_instance_valid(button):printerr("TWO CONTINUE actual saved row missing");await finish(2);return
 button.pressed.emit()
 if FileAccess.get_sha256(path)!=source_sha or not game._startup_gate.has_request("adventure") or not game.players.is_empty():
  printerr("TWO CONTINUE source changed or title request not held before physical build");await finish(2);return
 if not await wait_for(func():return game.is_playing() and game.players.size()==2,600.):printerr("TWO CONTINUE actual selected mode timeout ",game.world_stream_decision);await finish(2);return
 route_gate=game.world_stream_host
 var choice:Dictionary=game.world_stream_decision
 if not is_instance_valid(route_gate) or not choice.stream or choice.mode!="offline_continue" or choice.save_sha256!=source_sha or choice.seats!=[1,2] or not choice.companion.is_empty() or game._startup_gate.worker_count!=1:
  printerr("TWO CONTINUE actual exact selected authority missing ",choice);await finish(2);return
 var a:Dictionary=choice.positions[0];var b:Dictionary=choice.positions[1]
 if a.owner!="lower" or b.owner!="high" or absf(a.at.y-b.at.y)<100.:
  printerr("TWO CONTINUE actual original lower/high ownership mismatch ",choice.positions);await finish(2);return
 pets=[game.player(1).pet,game.player(2).pet]
 space=root.world_3d.direct_space_state
 for i in 180:
  if i>=40 and pets.all(func(p):return settled(p)):break
  await physics_frame
 if not pets.all(func(p):return settled(p)) or pets[0].global_position.distance_to(a.at)>3. or pets[1].global_position.distance_to(b.at)>3.:
  printerr("TWO CONTINUE actual loaded floor roots wrong ",pets.map(func(p):return p.global_position)," expected ",choice.positions);await finish(3);return
 var g=root.get_node("Game")
 var checkpoints:Dictionary=g.secondary_checkpoints_to_save().duplicate(true)
 var wallets:Dictionary=g.wallet_save().duplicate(true)
 for p in pets:respawns[p]=0;p.respawned.connect(func():respawns[p]+=1);p.forced={"move":Vector3.ZERO}
 for p in pets:p.respawn()
 for i in 240:
  if i>=40 and pets.all(func(p):return settled(p) and respawns[p]==1):break
  await physics_frame
 if not pets.all(func(p):return settled(p) and respawns[p]==1) or g.secondary_checkpoints_to_save()!=checkpoints or g.wallet_save()!=wallets:
  printerr("TWO CONTINUE actual same-pad self-exclusion respawns or seat data failed ",pets.map(func(p):return p.global_position)," respawns ",respawns);await finish(3);return
 printerr("TWO CONTINUE SUCCESS actual two independent saved/respawned seats ",choice.positions," actual ",pets.map(func(p):return p.global_position)," preserved seat data, one worker ",route_gate.diagnostic())
 await finish(0)
