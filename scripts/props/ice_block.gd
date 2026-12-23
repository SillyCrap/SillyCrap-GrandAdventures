extends StaticBody3D
class_name IceBlock
## A frozen spill in the canyon's arch. Art follows the old blocker, but
## the collider and gate rules are deliberately unchanged.

signal smashed

const CRACKS := 4
const GAP := 0.45
const COLS := 34
const ROWS := 15
const ICE_SHADER = preload("res://scripts/props/fall_ice.gdshader")
static var _ice_material: ShaderMaterial
static var _shard_material: ShaderMaterial
static var _crack_material: StandardMaterial3D
static var _dust_texture: ImageTexture

var size := Vector3(1.5, 3, 4)
var cracks := 0
var _last := -10.0
var _broken := false
var _art: Node3D
var _col: CollisionShape3D
var _veins: ImmediateMesh
var _impacts: Array[Dictionary] = []
var _surface := [PackedVector3Array(), PackedVector3Array()]
var _shake: Tween
var _impact_seed := 0


func build(at: Vector3, s: Vector3) -> IceBlock:
	size = s
	position = at
	_impact_seed = hash(Vector3i(at * 100.0))
	_col = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = s
	_col.shape = box
	add_child(_col)
	_art = Node3D.new()
	_art.name = "FrozenSpill"
	add_child(_art)
	_init_materials()
	var wall := MeshInstance3D.new()
	wall.name = "FrozenFlutes"
	wall.mesh = _build_wall()
	_art.add_child(wall)
	var vein_sprite := MeshInstance3D.new()
	vein_sprite.name = "ImpactFissures"
	_veins = ImmediateMesh.new()
	vein_sprite.mesh = _veins
	vein_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_art.add_child(vein_sprite)
	return self


static func _init_materials() -> void:
	if _ice_material:
		return
	_ice_material = ShaderMaterial.new()
	_ice_material.shader = ICE_SHADER
	_shard_material = _ice_material.duplicate() as ShaderMaterial
	_shard_material.set_shader_parameter("shard", 1.0)
	_crack_material = StandardMaterial3D.new()
	_crack_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_crack_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_crack_material.vertex_color_use_as_albedo = true


## Two irregular surfaces with continuous vertical ice flutes. The sheet
## sinks into ground and stone at its perimeter instead of exposing a box edge.
func _point(uv: Vector2, side: float) -> Vector3:
	var u := uv.x
	var v := uv.y
	var ax := u * TAU
	var ribs := 0.045 * sin(ax * 7.4 + 0.08 * sin(v * 9.0)) + 0.037 * sin(ax * 13.9 + 0.35 * v)
	var scour := 0.06 * sin(ax * 2.1 + v * 2.3) + 0.046 * sin(ax * 3.5 - v * 4.6 + side * 0.6)
	var broad := 0.08 * sin(u * PI) * sin(v * PI * 0.93 + 0.28)
	var base := 0.06 * (1.0 - smoothstep(0.0,0.42,v))
	var z := side * (size.z * 0.49 + ribs + scour + base + broad)
	var x := (u - 0.5) * (size.x + 0.14) + 0.072 * sin(v * 7.0 + ax * 1.6 + side * 0.2) * sin(u * PI)
	var y := (v - 0.5) * size.y + lerpf(-0.055, 0.075, v) + 0.07 * v * sin(ax * 2.1 + side * 0.27)
	return Vector3(x,y,z)


func _build_wall() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in 2:
		var side := 1.0 if face == 0 else -1.0
		var points := PackedVector3Array()
		for y in ROWS + 1:
			for x in COLS + 1:
				var uv := Vector2(float(x)/COLS, float(y)/ROWS)
				points.append(_point(uv, side))
		_surface[face] = points
		for y in ROWS:
			for x in COLS:
				var a := y*(COLS+1)+x
				var b := a+1
				var c := a+COLS+1
				var d := c+1
				for id in ([a,c,b,b,c,d] if face == 0 else [a,b,c,b,d,c]):
					_skin_vertex(st, points[id], _uv(id), 1.0)
	# Connect the faces at all four edges; the broad rim is cloudy and buried.
	for y in ROWS:
		_wall_edge(st, y*(COLS+1), (y+1)*(COLS+1), false)
		_wall_edge(st, y*(COLS+1)+COLS, (y+1)*(COLS+1)+COLS, true)
	for x in COLS:
		_wall_edge(st, x, x+1, true)
		_wall_edge(st, ROWS*(COLS+1)+x, ROWS*(COLS+1)+x+1, false)
	st.index()
	st.generate_normals()
	st.set_material(_ice_material)
	return st.commit()


func _wall_edge(st:SurfaceTool, a:int, b:int, flip:bool) -> void:
	for ab in ([[0,a],[0,b],[1,a],[0,b],[1,b],[1,a]] if flip else [[0,a],[1,a],[0,b],[0,b],[1,a],[1,b]]):
		_skin_vertex(st, _surface[ab[0]][ab[1]], _uv(ab[1]), 0.54)


static func _skin_vertex(st:SurfaceTool, p:Vector3, uv:Vector2, skin:float) -> void:
	st.set_uv(uv)
	st.set_color(Color(1,1,1,skin))
	st.add_vertex(p)


static func _uv(index:int) -> Vector2:
	return Vector2(float(index % (COLS+1))/COLS, floorf(float(index)/(COLS+1))/ROWS)


## Sample the exact original triangles, not a similar smooth approximation.
## That keeps fracture lines attached even in the deepest grooves.
func _skin_at(uv:Vector2, side:float) -> Vector3:
	var p := uv.clamp(Vector2.ZERO,Vector2.ONE)*Vector2(COLS,ROWS)
	var x := mini(floori(p.x),COLS-1)
	var y := mini(floori(p.y),ROWS-1)
	var u := p.x-float(x)
	var v := p.y-float(y)
	var data:PackedVector3Array = _surface[0 if side>0.0 else 1]
	var a := y*(COLS+1)+x
	var b := a+1
	var c := a+COLS+1
	var d := c+1
	if u+v <= 1.0: return data[a]*(1.0-u-v)+data[b]*u+data[c]*v
	return data[b]*(1.0-v)+data[c]*(1.0-u)+data[d]*(u+v-1.0)


func _hit_info(at: Vector3, normal:Vector3) -> Dictionary:
	var local := to_local(at) if at.is_finite() else Vector3(0,-size.y*0.12,size.z*0.5)
	var side := 1.0 if local.z >= 0.0 else -1.0
	var local_n := global_basis.orthonormalized().inverse()*normal
	if absf(local_n.z) > 0.25:
		side = signf(local_n.z)
	var uv := (Vector2(local.x/size.x,local.y/size.y)+Vector2(0.5,0.5)).clamp(Vector2(0.055,0.075),Vector2(0.945,0.925))
	return {"uv":uv,"side":side}


## Four spaced shoves still open it; a head-butt or charge still breaks it outright.
func crack(at := Vector3.INF, normal := Vector3.ZERO) -> bool:
	var now := Time.get_ticks_msec()*0.001
	if now-_last<GAP or _broken or is_queued_for_deletion():
		return false
	_last = now
	cracks += 1
	var hit := _hit_info(at, normal)
	_impacts.append(hit)
	if cracks>=CRACKS:
		return smash(false,at,normal)
	_draw_cracks()
	_ice_spray(get_parent(),to_global(_skin_at(hit.uv,hit.side)),global_basis.z*float(hit.side), false)
	var sfx = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ice_shatter",to_global(_skin_at(hit.uv,hit.side)),-15.0+cracks*2.0,1.31+cracks*0.06,0.1)
	if _shake:
		_shake.kill()
	_art.position = Vector3.ZERO
	_shake = create_tween()
	_shake.tween_property(_art,"position:z",-float(hit.side)*0.025,0.045)
	_shake.tween_property(_art,"position:z",0.0,0.12).set_trans(Tween.TRANS_SINE)
	return false


func _draw_cracks() -> void:
	_veins.clear_surfaces()
	_veins.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _crack_material)
	for i in _impacts.size():
		var hit := _impacts[i]
		var uv:Vector2 = hit.uv
		var side:float = hit.side
		var rng := RandomNumberGenerator.new()
		rng.seed = _impact_seed + i*11939
		var angle := rng.randf_range(0.0,TAU)
		var growth := float(_impacts.size()-i-1)
		for ray in (7 if i == 0 else 5):
			var theta := angle + float(ray)*TAU/(7.0 if i==0 else 5.0)+rng.randf_range(-0.20,0.20)
			var direction := Vector2(cos(theta),sin(theta))
			var p := uv
			for k in 4:
				var stride := rng.randf_range(0.11,0.23)*(1.0+growth*0.48)*(1.0 if i==0 else 0.69)
				direction = direction.rotated(rng.randf_range(-0.32,0.32))
				var q := _clamp_uv(p + direction * Vector2(1.0/size.x,1.0/size.y) * stride)
				_fissure(p,q,side,lerpf(0.0115,0.0028,k/3.0)*(1.0+growth*0.16))
				if k==1 or (k==2 and growth>0.0):
					var branch := direction.rotated((1.0 if ray%2==0 else -1.0)*rng.randf_range(0.46,0.92))
					var b := _clamp_uv(q + branch*Vector2(1.0/size.x,1.0/size.y)*stride*0.73)
					var tip := _clamp_uv(b + branch.rotated(-0.34)*Vector2(1.0/size.x,1.0/size.y)*stride*0.52)
					_fissure(q,b,side,0.006)
					_fissure(b,tip,side,0.0035)
				p = q
	_veins.surface_end()


static func _clamp_uv(p:Vector2) -> Vector2:
	return p.clamp(Vector2(0.016,0.024),Vector2(0.984,0.976))


func _fissure(a: Vector2,b: Vector2,side:float,width:float) -> void:
	var dv := (b-a)*Vector2(size.x,size.y)
	if dv.length_squared()<0.000001:
		return
	var across := dv.normalized().orthogonal()*Vector2(1.0/size.x,1.0/size.y)*width
	var count := clampi(ceili(dv.length()*47.0),2,31)
	var outer := Color(0.68,0.84,0.91)
	var shadow := Color(0.20,0.36,0.46)
	var core := Color(0.09,0.20,0.28)
	for i in count:
		var p := a.lerp(b,float(i)/count)
		var q := a.lerp(b,float(i+1)/count)
		_ribbon(p-across,q-across,p-across*0.40,q-across*0.40,side,0.025,shadow)
		_ribbon(p-across*0.40,q-across*0.40,p+across*0.38,q+across*0.38,side,0.025,core)
		_ribbon(p+across*0.38,q+across*0.38,p+across,q+across,side,0.025,outer)


func _ribbon(a:Vector2,b:Vector2,c:Vector2,d:Vector2,side:float,offset:float,color:Color) -> void:
	for p in [a,c,b,b,c,d]:
		_veins.surface_set_color(color)
		_veins.surface_add_vertex(_skin_at(p,side)+Vector3(0,0,side*offset))


func smash(_charge := false, at := Vector3.INF, normal := Vector3.ZERO) -> bool:
	if _broken or is_queued_for_deletion():
		return false
	_broken = true
	var hit := _hit_info(at, normal)
	var parent := get_parent()
	var seeds: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = _impact_seed + 417
	for i in 12:
		seeds.append(Vector2((float(i%4)+rng.randf_range(0.23,0.77))/4.0,
			(floorf(float(i)/4.0)+rng.randf_range(0.23,0.77))/3.0))
	var nearest := 0
	for i in seeds.size():
		if seeds[i].distance_squared_to(hit.uv)<seeds[nearest].distance_squared_to(hit.uv):
			nearest = i
	seeds[nearest] = hit.uv
	for i in seeds.size():
		var panel := _break_panel(seeds,i)
		if panel.size()>=3:
			_throw_shard(parent,panel,hit,rng)
	var center := to_global(_skin_at(hit.uv,hit.side))
	_ice_spray(parent,center,global_basis.z*float(hit.side),true)
	var sfx = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ice_shatter",center,0.0,rng.randf_range(0.91,1.05),0.35)
	_art.hide()
	_col.set_deferred("disabled",true)
	smashed.emit()
	queue_free()
	return true


## Voronoi shards use the same face positions and UVs as the ice that broke.
func _break_panel(seeds:Array[Vector2], i:int) -> PackedVector2Array:
	var poly := PackedVector2Array([Vector2(0.009,0.01),Vector2(0.991,0.01),Vector2(0.991,0.994),Vector2(0.009,0.994)])
	for j in seeds.size():
		if i==j: continue
		var center := (seeds[i]+seeds[j])*0.5
		var normal := (seeds[j]-seeds[i])*Vector2(size.x*size.x,size.y*size.y)
		var clipped := PackedVector2Array()
		for k in poly.size():
			var a := poly[k]
			var b := poly[(k+1)%poly.size()]
			var da := (a-center).dot(normal)
			var db := (b-center).dot(normal)
			if da<=0.0: clipped.append(a)
			if (da<0.0 and db>0.0) or (da>0.0 and db<0.0):
				clipped.append(a.lerp(b,da/(da-db)))
		poly = clipped
		if poly.size()<3:
			break
	return poly


func _throw_shard(parent:Node, poly:PackedVector2Array, hit:Dictionary, rng:RandomNumberGenerator) -> void:
	var center_uv := Vector2.ZERO
	for p in poly:
		center_uv += p
	center_uv /= float(poly.size())
	var front:float = hit.side
	var offset := _skin_at(center_uv, front) - Vector3(0,0,front*0.095)
	var thickness := rng.randf_range(0.13,0.28)
	var front_row := PackedVector3Array()
	var rear_row := PackedVector3Array()
	var hull := PackedVector3Array()
	for raw_uv in poly:
		var f_uv := raw_uv.lerp(center_uv,0.032)
		var r_uv := raw_uv.lerp(center_uv,0.20)
		var a := _skin_at(f_uv, front)-offset
		var b := _skin_at(r_uv, front)-offset-Vector3(0,0,front*thickness)
		front_row.append(a)
		rear_row.append(b)
		hull.append(a)
		hull.append(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, poly.size()-1):
		var outer := [0,i,i+1] if front < 0 else [0,i+1,i]
		for j in outer: _skin_vertex(st,front_row[j],poly[j],0.92)
		outer.reverse()
		for j in outer: _skin_vertex(st,rear_row[j],poly[j],0.63)
	for i in poly.size():
		var j := (i+1)%poly.size()
		var pair := [[i,0],[j,0],[i,1],[j,0],[j,1],[i,1]]
		if front < 0: pair.reverse()
		for q in pair:
			_skin_vertex(st,front_row[q[0]] if q[1]==0 else rear_row[q[0]],poly[q[0]],0.49)
	st.generate_normals()
	st.set_material(_shard_material)
	var c := RigidBody3D.new(); c.add_to_group("falls_in"); c.set_meta(&"size", 0.25)
	c.name = "FrozenSpillShard"
	c.mass = rng.randf_range(0.18,0.8)
	c.collision_layer = 0
	c.collision_mask = 1
	var visible_chunk := MeshInstance3D.new()
	visible_chunk.mesh = st.commit()
	visible_chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(visible_chunk)
	var cs := CollisionShape3D.new()
	var convex := ConvexPolygonShape3D.new()
	convex.points = hull
	cs.shape = convex
	c.add_child(cs)
	c.add_to_group("open_water_debris")
	parent.add_child(c)
	c.global_transform = Transform3D(global_basis.orthonormalized(),to_global(offset)+global_basis.z*front*0.045)
	var drift := (center_uv-(hit.uv as Vector2))*Vector2(size.x,size.y)
	c.linear_velocity = global_basis*Vector3(drift.x*1.01,rng.randf_range(0.55,3.3)+drift.y*0.71,front*rng.randf_range(0.9,3.4))
	c.angular_velocity = Vector3(rng.randf_range(-5.0,5.0),rng.randf_range(-4.0,4.0),rng.randf_range(-4.1,4.1))
	var tw := c.create_tween()
	tw.tween_interval(1.35)
	tw.tween_property(visible_chunk,"scale",Vector3.ONE*0.02,0.24)
	tw.tween_callback(c.queue_free)


static func _ice_spray(parent:Node, at:Vector3, outward:Vector3, broken:bool) -> void:
	if _dust_texture == null:
		var image := Image.create(16,16,false,Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var p := Vector2(x-7.5,y-7.5)/7.5
				image.set_pixel(x,y,Color(0.84,0.93,1.0,1.0-smoothstep(0.05,0.97,p.length())))
		_dust_texture = ImageTexture.create_from_image(image)
	var dust := CPUParticles3D.new()
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 26 if broken else 10
	dust.explosiveness = 1.0
	dust.lifetime = 0.84 if broken else 0.48
	dust.direction = (outward+Vector3.UP*0.54).normalized()
	dust.spread = 55.0
	dust.gravity = Vector3(0,-3.8,0)
	dust.initial_velocity_min = 0.52
	dust.initial_velocity_max = 4.1 if broken else 2.0
	dust.scale_amount_min = 0.55
	dust.scale_amount_max = 2.2
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _dust_texture
	material.vertex_color_use_as_albedo = true
	var fade := Gradient.new()
	fade.set_color(0,Color(1,1,1,0.73))
	fade.set_color(1,Color(1,1,1,0.0))
	dust.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (0.13 if broken else 0.072)
	quad.material = material
	dust.mesh = quad
	parent.add_child(dust)
	dust.global_position = at
	dust.finished.connect(dust.queue_free)
	dust.emitting = true
