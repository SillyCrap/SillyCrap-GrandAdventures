extends RefCounted
## Render-only alpine scarp beyond Cloud Dock. All coordinates share the
## existing far wharves' world frame. No collision or route changes.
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
void vertex(){
	rock_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	rock_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 p=rock_pos;
	float seam=p.y+p.x*0.138+1.2*sin(p.x*.185)+.6*sin(p.z*.44+p.x*.35);
	float shale=.042*sin(seam*1.8)+.027*sin(seam*4.4+p.x*.68);
	float chips=.028*sin(p.x*1.77+p.z*1.49)*sin(p.y*3.91-p.x*.82)
		+.014*cos(p.y*8.85+p.z*8.17)*sin(p.x*6.65+p.z*8.02);
	float tone=clamp(shale+chips,-.08,.08);
	float ice = smoothstep(.30,.68,COLOR.b) *
		smoothstep(-.15,.66,sin(p.x*.51+p.z*.37)+.52*sin(seam*1.9));
	if (COLOR.a < .5) {
		float wind_break = 6.0*sin(p.x*.127+p.z*.082)+3.4*sin(p.z*.233-p.x*.17)
			+1.9*sin(p.x*.445+p.z*.371);
		float pockets = smoothstep(80.0,105.0,p.y+wind_break)
			*smoothstep(.32,.67,rock_normal.y);
		float fluting = .044*sin(p.x*.48+p.y*.21+sin(p.z*.3)*.7);
		tone += fluting;
		ice = pockets;
		tone *= .42;
	}
	vec3 slate=vec3(.29,.316,.355)+tone+vec3(.025,.020,.011)*sin(p.x*.23);
	vec3 snow=vec3(.66,.73,.79)+tone*.56;
	ALBEDO=mix(slate,snow,ice);
	float grain=sin(seam*13.9+p.x*3.0) * sin(p.z*5.16+p.x*6.23);
	NORMAL=normalize(NORMAL + vec3(shale,grain*.042,chips*.7));
	ROUGHNESS=.94;
}"""
	finish.shader = shader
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
	# Receding individually silhouetted peaks, behind both berths. The forward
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
		Vector2(50,72),Vector2(57,82),Vector2(61,91),Vector2(67,94),
		Vector2(71,93.5),Vector2(76,93.0),Vector2(81,91.2),Vector2(86,85.8),
		Vector2(90,83.5),Vector2(93,86.5),Vector2(99,94.2),Vector2(103,96.7),
		Vector2(109,97.6),Vector2(113,96.2),Vector2(117,92.7),Vector2(121,89.4),
		Vector2(127,94.3),Vector2(132,100.0),Vector2(139,101.6),Vector2(145,100.8),
		Vector2(149,97.9),Vector2(153,94.8),Vector2(158,92.7),Vector2(164,87.6),
		Vector2(169,81.5),Vector2(173,74.2)])
	var bands := PackedFloat32Array([0.0,0.24,0.44,0.49,0.66,0.72,0.87,0.93,1.0,0.98,0.73,0.15,0.0])
	var depths := PackedFloat32Array([-140.5,-142.5,-147.1,-146.0,-150.8,-150.1,-156.6,-156.0,-161.0,-167.5,-174.7,-180.1,-181.0])
	var rows: Array[PackedVector3Array] = []
	for i in 63:
		var x := minf(173.0,50.0+float(i)*2.0)
		var crest := _height_profile(profile,x)
		var row := PackedVector3Array()
		for j in bands.size():
			var w := bands[j]
			var skirt := 43.0+4.5*sin(x*.048)
			var ravine := pow(0.5+0.5*sin((x+j*0.53)*0.305+sin(x*.085)*1.3),5.0)
			var chip := .68*sin(x*1.31+j*1.27)+.38*cos(x*.67-j*2.01)
			var scour := ravine * sin(PI*w*.93)
			var z := depths[j] + 1.8*sin(x*.082) + .9*sin(x*.31+j*.3)
			if j < 8:
				z -= scour*3.1
			var y := lerpf(skirt,crest,w)+chip*minf(w*2.5,1.0)-2.9*scour
			row.append(Vector3(x,y,clampf(z,-181.19,-137.5)))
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
		var normal := smooth_normal.lerp(face,.42).normalized()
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
