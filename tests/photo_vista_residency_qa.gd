extends SceneTree
## Real threaded Texture2D imports. See docs/photo-vista-residency.md.

var problem := ""
const A := Vector3(100.0,15.0,100.0)
const B := Vector3(500.0,15.0,100.0)
const OUT := Vector3(-1000.0,25.0,-1000.0)
const PATHS_A := ["res://assets/scenery/spires_parallax/FarRidgePhoto.webp","res://assets/scenery/spires_parallax/NearRidgePhoto.webp"]
const PATHS_B := ["res://assets/scenery/spires_parallax/FarRidgePhoto.webp","res://assets/scenery/glacier_parallax/NearSaentis.webp"]

func _initialize() -> void:
	run.call_deferred()

func expect(good: bool, issue: String) -> bool:
	if not good:
		push_error(issue)
		quit(1)
	return good

func material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code="shader_type spatial; uniform sampler2D ridge_image; uniform bool has_card = false; uniform float photo_residency = 1.; void fragment() { ALBEDO=texture(ridge_image,UV).rgb; ALPHA = has_card ? photo_residency : 0.; }"
	var m := ShaderMaterial.new()
	m.shader=sh
	return m

func zone(level: Node3D, label: String) -> Node3D:
	var g := Node3D.new()
	g.name = label
	level.add_child(g)
	for i in 2:
		var card := MeshInstance3D.new()
		card.mesh=QuadMesh.new()
		card.material_override=material()
		g.add_child(card)
	return g

func player(at: Vector3) -> SubViewport:
	var v := SubViewport.new()
	root.add_child(v)
	var camera := Camera3D.new()
	v.add_child(camera)
	camera.global_position = at
	camera.make_current()
	return v

func aligned(center: Vector3, margin: float) -> AABB:
	var corner := Vector3(margin,margin,margin)
	return AABB(center-corner,corner*2.)

func tex(cards: Node3D, i: int) -> Texture2D:
	return cards.get_child(i).material_override.get_shader_parameter("ridge_image")

func wait_for(condition: Callable, manager) -> bool:
	for i in 240:
		manager.poll(0.)
		if condition.call():
			return true
		await create_timer(.01).timeout
	return false

func run() -> void:
	var load_script = load("res://scripts/photo_vista_residency.gd")
	var level := Node3D.new()
	root.add_child(level)
	if not expect(load_script.for_level(level,false) == null,"Disabled/mobile path created a manager"):
		return
	var mgr = load_script.for_level(level)
	mgr.set_process(false)
	if not expect(load_script.for_level(level) == mgr, "More than one level manager"):
		return
	var ra := zone(level,"A")
	var rb := zone(level,"B")
	var fallback := material()
	var backups: Array[ShaderMaterial] = [fallback]
	if not expect(mgr.register(ra,PackedStringArray(PATHS_A),aligned(A,40.),aligned(A,65.),backups)
			and mgr.register(rb,PackedStringArray(PATHS_B),aligned(B,40.),aligned(B,65.)),
			"Couldn't register photo pairs"):
		return
	var p1 := player(OUT)
	var p2 := player(OUT)
	mgr.watch(p1)
	mgr.watch(p2)
	mgr.poll(0.)
	if not expect(mgr._jobs.is_empty() and not ra.visible and not rb.visible,"Distant camera requested resources"):
		return
	p1.get_camera_3d().global_position = A
	mgr.poll(0.)
	if not expect(not ra.visible and not fallback.get_shader_parameter("has_card"),"Activated before data complete"):
		return
	var arrived := await wait_for(func(): return mgr.is_resident(ra),mgr)
	if not expect(arrived and ra.visible and not rb.visible and tex(ra,0) is Texture2D and tex(ra,1) is Texture2D
			and fallback.get_shader_parameter("has_card") and fallback.get_shader_parameter("photo_residency")==0.,
			"Atomic pair publication or fade-in failed"):
		return
	mgr._process(.20)
	if not expect(is_equal_approx(fallback.get_shader_parameter("photo_residency"),.5)
			and is_equal_approx(ra.get_child(0).material_override.get_shader_parameter("photo_residency"),.5),
			"3D fade did not match the incoming pair"):
		return
	p2.get_camera_3d().global_position = B
	arrived = await wait_for(func(): return mgr.is_resident(rb),mgr)
	if not expect(arrived and mgr.is_resident(ra) and tex(ra,0)==tex(rb,0),
			"Second player did not retain separate vista or shared file loaded twice"):
		return
	var weak_unique: WeakRef = weakref(tex(ra,1))
	var weak_shared: WeakRef = weakref(tex(ra,0))
	p1.get_camera_3d().global_position = A + Vector3(50,0,0)
	mgr.poll(8.)
	if not expect(mgr.is_resident(ra),"Enter/keep hysteresis released inside keep volume"):
		return
	# Watch the *active* camera, not a permanently cached player camera.
	var substitute := Camera3D.new()
	p1.add_child(substitute)
	substitute.global_position = OUT
	substitute.make_current()
	mgr.poll(.8)
	if not expect(mgr.is_resident(ra),"No outside grace for temporary camera"):
		return
	mgr.poll(1.0)
	await process_frame
	if not expect(not mgr.is_resident(ra) and not ra.visible and tex(ra,0)==null and tex(ra,1)==null
			and not fallback.get_shader_parameter("has_card")
			and weak_unique.get_ref()==null and weak_shared.get_ref()!=null and mgr.is_resident(rb),
			"Unique texture or shared second-view ownership stayed wrong after release"):
		return
	p2.queue_free()
	await process_frame
	mgr.poll(2.0)
	await process_frame
	if not expect(not mgr.is_resident(rb) and weak_shared.get_ref()==null and mgr._jobs.is_empty(),
			"Destroyed viewport pinned its texture; shared resource didn't release"):
		return
	substitute.global_position=B
	mgr.poll(0.)
	# Leave before late native requests can place a card on screen.
	substitute.global_position=OUT
	mgr.poll(2.0)
	arrived=await wait_for(func(): return mgr._jobs.is_empty(),mgr)
	if not expect(arrived and not rb.visible and not mgr.is_resident(rb),"Abandoned threaded requests left a card or retained request"):
		return
	substitute.global_position=B
	arrived=await wait_for(func(): return mgr.is_resident(rb),mgr)
	if not expect(arrived and rb.visible,"Could not request images again"):
		return
	var weak_reloaded: WeakRef = weakref(tex(rb,1))
	rb.queue_free()
	await process_frame
	mgr.poll(0.)
	await process_frame
	if not expect(weak_reloaded.get_ref()==null and mgr._jobs.is_empty(),"Destroyed zone kept photo textures"):
		return
	print("PHOTO RESIDENCY PASS: real threaded loads, complete pairs / synchronized fallback, two cameras, hysteresis, dropped render resources, reload")
	quit(0)
