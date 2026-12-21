extends "res://scripts/grand_bee_latis_overlook.gd"
## The old keepers' stair is lined with timber ribs. The two wider honey
## galleries sit outside the handrails and share the main cave's flowing wax.
const PATH := preload("res://scripts/bee_latis_path.gd")
const HONEY := preload("res://scripts/bee_chamber_honey.gd")
const SECTION := [Vector2(-3.7,-1),Vector2(-3.9,2.8),Vector2(-2.8,4.8),
	Vector2(-1.1,5.8),Vector2(1.25,6.1),Vector2(3,4.92),Vector2(4,2.38),Vector2(3.61,-1)]

func _ready() -> void:
	_built = _surface()
	_rock = _surface()
	_warm = _surface()
	# Flush grades, including a short flat threshold on each side of the slope.
	for leg: Vector2 in [Vector2(3.8,PATH.START),Vector2(PATH.START,PATH.CREST),Vector2(PATH.CREST,159.0)]:
		var a := PATH.point(leg.x)
		var b := PATH.point(leg.y)
		_strip("Treads",a,b,4.35,-0.25,0.5)
		for side: float in [-1,1]:
			var off := Vector3.RIGHT * side * 2.13
			_strip("Stringer",a+off,b+off,0.19,2.46,5.49)
			_beam(_built,a+off+Vector3.UP,b+off+Vector3.UP,0.115,0.12,BRONZE)
		_strip("Arch",a,b,4.4,4.83,0.45)
		var count := ceili((leg.y-leg.x)/0.51)
		for n in count:
			var p := a.lerp(b,(float(n)+0.5)/count)
			var dir := Basis.looking_at(b-a)
			var board := p-dir.y*0.127
			var span := board+Vector3.LEFT*2.18
			var edge := board+Vector3.RIGHT*2.18
			# Lay the long axis along the pitch so no riser cuts a paw.
			_beam(_built,board-dir.z*(a.distance_to(b)/count)*0.503,
				board+dir.z*(a.distance_to(b)/count)*0.503,4.36,0.25,
				BRONZE.darkened(0.035+0.12*absf(sin(n*6.77))))
			if n % 6 == 0:
				for post: Vector3 in [span,edge]:
					_beam(_built,post,post+Vector3.UP*1.31,0.16,0.16,BRONZE)
					_shaft(_warm,post+Vector3.UP*1.24,Vector2.ONE*0.13,0.09,GOLD,0.61)
	var last := PackedVector3Array()
	for i in 80:
		var run := float(i*2+2)
		var mid := PATH.point(run)
		var ring := PackedVector3Array()
		var vault := maxf(_gallery(run,52),_gallery(run,112))
		for j in SECTION.size():
			var v: Vector2 = SECTION[j]
			ring.append(mid+Vector3(v.x*(1+vault*0.91)+sin(i*1.3+j)*0.28,
				v.y*(1+vault*0.65)+cos(2.4*i+j)*0.25,0))
		if i > 0:
			_walls(_rock,last,ring,STONE.darkened(0.13+0.18*sin(i*2.13)),i)
		last = ring
		if i % 5 == 0:
			for side: float in [-1,1]:
				var post := mid+Vector3(side*2.33,-0.43,0)
				_beam(_built,post,post+Vector3.UP*4.61,0.33,0.34,BRONZE)
				_beam(_built,post+Vector3.UP*3.34,mid+Vector3(side*1.13,4.34,0),0.21,0.19,BRONZE)
			_beam(_built,mid+Vector3(-3.6,4.2,0),mid+Vector3(3.6,4.2,0),0.38,0.36,BRONZE)
			_lamp(mid+Vector3(1.67 if i%2 else -1.67,3.23,0),vault)
		elif vault > 0.56:
			var side := -1.0 if run < 70 else 1.0
			_gallery_flow(mid+Vector3(side*(4.57+0.57*sin(run)),2.9,0),run)
	_finish(_rock,"RoyalGalleryRock",0.94)
	_finish(_built,"KeeperStair",0.81)
	_finish(_warm,"KeeperLanterns",0.4,0.62)
	for child in get_children():
		if child is MeshInstance3D:
			child.layers = 2
	var landing := preload("res://scripts/bee_latis_arrival.gd").new()
	landing.position = PATH.point(158.0)
	landing.name = "GrandBeeLatis"
	add_child(landing)

func _strip(title: String, a: Vector3, b: Vector3, width: float, y: float, h: float) -> void:
	var axes := Basis.looking_at(b-a)
	var box := _solid_box(title,(a+b)*0.5+axes.y*y,Vector3(width,h,a.distance_to(b)+0.01))
	box.basis = axes

func _gallery(run: float, center: float) -> float:
	return 1.0 - smoothstep(6,17,absf(run-center))

func _lamp(at: Vector3, vault: float) -> void:
	_beam(_built,at,at+Vector3.UP*0.97,0.05,0.05,BRONZE)
	_shaft(_warm,at-Vector3.UP*0.31,Vector2.ONE*0.25,0.59,GOLD,0.92,8)
	_shaft(_built,at+Vector3.UP*0.28,Vector2.ONE*0.37,0.18,TILE,0.45,8)
	var lamp := OmniLight3D.new()
	lamp.position = at-Vector3.UP*0.51
	lamp.light_color = Color("#ffbb64").lerp(Color("#ffefd1"),vault)
	lamp.omni_range = 9.4
	lamp.light_energy = 3.48
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 29.0
	lamp.distance_fade_length = 11.0
	add_child(lamp)

func _gallery_flow(at: Vector3, run: float) -> void:
	var sheet := CylinderMesh.new()
	sheet.top_radius = 0.62+0.23*sin(run)
	sheet.bottom_radius = sheet.top_radius*0.67
	sheet.height = 14.2
	sheet.radial_segments = 8
	sheet.rings = 5
	var flow := MeshInstance3D.new()
	flow.mesh = sheet
	flow.position = at
	flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	HONEY.set_stream(flow,sheet.height,run)
	add_child(flow)
