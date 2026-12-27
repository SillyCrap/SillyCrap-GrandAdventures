extends Node3D
## Opaque, cosmetic pilot on the Frostbite approach. 3 culled instancing
## patches; never a body or a snow/land material change.
const CELL=preload("res://scripts/land/cell_stream.gd")
const GRASS := preload("res://shaders/frostbite_windgrass.gdshader")
const CLUMPS := [Vector3(-46.5,-747.3,4.5),Vector3(-54.4,-748.2,4.25),Vector3(-61.5,-750.7,3.8)]
const NORMAL_LIMIT := .86
const MAX_STANDARD := 116
const MAX_LIGHT := 43
const BUDGET_RENDER_SCALE := 75
const KEEP_PATH_METERS := 4.75
const APPROACH := [Vector2(-10.,-748.),Vector2(-62.,-758.),Vector2(-110.,-770.)]

var mountain: HighMountain
var game
var batches: Array[MultiMeshInstance3D] = []
var anchors: Array[PackedVector3Array] = []
var _mesh: Mesh
var _scan_left := 0.0
var _light := false
var _ready_region := false

func build(site: HighMountain) -> Node3D:
	name = "FrostbiteWindgrass"
	mountain = site
	for tag in CLUMPS.size():
		var patch := MultiMeshInstance3D.new()
		patch.name = "ApproachTussocks%d" % (tag+1)
		patch.hide()
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(patch)
		batches.append(patch)
		anchors.append(PackedVector3Array())
	return self

func _physics_process(dt: float) -> void:
	_scan_left -= dt
	if _scan_left > 0.0:
		return
	_scan_left = .24
	if not is_instance_valid(game):
		game = get_tree().root.get_node_or_null("Main")
	if not is_instance_valid(game) or not game.is_playing():
		for patch in batches:
			patch.hide()
		return
	var light: bool = OS.has_feature("mobile") or game.force_mobile_budget or int(SaveGame.get_setting("render_scale")) <= BUDGET_RENDER_SCALE
	if light != _light or not _ready_region:
		_light=light
		_mesh=null
		for patch in batches:
			patch.multimesh=null
		_ready_region=true
	var radius := 30.0 if _light else 55.0
	for i in batches.size():
		var clump: Vector3 = CLUMPS[i]
		var center := Vector3(clump.x,mountain.land_face_y(clump.x,clump.y),clump.y)
		var nearest := INF
		for seat in game.players:
			if is_instance_valid(seat.pet):
				nearest = minf(nearest,seat.pet.global_position.distance_squared_to(center))
		var patch := batches[i]
		var keep := radius + (5.0 if patch.visible else 0.0)
		if nearest > keep*keep:
			patch.hide()
			continue
		if patch.multimesh == null:
			_plant(i,center,radius)
		patch.visible = patch.multimesh != null

func _plant(i: int, center: Vector3, radius: float) -> void:
	var patch := batches[i]
	var spec: Vector3 = CLUMPS[i]
	patch.global_position = center
	# Renderer tests visibility per camera in addition to the five-seat CPU
	# gate, so a distant split view doesn't inherit another seat's draw.
	patch.visibility_range_end=radius+16.0
	patch.visibility_range_end_margin=7.0
	patch.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if _mesh==null:
		_mesh=_blade_mesh(5 if _light else 9)
	var budget := MAX_LIGHT if _light else MAX_STANDARD
	var rng := RandomNumberGenerator.new()
	rng.seed=821041+i*2707
	var transforms: Array[Transform3D] = []
	var frosts: Array[Color] = []
	var points := PackedVector3Array()
	var space := get_world_3d().direct_space_state
	# The old analytic ground is a direct child, ordinary baked is
	# Land/Ground, and physical streaming publishes exact READY cell bodies.
	var ground:=mountain.get_node_or_null("Ground")
	var land:=mountain.get_node_or_null("Land")
	var runtime=land.get_meta("cell_stream") if is_instance_valid(land) and land.has_meta("cell_stream") else null
	if not is_instance_valid(ground) and is_instance_valid(land) and not is_instance_valid(runtime):ground=land.get_node_or_null("Ground")
	if is_instance_valid(runtime):
		# Do not permanently bake a patch from half-published neighbors. No
		# cosmetic request can pull in additional distant world cells.
		var bounds:=AABB(center-Vector3(spec.z+1.,7.,spec.z+1.),Vector3(2.*spec.z+2.,14.,2.*spec.z+2.))
		for key in runtime.interested(center,spec.z+2.):
			if runtime.bounds(key).grow(.10).intersects(bounds) and runtime.state(key)!=CELL.CellState.READY:return
	elif not is_instance_valid(ground):return
	for attempt in budget*3:
		if transforms.size()>=budget:
			break
		var angle := rng.randf()*TAU
		var r := sqrt(rng.randf())
		var offset := Vector2(cos(angle),sin(angle))*r
		offset*=Vector2(spec.z,spec.z*.60)
		offset=offset.rotated(.19-i*.08)
		var xz := Vector2(center.x,center.z)+offset
		if not stays_off_route(xz):
			continue
		# Unevenly spaced crowns, with open powder left between pockets.
		var favor := .54+.25*sin(xz.x*.94+xz.y*1.78)*cos(xz.y*1.63-xz.x*2.24)
		if rng.randf() > favor+.22*(1.-r):
			continue
		var q := Vector3(xz.x,mountain.land_face_y(xz.x,xz.y),xz.y)
		var down := PhysicsRayQueryParameters3D.create(q+Vector3.UP*2.0,q-Vector3.UP*2.0,1)
		var hit := space.intersect_ray(down)
		if hit.is_empty() or float(hit.normal.y)<NORMAL_LIMIT:
			continue
		if is_instance_valid(runtime):
			if not runtime.owns_ready_floor(hit.collider,hit.position):continue
		elif hit.collider!=ground:
			continue
		if absf(float(hit.position.y)-q.y)>.13:
			continue
		var world_at: Vector3 = q-Vector3.UP*.034
		var scale_vec := Vector3(rng.randf_range(.78,1.30),rng.randf_range(.66,1.20),rng.randf_range(.76,1.21))
		var y := Basis(Vector3.UP,rng.randf()*TAU).scaled(scale_vec)
		transforms.append(Transform3D(y,world_at-center))
		frosts.append(Color(rng.randf_range(.47,.89),0.,0.))
		points.append(world_at)
	if transforms.is_empty():
		return
	var instances := MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_custom_data=true
	instances.mesh=_mesh
	instances.instance_count=transforms.size()
	for j in transforms.size():
		instances.set_instance_transform(j,transforms[j])
		instances.set_instance_custom_data(j,frosts[j])
	instances.custom_aabb= AABB(Vector3(-spec.z-.9,-5.,-spec.z-.9),Vector3(2.*spec.z+1.8,10.,2.*spec.z+1.8))
	patch.multimesh=instances
	anchors[i]=points


static func stays_off_route(p: Vector2) -> bool:
	if Paths.weight(p.x,p.y) > .025:
		return false
	for i in APPROACH.size()-1:
		if Geometry2D.get_closest_point_to_segment(p,APPROACH[i],APPROACH[i+1]).distance_to(p)<KEEP_PATH_METERS:
			return false
	return true


static func _blade_mesh(count: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed=54051
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var yaw := rng.randf()*TAU
		var dir := Vector3(cos(yaw),0.,sin(yaw))
		var across := Vector3(-dir.z,0.,dir.x)
		var h := rng.randf_range(.19,.43)
		var root := dir*rng.randf_range(.012,.11)
		var middle := root+Vector3.UP*h*.55+dir*h*.15
		var tip := root+Vector3.UP*h+dir*h*.39
		var w := rng.randf_range(.012,.024)
		var color := Color("#606947").lerp(Color("#a68e61"),rng.randf())
		_point(st,root-across*w,0.,0.,color)
		_point(st,middle-across*w*.62,0.,.55,color)
		_point(st,root+across*w,1.,0.,color)
		_point(st,root+across*w,1.,0.,color)
		_point(st,middle-across*w*.62,0.,.55,color)
		_point(st,middle+across*w*.62,1.,.55,color)
		_point(st,middle-across*w*.62,0.,.55,color)
		_point(st,tip,.5,1.,color)
		_point(st,middle+across*w*.62,1.,.55,color)
	# Tip shading is soft, even on low poly blades. No alpha cards.
	st.generate_normals()
	var material := ShaderMaterial.new()
	material.shader=GRASS
	st.set_material(material)
	return st.commit()


static func _point(st: SurfaceTool, at: Vector3, u: float, v: float, color: Color) -> void:
	st.set_uv2(Vector2(clampf(inverse_lerp(.376,.652,color.r),0.,1.),0.))
	st.set_uv(Vector2(u,v))
	st.add_vertex(at)
