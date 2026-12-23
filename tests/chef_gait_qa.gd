extends SceneTree
const CHEF := preload("res://scripts/visual/chef_gait.gd")
const STOCK := preload("res://assets/models/folk/cat_frantic.glb")
func _initialize() -> void: call_deferred(&"run")
func expect(ok: bool, message: String) -> bool:
	if not ok:
		printerr("CHEF QA FAILED: ",message)
		quit(1)
	return ok
func ticks(n: int) -> void:
	for k in n: await physics_frame
func bands(model: Node3D, ap: AnimationPlayer, gait: String) -> Vector3:
	var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var planted := INF
	var max_pos := -INF
	var swing := INF
	var period: float = ap.get_animation(gait).length
	var duty := .482 if gait=="run" else .565
	ap.play(gait,0.0)
	for side in ["R","L"]:
		var foot := sk.find_bone("foot."+side)
		var offset := 0.0 if side=="R" else .5
		for sample in 13:
			var contact := lerpf(.08,duty-.08,sample/12.)
			ap.seek(fposmod(contact+offset,1.0)*period,true)
			ap.advance(0)
			var point := sk.get_bone_global_pose(foot).origin
			planted=minf(planted,point.y)
			max_pos=maxf(max_pos,point.y)
		ap.seek(fposmod((1.0+duty)*.5+offset,1.0)*period,true)
		ap.advance(0)
		swing=minf(swing,sk.get_bone_global_pose(foot).origin.y)
	return Vector3(planted,max_pos,swing)

func run() -> void:
	var base := STOCK.instantiate() as Node3D
	var update := STOCK.instantiate() as Node3D
	root.add_child(base)
	root.add_child(update)
	var a := base.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var b := update.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var shared := load("res://scripts/character_walk.gd")
	shared.apply(a,"cat_frantic")
	shared.apply(b,"cat_frantic")
	CHEF.apply(b)
	for gait in ["walk","run"]:
		var old := bands(base,a,gait)
		var now := bands(update,b,gait)
		print("CHEF ANKLES ",gait," base ",old," new ",now)
		if not expect(now.y-now.x < .009 and now.z-now.y > .05 and old.y-old.x > now.y-now.x+.01,
				"ankle stance band or swing clearance"): return
	for key in ["idle","air","act"]:
		if not expect(b.get_animation(key)==a.get_animation(key),"changed unrelated "+key):return
	base.queue_free()
	update.queue_free()
	await process_frame
	var game = load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null: await process_frame
	game.start(0,0)
	var p1 = game.player(1)
	var p2 = game.join(2,1)
	if not expect(p2!=null and game.play_as(p1,"Chef Whiskers") and game.play_as(p2,"Chef Whiskers"),"could not select duplicate Chef"): return
	var p = p1.pet
	var q = p2.pet
	if not expect(p!=q and preload("res://scripts/visual/chef_elbow_rebase.gd").matches(p.anim,p.anim.get_animation("walk"),CHEF.WALK) and preload("res://scripts/visual/chef_elbow_rebase.gd").matches(q.anim,q.anim.get_animation("run"),CHEF.RUN),
			"actors did not each load the baked clips"): return
	var slab := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(44,1,35)
	col.shape=box
	slab.add_child(col)
	game.add_child(slab)
	slab.position=Vector3(75,261,65)
	p.global_position=slab.position+Vector3.UP*1.1
	q.global_position=slab.position+Vector3(0,1.1,6)
	q.forced={"move":Vector3.ZERO}
	await ticks(20)
	p.forced={"move":Vector3.RIGHT*.25}
	await ticks(23)
	if not expect(p.is_on_floor() and p.cur_anim=="walk" and q.cur_anim!="walk","walking or independent seat failed"): return
	p.forced={"move":Vector3.RIGHT,"sprint":true}
	await ticks(24)
	if not expect(p.cur_anim=="run","run not reached"): return
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await ticks(11)
	if not expect(not p.is_on_floor() and p.cur_anim=="air","jump pose failed"):return
	p.forced={"move":Vector3.ZERO}
	await ticks(100)
	p.global_position=slab.position+Vector3.UP*1.1
	q.global_position=slab.position+Vector3(0,1.1,1.5)
	p.velocity=Vector3.ZERO
	q.velocity=Vector3.ZERO
	p.facing=Vector3.BACK
	await ticks(18)
	p.forced={"move":Vector3.ZERO,"action":true}
	await ticks(5)
	if not expect(p._chef_slap_until>p.power_t and p.cur_anim=="act" and q.squish_t>0.0,"Chef lost original PvP slap"): return
	print("CHEF RIG PASS: contacts; real Main walk, run, jump, duplicate seat and Honey Slap")
	game.queue_free()
	await process_frame
	quit(0)
