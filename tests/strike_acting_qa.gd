extends "res://tests/spicy_jui_qa.gd"
## godot --headless --fixed-fps 60 -s tests/strike_acting_qa.gd
## Measure the actual leading joint on both installed and reference
## clips. A clip's nominal duration says little about readable extension.
const FPS := 240.
const PROTECTED := ["root","hips","pelvis","chest","spine","cane.prop","casey_saddle_bottle","bottle"]
var old_time := 0.
var new_time := 0.


func run():
	setup_stage()
	m.add_to_group("stiffles_graphics_host")
	for spec in Characters.STARTERS + [Characters.SLUG]:
		await spawn(spec)
		p.set_physics_process(false)
		var sk: Skeleton3D = p.rig.sk
		var layer := sk.get_node_or_null("StrikeActing")
		verify(layer != null,"own performance")
		if layer:
			if p.anim:
				p.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				_duration(sk)
			_expression(sk,layer)
		p.queue_free()
		await frames(3)
	s.cam.free()
	m.queue_free()
	await frames(3)
	print("MEAN PEAK MS ",1000.*old_time/Characters.STARTERS.size()," -> ",1000.*new_time/Characters.STARTERS.size())
	print("STRIKE ACTING ",checks-failures,"/",checks)
	quit(int(failures > 0))


func _duration(sk: Skeleton3D):
	var a: AnimationPlayer = p.anim
	var row: Array = p.moves.HERO_ATTACK[p.who]
	var source: AnimationLibrary = load("res://animations/combat/"+p.who+".res")
	var clip: Animation = source.get_animation(row[0])
	a.add_animation_library("reference",source)
	var current := a.get_animation("combat/"+row[0])
	verify(clip != current and is_equal_approx(clip.length,current.length) and is_equal_approx(clip.length,row[1]),"source and action clocks")
	var tip := sk.find_bone(row[3])
	var samples := ceili(clip.length*FPS)
	var paths := []
	var times := []
	for label in ["reference/","combat/"]:
		a.stop()
		a.play(label+row[0],0.)
		var points := PackedVector3Array()
		var reach := 0.
		for j in samples+1:
			a.seek(j * clip.length / samples,true,true)
			points.append(sk.get_bone_global_pose(tip).origin)
			reach = maxf(reach,points[0].distance_to(points[-1]))
		var held := 0.
		for v in points:
			if points[0].distance_to(v) >= .90*reach:held += clip.length/samples
		paths.append(points)
		times.append(held)
	var peak := .39 if p.who in ["larry","stiffles"] else .43
	var stable := true
	for j in samples+1:
		if j <= peak*samples or j == samples:
			stable = stable and paths[0][j].is_equal_approx(paths[1][j])
	verify(stable,"same windup, impact onset and end")
	verify(times[1] > times[0]+.018,"sustained attack extension")
	print("EXTENSION ",p.who," ms ",roundi(times[0]*1000.)," -> ",roundi(times[1]*1000.))
	old_time += times[0]
	new_time += times[1]
	a.stop()
	a.remove_animation_library("reference")


func _expression(sk: Skeleton3D, layer):
	var a: AnimationPlayer = p.anim
	if a:a.play("combat/"+p.moves.HERO_ATTACK[p.who][0],0.)
	var accents := {}
	var props_seen := false
	var sound_pose := true
	for frame in range(1,60):
		var t := frame / 60.
		if a:
			a.seek(t*a.current_animation_length,true,true)
		else:
			sk.reset_bone_poses()
			p.snow_ram_kind = "slug_check"
			p._snow_slug_ram_until = p.power_t+.30*(1.-t)
		var before := []
		for i in sk.get_bone_count():before.append(sk.get_bone_pose(i))
		layer._process_modification_with_delta(1./60.)
		for i in sk.get_bone_count():
			var pose := sk.get_bone_pose(i)
			if not pose.is_finite() or not pose.origin.is_equal_approx(before[i].origin):sound_pose = false
			if not pose.is_equal_approx(before[i]):accents[String(sk.get_bone_name(i))] = true
		if p.who == "gomez" and layer.props.cape.visible:
			var grid: PackedVector3Array = layer.props.grid
			var box := AABB(grid[0],Vector3.ZERO)
			for v in grid:
				if not v.is_finite():sound_pose = false
				box = box.expand(v)
			props_seen = props_seen or (box.size.x>.40 and box.size.z>.21)
		if p.who == "cat_frantic" and layer.props.drops.visible:
			props_seen = props_seen or layer.props.drops.multimesh.instance_count == 7
			for bead in layer.props.beads:
				if not bead.is_finite() or bead.basis.get_scale().length() > .08:sound_pose = false
		for i in sk.get_bone_count():sk.set_bone_pose(i,before[i])
	verify(sound_pose and accents.size()>=3,"articulated expressions and fixed link lengths")
	verify(not PROTECTED.any(func(b):return accents.has(b)), "protected props and support")
	if a:
		verify(not accents.has(p.moves.HERO_ATTACK[p.who][3]),"lead joint belongs to the attack")
		a.play("idle",0.)
		a.seek(.0,true,true)
	if layer.props:verify(props_seen,"visible signature prop")
	p.squish_t = .405
	var head := sk.find_bone("head")
	var initial := sk.get_bone_pose_rotation(head)
	layer._process_modification_with_delta(1./60.)
	verify(initial.angle_to(sk.get_bone_pose_rotation(head))>.025,"visible response on taking a hit")
	if layer.props:
		var prop = layer.props.cape if layer.props.cape else layer.props.drops
		verify(not prop.visible,"interruption clears temporary prop")
