extends Node3D
## Cliffworks' distant lookouts: Walter's flock and Gloom's high dolphins.
## Volcano now owns the crater plume, including its fallout. No collision.

const AIR_ROUTE=preload("res://scripts/world/walter_air_routes.gd")
const BIRDS := 5
const FLOCK_GROUP := "gloom_cart_sky_penguins"
const FLIGHT_CENTER := Vector3(-287.0,213.0,-828.5)
const FLIGHT_RADIUS := Vector2(35.0,38.0)
const FLIGHT_RATE := 0.19
const GLOOM_VOLCANO_H := 90.0
const GLOOM_OFFSET := 40.0
const POD_ORBIT := Vector2(25.0,19.0)

var ash_source: Vector3
var bird_positions := PackedVector3Array()
var ash_positions := PackedVector3Array()
var dolphin_positions := PackedVector3Array()

var _gliders: MultiMeshInstance3D
var _dolphins: Array[Node3D] = []
var _dolphin_swims: Array[AnimationPlayer] = []
var _fallback_wings: Array[Array] = []
var _dolphin_air := Vector3.ZERO
var _clock := 0.0
var _start := 0.58
var _rejoin := PackedFloat32Array()


func build(cliff: Node3D, actual_volcano: Volcano = null) -> Node3D:
	name = "JadeCliffVista"
	# The supplied line is at world origin. Its start is used only for
	# orientation/flight phase, not to imply that the wildlife rides the track.
	assert(cliff != null)
	var pad: Array = HighMountain.PADS["gloom"]
	var gloom := Vector3(pad[0],pad[2],pad[1])
	var toward_bear := (HighMountain.PEAK-gloom)*Vector3(1,0,1)
	toward_bear = toward_bear.normalized()
	var cone_at := gloom-toward_bear*(float(pad[3])+GLOOM_OFFSET)+Vector3.DOWN*25.0
	ash_source = cone_at+Vector3.UP*(GLOOM_VOLCANO_H+1.2)
	if is_instance_valid(actual_volcano):
		cone_at=actual_volcano.global_position if actual_volcano.is_inside_tree() else actual_volcano.position
		ash_source=cone_at+Vector3.UP*(actual_volcano.height+1.2)
	_dolphin_air = gloom+Vector3(-11.0,90.0,-34.0)
	_install_gliders()
	# Retain the established queryable datum; leave rendering to Volcano.
	ash_positions.append(ash_source)
	_install_dolphins()
	_update_vista()
	return self


func _install_gliders() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = SkyLife.penguin_mesh()
	mm.instance_count = BIRDS
	for i in BIRDS:
		mm.set_instance_custom_data(i,Color(float(i)*0.173,0.91+i*0.049,0,0))
	_gliders=MultiMeshInstance3D.new()
	_gliders.name="WestValleySkyPenguins"
	_gliders.multimesh = mm
	_gliders.material_override = SkyLife.bird_material()
	_gliders.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky_bounds:=AABB(AIR_ROUTE.point(6,0.),Vector3.ZERO)
	for i in AIR_ROUTE.SAMPLES:
		sky_bounds=sky_bounds.expand(AIR_ROUTE.point(6,TAU*i/AIR_ROUTE.SAMPLES))
	_gliders.custom_aabb=sky_bounds.grow(16.)
	add_child(_gliders)
	bird_positions.resize(BIRDS)
	_rejoin.resize(BIRDS)


func _install_dolphins() -> void:
	var group := Node3D.new()
	group.name = "MountGloomHighDolphinPair"
	add_child(group)
	dolphin_positions.resize(2)
	for i in 2:
		var bank := Node3D.new()
		bank.name = "HighDolphin%d" % (i+1)
		group.add_child(bank)
		_dolphins.append(bank)
		var path: String = SkyDolphins.MODELS[i]
		if not ResourceLoader.exists(path):
			path = SkyDolphins.MODELS[0]
		var wings: Array = []
		var stroke: AnimationPlayer
		if ResourceLoader.exists(path):
			var body := (load(path) as PackedScene).instantiate() as Node3D
			body.scale = Vector3.ONE * (7.4 if i==0 else 6.5)
			body.rotation.y = PI
			_decor_only(body)
			bank.add_child(body)
			preload("res://scripts/props/dolphin_expression.gd").attach(body, 2.5 + i * 2.4)
			var anim := _find_fly(body)
			if anim and anim.has_animation("fly"):
				# Don't write loop flags to a resource shared with the ferry.
				anim.animation_finished.connect(func(anim_name: StringName):
					if anim_name==&"fly":
						anim.play("fly"))
				anim.play("fly")
				anim.speed_scale=0.53
				stroke = anim
		else:
			wings = _far_dolphin_mesh(bank,7.4 if i==0 else 6.5)
		_fallback_wings.append(wings)
		_dolphin_swims.append(stroke)


static func _decor_only(node: Node) -> void:
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	if node is Area3D:
		node.monitoring = false
		node.monitorable = false
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_decor_only(child)


static func _find_fly(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_fly(child)
		if found and found.has_animation("fly"):
			return found
	return null


func _dolphin_course(a: float, lane: int) -> Vector3:
	# Leave the high Gloom pair in the established lightning neighborhood.
	# They draw apart on the high bank and close into an echelon as they dip.
	var p := a - float(lane) * (.53 + .086*sin(a-.65))
	var spread := float(lane) * lerpf(2.3,8.6,smoothstep(-.62,.75,sin(a+.5)))
	var x := cos(p) * (POD_ORBIT.x + spread) + 3.6*sin(2.*p+.42)
	var z := sin(p) * (POD_ORBIT.y + spread*.62) + 3.1*sin(2.*p-.71)
	var y := 4.9*sin(2.*p+.31) + 2.3*cos(p-.42) + float(lane)*5.8
	return _dolphin_air + Vector3(x,y,z)


func _step_dolphins() -> void:
	var a := 2.76 + _clock*.106 + .13*sin(_clock*.132)
	for i in _dolphins.size():
		var p := _dolphin_course(a,i)
		var dir := (_dolphin_course(a+.018,i)-_dolphin_course(a-.018,i)).normalized()
		var next_dir := (_dolphin_course(a+.096,i)-_dolphin_course(a+.060,i)).normalized()
		var bank_roll := clampf(dir.signed_angle_to(next_dir,Vector3.UP)*3.1,-.32,.32)
		var crest := smoothstep(-.22,.18,dir.y)
		var swell := .5+.5*sin(a*2.+i*.91)
		var effort := clampf(.18+crest*.65+swell*.16,0.,1.)
		var bank := _dolphins[i]
		bank.position=p
		bank.basis=Basis.looking_at(dir,Vector3.UP).rotated(dir,bank_roll+.045*sin(a*2.+i*.74))
		dolphin_positions[i]=p
		var anim := _dolphin_swims[i]
		if anim:
			# Lazy strokes disappear into a longer glide on the descent.
			anim.speed_scale=lerpf(.21,.72,effort)
		var wings: Array = _fallback_wings[i]
		for j in wings.size():
			wings[j].rotation.z=sin(_clock*1.11+i*.81)*(lerpf(.055,.20,effort) if j==0 else -lerpf(.055,.20,effort))


## Low-LOD mobile/export fallback for builds that do not carry the GLBs.
## Repeats the blue/white winged silhouette without saddle, hitbox or particles.
func _far_dolphin_mesh(parent: Node3D, factor: float) -> Array:
	var colors := StandardMaterial3D.new()
	colors.vertex_color_use_as_albedo = true
	colors.vertex_color_is_srgb = true
	colors.cull_mode = BaseMaterial3D.CULL_DISABLED
	colors.roughness = 0.81
	var blue := Color(0.30,0.51,0.62)
	var belly := Color(0.69,0.80,0.82)
	var st := _dolphin_surface()
	var profile := [
		Vector3(-0.98,-0.09,0.050),Vector3(-0.79,-0.08,0.084),
		Vector3(-0.63,-0.01,0.195),Vector3(-0.33,0.00,0.223),
		Vector3(0.13,0.01,0.194),Vector3(0.48,0.01,0.122),Vector3(0.80,0.075,0.043)]
	for row in profile.size()-1:
		for j in 10:
			var q: Vector3 = profile[row]
			var r: Vector3 = profile[row+1]
			var a := TAU*j/10.0
			var b := TAU*(j+1)/10.0
			var tone := belly if (cos(a)+cos(b))< -0.34 else blue
			var v := Vector3(sin(a)*q.z,q.y+cos(a)*q.z*0.84,q.x)
			var w := Vector3(sin(b)*q.z,q.y+cos(b)*q.z*0.84,q.x)
			var x := Vector3(sin(a)*r.z,r.y+cos(a)*r.z*0.84,r.x)
			var y := Vector3(sin(b)*r.z,r.y+cos(b)*r.z*0.84,r.x)
			_dolphin_tri(st,v,x,w,tone)
			_dolphin_tri(st,w,x,y,tone)
	_dolphin_tri(st,Vector3(0,0.155,0.05),Vector3(0,0.43,0.19),Vector3(0,0.15,0.37),blue.darkened(0.19))
	for side: float in [-1.0,1.0]:
		_dolphin_tri(st,Vector3(0,0.06,0.63),Vector3(side*0.45,0.085,0.89),Vector3(side*0.17,0.06,0.96),blue)
		_dolphin_tri(st,Vector3(0,0.06,0.63),Vector3(side*0.17,0.06,0.96),Vector3(0,0.08,0.79),blue.lightened(0.12))
	_dolphin_finish(st,parent,colors,factor)
	var wings: Array = []
	for side: float in [-1.0,1.0]:
		var wing_pivot := Node3D.new()
		wing_pivot.position=Vector3(side*0.135,0.05,-0.30)*factor
		parent.add_child(wing_pivot)
		st=_dolphin_surface()
		var wrist:=Vector3(side*0.39,0.08,0.13)
		var shoulder:=Vector3.ZERO
		var tip:=Vector3(side*0.88,0.10,0.53)
		var hem:=Vector3(side*0.20,-0.026,0.45)
		_dolphin_tri(st,shoulder,wrist,hem,blue.lightened(0.08))
		_dolphin_tri(st,wrist,tip,hem,blue.darkened(0.16))
		_dolphin_tri(st,hem,tip,Vector3(side*0.49,0.035,0.58),blue.lightened(0.20))
		_dolphin_finish(st,wing_pivot,colors,factor)
		wings.append(wing_pivot)
	return wings


static func _dolphin_surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	return st


static func _dolphin_tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	for p: Vector3 in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)


static func _dolphin_finish(st: SurfaceTool,parent: Node3D,mat: Material,factor: float) -> void:
	st.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.mesh=st.commit()
	mi.material_override=mat
	mi.scale=Vector3.ONE*factor
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _ready() -> void:
	add_to_group(FLOCK_GROUP)


func storm_bird(crater: Vector3) -> int:
	var distance := 88.0
	var candidate := -1
	for i in bird_positions.size():
		if _rejoin[i] > _clock:
			continue
		var gap:=bird_positions[i].distance_to(crater)
		if gap < distance:
			distance=gap
			candidate=i
	return candidate


func storm_dolphin(crater:Vector3)->int:
	var reach:=71.0
	var candidate:=-1
	for i in dolphin_positions.size():
		var d:=dolphin_positions[i].distance_to(crater)
		if d<reach:
			candidate=i
			reach=d
	return candidate


func dolphin_on_lightning(arc:PackedVector3Array)->Node3D:
	if arc.size()<2:
		return null
	for i in dolphin_positions.size():
		var p:=dolphin_positions[i]
		for j in arc.size()-1:
			var a:=arc[j]
			var d:=arc[j+1]-a
			var t:=clampf((p-a).dot(d)/maxf(0.001,d.length_squared()),0.0,1.0)
			if p.distance_squared_to(a+d*t)<4.85*4.85:
				# These nodes are the two decorative animals only, never
				# the nearby working ferry or its passengers.
				return _dolphins[i]
	return null


func intersect_lightning(arc: PackedVector3Array) -> Vector3:
	if arc.size()<2:
		return Vector3.INF
	for i in bird_positions.size():
		if _rejoin[i] > _clock:
			continue
		var at:=bird_positions[i]
		for j in arc.size()-1:
			var a:=arc[j]
			var d:=arc[j+1]-a
			var t:=clampf((at-a).dot(d)/maxf(0.001,d.length_squared()),0.0,1.0)
			if at.distance_squared_to(a+d*t) <= 1.84*1.84:
				_rejoin[i]=_clock+8.4
				# Cartoon disappearance; keep the formation slot alive
				# and let that bird rejoin after the temporary puff.
				_gliders.multimesh.set_instance_transform(i,Transform3D(
					Basis.IDENTITY.scaled(Vector3.ONE*0.001),at+Vector3.DOWN*420.0))
				return at
	return Vector3.INF


func _process(delta: float) -> void:
	_clock += delta
	_update_vista()


func _flight(a: float) -> Vector3:
	return AIR_ROUTE.point(6,a)


func _update_vista() -> void:
	_step_dolphins()
	var a := fposmod(_start+_clock*FLIGHT_RATE,TAU)
	for i in BIRDS:
		# Nearest gliders lead a loose echelon, with a bank and small height split.
		var row: int = (i+1)/2
		var sign_side := 0.0 if i==0 else (-1.0 if i%2==0 else 1.0)
		var yaw := a-float(row)*0.096
		var head := _flight(yaw)
		var fwd := (_flight(yaw+0.03)-head).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var at := head+right*sign_side*float(row)*3.45
		at.y += float(row)*-0.87+sin(_clock*1.15+float(i))*0.84
		var air_size := 3.1+float((BIRDS-i)%4)*0.13
		var frame := Basis.looking_at(fwd,Vector3.UP).rotated(fwd,0.23+sin(yaw*1.11)*0.11)
		var retreating := _rejoin[i] > _clock
		var visible_at:=at+Vector3.DOWN*420.0 if retreating else at
		var size:=0.001 if retreating else air_size
		_gliders.multimesh.set_instance_transform(i,Transform3D(frame.scaled(Vector3.ONE*size),visible_at))
		bird_positions[i]=at
