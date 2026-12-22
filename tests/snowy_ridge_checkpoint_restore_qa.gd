extends SceneTree
## Actual merged upper heightfield, real outpost/market/patrol structures
## and production Pet bodies. --full-main switches to assembled Main.
var state
var level
var game
var site
var high
var passed:=0
var failed:=0
var count:=0
func _initialize():run.call_deferred()
func check(ok:bool,text:String):
	print("RIDGE CHECKPOINT ","PASS " if ok else "FAIL ",text)
	if ok:passed+=1
	else:failed+=1
func quiet(n):
	n.set_process(false);n.set_physics_process(false)
	for c in n.get_children():quiet(c)
func run():
	state=root.get_node("Game")
	var heroes:Array=[]
	if "--full-main" in OS.get_cmdline_user_args():
		game=load("res://scenes/main.tscn").instantiate();game.force_mobile_budget=true
		root.add_child(game);current_scene=game
		while game.pause==null or not game.is_processing():await process_frame
		game.start(1,0)
		for i in 16:await physics_frame
		level=game.level;high=level.high;site=high.get_node("SnowyRidgeOutpost")
		heroes=[game.player(1).pet,game.player(2).pet]
		quiet(game)
	else:
		var stub:=GDScript.new()
		stub.source_code="extends Node3D\nvar campfires: Array = []\n"
		stub.reload();level=stub.new();root.add_child(level)
		high=load("res://scripts/high_mountain.gd").new();level.add_child(high)
		high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
		high.heights.resize(high.w*high.d)
		for j in high.d:
			for i in high.w:high.heights[j*high.w+i]=high.height_at(high.X0+i*high.STEP,high.Z0+j*high.STEP)
		var b:=StaticBody3D.new();b.name="Ground"
		var shape:=HeightMapShape3D.new();shape.map_width=high.w;shape.map_depth=high.d;shape.map_data=high.heights
		var cs:=CollisionShape3D.new();cs.shape=shape;cs.scale=Vector3(high.STEP,1,high.STEP)
		b.position=Vector3((high.X0+high.X1)*.5,0.,(high.Z0+high.Z1)*.5)
		b.add_child(cs);high.add_child(b)
		site=load("res://scripts/snowy_ridge_outpost.gd").new().build(high);high.add_child(site);quiet(site)
		await load("res://scripts/upper_route_checkpoints.gd").install(level)
		for i in 2:
			var p=load("res://scripts/pet.gd").new()
			p.setup("stiffles" if i==0 else "larry","p%d_"%(i+1))
			p.position=Vector3(-250,250,-950);level.add_child(p);p.set_physics_process(false)
			heroes.append(p)
	for i in 8:await physics_frame
	state.seed_checkpoint_for(2)
	var fire=level.get_node_or_null("SnowyRidgeOutpostFire")
	check(is_instance_valid(fire),"existing checkpoint name still installs")
	if not fire:quit(1);return
	check(fire.get_meta("checkpoint_site")=="snowy_ridge_outpost" and fire.seat_pads.size()==5,"same site ID and 5 actual pads")
	check(Vector2(fire.global_position.x,fire.global_position.z).distance_to(Vector2(-142.236,-533.694))<.01,"old bowl x/z preserved")
	var okay:=true
	for pad:Vector3 in fire.seat_pads:
		okay=okay and (pad-fire.global_position).slide(Vector3.UP).length()>2.35
		for p:Vector3 in fire.seat_pads:
			if p!=pad:okay=okay and (p-pad).slide(Vector3.UP).length()>1.0
	check(okay,"five separate pads outside solid bowl")
	check(not state.register_restored_checkpoint_alias("snowy_ridge_outpost",fire.checkpoint_position()+Vector3(2.,0.,0.)),"alias rejects even adjacent unrelated coordinates")
	var old:Vector3=state.RESTORED_CHECKPOINT_CENTERS["snowy_ridge_outpost"][0]
	var route:Array=[]
	for point:Vector3 in site.path:route.append(point)
	var reverse:=route.duplicate();reverse.reverse()
	for seat in [1,2]:
		var p=heroes[seat-1];var other=heroes[2-seat]
		other.collision_layer=0;other.set_physics_process(false)
		p.collision_layer=1;p.set_physics_process(true);p.respawned.connect(func():count+=1)
		state.set_checkpoint(Vector3(4,0.5,2),seat)
		var other_cp:Vector3=state.checkpoint_for(3-seat)
		var start:Vector3=route[0]
		p.revive(start+Vector3.UP*.12);p.forced={"move":Vector3.ZERO}
		for i in 12:await physics_frame
		var before:=count
		await walk(p,route,p.char_name+" normal path to ridge shelter")
		check(state.checkpoint_for(seat).is_equal_approx(fire.checkpoint_position()),p.char_name+" physically activates checkpoint on public path")
		check(state.checkpoint_for(3-seat).is_equal_approx(other_cp),p.char_name+" leaves other seat unchanged")
		await walk(p,reverse,p.char_name+" continuous return from ridge shelter")
		check(count==before,p.char_name+" no accidental respawn")
		await recover(p,fire,seat,false)
		await walk(p,[route[0]],p.char_name+" can leave actual current pad")
		state.set_checkpoint(old,seat)
		check(state.checkpoint_for(seat).is_equal_approx(old),"legacy stored center retained before explicit recovery")
		await recover(p,fire,seat,true)
		await walk(p,[route[0]],p.char_name+" can leave actual legacy pad")
		check(state.checkpoint_for(3-seat).is_equal_approx(other_cp),p.char_name+" legacy restores own seat only")
		p.collision_layer=0;p.set_physics_process(false)
	print("RIDGE CHECKPOINT RESULT ",passed," passed / ",failed," failed")
	quit(int(failed>0))
func recover(p,fire,seat:int,old:bool):
	var before:=count
	var pad:Vector3=state.checkpoint_spawn_for(seat)
	check(pad.is_equal_approx(fire.seat_pads[seat-1]),p.char_name+" resolves "+("legacy" if old else "current")+" center to own pad")
	p.forced={"move":Vector3.ZERO};p.respawn()
	for i in 40:await physics_frame
	check(count==before+1 and p.is_on_floor() and (p.global_position-pad).slide(Vector3.UP).length()<.55 and absf(p.global_position.y-pad.y)<1.5,p.char_name+" deliberate "+("legacy" if old else "current")+" recovery grounded")
func walk(p,route:Array,text:String)->bool:
	var before:=count
	for point:Vector3 in route:
		var reached:=false
		for tick in 340:
			var d:Vector3=(point-p.global_position).slide(Vector3.UP)
			if d.length()<.30 and absf(point.y-p.global_position.y)<.85 and p.is_on_floor():reached=true;break
			if count!=before or p.fainted:break
			p.forced={"move":d.normalized()*clampf(d.length()*.65,.31,.73)}
			await physics_frame
		if not reached:
			print("STALL ",text," ",p.global_position," → ",point)
			for j in p.get_slide_collision_count():
				var hit=p.get_slide_collision(j);print("BLOCK ",hit.get_collider().get_path()," n=",hit.get_normal())
			check(false,text);return false
	p.forced={"move":Vector3.ZERO}
	for i in 110:await physics_frame
	check(count==before,text)
	return count==before
