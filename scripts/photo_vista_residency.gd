extends Node
## Shared residency for photographic vistas. Existing mountain cards are
## desktop-only; an individual small scenic zone can opt into mobile. A level owns one
## manager, and the game explicitly supplies each local rendering viewport.
## Movement and visibility remain owned by the existing range shaders.
const NODE_NAME := "PhotoVistaResidency"
const POLL_SECONDS := .15
const RELEASE_SECONDS := 1.75
const APPEAR_SECONDS := .40

var _views := {}       # instance id -> weak viewport; a leaving seat cannot pin anything
var _zones := {}       # instance id -> region description; never retains viewport or actor
var _jobs := {}        # path -> one outstanding ResourceLoader request or its result
var _elapsed := 0.0

static func for_level(level: Node3D, enabled := true, allow_handheld := false) -> Node:
	if not enabled or (not allow_handheld and (OS.has_feature("android") or OS.has_feature("ios"))):
		return null
	var manager := level.get_node_or_null(NODE_NAME)
	if manager:
		return manager
	manager = load("res://scripts/photo_vista_residency.gd").new()
	manager.name = NODE_NAME
	manager.process_mode = Node.PROCESS_MODE_ALWAYS
	level.add_child(manager)
	return manager

## A viewport may change its current camera (for example on an incline ride).
## Query that live camera, never hold the ordinary follow-camera itself.
func watch(view: Viewport) -> void:
	if is_instance_valid(view):
		_views[view.get_instance_id()] = weakref(view)

func forget(view: Viewport) -> void:
	if is_instance_valid(view):
		_views.erase(view.get_instance_id())

## The caller supplies new empty card materials, their textures in card order,
## and optional existing fallback materials. enter/keep must both enclose the
## actual shader's visibility volume; keep must contain enter.
## Card and fallback shaders use the same photo_residency multiplier.
func register(cards: Node3D, paths: PackedStringArray, enter: AABB, keep: AABB,
		backups: Array[ShaderMaterial] = []) -> bool:
	if not is_instance_valid(cards) or paths.is_empty() or paths.size() != cards.get_child_count() \
			or not keep.encloses(enter):
		return false
	var key := cards.get_instance_id()
	if _zones.has(key):
		return false
	var mats: Array[ShaderMaterial] = []
	for child in cards.get_children():
		var card := child as MeshInstance3D
		var m := card.material_override as ShaderMaterial if card else null
		if not m or m.get_shader_parameter("ridge_image") != null:
			return false
		mats.append(m)
	for path in paths:
		if not ResourceLoader.exists(path, "Texture2D"):
			return false
	cards.visible = false
	for m in mats:
		m.set_shader_parameter("photo_residency", 0.0)
	for m in backups:
		m.set_shader_parameter("photo_residency", 0.0)
		m.set_shader_parameter("has_card", false)
	_zones[key] = {"node": weakref(cards), "materials": mats, "paths": paths,
		"enter": enter, "keep": keep, "backups": backups, "wanted": false,
		"ready": false, "fade": 0.0, "quiet": 0.0}
	return true

func _process(dt: float) -> void:
	for z: Dictionary in _zones.values():
		if z.ready and z.fade < 1.0:
			z.fade = minf(1.0, z.fade + dt/APPEAR_SECONDS)
			_set_mix(z,z.fade)
	_elapsed += dt
	if _elapsed >= POLL_SECONDS:
		var step := _elapsed
		_elapsed = 0.0
		poll(step)

## Also called by focused tests for deterministic clocks, never to block on I/O.
func poll(elapsed: float = POLL_SECONDS) -> void:
	var eyes: Array[Vector3] = []
	for key in _views.keys():
		var view := _views[key].get_ref() as Viewport
		if not is_instance_valid(view):
			_views.erase(key)
			continue
		var camera := view.get_camera_3d()
		if is_instance_valid(camera) and camera.is_inside_tree():
			eyes.append(camera.global_position)
	var needed := {}
	for key in _zones.keys():
		var z: Dictionary = _zones[key]
		var group := z.node.get_ref() as Node3D
		if not is_instance_valid(group):
			_deactivate(z,null)
			_zones.erase(key)
			continue
		var area: AABB = z.keep if z.wanted else z.enter
		if eyes.any(func(eye: Vector3): return area.has_point(eye)):
			z.wanted = true
			z.quiet = 0.0
		elif z.wanted:
			z.quiet += elapsed
			if z.quiet >= RELEASE_SECONDS:
				z.wanted = false
				_deactivate(z,group)
		if z.wanted:
			for path: String in z.paths:
				needed[path] = true
				if not _jobs.has(path):
					var code := ResourceLoader.load_threaded_request(path,"Texture2D",false,ResourceLoader.CACHE_MODE_IGNORE)
					_jobs[path] = {"state": "loading" if code == OK else "failed", "texture": null}
	for path: String in _jobs.keys():
		var job: Dictionary = _jobs[path]
		if job.state == "loading":
			var status := ResourceLoader.load_threaded_get_status(path)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				# Fetch exactly once, including loads that completed after a
				# camera left. There is no cancellation API or blocking get.
				job.texture = ResourceLoader.load_threaded_get(path) as Texture2D
				job.state = "ready" if job.texture else "failed"
			elif status == ResourceLoader.THREAD_LOAD_FAILED:
				# This job is finished even though it was invalid; consume
				# the user's token so a corrected asset can be tried later.
				ResourceLoader.load_threaded_get(path)
				job.state = "failed"
			elif status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				job.state = "failed"
		if not needed.has(path) and job.state != "loading":
			_jobs.erase(path)
	for z: Dictionary in _zones.values():
		if not z.wanted or z.ready:
			continue
		var tex: Array[Texture2D] = []
		for path: String in z.paths:
			var job: Dictionary = _jobs[path]
			if job.state != "ready":
				break
			tex.append(job.texture)
		if tex.size() != z.paths.size():
			continue
		var group := z.node.get_ref() as Node3D
		if is_instance_valid(group):
			_activate(z,group,tex)

func _set_mix(zone: Dictionary, value: float) -> void:
	for m: ShaderMaterial in zone.materials:
		m.set_shader_parameter("photo_residency",value)
	for m: ShaderMaterial in zone.backups:
		m.set_shader_parameter("photo_residency",value)

func _activate(zone: Dictionary, cards: Node3D, textures: Array[Texture2D]) -> void:
	# Publish a complete set in one main-thread tick, with the compositor at
	# zero. Nothing can blend to a missing sampler, even after instant travel.
	for i in textures.size():
		zone.materials[i].set_shader_parameter("ridge_image",textures[i])
	_set_mix(zone,0.0)
	for m: ShaderMaterial in zone.backups:
		m.set_shader_parameter("has_card",true)
	zone.ready = true
	zone.fade = 0.0
	cards.visible = true

func _deactivate(zone: Dictionary, cards: Node3D) -> void:
	if not zone.ready:
		return
	if is_instance_valid(cards):
		cards.visible = false
	_set_mix(zone,0.0)
	for m: ShaderMaterial in zone.backups:
		m.set_shader_parameter("has_card",false)
	for m: ShaderMaterial in zone.materials:
		m.set_shader_parameter("ridge_image",null)
	zone.ready = false
	zone.fade = 0.0

func is_resident(cards: Node3D) -> bool:
	var z: Dictionary = _zones.get(cards.get_instance_id(),{})
	return bool(z.get("ready",false))
