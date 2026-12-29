extends MeshInstance3D
## One tapered flash along a real bone's path. World samples keep the old
## curve in place through a turn. A triangular section reads from both
## split-screen cameras, even looking edge-on or straight up a climb.
const DETAIL := preload("res://scripts/visual/how_fine.gd")
const HONEY := Color("ff9021")
const SUN := Color("ffdb42")
const HOT := Color("fffac5")
static var paint: StandardMaterial3D
var stroke := ImmediateMesh.new()
var points := PackedVector3Array()
var times := PackedFloat32Array()
var width: float
var life: float
var tick := 0.
var glint_offset: float
var spacing := 1./30. if DETAIL.lite else 1./60.


func _init(seconds: float, radius: float, phase := 0.) -> void:
	life = seconds
	width = radius
	glint_offset = phase
	if paint==null:
		paint = StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh = stroke
	visibility_range_end = DETAIL.swap(26.,13.)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func clear() -> void:
	points.clear()
	times.clear()
	tick = 0.
	stroke.clear_surfaces()
	hide()


func follow(dt: float, emit: bool, anchor := Vector3.ZERO) -> void:
	if dt<=0.:return
	if not emit and points.is_empty():return
	if dt>.15 or not get_parent_node_3d().is_visible_in_tree():
		clear()
		return
	if emit and not points.is_empty() and points[-1].distance_squared_to(anchor)>2.25:
		clear()
	tick += dt
	while not times.is_empty() and tick-times[0]>=life:
		times.remove_at(0)
		points.remove_at(0)
	if emit:
		# Replace the moving tip between samples on high refresh displays.
		if times.size()>1 and times[-1]-times[-2]<spacing-.00001:
			times[-1] = tick
			points[-1] = anchor
		else:
			times.append(tick)
			points.append(anchor)
	if points.size()<2:
		if visible:clear()
		return
	stroke.clear_surfaces()
	var local := global_transform.affine_inverse()
	var old := Vector3.ZERO
	var side := Vector3.ZERO
	var up := Vector3.ZERO
	var radius := 0.
	stroke.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	for i in points.size():
		var head := local*points[i]
		var a := 1.-(tick-times[i])/life
		var r := width*a*(1.45-.56*a)
		if i>0:
			var axis := (head-old).normalized()
			var across := side.slide(axis)
			if across.length_squared()<.001:
				across = axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT)
			across = across.normalized()
			var normal := axis.cross(across)
			if i==1:
				side = across
				up = normal
			var left := old-(side+.45*up)*radius
			var right := old+(side-.45*up)*radius
			var peak := old+up*radius
			var next_l := head-(across+.45*normal)*r
			var next_r := head+(across-.45*normal)*r
			var next_p := head+normal*r
			_band(left,peak,next_l,next_p,HONEY,HOT)
			_band(peak,right,next_p,next_r,HOT,SUN)
			_band(right,left,next_r,next_l,SUN,HONEY)
			side = across
			up = normal
		radius = r
		old = head
	# Tiny sparks peel off in world space. Interpolate between samples
	# around a fixed birth time so the glint stays put when steering.
	for k in (1 if DETAIL.lite else 2):
		var u := fposmod(tick/life+.5*k+glint_offset,1.)
		var birth := tick-u*life
		if birth<times[0] or birth>=times[-1]:continue
		var j := maxi(1,times.bsearch(birth))
		var p := points[j-1].lerp(points[j],inverse_lerp(times[j-1],times[j],birth))
		var drift := Vector3(1. if k==0 else -1.,.72,-.87)*width*(.4+3.1*u)
		_glint(local*p+drift,width*sin(PI*u)*1.33)
	stroke.surface_end()
	show()


func _glint(center: Vector3, size: float) -> void:
	var tip := Vector3.UP*size*1.42
	for i in 4:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)*size
		var next := axis.rotated(Vector3.UP,PI*.5)
		_band(center-tip,center+.31*axis,center+.31*next,center+tip,SUN,HOT)
		_band(center+axis,center+.2*tip,center-.2*tip,center+.22*next,HOT,SUN)


func _band(a: Vector3, b: Vector3, c: Vector3, d: Vector3, low: Color, high: Color) -> void:
	stroke.surface_set_color(low)
	stroke.surface_add_vertex(a)
	stroke.surface_add_vertex(c)
	stroke.surface_set_color(high)
	stroke.surface_add_vertex(b)
	stroke.surface_add_vertex(b)
	stroke.surface_add_vertex(d)
	stroke.surface_set_color(low)
	stroke.surface_add_vertex(c)
