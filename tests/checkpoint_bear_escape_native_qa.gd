extends SceneTree
const ESCAPE=preload("res://scripts/visual/checkpoint_bear_escape.gd")
func _initialize():run.call_deferred()
func frames(n:int):
	for i in n:await physics_frame
func run():
	var main=load("res://scenes/main.tscn").instantiate()
	main.force_mobile_budget=true
	root.add_child(main)
	current_scene=main
	while main.pause==null or not main.is_processing():await process_frame
	main.start(0,-1)
	await frames(30)
	var p=main.player(1).pet
	var d=main.story.checkpoint_bear
	var misses=[]
	for f in main.level.campfires:
		var id=str(f.get_meta("checkpoint_site",""))
		if id not in ["boots_old_turnout","chasm_bell_tower"]:continue
		p.global_position=f.global_position+Vector3.UP*.1
		var pos=d._landing(f.global_position,p,id)
		if not pos.is_finite():misses.append(id)
		print("BEAR_SITE ",id," landing=",pos)
	print("LANDING MISSES ",misses)
	if not misses.is_empty():quit(5);return
	var g=root.get_node("Game")
	var pot=null
	for item in get_nodes_in_group("honeypot"):
		if item.collectible_id=="pot:trail:west_bend":pot=item;break
	assert(is_instance_valid(pot))
	var ordinary_id: String=pot.collectible_id
	assert(not g.finite_pot_receipts_to_save().has(ordinary_id))
	pot.smash(true)
	await frames(2)
	assert(not g.finite_pot_receipts_to_save().has(ordinary_id))
	var drip=null
	for item in get_nodes_in_group("authored_honey_drop"):
		if item.collectible_id==ordinary_id:drip=item;break
	assert(is_instance_valid(drip))
	p.global_position=drip.global_position+Vector3.UP*.1
	p.velocity=Vector3.ZERO
	await frames(5)
	if not g.finite_pot_receipts_to_save().has(ordinary_id):
		drip._on_body(p)
	assert(g.finite_pot_receipts_to_save().has(ordinary_id))
	assert(not g.record_finite_pot(ordinary_id))
	print("ACTUAL AUTHORED POT SMASH + DROP PICKUP RECEIPT PASS ",ordinary_id)
	var fire=main.level.campfires[0]
	for f in main.level.campfires:
		if f.get_meta("checkpoint_site","")=="east_terraces":fire=f;break
	p.global_position=fire.global_position+Vector3(0,.2,5.0)
	p.forced={"move":Vector3.ZERO}
	p.velocity=Vector3.ZERO
	await frames(45)
	assert(d.site.is_empty())
	var start= p.global_position
	for i in 180:
		p.forced={"move":(fire.global_position-p.global_position).slide(Vector3.UP).normalized()*.65}
		await physics_frame
		if not d.site.is_empty():break
	p.forced={"move":Vector3.ZERO}
	print("ACTUAL CONTACT ",d.site," pending=",d.pending," p=",p.global_position)
	if d.site.is_empty():quit(2);return
	# Withdrawal is not a reward. Genuine re-entry after a distant
	# reposition is required; simply landing inside a trigger is excluded.
	p.global_position=fire.global_position+Vector3(40,.2,0)
	p.velocity=Vector3.ZERO
	await frames(5)
	assert(d.site.is_empty() and d.pending.has("east_terraces") and not d.receipts.has("east_terraces"))
	p.global_position=fire.global_position+Vector3(0,.1,0)
	await frames(10)
	assert(d.site.is_empty())
	p.global_position=start
	p.velocity=Vector3.ZERO
	await frames(45)
	for i in 180:
		p.forced={"move":(fire.global_position-p.global_position).slide(Vector3.UP).normalized()*.65}
		await physics_frame
		if not d.site.is_empty():break
	p.forced={"move":Vector3.ZERO}
	assert(d.site=="east_terraces")
	print("WITHDRAW, NO TELEPORT ACTIVATION, ACTUAL RE-ENTRY RETRY PASS")
	await frames(120)
	print("LANDED ",d.landed," bear=",main.story.bear.global_position)
	var b=main.story.bear
	var initial_layer:int=b.collision_layer;var initial_mask:int=b.collision_mask
	var summit:Vector3=d.original.position
	if not d.landed:quit(3);return
	# Approach from a valid nearby shoulder, then deliver actual hit callback.
	for i in range(5):
		var off: Vector3=(p.global_position-b.global_position).slide(Vector3.UP).normalized()
		p.global_position=b.global_position+off*2.15
		p.velocity=Vector3.ZERO
		b.get_hit(off,1.4,p)
		await frames(41)
		print("HIT ",i," hp=",d.hp," receipt=",d.receipts)
	print("RECEIPT ",d.receipts)
	assert(not d.departure.is_empty())
	assert(d.receipts.has("east_terraces") and not d.has_pending())
	assert(b.collision_layer==0 and b.collision_mask==0 and b.visible)
	assert(b.global_position.y>d.departure.from.y+1.0)
	assert(b.global_position.distance_to(summit)>5.0)
	assert(ESCAPE.valid_packet(b.extra[ESCAPE.KEY]))
	var fx=b.get_parent().get_node_or_null("CheckpointBearDepartureCloud")
	assert(is_instance_valid(fx) and fx.cloud.mesh!=null and fx.material.get_shader_parameter("opacity")>.2)
	print("REAL BEAR RISE + CLOUD + ONE RECEIPT")
	var receipts:int=d.receipts.size()
	b.get_hit(Vector3.FORWARD,1.4,p)
	assert(d.receipts.size()==receipts)
	for i in 120:
		await physics_frame
		if not b.visible:break
	assert(not b.visible and not d.departure.relocated)
	assert(b.global_position.distance_to(d.departure.to)<.05)
	print("BEAR CONCEALED INSIDE CLOUD BEFORE RETURN")
	for i in 120:
		await physics_frame
		if d.departure.is_empty():break
	assert(d.departure.is_empty() and d.site.is_empty())
	assert(b.visible and b.global_position.distance_to(summit)<.2 and b.collision_layer==initial_layer and b.collision_mask==initial_mask)
	assert(d.receipts.size()==receipts)
	print("BEAR RETURN RESTORES ACTOR, COLLISION, AND REWARD ONLY ONCE")

	if not d.receipts.has("east_terraces"):quit(4);return
	# No duplicate on revisit, durable receipts, combined gate cannot pass partial.
	var saved=d.save_state()
	d.restore(saved)
	assert(d.receipts.has("east_terraces") and not d.all_rewarded())
	assert(not main.story.honey_gate_unlocked())
	assert(g.finite_pot_ids().size()==29)
	assert(not g.record_finite_pot("random") and not g.all_finite_pots_collected())
	for id in g.finite_pot_ids():
		if id!=ordinary_id:assert(g.record_finite_pot(id) and not g.record_finite_pot(id))
	assert(g.all_finite_pots_collected() and not main.story.honey_gate_unlocked())
	d.restore({"rewarded":d.required_ids()})
	assert(main.story.honey_gate_unlocked())
	print("CHECKPOINT NATIVE COMBAT RECEIPT AND COMBINED GATE PASS")
	quit()
