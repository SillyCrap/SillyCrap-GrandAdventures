extends "res://tests/roster_moves_qa.gd"
## Fixed 60 Hz. Real player input, collision, two Slugs and the ring actor.
const Slug := preload("res://scripts/honey_slug.gd")

func run():
	stage = Stage.new()
	root.add_child(stage)
	stage.add_to_group("stiffles_graphics_host")
	stage.add_to_group("snow_enemy_encounter_director")
	solid(StaticBody3D.new(),Vector3(0,49.5,0),Vector3(160,1,160))
	p = load("res://scripts/pet.gd").new()
	p.setup(Characters.SLUG,"p1_")
	stage.add_child(p)
	var other = load("res://scripts/pet.gd").new()
	other.setup(Characters.SLUG,"p2_")
	other.position = start + Vector3(-7,0,0)
	other.forced = {"move":Vector3.ZERO}
	stage.add_child(other)
	stage.players = [{"pet":p,"leaving":false,"remote":false,"slot":1},
		{"pet":other,"leaving":false,"remote":false,"slot":2}]
	await reset()
	var origin: Vector3 = p.position
	var hitbox: Vector3 = p.col.shape.size
	check(p.is_on_floor() and other.is_on_floor(),"both seats standing")
	p.forced = {"jump":true, "hold":true}
	await frames(1)
	p.forced = {"hold":true}
	await frames(25)
	check(p.velocity.y > 5. and p.model._flight > .99 and p.model.actual.rotation.x < -.12,"powered vertical launch")
	check(p.model.wake.size()==2 and p.model.wake[0].visible and p.model.wake[1].visible,"vertical lift trails from both cape hems")
	check(other.model.wake.is_empty(),"grounded seat allocates no trails")
	check(p.glide == 0. and p.walter_flight == 0.,"independent of Larry and Walter")
	p.forced = {"move":Vector3.BACK,"hold":true}
	await frames(30)
	check(p.model.actual.rotation.x > .52 and p.position.z-origin.z > 1.,"lead with the chest")
	check(other.model._flight == 0. and other.is_on_floor(),"local independent rigs")
	p.forced = {"move":Vector3.RIGHT,"hold":true}
	await frames(6)
	check(p.model.actual.rotation.z < -.08,"bank into real change of direction")
	await frames(13)
	var wake = p.model.wake[0]
	check(wake.points.size()<=15 and wake.points[-1].x>wake.points[0].x+.38 and wake.stroke.get_surface_count()==1,"bounded curve follows the turn")
	check(p.velocity.x>4. and p.velocity.y>5.,"pilot has lift and steering")
	p.forced = {"move":Vector3.FORWARD,"signature":true,"hold":true}
	await frames(1)
	p.forced = {"move":Vector3.FORWARD,"hold":true}
	await frames(15)
	check(p.moves.evading and absf(p.model.actual.rotation.z)>.37 and p.velocity.y>5.,"aerial shell bank keeps lift")
	check(p.model.swig == 0. and p.model._flight>.99,"no drink on dodge")
	await frames(20)
	var climbed: float = p.position.y-origin.y
	print("Vertical climb ",climbed," final speed ",p.velocity.y)
	check(not p.moves.evading and climbed>8. and absf(p.velocity.y-5.1)<.01,"sustained flight beyond a double jump")
	p.forced = {"move":Vector3.ZERO}
	await frames(15)
	check(not wake.visible and wake.points.is_empty(),"release sheds the wake")
	check(p.velocity.y<0. and p.model._flight<.01 and p.model._air>.99,"release poses for descent")
	p.forced = {"hold":true}
	await frames(18)
	check(p.velocity.y>0. and p.model._flight>.99,"can regain lift after letting go")
	p.menu_input_blocked=true
	await frames(16)
	check(p.velocity.y<0. and p.model._flight==0.,"menu releases thrust")
	p.forced = {"move":Vector3.ZERO}
	p.menu_input_blocked=false
	await frames(65)
	# A hard landing can trigger the normal tumble and get-up sequence.
	for tick in 300:
		if not p.rig or not p.rig.ragdolling: break
		await frames(1)
	check(not p.rig or not p.rig.ragdolling,"regain control after impact")
	check(p.is_on_floor() and absf(p.position.y-origin.y)<.01,"physical landing")
	check(p.model._flight==0. and p.model._air==0. and absf(p.model.actual.rotation.x)<.002,"upright after recovery")
	check(not p.fainted and p.col.shape.size==hitbox,"unchanged collision bounds")
	await reset()
	p.forced = {"jump":true}
	await frames(1)
	p.forced = {"move":Vector3.ZERO}
	await frames(11)
	check(p.model._flight==0. and p.position.y-origin.y>.05 and p.position.y-origin.y<1.,"short hop without thrust")
	await frames(35)
	p.forced = {"signature":true}
	await frames(1)
	p.forced = {"hold":true,"jump":true}
	await frames(1)
	p.forced = {"hold":true,"move":Vector3.BACK}
	await frames(30)
	check(p.model.swig>0. and p.model._flight>.99 and p.velocity.y>5.,"milk in flight")
	check(absf(p.model.actual.rotation.x)<.25 and p.model.elbows.size()==2,"bottle stays upright with both mounts")
	check(other.model.swig==0. and other.model._bank==0.,"other player unaffected")
	var hero = Slug.new().build(true)
	stage.add_child(hero)
	hero.pose(.016,1.,0.,true,1.)
	hero.position += Vector3.RIGHT*1.1
	hero.pose(.08,1.,0.,true,1.)
	check(hero._cloth.length()>.03,"lateral inertia")
	hero.position += Vector3.LEFT*100.
	hero.pose(.016,0.)
	check(not hero.wake[0].visible and hero.wake[0].points.is_empty(),"no streak on teleport")
	check(hero._bank==0. and hero._flight==0. and hero._motion.is_zero_approx(),"teleport resets pose")
	hero.unload_visual()
	await process_frame
	hero.build(false)
	hero.pose(.1,.8)
	check(hero.wake.is_empty(),"cave form inherits no flash")
	check(hero.rig.get_bone_count()==24 and hero.elbows.is_empty(),"original crawling form remains independent")
	hero.unload_visual()
	await process_frame
	hero.build(true)
	hero.pose(.016,1.,1.)
	check(hero.rig.get_bone_count()==42 and hero.elbows.size()==2 and hero._air==0.,"keeper flexes on the ground after remount")
	for fps: int in [30,60,120]:
		hero.position += Vector3.RIGHT*10.
		hero.pose(0.,0.)
		var peak := 0.
		for i in fps*2:
			var u := float(i)/fps
			hero.position.x += (5. if u < 1. else -5.)/fps
			hero.pose(1./fps,1.,0.,u<1.,sin(TAU*u),u<.75)
			if i==fps/2:
				var trail = hero.wake[0]
				check(trail.visible and trail.points.size()<=ceili(trail.life/trail.spacing)+1,"bounded wake at "+str(fps))
			peak = maxf(peak,maxf(absf(hero._cloth.x),absf(hero._cloth.y)))
		check(peak<=1. and hero.actual.transform.is_finite() and hero._air==0.,"bounded reversal at "+str(fps))
	stage.queue_free()
	await process_frame
	print("SUPER SLUG FLIGHT ",checks-errors,"/",checks)
	quit(int(errors>0))
