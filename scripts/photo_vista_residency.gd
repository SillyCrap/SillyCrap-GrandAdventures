extends Node
## Shared residency for photographic vistas. Existing mountain cards are
## desktop-only; an individual small scenic zone can opt into mobile. A level owns one
## manager, and the game explicitly supplies each local rendering viewport.
## Movement and visibility remain owned by the existing range shaders.
const NODE_NAME := "PhotoVistaResidency"
const POLL_SECONDS := .15
const RELEASE_SECONDS := 1.75
const APPEAR_SECONDS := .40
const RETRY_MSEC := 10000

var _views := {}       # instance id -> weak viewport; a leaving seat cannot pin anything
var _zones := {}       # instance id -> region description; never retains viewport or actor
var _jobs := {}        # path -> one outstanding ResourceLoader request or its result
var _elapsed := 0.0

# A level can disappear while a threaded read is in flight. Godot has no
# cancellation; share the request lease or let the persistent tree drain it
# without blocking a returning title or resurrecting an old material.
static var _request_owners:Dictionary={}
static func _request_owner(path:String):
	var ref=_request_owners.get(path)
	return ref.get_ref() if ref is WeakRef else null

static func _drain_abandoned(tree:SceneTree)->void:
	for path in _request_owners.keys():
		if is_instance_valid(_request_owner(path)):continue
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		if status in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED]:ResourceLoader.load_threaded_get(path)
		_request_owners.erase(path)
	if _request_owners.is_empty():
		var callback:=_drain_abandoned.bind(tree)
		if tree.process_frame.is_connected(callback):tree.process_frame.disconnect(callback)

func _request(path:String)->void:
	if _request_owners.has(path):
		if is_instance_valid(_request_owner(path)):return
	else:
		var code:=ResourceLoader.load_threaded_request(path,"Texture2D",false,ResourceLoader.CACHE_MODE_IGNORE)
		if code!=OK:
			_jobs[path]={"state":"failed","texture":null,"retry_at":Time.get_ticks_msec()+RETRY_MSEC};return
	_request_owners[path]=weakref(self)
	_jobs[path]={"state":"loading","texture":null}
	var tree:=get_tree()
	var callback:=_drain_abandoned.bind(tree)
	if not tree.process_frame.is_connected(callback):tree.process_frame.connect(callback)

func _finish_request(path:String)->void:
	if _request_owner(path)==self:_request_owners.erase(path)

func _exit_tree()->void:
	for z in _zones.values():_deactivate(z,z.node.get_ref() as Node3D)
	for path in _jobs:
		if _request_owner(path)==self:_request_owners[path]=null
	_zones.clear();_jobs.clear()

## A real low-detail texture stays visible immediately (including teleport
## or failed load), then atomically replaces only that sampler with the
## original full texture. No geometry or per-camera shader gate changes.
func register_sampler(node:MeshInstance3D,material:ShaderMaterial,channel:StringName,path:String,fallback:Texture2D,enter:AABB,keep:AABB)->bool:
	if not is_instance_valid(node) or material==null or fallback==null or not keep.encloses(enter) or not ResourceLoader.exists(path,"Texture2D"):return false
	var key:=node.get_instance_id()
	if _zones.has(key) or material.get_shader_parameter(channel)!=fallback:return false
	_zones[key]={"node":weakref(node),"materials":[material],"paths":PackedStringArray([path]),"enter":enter,"keep":keep,"backups":[],"wanted":false,"ready":false,"fade":0.,"quiet":0.,"sampler":channel,"fallback":fallback}
	return true

## Static imported geometry with exact private PBR materials can register
## an atomic texture-channel set. Multiple channels may share one full
## source path (e.g. roughness and metallic); the native job is shared.
func register_material_set(node:Node3D,materials:Array[StandardMaterial3D],channels:Array[StringName],paths:PackedStringArray,fallbacks:Array[Texture2D],enter:AABB,keep:AABB)->bool:
	if not is_instance_valid(node) or not keep.encloses(enter) or materials.is_empty() or materials.size()>128 or materials.size()!=channels.size() or materials.size()!=paths.size() or materials.size()!=fallbacks.size():return false
	var key:=node.get_instance_id()
	if _zones.has(key):return false
	var pairs:Dictionary={}
	for i in materials.size():
		var mat:=materials[i];var channel:=channels[i]
		if mat==null or not channel in [&"albedo_texture",&"normal_texture",&"roughness_texture",&"metallic_texture",&"ao_texture",&"emission_texture"] or fallbacks[i]==null or mat.get(channel)!=fallbacks[i] or not ResourceLoader.exists(paths[i],"Texture2D"):return false
		var pair:=[mat.get_instance_id(),channel]
		if pairs.has(pair):return false
		pairs[pair]=true
	_zones[key]={"node":weakref(node),"materials":materials.duplicate(),"paths":paths.duplicate(),"enter":enter,"keep":keep,"backups":[],"wanted":false,"ready":false,"fade":0.,"channels":channels.duplicate(),"fallbacks":fallbacks.duplicate()}
	return true

## Build-time callers do not yet have the assembled Level in the tree.
## At real tree attachment find its existing multi-viewport manager. If
## there isn't one (standalone preview or a partial build), keep the exact
## old eager full-quality behavior, never leave an orphan low-only view.
static func assign_sampler(node:MeshInstance3D,material:ShaderMaterial,channel:StringName,full:String,far:String,enter:AABB,keep:AABB,requested:bool)->void:
	var fallback:=load(far) as Texture2D if requested and ResourceLoader.exists(far,"Texture2D") else null
	if fallback==null:
		material.set_shader_parameter(channel,load(full));return
	material.set_shader_parameter(channel,fallback)
	var enroll:=func():
		var owner:Node=node.get_parent()
		while is_instance_valid(owner):
			var manager=owner.get_node_or_null(NODE_NAME)
			if is_instance_valid(manager) and manager.register_sampler(node,material,channel,full,fallback,enter,keep):return
			owner=owner.get_parent()
		var original:=load(full) as Texture2D
		if original!=null:material.set_shader_parameter(channel,original)
	if node.is_inside_tree():enroll.call()
	else:node.ready.connect(enroll,CONNECT_ONE_SHOT)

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
			var started_material_read:bool=z.has("channels") and Array(z.paths).any(func(p):return _jobs.get(p,{}).get("state")=="loading")
			for path: String in z.paths:
				needed[path] = true
				if _jobs.has(path) and _jobs[path].state=="failed" and Time.get_ticks_msec()>=int(_jobs[path].get("retry_at",0)):
					_jobs.erase(path)
				if not _jobs.has(path) and (not z.has("channels") or not started_material_read):
					_request(path)
					started_material_read=true
	for path: String in _jobs.keys():
		var job: Dictionary = _jobs[path]
		if job.state == "loading":
			var status := ResourceLoader.load_threaded_get_status(path)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				# Fetch exactly once, including loads that completed after a
				# camera left. There is no cancellation API or blocking get.
				job.texture = ResourceLoader.load_threaded_get(path) as Texture2D
				job.state = "ready" if job.texture else "failed"
				if not job.texture:job.retry_at=Time.get_ticks_msec()+RETRY_MSEC
				_finish_request(path)
			elif status == ResourceLoader.THREAD_LOAD_FAILED:
				# This job is finished even though it was invalid; consume
				# the user's token so a corrected asset can be tried later.
				ResourceLoader.load_threaded_get(path)
				job.state = "failed"
				job.retry_at=Time.get_ticks_msec()+RETRY_MSEC
				_finish_request(path)
			elif status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				job.state = "failed"
				job.retry_at=Time.get_ticks_msec()+RETRY_MSEC
				_finish_request(path)
		if not needed.has(path) and job.state != "loading":
			_jobs.erase(path)
	for z: Dictionary in _zones.values():
		if not z.wanted or z.ready:
			continue
		var tex: Array[Texture2D] = []
		for path: String in z.paths:
			var job: Dictionary = _jobs.get(path,{})
			if job.get("state") != "ready":
				break
			tex.append(job.texture)
		if tex.size() != z.paths.size():
			continue
		var group := z.node.get_ref() as Node3D
		if is_instance_valid(group):
			_activate(z,group,tex)

func _set_mix(zone: Dictionary, value: float) -> void:
	if zone.has("sampler") or zone.has("channels"):return
	for m: ShaderMaterial in zone.materials:
		m.set_shader_parameter("photo_residency",value)
	for m: ShaderMaterial in zone.backups:
		m.set_shader_parameter("photo_residency",value)

func _activate(zone: Dictionary, cards: Node3D, textures: Array[Texture2D]) -> void:
	if zone.has("channels"):
		for i in textures.size():zone.materials[i].set(zone.channels[i],textures[i])
		zone.ready=true;zone.fade=1.;return
	if zone.has("sampler"):
		zone.materials[0].set_shader_parameter(zone.sampler,textures[0]);zone.ready=true;zone.fade=1.0;return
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
	if zone.has("channels"):
		for i in zone.materials.size():zone.materials[i].set(zone.channels[i],zone.fallbacks[i])
		zone.ready=false;zone.fade=0.;return
	if zone.has("sampler"):
		zone.materials[0].set_shader_parameter(zone.sampler,zone.fallback);zone.ready=false;zone.fade=0.;return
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
