extends SceneTree
## Actual Main and local production heroes. Only initial route placement;
## normal walking thereafter, with fatal fall/pit and checkpoint logic live.
const LAND := preload("res://scripts/high_lake_landform.gd")
var game
var state
var failed := 0
var passed := 0
var respawns: Dictionary = {}
var notices: Dictionary = {}

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	print("LAKE ", "PASS " if ok else "FAIL ", message)
	if ok: passed+=1
	else: failed+=1

func quiet(n:Node) -> void:
	n.set_process(false)
	n.set_physics_process(false)
	for child in n.get_children():quiet(child)

func floor_at(point:Vector3, cap:=2.0) -> Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*cap,point-Vector3.UP*8.,1)
	# Both production heroes themselves are layer 1 for Campfire contact.
	# Exclude their bodies from the ground survey, never from collisions.
	var excluded:Array[RID]=[]
	for slot in [1,2]:
		var player=game.player(slot)
		if player!=null and is_instance_valid(player.pet):excluded.append(player.pet.get_rid())
	query.exclude=excluded
	return game.level.get_world_3d().direct_space_state.intersect_ray(query)

func stage(p,at:Vector3) -> bool:
	var f:=floor_at(at)
	if f.is_empty():return false
	p.frozen=false
	p.revive(f.position+Vector3.UP*.12)
	p.global_position=f.position+Vector3.UP*.12
	p.velocity=Vector3.ZERO
	p._unassisted_drop_start=INF
	p._pit_recovery.reset()
	p.forced={"move":Vector3.ZERO}
	for t in 10:await physics_frame
	return p.is_on_floor()

func walk(p,route:Array,caption:String) -> bool:
	var start_count:int=respawns.get(p.prefix,0)
	var start_cp:Vector3=state.checkpoint_for(state.input_slot(p.prefix))
	var bound:=LAND.BOUNDS.grow(8.)
	for j in route.size():
		var point:Vector3=route[j]
		var floor:=floor_at(point)
		if floor.is_empty():
			print("NO FLOOR ",caption," ",point)
			check(false,caption);return false
		var goal:Vector3=floor.position
		var reached:=false
		for t in 600:
			var po:Vector3=p.global_position
			var d:Vector3=(goal-po).slide(Vector3.UP)
			if respawns.get(p.prefix,0)!=start_count or p.fainted or p.has_meta("passing") or p.bubble_visit!=null or not bound.has_point(Vector2(po.x,po.z)):
				print("UNINTENDED TRANSFER ",caption," ",j," ",po," checkpoint=",state.checkpoint_for(state.input_slot(p.prefix)))
				check(false,caption);return false
			if d.length()<.55 and absf(goal.y-po.y)<1.30 and p.is_on_floor():
				reached=true;break
			p.forced={"move":d.normalized()*.68}
			await physics_frame
		if not reached:
			print("STALL ",caption," ",j," at ",p.global_position," toward ",goal," on floor ",p.is_on_floor())
			for k in p.get_slide_collision_count():
				var hit=p.get_slide_collision(k)
				print("BLOCK ",hit.get_collider().get_path()," normal=",hit.get_normal())
			check(false,caption);return false
		if j%6==0 or j==route.size()-1:print("WALK ",caption," ",j,"/",route.size()," pos=",p.global_position)
	p.forced={"move":Vector3.ZERO}
	for t in 125:
		await physics_frame
		if respawns.get(p.prefix,0)!=start_count:
			check(false,caption+" delayed respawn");return false
	var end_cp:Vector3=state.checkpoint_for(state.input_slot(p.prefix))
	print("CHECKPOINT ",caption," start=",start_cp," end=",end_cp," notifications=",notices.get(state.input_slot(p.prefix),[]))
	check(true,caption)
	return true

func check_fire(fire) -> void:
	check(is_instance_valid(fire) and fire.seat_pads.size()==5,"live checkpoint with five registered pads")
	if not is_instance_valid(fire):return
	var all_dry:=true
	for pad:Vector3 in fire.seat_pads:
		var f:=floor_at(pad)
		all_dry=all_dry and not f.is_empty() and f.position.y>LAND.LAKE_Y+.55 and f.normal.y>.81 and (pad-fire.global_position).slide(Vector3.UP).length()>1.55
	check(all_dry,str(fire.name)+" five separate safe mainland pads")

func verify_saved(p,other,other_before:Vector3,fire) -> void:
	check(state.checkpoint_for(state.input_slot(p.prefix)).is_equal_approx(fire.checkpoint_position()),p.char_name+" has banked "+str(fire.name))
	check(state.checkpoint_for(state.input_slot(other.prefix)).is_equal_approx(other_before),p.char_name+" did not change the other seat checkpoint")

func deliberate_return(p,fire,exit_point:Vector3) -> void:
	var count:int=respawns.get(p.prefix,0)
	var pad:Vector3=state.checkpoint_spawn_for(state.input_slot(p.prefix))
	p.forced={"move":Vector3.ZERO}
	p.respawn() # explicit only, never part of continuous route trials
	for t in 40:await physics_frame
	check(respawns.get(p.prefix,0)==count+1 and p.is_on_floor() and p.global_position.slide(Vector3.UP).distance_to(pad.slide(Vector3.UP))<.55 and p.global_position.y>LAND.LAKE_Y+.5,p.char_name+" intentional checkpoint recovery at dry, grounded "+str(fire.name))
	await walk(p,[exit_point],p.char_name+" walks away from local recovery pad")

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while game.pause==null or not game.is_processing():await process_frame
	game.start(1,0)
	state=root.get_node("Game")
	for i in 16:await physics_frame
	var zone=game.level.get_node_or_null("HighMountain/HighLakeAdventure")
	check(zone!=null,"live lake assembled")
	if not zone:quit(1);return
	quiet(game)
	# Checkpoint contact callbacks are physically triggered even if effects
	# disabled; allow campfire pending activation as in the real game.
	for fire in game.level.campfires:fire.set_physics_process(true)
	state.seat_checkpoint_changed.connect(func(slot:int,at:Vector3):
		if not notices.has(slot):notices[slot]=[]
		notices[slot].append(at))
	var bridge_start:=Vector3(LAND.bridge_center_x(-832.),LAND.BRIDGE_NORTH.y,-832.)
	var line:Array=[bridge_start,LAND.BRIDGE_NORTH,Vector3(-67.5,LAND.BRIDGE_NORTH.y+.52,-840.2)]
	line.append_array(LAND.LAKE_DESCENT)
	var shore_end:Vector3=line[-1]
	var shore_floor:=floor_at(shore_end)
	check(not shore_floor.is_empty() and shore_floor.position.y>LAND.LAKE_Y+.45 and shore_floor.position.y<LAND.LAKE_Y+2.0,"descent ends on physical dry water bank")
	var east:Array=LAND.PATH.slice(0,3)
	east.append_array(LAND.SHORE.slice(1,4))
	# Main east shore spur runs beside the snow yard, with a grassy
	# apron and a clear open fort entrance.
	east.append(Vector3(99.,154.5,-793.))
	east.append(Vector3(103.0,154.5,-793.4))
	east.append(Vector3(104.9,154.5,-793.9))
	var west=game.level.get_node_or_null("GreatWallLakeshoreFire")
	var east_fire=game.level.get_node_or_null("GreatWallPlayShoreFire")
	check_fire(west);check_fire(east_fire)
	if not west or not east_fire:quit(1);return
	for cp in [west,east_fire]:
		for pose:Transform3D in zone.get_meta("shore_pine_seats",[]):
			var gap:float=pose.origin.slide(Vector3.UP).distance_to(cp.global_position.slide(Vector3.UP))
			if gap<4.0:print("CHECKPOINT NEAR PINE ",cp.name," dist=",gap," at ",pose.origin)
	# Quick validation starts just above each changed checkpoint shoulder;
	# full no-jump bridge/public approach roundtrips remain the default.
	var checkpoint_only := "--checkpoint-only" in OS.get_cmdline_user_args()
	if checkpoint_only:
		line=line.slice(9)
		east=east.slice(2)
	var one=game.player(1).pet
	var two=game.player(2).pet
	for pet in [one,two]:
		pet.respawned.connect(func():respawns[pet.prefix]=int(respawns.get(pet.prefix,0))+1)
	for p in [one,two]:
		p.set_physics_process(true)
		var other=two if p==one else one
		other.collision_layer=0
		p.collision_layer=1
		var prefix:String=p.char_name
		var other_before:Vector3=state.checkpoint_for(state.input_slot(other.prefix))
		check(await stage(p,line[0]),prefix+" staged at public rocky descent start")
		if await walk(p,line,prefix+(" lower switchback to winding lakeshore" if checkpoint_only else " bridge to winding lakeshore")):
			verify_saved(p,other,other_before,west)
			var reverse:=line.duplicate();reverse.reverse()
			await walk(p,reverse,prefix+(" continuous shore-to-lower-switchback return" if checkpoint_only else " continuous shore-to-bridge return"))
			check(respawns.get(p.prefix,0)==0,prefix+(" no accidental respawn on lower-switchback roundtrip" if checkpoint_only else " no accidental respawn on entire bridge roundtrip"))
			await deliberate_return(p,west,LAND.LAKE_DESCENT[-1])
		check(await stage(p,east[0]),prefix+" staged on public eastern approach")
		if await walk(p,east,prefix+" eastern path to lower forest/play shore"):
			verify_saved(p,other,other_before,east_fire)
			var r:=east.duplicate();r.reverse()
			await walk(p,r,prefix+" continuous return from forest/play shore")
			check(respawns.get(p.prefix,0)==1,prefix+" no accidental respawn on entire east roundtrip")
			await deliberate_return(p,east_fire,Vector3(99.,154.5,-793.))
		check(respawns.get(p.prefix,0)==2,prefix+" only two deliberate recovery calls, no accidental respawn")
		p.set_physics_process(false)
		p.collision_layer=0
	print("LAKE RESULT ",passed," passed, ",failed," failed; respawns=",respawns)
	game.queue_free();await process_frame;quit(int(failed>0))
