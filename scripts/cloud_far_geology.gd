extends RefCounted
## Render-only alpine scarp beyond Cloud Dock. All coordinates share the
## existing far wharves' world frame. No collision or route changes.
const RELIEF := preload("res://scripts/cloud_strata_relief.gd")
const RIDGES := [
	# center, lateral reach, forward reach, stratigraphy rise, rock tint offset
	Vector4(77,12,4.6,-3),Vector4(95,8.6,4.4,1),
	Vector4(110,9.6,5.9,2),Vector4(124,8.8,4.1,0),
	Vector4(139,10,5.4,2),Vector4(152,7.5,4.3,-4)]
const BERTHS := [Vector2(90.5,45.9), Vector2(111.4,56.1), Vector2(135.5,65.7)]
const SHELVES := [
	# Discrete, stepped benches beneath both skyline berths.
	Vector4(91.5,59.3,-119.1,8.0), Vector4(100.5,40.6,-116.9,5.5),
	Vector4(115.0,67.5,-119.6,6.3), Vector4(132.0,76.2,-119.9,7.8),
	Vector4(145.7,61.2,-117.9,6.3), Vector4(150.0,55.8,-117.0,5.8)]

static func attach(parent: Node3D, terrain: Terrain) -> Node3D:
	var root := Node3D.new()
	root.name = "FarHarborAlpineScarp"
	parent.add_child(root)
	if terrain == null or terrain.heights.is_empty():
		return root
	var surface := terrain.visual_surface_vertices()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 rock_pos;
varying vec3 rock_normal;
""" + RELIEF.COMMON + """
void vertex(){
	rock_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	rock_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 p=rock_pos;
	float metres_per_pixel=max(length(dFdx(p)),length(dFdy(p)));
	vec3 strata=strata_field(p,metres_per_pixel,2.35);
	float glaze=smoothstep(.34,.70,strata.y);
	float ice=smoothstep(.31,.67,COLOR.b)*smoothstep(.43,.71,strata.y);
	if (COLOR.a < .5) {
		float winds=6.0*sin(p.x*.127+p.z*.082)+3.4*sin(p.z*.233-p.x*.17);
		ice=smoothstep(81.0,104.0,p.y+winds)
		*smoothstep(.34,.69,rock_normal.y+(strata.y-.53)*.39);
	}
	vec3 slate=mix(vec3(.215,.249,.294),vec3(.356,.382,.398),glaze);
	slate*=1.0-.26*strata.z+.23*strata.x;
	ALBEDO=mix(slate,vec3(.66,.73,.79),ice);
	NORMAL=strata_bump(VERTEX,normalize(NORMAL),strata.x,.52*(1.0-.86*ice)*(1.0-smoothstep(.085,.42,metres_per_pixel)));
	ROUGHNESS=mix(.94-.07*strata.z,.86,ice);
}"""
	finish.shader = shader
	finish.set_shader_parameter("handheld_relief",Mats.handheld_materials_enabled())
	st.set_material(finish)
	for k in RIDGES.size():
		var r: Vector4 = RIDGES[k]
		var grid: Array[PackedVector3Array] = []
		for i in 11:
			var t := -1.0 + 0.2*float(i)
			var x := r.x + r.y*t
			var top := terrain.visual_surface_y(x,-122.2,surface)
			var row := PackedVector3Array()
			for j in 10:
				var u := float(j)/9.0
				var y := lerpf(14.0 + 3.0*sin(x*.32),top-0.35,u)
				var z := _face_z(terrain,surface,x,y)
				var weight := smoothstep(0.06,0.78,1.0-absf(t))
				weight *= smoothstep(0.0,0.22,u)*(1.0-smoothstep(0.76,1.0,u))
				var bedding := (0.54+0.34*cos(j*2.55-i*.10)+0.15*sin(j*1.6+i*.92))
				z = minf(-113.8,z + r.z*weight*bedding)
				for berth: Vector2 in BERTHS:
					var aperture := (1.0-smoothstep(4.4,9.8,absf(x-berth.x))) * (1.0-smoothstep(2.5,6.5,absf(y-berth.y)))
					z = lerpf(z,minf(z,-119.35),aperture)
				# Swept flight envelope includes wing/fluke tips, not just roots.
				z = minf(z,lerpf(-113.8,-117.05,smoothstep(46.0,51.5,y)))
				var rim := sin(float(k)*2.4+float(j)*.7)
				y += 1.25*weight*rim + 0.80*weight*sin(x*0.45+y*.28)
				row.append(Vector3(x,y,z))
			grid.append(row)
		for i in 10:
			for j in 9:
				var a := grid[i][j]
				var b := grid[i+1][j]
				var c := grid[i][j+1]
				var d := grid[i+1][j+1]
				# The buried outer cap and asymmetrical exposed middle prevent a
				# row of evenly repeated spikes across the visible far face.
				var band := float(j)/9.0
				var shade := 0.042*sin(float(k)*2.5+i*.85+j*1.8) + r.w*.004
				var rock := Color(0.27+shade,0.295+shade,0.318+shade)
				if band > .62 and (i+2*j+k*2)%7 < 2:
					rock = rock.lerp(Color(.68,.72,.75),0.46)
				_tri(st,a,b,c,rock)
				_tri(st,b,d,c,rock.lightened(.027))
	for k in SHELVES.size():
		_bench(st,SHELVES[k],k)
	# Receding eroded massif, behind both berths. The forward
	# rock mass never enters the established ferry corridor.
	_eroded_massif(st)
	var cliff := MeshInstance3D.new()
	cliff.name = "BeddedStoneAndSnow"
	cliff.mesh = st.commit()
	cliff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cliff)
	return root

static func _face_z(t: Terrain, verts: PackedVector3Array, x: float, y: float) -> float:
	var near := -109.0
	var far := -126.0
	for i in 8:
		var middle := (near+far)*0.5
		if t.visual_surface_y(x,middle,verts) > y:
			far = middle
		else:
			near = middle
	return far-1.0

static func _bench(st: SurfaceTool,s: Vector4,k: int) -> void:
	var outer := PackedVector3Array()
	var back := PackedVector3Array()
	var low := PackedVector3Array()
	for i in 7:
		var u := -1.0+float(i)/3.0
		var lead := pow(maxf(0.0,1.0-absf(u)),0.5)
		var x := s.x+s.w*u
		var y := s.y-1.2*absf(u)+0.39*sin(i*2.26+k*.5)
		outer.append(Vector3(x,y,s.z-2.45*(1.0-lead)+.37*cos(i*1.35)))
		back.append(Vector3(x+0.4*sin(i),y+.6,-126.4))
		low.append(Vector3(x-u*.9,y-3.8-3.5*lead,s.z-2.6-1.2*absf(u)))
	for i in 6:
		var dark := Color(.262,.29,.313).lightened(.043*sin(i*2.1+k))
		var top := Color(.46,.50,.522) if ((i+2*k)%5)<2 else Color(.325,.335,.344)
		_tri(st,outer[i],back[i],outer[i+1],top)
		_tri(st,outer[i+1],back[i],back[i+1],top.darkened(.08))
		_tri(st,low[i],low[i+1],outer[i],dark)
		_tri(st,low[i+1],outer[i+1],outer[i],dark.lightened(.028))

## Connected massif rather than independent point peaks. The crest is a
## hand-profiled set of broken glacial shoulders with wide, worn-off caps;
## the scarp hangs forward on ledges and recedes into scored drainage cuts.
static func _eroded_massif(st: SurfaceTool) -> void:
	var profile := PackedVector2Array([
		Vector2(49,66),Vector2(57,76),Vector2(63,88),Vector2(69,94.2),Vector2(76,94.3),
		Vector2(82,92.1),Vector2(89,86.2),Vector2(97,85.3),Vector2(103,91.7),
		Vector2(109,101.2),Vector2(115,101.6),Vector2(121,98.2),Vector2(125,91.6),
		Vector2(129,92.1),Vector2(136,107.1),Vector2(145,107.4),Vector2(154,101.7),
		Vector2(161,93.8),Vector2(170,83.6),Vector2(175,69.0)])
	var bands := PackedFloat32Array([0.,.20,.34,.38,.50,.58,.62,.74,.82,.855,.93,.975,1.,.92,.68,.36,.12,.0])
	var depths := PackedFloat32Array([-141.,-142.3,-147.3,-145.5,-151.3,-154.8,-153.0,-158.9,-160.,-159.2,-164.,-167.,-171.4,-174.3,-177.4,-181.,-184.,-187.])
	var rows: Array[PackedVector3Array] = []
	for i in 70:
		var x := minf(175.0,49.0+float(i)*1.82608696)
		var crest := _height_profile(profile,x)
		var row := PackedVector3Array()
		for j in bands.size():
			var w := bands[j]
			var skirt := 43.0+4.5*sin(x*.048)
			var ravine := pow(0.5+0.5*sin((x+j*0.53)*0.305+sin(x*.085)*1.3),5.0)
			var chip := .68*sin(x*1.31+j*1.27)+.38*cos(x*.67-j*2.01)
			var wash := pow(0.5+0.5*sin(x*.71+j*.61+1.14*cos(x*.23)),8.0)
			var trunk_a := exp(-pow((x-(104.5-6.*w+2.2*sin(w*7.7)))/2.76,2.0))
			var trunk_b := exp(-pow((x-(141.4+7.1*w-3.2*sin(w*6.5)))/2.94,2.0))
			wash += maxf(trunk_a,trunk_b)*smoothstep(.16,.48,w)*(1.-smoothstep(.91,1.,w))
			var scour := (ravine + .38*wash) * sin(PI*w*.93)
			var z := depths[j] + 1.8*sin(x*.082) + .9*sin(x*.31+j*.3)
			if j < 8:
				z -= scour*5.8
				z += .82*sin(x*.23+j*1.81)*w
			var y := lerpf(skirt,crest,w)+chip*minf(w*2.5,1.0)-4.6*scour
			row.append(Vector3(x,y,clampf(z,-188.,-138.9)))
		rows.append(row)
	for i in rows.size()-1:
		for j in bands.size()-1:
			var a := rows[i][j]
			var b := rows[i+1][j]
			var c := rows[i][j+1]
			var d := rows[i+1][j+1]
			if (i+j)%2==0:
				_massif_tri(st,a,b,c)
				_massif_tri(st,b,d,c)
			else:
				_massif_tri(st,a,b,d)
				_massif_tri(st,a,d,c)

static func _height_profile(profile: PackedVector2Array,x: float) -> float:
	for i in profile.size()-1:
		var a := profile[i]
		var b := profile[i+1]
		if x <= b.x:
			var u := inverse_lerp(a.x,b.x,x)
			return lerpf(a.y,b.y,u) + sin(u*PI)*0.35*sin(i*2.0)
	return profile[-1].y

static func _massif_tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var face := (b-a).cross(c-a).normalized()
	for p: Vector3 in [a,c,b]:
		var smooth_normal := Vector3(0.16*cos(p.x*.27), 0.72, 0.69).normalized()
		if p.z < -168.0:
			smooth_normal.z *= -1.0
		var normal := smooth_normal.lerp(face,.62).normalized()
		st.set_color(Color(0.4,0.4,0.4,0.2))
		st.set_normal(normal)
		st.add_vertex(p)

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var n := (c-a).cross(b-a).normalized()
	st.set_color(color)
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
