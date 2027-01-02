extends "res://tests/roster_moves_qa.gd"
## JUMP_HZ=60 godot --headless --fixed-fps 60 -s tests/second_jump_qa.gd
## Actual player controls, collisions and final modifier output on each rig.
var hz := 60
var travel := 0.
var last_yaw := 0.
var span := 0.
var hooks := 0
var fall_reads := 0
var clear_grip := true
var tucked := false
var planted := true
var seen := 0


func run():
	if OS.has_environment("JUMP_HZ"):hz=int(OS.get_environment("JUMP_HZ"))
	Engine.physics_ticks_per_second = hz
	stage = Stage.new()
	root.add_child(stage)
	stage.add_to_group("stiffles_graphics_host")
	solid(StaticBody3D.new(),Vector3(0,49.5,0),Vector3(160,1,160))
	for spec in Characters.STARTERS:
		if spec.model not in ["gomez","ram","larry"]:continue
		p = load("res://scripts/pet.gd").new()
		p.setup(spec,"p1_")
		p.position = start
		p.forced = {"move":Vector3.ZERO}
		stage.add_child(p)
		stage.players = [{"pet":p,"leaving":false,"remote":false,"slot":1}]
		await reset()
		if p.who=="larry":
			check(p.air_move==null and not p.anim.has_animation_library("sky"),"other heroes keep their own air controls")
		else:
			check(p.air_move!=null and p.anim.has_animation(p.air_move.clip),"installed private clip")
			p.rig.sk.get_node("StrikeActing").modification_processed.connect(_read_pose)
			await _flight()
			if p.who=="gomez":await _coast()
			await _interruption()
			await _replica()
			p.rig.sk.get_node("StrikeActing").modification_processed.disconnect(_read_pose)
		p.queue_free()
		stage.players.clear()
		await frames(3)
	stage.queue_free()
	await frames(3)
	print("SECOND JUMP ",hz," Hz ",checks-errors,"/",checks)
	quit(int(errors>0))


func _read_pose():
	if not p.air_move:return
	var sk: Skeleton3D = p.rig.sk
	if p.who=="ram" and p.cur_anim=="air" and p.jumps==0 and p.velocity.y<0.:
		var bell := sk.find_bone(&"chime.hang")
		var down := sk.get_bone_global_pose(bell).basis*sk.get_bone_global_rest(bell).basis.inverse()*Vector3.DOWN
		var cane := sk.get_bone_global_pose(sk.find_bone(&"cane.prop")).origin
		if down.y>-.80 or cane.x<.18 or cane.z<.04:clear_grip=false
		fall_reads += 1
	if p.air_move.age<0. or p.cur_anim!=p.air_move.clip:return
	if p.who=="gomez":
		if p.velocity.y<0. and p.air_move.spread()<.72:tucked=true
		if p.air_move.age<.31 or p.air_move.spread()<.999:return
		var cloth = sk.get_node("StrikeActing").props
		if not cloth.cape.visible:return
		var cols: int = cloth._cols
		span = maxf(span,cloth.grid[cols*7+6].distance_to(cloth.grid[cols*6+6]))
		for end in [0,cols]:
			var paw := sk.find_bone("paw_digits.L" if end==0 else "paw_digits.R")
			if cloth.grid[end].distance_to(sk.get_bone_global_pose(paw).origin)>.001:planted=false
		seen += 1
	else:
		var facing := sk.get_bone_global_pose(0).basis*sk.get_bone_global_rest(0).basis.inverse()*Vector3.BACK
		var yaw := atan2(facing.x,facing.z)
		travel += wrapf(yaw-last_yaw,-PI,PI)
		last_yaw = yaw
		if sk.get_node("ChimeGust").visible:seen+=1
		if sk.get_bone_global_pose(sk.find_bone("chime.hang")).origin.y>.76:hooks+=1


func _press_twice():
	await reset()
	p.forced={"move":Vector3.BACK,"jump":true,"hold":true}
	await frames(roundi(.22*hz))
	check(not p.is_on_floor() and p.jumps==1 and (not p.air_move or p.air_move.age<0.),"first jump stays ordinary")
	p.forced.hold=false
	await frames(1)
	p.forced.jump=true
	p.forced.hold=true
	await frames(1)


func _launch():
	await _press_twice()
	check(p.cur_anim==p.air_move.clip and p.jumps==0 and p.glide<=0.,"one paid press, separate from powered glide")


func _prop_visible() -> bool:
	if p.who=="ram":return p.rig.sk.get_node("ChimeGust").visible
	return p.rig.sk.get_node("StrikeActing").props.cape.visible


func _flight():
	# Compare the same input on the same rig at this tick rate. A jump's
	# first tick is the unintegrated impulse, including in the original arc.
	var collider: Transform3D = p.col.transform
	var ability = p.air_move
	p.air_move=null
	await _press_twice()
	var plain := 0.
	for k in 2*hz:
		await physics_frame
		plain=maxf(plain,p.position.y-50.)
		if p.is_on_floor():break
	var old_travel: float = p.position.z-start.z
	p.air_move=ability
	check(plain>2.8 and p.is_on_floor(),"unassisted double jump baseline")
	seen=0
	travel=0.
	span=0.
	hooks=0
	await _launch()
	if p.who=="ram":p.forced.hold=false
	var high := 0.
	var at := 0
	var sink := 0.
	for k in 3*hz:
		await physics_frame
		if k==roundi(.27*hz):p.forced.jump=true
		high=maxf(high,p.position.y-50.)
		sink=minf(sink,p.velocity.y)
		if p.is_on_floor():
			at=k+1
			break
	var range_m: float = p.position.z-start.z
	print("PROFILE ",p.who," old apex ",plain," m old travel ",old_travel," m apex ",high," m distance ",range_m," m second to land ",float(at)/hz," s turn ",rad_to_deg(travel)," hem ",span," visible ",seen," raised ",hooks)
	check(at>0 and p.air_move.age<0. and not p.death_active and p.col.transform==collider,"safe landing with original collision")
	check(seen>.35*hz,"sustained readable effect")
	if p.who=="ram":
		check(fall_reads>=3 and clear_grip,"cane clears coat and chime hangs through the drop")
		check(absf(travel-TAU)<.09 and hooks>=2,"one pirouette and ringing hand")
		check(high-plain>1.25 and high-plain<1.7 and at<1.28*hz,"tap gust lifts higher, no repeated thrust")
		check(p.facing.dot(Vector3.BACK)>.99 and absf(p.model_root.rotation.y)<.05,"turn never drives steering or camera")
	else:
		check(sink>=-2.15 and absf(high-plain)<.01 and range_m>2.*old_travel and at<2.2*hz,"sustained descent without climbing")
		check(tucked,"anticipate approaching ground")
		check(span>1.50 and planted,"both cuffs pinned to paws, wide hem")
	await frames(5)
	check(not _prop_visible() and p.jumps==1 and p.cur_anim!=p.air_move.clip,"clean landing and rearm")


func _coast():
	await _launch()
	await frames(roundi(.54*hz))
	p.forced.move=Vector3.RIGHT
	await frames(roundi(.55*hz))
	check(p.velocity.x>8. and p.facing.x>.98 and p.velocity.y<0.,"steer through a right turn")
	p.forced.hold=false
	await frames(3)
	check(p.air_move.age<0. and p.velocity.y < -2.5 and p.air_move.spread()<1. and is_finite(p._unassisted_drop_start),"release folds and restores ordinary fall")
	p.forced.hold=true
	p.forced.jump=true
	await frames(ceili(.15*hz))
	check(p.air_move.age<0. and not _prop_visible() and p.velocity.y<0.,"no free reopening")
	await frames(hz) # let the ordinary pre-landing input buffer expire before relocating
	var wall := StaticBody3D.new()
	solid(wall,start+Vector3(0,3,8),Vector3(16,6,.15))
	await _launch()
	await frames(roundi(.84*hz))
	check(p.position.z<start.z+8. and p.air_move.age<0. and not _prop_visible(),"wall intercepts sail")
	wall.queue_free()
	# Leave a high platform, clear its edge, coast down to the lower plain.
	var ledge := StaticBody3D.new()
	var ground := start
	start+=Vector3.UP*6.
	solid(ledge,start+Vector3(0,-.52,-2),Vector3(10,1,10))
	await _launch()
	p.forced.move=Vector3.ZERO
	await frames(roundi(2.6*hz))
	check(not p.is_on_floor() and p.air_move.gliding() and p.position.z>ground.z+24. and p.position.y<start.y,"neutral coast beyond launch height")
	await frames(3*hz)
	check(p.is_on_floor() and p.position.y<50.1 and not p.death_active and not _prop_visible(),"lower terrain landing")
	ledge.queue_free()
	start=ground


func _interruption():
	var lid := StaticBody3D.new()
	solid(lid,start+Vector3(0,3.5,2),Vector3(12,.20,12))
	await _launch()
	await frames(roundi(.22*hz))
	check(p.air_move.age<0. and p.velocity.y<=0. and p.position.y<53.5,"ceiling cuts off motion")
	lid.queue_free()
	await _launch()
	await frames(roundi(.22*hz))
	p.squish()
	await frames(3)
	check(p.air_move.age<0. and not _prop_visible(),"hit wins pose")
	await frames(hz)
	await _launch()
	p.frozen=true
	await frames(3)
	check(p.air_move.age<0. and not _prop_visible(),"no frozen effects")
	p.frozen=false


func _replica():
	await reset()
	p.puppet=true
	p.net_pos=p.position+Vector3.UP*2.
	p.net_anim=p.air_move.clip
	p.velocity=Vector3.ZERO
	await frames(roundi(.4*hz))
	check(p.cur_anim==p.net_anim and _prop_visible() and p.velocity==Vector3.ZERO,"resident guest sees move without impulse")
	p.net_anim="idle"
	await frames(4)
	check(not _prop_visible() and p.air_move.age<0.,"guest release")
