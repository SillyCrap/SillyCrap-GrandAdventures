extends Node
## Experimental certified opaque wall-panel occlusion. Off until explicitly
## enabled; never creates collision, changes a render mesh, or covers a hole.
const TAG := &"certified_closed_room_panels"
const HOST := &"opaque_panel_runtime"
const INSET := 0.018
const EPS := 0.0005
const SAFE_RANGE_MARGIN := 6.0
const MAX_ACTIVE := 24
const SCAN_PER_FRAME := 24
const CERTIFY_PER_FRAME := 2
# Exact original Mats.snowy source with weathered_rock include expanded.
# A shader change must be reviewed and recertified, not silently accepted.
const PLASTER_SHADER := "f97bbc189645d3d4e66091708fba1c5d1e93396e8850b3eabd913012b7bb4ea7"
const CPU_REST := preload("res://scripts/visual/decorative_particle_rest.gd")

static var _panel_requested := false
static var _particle_requested := false
static func apply_settings(tree: SceneTree, panel: bool, particles: bool) -> void:
	_panel_requested = panel
	_particle_requested = particles
	CPU_REST.apply_setting(particles)
	if tree:
		for host in tree.get_nodes_in_group(HOST):
			host._settings_changed()

static func panel_requested() -> bool: return _panel_requested
static func particle_requested() -> bool: return _particle_requested

# Written only by Architecture.house at the actual source box emission.
# Nothing is added to a render group, and no proxy/mesh is made at build time.
static func mark_shell(owner: MeshInstance3D, boxes: Array[AABB]) -> void:
	if owner.mesh == null or owner.material_override == null or boxes.is_empty():
		return
	owner.set_meta(TAG, {
		"parts": boxes.duplicate(),
		"mesh": owner.mesh.get_instance_id(),
		"material": owner.material_override.get_instance_id(),
	})

var _level: Node3D
var _views: Dictionary = {} # actual viewport ID -> weak ref
var _owners: Array[WeakRef] = []
var _owner_ids: Dictionary = {}
var _certificates: Dictionary = {} # owner ID -> validated resources and hidden proxy
var _next := 0
var _tracking := false
var _inventory_complete := false
var _enabled := false
var _active: Dictionary = {}
var _collect_pending := false

func setup(level: Node3D) -> Node:
	_level = level
	name = "OpaquePanelRuntime"
	process_mode = Node.PROCESS_MODE_ALWAYS
	return self

func _ready() -> void:
	add_to_group(HOST)
	_settings_changed()

func _exit_tree() -> void:
	_hide_all()
	_disconnect_draw()
	_stop_tracking()
	_discard_certificates()

func _settings_changed() -> void:
	var was_enabled := _enabled
	_enabled = _panel_requested
	if not _enabled:
		_hide_all()
		_disconnect_draw()
		if was_enabled: _discard_certificates()
	if _enabled or _particle_requested:
		_start_tracking()
	else:
		_stop_tracking()
	if _enabled and not was_enabled:
		_collect_pending = true
		# Called on the main thread before any RenderServer viewport update.
		if not RenderingServer.frame_pre_draw.is_connected(refresh_now):
			RenderingServer.frame_pre_draw.connect(refresh_now)

func _disconnect_draw() -> void:
	if RenderingServer.frame_pre_draw.is_connected(refresh_now):
		RenderingServer.frame_pre_draw.disconnect(refresh_now)

func _start_tracking() -> void:
	if _tracking or not is_inside_tree():
		return
	_tracking = true
	_inventory_complete = false
	var tree := get_tree()
	tree.node_added.connect(_node_added)
	tree.node_removed.connect(_node_removed)
	_views.clear()
	_scan_viewports(tree.root)
	_inventory_complete = true

func _stop_tracking() -> void:
	if not _tracking:
		return
	_tracking = false
	_inventory_complete = false
	var tree := get_tree()
	if tree:
		if tree.node_added.is_connected(_node_added): tree.node_added.disconnect(_node_added)
		if tree.node_removed.is_connected(_node_removed): tree.node_removed.disconnect(_node_removed)
	_views.clear()

func _scan_viewports(n: Node) -> void:
	if n is Viewport:
		_views[n.get_instance_id()] = weakref(n)
	# The native walk includes nested internal viewports. Runtime additions
	# and removals are still tracked by the tree signals above.
	for view: Viewport in n.find_children("*", "Viewport", true, false):
		_views[view.get_instance_id()] = weakref(view)

func _node_added(node: Node) -> void:
	if node is Viewport:
		_views[node.get_instance_id()] = weakref(node)
		_hide_all()
	elif node is Camera3D:
		_hide_all()
	if _enabled and node is MeshInstance3D and node.has_meta(TAG):
		# A newly streamed node may not yet have finished its tree entry.
		_consider.call_deferred(node)

func _node_removed(node: Node) -> void:
	if node is Viewport:
		_views.erase(node.get_instance_id())
		_hide_all()
	elif node is Camera3D:
		_hide_all()
	elif node is MeshInstance3D:
		var id := node.get_instance_id()
		if _certificates.has(id):
			_drop_certificate(id)
		_owner_ids.erase(id)

func camera_snapshot() -> Dictionary:
	_start_tracking()
	var cameras: Array[Camera3D] = []
	if not _inventory_complete or not is_instance_valid(_level) or not _level.is_inside_tree():
		return {"complete":false,"cameras":cameras,"occlusion_view":false}
	var world := _level.get_world_3d()
	var has_occlusion := false
	for id in _views.keys():
		var vp := _views[id].get_ref() as Viewport
		if vp == null or not vp.is_inside_tree():
			_views.erase(id)
			continue
		if vp.find_world_3d() != world or vp.disable_3d:
			continue
		if vp is SubViewport and vp.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			continue
		var camera := vp.get_camera_3d()
		# No current 3D camera means this viewport cannot render the world.
		# A camera becoming current is picked up on the next pre-draw.
		if not is_instance_valid(camera):
			continue
		if not camera.is_inside_tree() or camera.get_world_3d() != world or not camera.is_current():
			return {"complete":false,"cameras":[],"occlusion_view":false}
		cameras.append(camera)
		has_occlusion = has_occlusion or vp.use_occlusion_culling
	return {"complete":not cameras.is_empty(),"cameras":cameras,"occlusion_view":has_occlusion}

func _collect() -> void:
	_collect_pending = false
	_owners.clear()
	_owner_ids.clear()
	if not is_instance_valid(_level):
		return
	# Only scan on explicit opt-in/re-enable, never every render frame.
	for node in _level.find_children("*","MeshInstance3D",true,false):
		if node.has_meta(TAG):
			_consider(node)
	_next = 0

func _consider(owner: MeshInstance3D) -> void:
	if not _enabled or not is_instance_valid(owner) or not owner.is_inside_tree() or not _level.is_ancestor_of(owner) or not owner.has_meta(TAG):
		return
	var id := owner.get_instance_id()
	if not _owner_ids.has(id):
		_owner_ids[id] = true
		_owners.append(weakref(owner))

static func _opaque_material(mat: Material) -> bool:
	if not mat is ShaderMaterial or mat.shader == null or mat.next_pass != null:
		return false
	return mat.shader.code.sha256_text() == PLASTER_SHADER and float(mat.get_shader_parameter("displace")) == 0.0

static func _same_faces(mesh: Mesh, boxes: Array) -> bool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segment := BoxMesh.new()
	for part in boxes:
		if not part is AABB or not part.has_volume():
			return false
		segment.size = part.size
		st.append_from(segment,0,Transform3D(Basis.IDENTITY,part.get_center()))
	var expected := st.commit().get_faces()
	var actual := mesh.get_faces()
	if expected.size() != actual.size():
		return false
	for i in actual.size():
		if not actual[i].is_finite() or actual[i].distance_squared_to(expected[i]) > EPS*EPS:
			return false
	return true

func _certify(owner: MeshInstance3D) -> bool:
	var id := owner.get_instance_id()
	var data: Dictionary = owner.get_meta(TAG,{})
	var mesh := owner.mesh
	var material := owner.material_override
	var boxes: Array = data.get("parts",[])
	if mesh == null or material == null or data.get("mesh",0) != mesh.get_instance_id() or data.get("material",0) != material.get_instance_id() or boxes.is_empty() or boxes.size()>32 or not _opaque_material(material) or not _same_faces(mesh,boxes):
		_certificates[id] = {"invalid":true}
		return false
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for part:AABB in boxes:
		var inset := part.grow(-INSET)
		if not inset.has_volume() or not part.encloses(inset):
			continue
		var box := BoxOccluder3D.new()
		box.size = inset.size
		var base := vertices.size()
		for v in box.get_vertices():
			vertices.append(v+inset.get_center())
		for index in box.get_indices():
			indices.append(base+index)
	if vertices.is_empty() or indices.is_empty():
		_certificates[id] = {"invalid":true}
		return false
	var combined := ArrayOccluder3D.new()
	combined.set_arrays(vertices,indices)
	# One grouped occluder per authored shell; every box remains disconnected.
	var proxy := OccluderInstance3D.new()
	proxy.name = "CertifiedOpaquePanels"
	proxy.visible = false
	proxy.occluder = combined
	proxy.layers = owner.layers
	owner.add_child(proxy)
	var shader := (material as ShaderMaterial).shader
	var invalidator := _invalidate.bind(id)
	mesh.changed.connect(invalidator,CONNECT_ONE_SHOT)
	shader.changed.connect(invalidator,CONNECT_ONE_SHOT)
	_certificates[id] = {"invalid":false,"owner":weakref(owner),"proxy":weakref(proxy),"mesh":weakref(mesh),"material":weakref(material),"shader":weakref(shader),"parts":indices.size()/36}
	return true

func _invalidate(id: int) -> void:
	if _certificates.has(id):
		_certificates[id]["invalid"] = true
		_hide(id)

func _hide(id:int) -> void:
	if _certificates.has(id):
		var proxy_ref = _certificates[id].get("proxy")
		if proxy_ref:
			var proxy := proxy_ref.get_ref() as OccluderInstance3D
			if proxy and proxy.visible:
				proxy.visible = false
	_active.erase(id)

func _hide_all() -> void:
	for id in _active.keys():
		_hide(id)

func _drop_certificate(id: int) -> void:
	_hide(id)
	if not _certificates.has(id): return
	var row: Dictionary = _certificates[id]
	var proxy_ref = row.get("proxy")
	if proxy_ref:
		var proxy := proxy_ref.get_ref() as OccluderInstance3D
		if proxy and proxy.is_inside_tree(): proxy.queue_free()
	var cb := _invalidate.bind(id)
	for key in ["mesh","shader"]:
		if row.has(key):
			var obj = row[key].get_ref()
			if obj and obj.changed.is_connected(cb): obj.changed.disconnect(cb)
	_certificates.erase(id)

func _discard_certificates() -> void:
	for id in _certificates.keys():
		_drop_certificate(id)
	_owners.clear()
	_owner_ids.clear()

static func _eligible(owner: MeshInstance3D, cameras: Array[Camera3D]) -> bool:
	if not is_instance_valid(owner) or not owner.is_inside_tree() or not owner.is_visible_in_tree() or owner.mesh==null or owner.material_overlay!=null or owner.transparency>0.0 or owner.visibility_range_begin!=0.0 or owner.custom_aabb.has_volume() or owner.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return false
	if not owner.global_transform.is_finite() or owner.global_transform.basis.determinant() <= EPS or not is_finite(owner.visibility_range_end) or not is_finite(owner.visibility_range_end_margin):
		return false
	var data:Dictionary = owner.get_meta(TAG,{})
	if owner.mesh.get_instance_id()!=data.get("mesh",0) or owner.material_override==null or owner.material_override.get_instance_id()!=data.get("material",0):
		return false
	var mat:=owner.material_override as ShaderMaterial
	if mat==null or mat.shader==null or mat.next_pass!=null or float(mat.get_shader_parameter("displace"))!=0.0:
		return false
	var ancestor: Node=owner
	while ancestor is Node3D:
		if not ancestor.visibility_parent.is_empty(): return false
		ancestor=ancestor.get_parent()
	var local:=owner.mesh.get_aabb()
	var transform:=owner.global_transform
	var bounds:=transform*local
	if not bounds.has_volume(): return false
	var center:=bounds.get_center()
	var corners:=PackedVector3Array()
	for x in [local.position.x,local.end.x]:
		for y in [local.position.y,local.end.y]:
			for z in [local.position.z,local.end.z]:
				corners.append(transform*Vector3(x,y,z))
	var seen:Dictionary={}
	if cameras.is_empty(): return false
	for camera in cameras:
		if not is_instance_valid(camera) or not camera.is_inside_tree() or camera.get_world_3d()!=owner.get_world_3d() or camera.get_viewport().get_camera_3d()!=camera or not camera.is_current() or camera.projection!=Camera3D.PROJECTION_PERSPECTIVE:
			return false
		var vp_id:=camera.get_viewport().get_instance_id()
		if seen.has(vp_id): return false
		seen[vp_id]=true
		if (camera.cull_mask&owner.layers)==0: return false
		var at:=camera.get_camera_transform().origin
		if not at.is_finite() or bounds.grow(0.05).has_point(at): return false
		if owner.visibility_range_end>0.0 and at.distance_to(center)>=owner.visibility_range_end-maxf(0.0,owner.visibility_range_end_margin)-SAFE_RANGE_MARGIN:
			return false
		for corner in corners:
			if not camera.is_position_in_frustum(corner): return false
	return true

func refresh_now() -> void:
	if not _enabled:
		_hide_all()
		return
	if _collect_pending:
		_collect()
	var snapshot:=camera_snapshot()
	if not snapshot.complete or not snapshot.occlusion_view:
		_hide_all()
		return
	var cameras:Array[Camera3D]=snapshot.cameras
	# Recheck every currently visible proxy on every pre-draw, not just a slice.
	for id in _active.keys():
		var row:Dictionary=_certificates.get(id,{})
		var owner:MeshInstance3D=row.owner.get_ref() if row.has("owner") else null
		if row.get("invalid",true) or not _eligible(owner,cameras):
			_hide(id)
		elif row.material.get_ref()!=owner.material_override or row.shader.get_ref()!=(owner.material_override as ShaderMaterial).shader:
			_hide(id)
			row["invalid"]=true
	if _owners.is_empty(): return
	var created := 0
	for i in mini(SCAN_PER_FRAME,_owners.size()):
		if _active.size()>=MAX_ACTIVE: break
		_next=(_next+1)%_owners.size()
		var owner:=_owners[_next].get_ref() as MeshInstance3D
		if owner==null or not owner.is_inside_tree():
			_owners.remove_at(_next)
			if _owners.is_empty(): break
			_next=posmod(_next-1,_owners.size())
			continue
		var id:=owner.get_instance_id()
		if _active.has(id) or not _eligible(owner,cameras): continue
		if not _certificates.has(id):
			if created>=CERTIFY_PER_FRAME: continue
			created+=1
			if not _certify(owner): continue
		var row:Dictionary=_certificates[id]
		if row.get("invalid",true) or row.material.get_ref()!=owner.material_override or row.shader.get_ref()!=owner.material_override.shader: continue
		var proxy:=row.proxy.get_ref() as OccluderInstance3D
		if proxy:
			proxy.layers=owner.layers
			proxy.visible=true
			_active[id]=true

func active_count() -> int: return _active.size()
func candidate_owner_count() -> int: return _owners.size()
