extends Node3D
## Shared small-scale dock fittings from the docks/Cliff & Gorge Town sheets.
## Static pieces merge by material for a few draw calls per cluster. Signals are visual only.
var _surfaces := {}
var _rope_offsets := {}
var _cloth: Node3D
var _bell: Node3D
var _time_offset := 0.0
var _wind := Vector3.ZERO
var timber: Material
var dark_timber: Material
static var _iron: StandardMaterial3D
static var _hemp: StandardMaterial3D
static var _bronze: StandardMaterial3D
static var _cream: StandardMaterial3D
static var _red: StandardMaterial3D
static var _jade: StandardMaterial3D
static var _honey: StandardMaterial3D


static func _finish(col: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _palette() -> void:
	if _iron:
		return
	_iron = _finish(Color(0.27, 0.28, 0.28), 0.55, 0.38)
	_hemp = _finish(Color(0.55, 0.37, 0.21), 0.97)
	_bronze = _finish(Color(0.87, 0.60, 0.26), 0.48, 0.42)
	_cream = _finish(Color(0.93, 0.80, 0.62), 0.95)
	_red = _finish(Color(0.58, 0.16, 0.10), 0.88)
	_jade = _finish(Color(0.20, 0.52, 0.31), 0.44)
	_honey = _finish(Color(0.88, 0.43, 0.08), 0.53)


func box(at: Vector3, size: Vector3, finish: Material, axes := Basis.IDENTITY) -> void:
	var fixture := BoxMesh.new()
	fixture.size = size
	_batch(fixture, finish, Transform3D(axes, at))


func round_piece(at: Vector3, radius: float, height: float, finish: Material, top_ratio := 1.0, axes := Basis.IDENTITY) -> void:
	var fixture := CylinderMesh.new()
	fixture.bottom_radius = radius
	fixture.top_radius = radius * top_ratio
	fixture.radial_segments = 8
	fixture.rings = 0
	fixture.height = height
	_batch(fixture, finish, Transform3D(axes, at))


func _batch(piece: Mesh, finish: Material, xform: Transform3D) -> void:
	if not _surfaces.has(finish):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(finish)
		_surfaces[finish] = st
	(_surfaces[finish] as SurfaceTool).append_from(piece, 0, xform)


func strut(a: Vector3, b: Vector3, size: Vector2, finish: Material) -> void:
	var d := b - a
	if d.length_squared() < 0.0001:
		return
	var axes := Basis.looking_at(d, Vector3.RIGHT if absf(d.normalized().y) > 0.98 else Vector3.UP)
	box((a + b) * 0.5, Vector3(size.x, size.y, d.length()), finish, axes)


static var _laid_rope: StandardMaterial3D


static func laid_rope_finish() -> StandardMaterial3D:
	if _laid_rope:
		return _laid_rope
	# The three major grooves come from the mesh. This small tile is only
	# the finer fibres following those strands, with no high-contrast stripes.
	const SIZE := 64
	var grain := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var height := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		var v := TAU*float(y)/SIZE
		for x in SIZE:
			var u := TAU*float(x)/SIZE
			var fibre := .60*sin(13.*u+v+.25*sin(3.*v))+.26*sin(23.*u-2.*v)+.14*sin(8.*u+3.*v)
			# Uneven dock grime darkens the hemp without making it black
			# or painting obvious bands over the physical rope grooves.
			var weather := .50+.25*sin(2.*v+sin(3.*u))+.15*cos(5.*u+3.*v)+.10*sin(u-4.*v)
			var worn := clampf(.50+.36*fibre-.32*weather,.03,.89)
			grain.set_pixel(x,y,Color("#443625").lerp(Color("#8b7758"),worn))
			var bump := .5+fibre*.14
			height.set_pixel(x,y,Color(bump,bump,bump,1.0))
	height.bump_map_to_normal_map(1.65)
	grain.generate_mipmaps()
	height.generate_mipmaps()
	_laid_rope = _finish(Color.WHITE,.93)
	_laid_rope.resource_name = "Three-strand dock hemp"
	_laid_rope.albedo_texture = ImageTexture.create_from_image(grain)
	_laid_rope.normal_texture = ImageTexture.create_from_image(height)
	_laid_rope.normal_enabled = true
	_laid_rope.normal_scale = .48
	_laid_rope.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _laid_rope


## One indexed tube with a physical three-lobed lay. The hollow ends sit
## inside the posts so no end caps or separate prop nodes are needed.
func laid_rope(a: Vector3, b: Vector3, radius: float, sag: float, finish: Material) -> void:
	var span := b-a
	var length_ := span.length()
	if length_ <= .001:
		return
	const TWIST := .31
	var cheap := Mats.handheld_materials_enabled()
	var sides := 9 if cheap else 12
	var count := maxi(3,ceili(length_/(.080 if cheap else .062)))
	if not _surfaces.has(finish):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(finish)
		_surfaces[finish] = st
	var builder: SurfaceTool=_surfaces[finish]
	# This slot is only used by laid rope. Build directly into the static
	# batch; do not upload and read back a temporary mesh for each span.
	var offset:int=_rope_offsets.get(finish,0)
	var flank := span.normalized().cross(Vector3.UP).normalized()
	for k in range(count+1):
		var t := float(k)/count
		var at := a.lerp(b,t)-Vector3.UP*(4.0*sag*t*(1.0-t))
		var tangent := (span-Vector3.UP*(4.0*sag*(1.0-2.0*t))).normalized()
		var cross := tangent.cross(flank)
		var spin := TAU*t*length_/TWIST
		for j in range(sides+1):
			var u := float(j)/sides
			var angle := TAU*u
			var phase := angle+spin
			var radial := flank*cos(phase)+cross*sin(phase)
			var arc := -flank*sin(phase)+cross*cos(phase)
			var r := radius*(.865+.135*cos(3.*angle))
			var dr := -radius*.405*sin(3.*angle)
			var around := arc*r+radial*dr
			var along := tangent+arc*(r*TAU/TWIST)
			builder.set_normal(around.cross(along).normalized())
			builder.set_tangent(Plane(around.normalized(),1.0))
			builder.set_uv(Vector2(u,t*length_/.22))
			builder.add_vertex(at+radial*r)
	for k in count:
		for j in sides:
			var v := offset+k*(sides+1)+j
			for n in [v,v+sides+1,v+1,v+1,v+sides+1,v+sides+2]:
				builder.add_index(n)
	_rope_offsets[finish] = offset+(count+1)*(sides+1)


func flush(label := "BatchedDockFittings") -> void:
	var mesh := ArrayMesh.new()
	for m in _surfaces:
		_surfaces[m].commit(mesh)
	if mesh.get_surface_count() > 0:
		var instance := MeshInstance3D.new()
		instance.name = label
		instance.mesh = mesh
		add_child(instance)
	_surfaces.clear()
	_rope_offsets.clear()


## A stone seat half-buried in the actual cliff with an iron shoe following
## the direction of its beam. Fittings are visual only, never a new foothold.
func foot_socket(at: Vector3, timber_axis: Vector3, width: float, rock: Material = null) -> void:
	_palette()
	var stone := rock if rock else Mats.stone()
	var shoe := Basis(Quaternion(Vector3.UP,timber_axis.normalized()))
	var radius := width*0.89
	round_piece(at + Vector3.DOWN * 0.16,radius,0.76,stone,0.77)
	round_piece(at + Vector3.UP * 0.13,radius*0.81,0.16,stone,0.91)
	box(at + timber_axis*0.17,Vector3(width+0.13,0.25,width+0.12),_iron,shoe)
	for side: float in [-1.0,1.0]:
		var bolt: Vector3 = shoe.x*side*(width*0.5+0.064)
		round_piece(at + timber_axis*0.17+bolt,0.049,0.042,_bronze,1.0,
			shoe * Basis(Vector3.FORWARD,PI*0.5))


func mooring(at: Vector3, turns := 2) -> void:
	_palette()
	var wood := dark_timber if dark_timber else Mats.dark_wood()
	box(at + Vector3.UP * 0.07, Vector3(0.59,0.14,0.55), Mats.stone())
	round_piece(at+Vector3.UP*0.48,0.19,0.86,wood)
	round_piece(at+Vector3.UP*0.20,0.205,0.095,_iron)
	round_piece(at+Vector3.UP*0.755,0.204,0.10,_iron)
	for turn in turns:
		var old := Vector3.ZERO
		for n in 13:
			var angle := TAU * float(n) / 12.0
			var p := at + Vector3(0.203*cos(angle),0.40+float(turn)*0.05+0.04*float(n)/12.0,0.203*sin(angle))
			if n > 0:
				strut(old,p,Vector2(0.045,0.045),_hemp)
			old = p
	var last := at + Vector3(0.35,0.034,0.28)
	for n in range(1,29):
		var angle := float(n) * 0.47
		var rad := lerpf(0.035,0.23,float(n)/28.0)
		var p := at + Vector3(0.35+cos(angle)*rad,0.034,0.28+sin(angle)*rad)
		strut(last,p,Vector2(0.048,0.044),_hemp)
		last = p


func crate(at: Vector3, scale_: float, fill: String) -> void:
	_palette()
	var wood := timber if timber else Mats.wood()
	var beam := dark_timber if dark_timber else Mats.dark_wood()
	box(at+Vector3.UP*0.25*scale_,Vector3(0.82,0.50,0.69)*scale_,wood)
	for x: float in [-0.34,0.34]:
		box(at+Vector3(x,0.26,0)*scale_,Vector3(0.12,0.58,0.79)*scale_,beam)
	strut(at+Vector3(-0.30,0.05,0.355)*scale_,at+Vector3(0.3,0.49,0.355)*scale_,Vector2(0.082,0.067)*scale_,beam)
	if fill == "jade":
		for i in 4:
			var rot := Basis(Vector3.UP,float(i)*1.62)*Basis(Vector3.RIGHT,0.24+float(i)*0.10)
			box(at+Vector3(-0.22+float(i)*0.146,0.52+0.035*float(i%2),0.03*sin(float(i)))*scale_,
				Vector3(0.19,0.19,0.21)*scale_,_jade,rot)
	elif fill == "honey":
		for x: float in [-0.22,0.22]:
			var pot := at + Vector3(x,0.65,0)*scale_
			round_piece(pot,0.14*scale_,0.29*scale_,wood,1.16)
			round_piece(pot+Vector3.UP*0.145*scale_,0.173*scale_,0.068*scale_,_honey,0.92)


func mast(at: Vector3, accent: Color, seed_offset := 0.0) -> void:
	_palette()
	_time_offset = seed_offset
	var wood := dark_timber if dark_timber else Mats.dark_wood()
	round_piece(at+Vector3.UP*1.82,0.17,3.64,wood,0.55)
	box(at+Vector3.UP*0.12,Vector3(0.64,0.24,0.64),Mats.stone())
	for y: float in [0.40,1.17,2.55,3.08]:
		round_piece(at+Vector3.UP*y,lerpf(0.169,0.125,y/3.7),0.105,_iron)
	for flank: Vector3 in [Vector3(0.51,0,0.45),Vector3(-0.48,0,0.41),Vector3(0.39,0,-0.49)]:
		strut(at+flank+Vector3.UP*0.12,at+Vector3.UP*2.65,Vector2(0.027,0.027),_hemp)
		box(at+flank,Vector3(0.13,0.16,0.13),_iron)
	strut(at+Vector3(0,2.71,0),at+Vector3(-0.68,2.71,0),Vector2(0.115,0.12),wood)
	strut(at+Vector3(0,2.30,0),at+Vector3(-0.58,2.71,0),Vector2(0.058,0.074),_iron)
	_bell = Node3D.new()
	_bell.position = at + Vector3(-0.605,2.69,0)
	add_child(_bell)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.06; cap.bottom_radius = 0.152; cap.height = 0.237
	cap.radial_segments = 10; cap.rings = 0
	var bell := MeshInstance3D.new()
	bell.mesh = cap; bell.material_override = _bronze
	bell.position.y = -0.203
	_bell.add_child(bell)
	var bat := Architecture._box(_bell,Vector3(0.028,0.31,0.028),Vector3(0,-0.22,0),_iron)
	bat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloth = Node3D.new()
	_cloth.position = at+Vector3.UP*3.48
	add_child(_cloth)
	_cloth.add_child(_windsock(_finish(accent,0.94)))
	# Give this station props near the ground and a distinct silhouette at distance.
	var lamp := HangingLantern.new().build(at+Vector3(0.30,2.29,0),0.16,false)
	add_child(lamp)
	strut(at+Vector3(0,2.25,0),at+Vector3(0.29,2.28,0),Vector2(0.09,0.09),wood)


func _windsock(accent: Material) -> MeshInstance3D:
	var rows := [Vector2(0.085,0.045),Vector2(0.22,0.27),Vector2(0.39,0.23),Vector2(0.63,0.19),
		Vector2(0.86,0.144),Vector2(1.11,0.10),Vector2(1.39,0.057)]
	var mesh := ArrayMesh.new()
	for band in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material([_hemp,_cream,accent][band])
		for i in rows.size()-1:
			var which := 0 if i == 0 else (2 if i in [2,4] else 1)
			if which != band:
				continue
			for j in 10:
				for k in [Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i+1,j),Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j+1)]:
					var p: Vector2 = rows[k.x]
					var a := TAU * float(k.y) / 10.0
					st.add_vertex(Vector3(cos(a)*p.y,sin(a)*p.y - p.x*p.x*0.073,p.x))
		if band == 1:
			for n in 3:
				var x := (float(n)-1)*0.04
				var v := Vector3(x,-0.13,1.37)
				var w := Vector3(x + 0.052,-0.285+float(n)*0.04,1.92-float(n)*0.14)
				for runs in [0.0,1.0]:
					var tri := [v, v + Vector3.RIGHT*0.028, w]
					if runs > 0.5:
						tri.reverse()
					for p in tri:
						st.add_vertex(p)
		st.generate_normals()
		st.commit(mesh)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	return m


## A short piece of fixed sailcloth. A double-wound folded mesh keeps it
## readable from either side without creating cloth bodies or extra nodes.
func cloth_panel(a: Vector3, b: Vector3, drop: float, accent: Color) -> void:
	_palette()
	var cloth := _red if accent.r>accent.g else _cream
	var cross := (b-a).normalized().cross(Vector3.UP)
	for i in 6:
		var t0 := float(i)/6.0
		var t1 := float(i+1)/6.0
		var u := a.lerp(b,t0)
		var v := a.lerp(b,t1)
		var d := u+Vector3.DOWN*drop*(0.92+0.08*sin(t0*PI))+cross*(0.045*sin(t0*TAU*2))
		var c := v+Vector3.DOWN*drop*(0.92+0.08*sin(t1*PI))+cross*(0.045*sin(t1*TAU*2))
		_skin([u,v,c,d],cloth)
		_skin([d,c,v,u],cloth)


## A low-poly working roof extruded along one axis. Panels, soffit boards,
## rake ends and seam battens share the structure's existing material batches.
## The ridge line is intentionally caller-shaped: steep alpine, raised sawtooth
## or broad industrial asymmetric. All roof pieces are visual, never new collision.
func working_roof(at: Vector3, profile: Array[Vector2], half_depth: float,
		top: Material, edge: Material, seam_count := 0, seal_ends := true) -> void:
	for i in profile.size()-1:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i+1]
		var aa := at+Vector3(a.x,a.y,-half_depth)
		var ab := at+Vector3(a.x,a.y,half_depth)
		var ba := at+Vector3(b.x,b.y,-half_depth)
		var bb := at+Vector3(b.x,b.y,half_depth)
		_skin([aa,ba,bb,ab],top)
		var drop := Vector3.DOWN*0.105
		_skin([ab+drop,bb+drop,ba+drop,aa+drop],edge)
		_skin([aa,aa+drop,ba+drop,ba],edge)
		_skin([bb,bb+drop,ab+drop,ab],edge)
		for j in range(1,seam_count+1):
			var f := float(j)/float(seam_count+1)
			strut(aa.lerp(ab,f)+Vector3.UP*0.032,ba.lerp(bb,f)+Vector3.UP*0.032,
				Vector2(0.055,0.068),edge)
		if seal_ends and absf(a.y)+absf(b.y)>0.001:
			var la := Vector3(aa.x,at.y-0.06,aa.z+0.22)
			var lb := Vector3(ba.x,at.y-0.06,ba.z+0.22)
			_skin([la,lb,ba+Vector3.BACK*0.22,aa+Vector3.BACK*0.22],edge)
			la.z=ab.z-0.22
			lb.z=bb.z-0.22
			_skin([ab+Vector3.FORWARD*0.22,bb+Vector3.FORWARD*0.22,lb,la],edge)
	for v in [profile.front(),profile.back()]:
		strut(at+Vector3(v.x,v.y,-half_depth),at+Vector3(v.x,v.y,half_depth),
			Vector2(0.14,0.17),edge)


func _skin(corners: Array[Vector3], mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in [0,1,2,0,2,3]:
		var v := corners[k]
		st.set_uv(Vector2(v.x,v.z)*0.34)
		st.add_vertex(v)
	st.generate_normals()
	_batch(st.commit(), mat, Transform3D.IDENTITY)


func _process(dt: float) -> void:
	if not _cloth:
		set_process(false)
		return
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_squared_to(global_position) > 95.0 * 95.0:
		return
	var world_wind: Vector3 = Wind.at(global_position)
	_wind = _wind.lerp(global_basis.inverse() * world_wind, 1.0 - exp(-dt * 2.0))
	var t := Time.get_ticks_msec()*0.001+_time_offset
	var direction := atan2(_wind.x,_wind.z)
	_cloth.rotation = Vector3(0.17 - clampf(_wind.length()*0.033,0.0,0.23) + sin(t*2.3)*0.06,direction + cos(t*2.1)*0.05, sin(t*3.8)*0.10)
	_bell.rotation.x = sin(t*3.7 + 0.57)*minf(0.26,_wind.length()*0.035)
	_bell.rotation.z = sin(t*2.9)*minf(0.19,_wind.length()*0.025)
