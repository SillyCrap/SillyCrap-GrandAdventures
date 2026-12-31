extends SceneTree
func _initialize():run.call_deferred()
func frames(n:int):
	for i in n:await physics_frame
func approach(p,fire):
	p.global_position=fire.global_position+Vector3(0,.2,5.0)
	p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
	await frames(45)
	for i in 180:
		p.forced={"move":(fire.global_position-p.global_position).slide(Vector3.UP).normalized()*.65}
		await physics_frame
		if fire.overlaps_body(p):
			await frames(12)
			p.forced={"move":Vector3.ZERO}
			return true
	p.forced={"move":Vector3.ZERO}
	return false
func check(ok:bool,msg:String)->bool:
	print(("PASS " if ok else "FAIL ")+msg)
	if not ok:quit(1)
	return ok
func run():
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main);current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(0,-1);await frames(35)
	var g=root.get_node("Game")
	var d=main.story.checkpoint_bear
	var path=load("res://scripts/bee_latis_path.gd")
	var ids:Array=[]
	var safe:=true
	for item in get_nodes_in_group("honeypot"):
		ids.append(item.collectible_id)
		safe=safe and not path.inside(item.authored_world_site) and not path.behind_arch(item.authored_world_site)
	var want:Array=g.finite_pot_ids().duplicate();ids.sort();want.sort()
	if not check(ids==want and ids.size()==29 and safe,"29 actual authored pot IDs exact, none in gated ascent"):return
	var fires:Array=[]
	for f in main.level.campfires:
		fires.append(str(f.get_meta("checkpoint_site","")))
		safe=safe and not path.inside(f.global_position) and not path.behind_arch(f.global_position)
	var needed:Array=d.registered_ids().duplicate();fires.sort();needed.sort()
	if not check(fires==needed and fires.size()==needed.size() and safe,"all actual physical kettle IDs exact, none in gated ascent"):return
	var p=main.player(1).pet
	var prior:Vector3=g.checkpoint_for(1)
	var fire=d._fire_for("east_terraces")
	var next=d._fire_for("plaza_steps")
	if not check(await approach(p,fire),"actual walk into new east terraces kettle"):return
	for i in 70:
		if d.site=="east_terraces":break
		await physics_frame
	if not check(d.site=="east_terraces" and d.pending.has("east_terraces") and g.checkpoint_for(1).is_equal_approx(prior) and not fire.lit,"new kettle proposes Bear, no save or ignition"):return
	if not check(await approach(p,next),"actual walk into different kettle while unresolved"):return
	if not check(g.checkpoint_for(1).is_equal_approx(prior) and d.pending.size()==1 and d.pending.has("east_terraces") and not d.receipts.has("plaza_steps"),"unresolved challenge locks subsequent unearned kettle"):return
	if not check(await approach(p,fire),"physical re-entry original unresolved kettle"):return
	for i in 100:
		if d.site=="east_terraces" and d.landed:break
		await physics_frame
	if not check(d.site=="east_terraces" and d.landed,"original challenge resets after retreat"):return
	var b=main.story.bear
	for i in 780:
		if p.death_active:break
		p.global_position=b.global_position+Vector3(0,0,2.05)
		p.velocity=Vector3.ZERO;p.forced={"move":Vector3.ZERO}
		await physics_frame
	if not check(p.death_active and g.checkpoint_for(1).is_equal_approx(prior) and not d.receipts.has("east_terraces"),"three actual Bear paw strikes lethally defeat hero, previous kettle retained"):return
	p.forced={"move":Vector3.ZERO}
	for i in 360:
		if d.site=="east_terraces" and d.retrying and d.landed:break
		await physics_frame
	if not check(not p.death_active and d.site=="east_terraces" and d.retrying and d.hp==d.HITS and d.anchor.distance_to(prior)<1.0 and p.global_position.distance_to(g.checkpoint_spawn_for(1))<8.0,"actual Pet respawn and authentic Bear full-health retry at saved previous kettle"):return
	var saved=d.save_state()
	if not check(saved.retry_slot==1 and saved.pending==["east_terraces"],"active retry save retains original proposal and owner seat"):return
	for i in 5:
		var off:Vector3=Vector3(0,0,2.05)
		p.global_position=b.global_position+off
		p.velocity=Vector3.ZERO
		b.get_hit(off.normalized(),1.4,p)
		await frames(41)
		print("RETRY_HIT ",i," hp=",d.hp)
	if not check(d.receipts.has("east_terraces") and d.receipts.size()==1 and not d.has_pending() and g.checkpoint_for(1).is_equal_approx(prior),"retry victory grants original pot, no faraway save or teleport"):return
	if not check(await approach(p,fire),"physical revisit won original kettle"):return
	if not check(g.checkpoint_for(1).is_equal_approx(fire.checkpoint_position()) and fire.lit and d.site.is_empty(),"cleared kettle establishes save only on physical revisit, no second Bear"):return
	for id in g.finite_pot_ids():g.record_finite_pot(id)
	d.restore({"rewarded":d.required_ids()})
	if not check(main.story.honey_gate_unlocked(),"all 29 fixed pots and required public Bear receipts unlock gate"):return
	print("CHECKPOINT KETTLE RULE NATIVE PASS")
	quit()
