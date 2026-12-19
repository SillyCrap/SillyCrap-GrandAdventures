extends RefCounted
## The through line uses the same amber chevron on the shaft sleepers,
## Exchange floor, passing lane and exit arch. All markings are render-only.
const PAINT := preload("res://scripts/visual/painted_mesh.gd")
const AMBER := Color("#ffb33f")
const IVORY := Color("#ffe7ad")
const RED := Color("#ac4123")
const TIMBER := Color("#603921")
const BLACK := Color("#271e20")
const BRASS := Color("#cd8846")


## Evaluate at chart cadence for each local player, even in a split party.
## A cart can be on a return trip, waiting, or carrying a different player.
static func hint(pet: Pet, hub: Node3D) -> String:
	var at := pet.global_position
	if at.y > -150.0 or pet.has_meta("passing") or pet.fainted:
		return ""
	var cart = hub.shuttles[2]
	var bay: Vector3 = hub.routes[2][0]
	if cart.is_traveling and cart.passenger_count > 0 and cart.has_rider(pet):
		return "Line 3   •   Hop out at the gold arch" if cart.current_stop == 0 else "Line 3   •   Returning to the Exchange"
	if at.z < hub.ash.exit.z + 8.0:
		return "Mount Gloom   •   Step through the gold arch"
	if at.z < -146.0:
		return "Ash Adit   •   Follow the amber arrows uphill"
	if at.z > -101.0:
		return "Mount Gloom   •   Follow the tracks to Line 3"
	if at.x < -62.0:
		return "Honeyvein   •   Return to the Exchange for Line 3"
	if at.x > -18.0:
		return "Cliffworks   •   Take the upper exit to Ash Adit"
	if absf(at.x - bay.x) < 5.4 and at.z < bay.z + 7.0:
		if at.z < bay.z - 2.1:
			return "Mount Gloom   •   Walk uphill beside the rails"
		if cart.is_traveling or cart.current_stop != 0:
			return "Line 3   •   Stand by the rails to call the cart"
		return "Line 3   •   Jump into the cart or walk uphill"
	return "Mount Gloom   •   Follow amber arrows to Line 3"


static func install(hub: Node3D, route: PackedVector3Array, ash: JadeAshAdit) -> void:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var entry := PAINT.new()
	for z in [-64,-73,-82,-91,-98]:
		_arrow(entry,Vector3(-40,-204.84,z),Vector3.FORWARD,0.67)
	# Clear the edge of the honey beside the central seam.
	for z in [-103,-108,-113,-118,-123,-128,-131]:
		_arrow(entry,Vector3(-39.38,-204.88 if z > -114 else -204.95,z),Vector3.FORWARD,1.0)
	entry.install(hub,"ExchangeAmberArrows",paint)
	var line := PAINT.new()
	var track := route.duplicate()
	track.append_array(ash.track)
	var last := route[0]
	for i in range(1,track.size()-1):
		var center := track[i]
		if center.z < ash.exit.z+3.7 or last.distance_to(center) < 5.6:
			continue
		var uphill := (track[i+1]-track[i-1]).normalized()
		var side := uphill.cross(Vector3.UP).normalized()
		var lift := 0.055 if center.z > ash.position.z else 0.0
		_arrow(line,center-side*1.88+Vector3.UP*lift,uphill,0.76)
		last = center
	line.install(hub,"AshWalkingLane",paint)
	_frame(hub,route[0]+Vector3.FORWARD*1.8,2.68,4.5,"3    MOUNT GLOOM",paint,false)
	_frame(hub,ash.exit+Vector3.FORWARD*0.38,1.07,2.42,"MOUNT GLOOM",paint,true)


static func _arrow(mesh, at: Vector3, forward: Vector3, size: float) -> void:
	var right := forward.cross(Vector3.UP).normalized()
	for side: float in [-1.0,1.0]:
		var tip := at+forward*size*0.29
		var end := at+(right*side*0.53-forward*0.22)*size
		mesh.beam(tip,end,0.17*size,0.021,AMBER)
		mesh.beam(tip-forward*size*0.28,end-forward*size*0.28,0.065*size,0.021,IVORY)


static func _frame(hub: Node3D, at: Vector3, half: float, h: float, title: String, paint: Material, exit: bool) -> void:
	var frame := PAINT.new()
	var inlay := PAINT.new()
	var head := at+Vector3.UP*h
	var wide := half*2.0+0.68
	frame.box(head,Vector3(wide,0.76,0.29),BLACK)
	frame.box(head+Vector3.UP*0.45,Vector3(wide+0.34,0.18,0.5),RED)
	for side: float in [-1.0,1.0]:
		var foot := at+Vector3.RIGHT*side*half
		frame.box(foot+Vector3.UP*h*0.5,Vector3(0.23,h,0.28),TIMBER)
		for rise in [0.16,0.4,h-0.56]:
			frame.box(foot+Vector3.UP*rise,Vector3(0.30,0.14,0.33),BRASS)
		inlay.box(head+Vector3(0,side*0.34,0.155),Vector3(wide-0.12,0.034,0.02),AMBER)
		inlay.box(foot+Vector3(0,h*0.47,0.15),Vector3(0.042,h-1.14,0.027),AMBER)
		if not exit:
			var hook := foot+Vector3.UP*(h-0.34)
			frame.beam(hook-Vector3.UP*0.95,hook-Vector3.RIGHT*side*0.90,0.17,0.17,TIMBER)
			hub.add_child(HangingLantern.new().build(hook-Vector3.RIGHT*side*0.80,0.46))
	if exit:
		# The stop is offset from the portal. Lead the eye across the actual
		# dismount lane, with a warm interior and light spilling onto the floor.
		var glow := OmniLight3D.new()
		glow.position = at+Vector3(0,1.3,0.72)
		glow.light_color = Color("#ffd28d")
		glow.light_energy = 2.7
		glow.omni_range = 5.2
		glow.light_cull_mask = Valley.CAVE_LAYER | 1
		hub.add_child(glow)
		# A glimpse of the caldera beyond the threshold, behind the
		# trigger and before the rock cap. Keep the opening walkable.
		var vista := PAINT.new()
		var sky := at+Vector3.FORWARD*0.75
		vista.box(sky+Vector3.UP,Vector3(1.92,2.04,0.04),Color("#e68642"))
		for k in 3:
			var offset := sky+Vector3.BACK*(0.04+0.02*k)
			var tint: Color = [Color("#b75131"),Color("#77342b"),Color("#39232a")][k]
			for i in 8:
				var x := i*0.24-0.96
				var a := offset+Vector3.RIGHT*x
				var b := a+Vector3.RIGHT*0.24
				var rise := 1.03-0.29*k
				var u := rise+sin(i*1.17+k*2.0)*0.24
				var v := rise+sin((i+1)*1.17+k*2.0)*0.24
				vista.quad(a,a+Vector3.UP*u,b+Vector3.UP*v,b,tint)
		vista.install(hub,"GloomBeyondTheArch",paint)
		for k in 3:
			_arrow(inlay,at+Vector3(0.04,0.055,0.71+k*0.76),Vector3.FORWARD,0.57)
		inlay.box(at+Vector3.UP*0.06,Vector3(1.92,0.017,0.16),IVORY)
	var sign := Label3D.new()
	sign.position = head+Vector3.BACK*0.165
	sign.text = title
	sign.font_size = 56
	sign.pixel_size = 0.00545 if exit else 0.0093
	sign.modulate = IVORY
	sign.outline_size = 6
	hub.add_child(sign)
	frame.install(hub,"GloomExit" if exit else "LineThreeGantry").layers = Valley.CAVE_LAYER
	inlay.install(hub,"ExitInlay" if exit else "PlatformInlay",paint)
