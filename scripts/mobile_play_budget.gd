extends RefCounted
## Android budget for effects that are duplicated per view and offscreen NPC
## thinking. The visible world, its colliders and quest/object identities stay loaded.
const AMBIENT := ["local", "pass", "monk", "frog", "dockhand"]
const PARK_DISTANCE_SQ := 105.0*105.0
const WAKE_DISTANCE_SQ := 89.0*89.0
var _parked := {}
var _scan_in := 0.0


static func cover(parent: Node) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "MobileColdBootCover"
	layer.layer = 55
	parent.add_child(layer)
	var screen := ColorRect.new()
	screen.color = Color(0.075,0.107,0.15)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	center.add_child(col)
	var title := Label.new()
	title.text = "STIFFLES & LARRY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",Color(1.0,0.78,0.41))
	title.add_theme_font_size_override("font_size",44)
	col.add_child(title)
	var status := Label.new()
	status.text = "Getting the mountain ready…"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color",Color(0.91,0.92,0.94))
	status.add_theme_font_size_override("font_size",21)
	col.add_child(status)
	return layer


static func trim_camera(camera: PetCamera) -> void:
	# No changes to the near snow sparkle, ground powder, streaks or atmosphere.
	# The little distant haze flakes overlap a lot on smaller mobile displays.
	if camera.haze:
		camera.haze.amount = 430
		camera.haze.preprocess = 3.5
		var quad := camera.haze.mesh as QuadMesh
		if quad:
			quad.size *= 1.13


func tick(main, dt: float, immediate := false) -> void:
	var solo: bool = main.players.size() <= 1
	if not solo or (main.net and main.net.mode != NetCoop.Mode.OFF):
		if not _parked.is_empty():
			restore_all()
		return
	_scan_in -= dt
	if _scan_in > 0.0 and not immediate:
		return
	_scan_in = 0.45
	var viewer: Pet = main.stiffles if main.players.is_empty() else main.players[0].pet
	if not is_instance_valid(viewer) or not is_instance_valid(main.folk):
		return
	var at := viewer.global_position
	for n: Npc in main.folk.all:
		if not is_instance_valid(n) or n.role not in AMBIENT or n.puppet:
			continue
		var distance := n.global_position.distance_squared_to(at)
		if _parked.has(n):
			if distance <= WAKE_DISTANCE_SQ:
				_restore(n)
		elif distance >= PARK_DISTANCE_SQ and n.is_physics_processing() and n.riding == null and n.power.is_empty() and n.state not in ["flung","down"]:
			_parked[n] = true
			n.set_physics_process(false)


func _restore(n: Npc) -> void:
	_parked.erase(n)
	if is_instance_valid(n):
		n.set_physics_process(true)


func restore_all() -> void:
	for n in _parked.keys():
		_restore(n)


func count() -> int:
	return _parked.size()
