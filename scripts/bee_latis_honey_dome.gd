extends Node3D
## Honey Dome Square takes over the east chime balcony's decorative roof.
## Its original deck, railings, bridge, and chime remain the only physics.
const LATTICE := preload("res://shaders/bee_latis_dome_lattice.gdshader")
const CLOUDS := preload("res://shaders/bee_latis_honey_cloud.gdshader")
const RIB_BRONZE := Color("#8d4e27")
const BRASS := Color("#d1a052")
const HONEY := Color("#ffca67")
const SLATE := Color("#254a4b")
const CREAM := Color("#caa376")
const RED := Color("#863b29")
const SPRING := 3.62
const RADIUS := 3.62
const RISE := 3.04
const SECTORS := 8

var _frame: SurfaceTool
var _inlay: SurfaceTool
var _camera_materials: Array[ShaderMaterial] = []

func install(at: Vector3) -> void:
	name = "HoneyDomeSquare"
	position = at
	_frame = _surface()
	_inlay = _surface()
	_roof()
	_mosaic()
	_finish(_frame,"Riveted brass lattice",false)
	_finish(_inlay,"Honeycomb stone carpet",true)
	_clouds()
	for p: Vector3 in [Vector3(-1.83,3.4,0.90),Vector3(1.83,3.4,-.90)]:
		var glow := OmniLight3D.new()
		glow.name = "Local honey skylight"
		glow.position = p
		glow.light_color = Color("#ffc17b")
		glow.light_energy = 0.91
		glow.omni_range = 6.24
		glow.omni_attenuation = 1.39
		add_child(glow)
	
func _ready() -> void:
	var city := get_parent() as Node3D
	var forward := -city.global_basis.z.normalized()
	for mat in _camera_materials:
		mat.set_shader_parameter(&"city_origin",city.global_position)
		mat.set_shader_parameter(&"city_forward",forward)


func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st

func _finish(st: SurfaceTool, label: String, floor: bool) -> void:
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.name = label
	mesh.mesh = st.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = LATTICE
	mat.set_shader_parameter(&"stone_floor",floor)
	_camera_materials.append(mat)
	mesh.material_override = mat
	add_child(mesh)

func _point(a: float, elev: float) -> Vector3:
	return Vector3(cos(a)*RADIUS*cos(elev),SPRING+sin(elev)*RISE,sin(a)*RADIUS*cos(elev))

func _roof() -> void:
	for i in SECTORS:
		var a := .5*PI/SECTORS+TAU*i/SECTORS
		var foot := _point(a,0.0)
		var floor := Vector3(foot.x,.06,foot.z)
		_beam(_frame,floor,floor+Vector3.UP*.34,.37,RED)
		_beam(_frame,floor+Vector3.UP*.34,foot,.18,RIB_BRONZE)
		for y in [.42,1.14,2.43,3.18]:
			_beam(_frame,floor+Vector3.UP*y,floor+Vector3.UP*(y+.075),.255,BRASS)
		for j in 14:
			var p := _point(a,float(j)/14.*1.49)
			var q := _point(a,float(j+1)/14.*1.49)
			_beam(_frame,p,q,.125,RIB_BRONZE)
			_beam(_frame,p+Vector3.UP*.063,q+Vector3.UP*.063,.046,BRASS)
		for ring in [0.,.34,.68,1.06,1.37]:
			for j in 4:
				var p := _point(a+TAU*(j/4.)/SECTORS,ring)
				var q := _point(a+TAU*((j+1)/4.)/SECTORS,ring)
				_beam(_frame,p,q,.105 if ring>0.0 else .225,RIB_BRONZE)
				_beam(_frame,p+Vector3.UP*.068,q+Vector3.UP*.068,.049,BRASS)
		# Warm hexagon panels along the lower edge give the lattice a
		# wax-like pattern without glazing the views out of the square.
		for n in 3:
			var az := a+(n/3.+.15)*TAU/SECTORS
			var p := _point(az,0.0)-Vector3.UP*.03
			var vertical := Vector3.UP
			var across := Vector3(-sin(az),0.,cos(az))
			var center := p-Vector3.UP*.38
			for k in 6:
				var p1 := center + .30*(across*cos(TAU*k/6.)+vertical*sin(TAU*k/6.))
				var p2 := center + .30*(across*cos(TAU*(k+1)/6.)+vertical*sin(TAU*(k+1)/6.))
				_beam(_frame,p1,p2,.045,HONEY)
	for j in 12:
		_beam(_frame,_point(TAU*j/12.,1.49),_point(TAU*(j+1)/12.,1.49),.12,BRASS)
	_beam(_frame,Vector3.UP*(SPRING+RISE-.06),Vector3.UP*(SPRING+RISE+.72),.23,BRASS)

func _clouds() -> void:
	# One boxed depth-tested volume, not a swarm of transparent spheres.
	# Its entire proxy sits over 3.8 m above the existing walkable deck.
	var clouds := MeshInstance3D.new()
	clouds.name = "Amber and cream cloud puffs"
	clouds.mesh = BoxMesh.new()
	clouds.scale = Vector3(9.4,2.85,8.8)
	clouds.position = Vector3(0.0,5.37,0.0)
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = CLOUDS
	mat.render_priority = 3
	_camera_materials.append(mat)
	clouds.material_override = mat
	add_child(clouds)


func _mosaic() -> void:
	var pitch := .61
	for row in range(-5,6):
		for col in range(-5,6):
			var mid := Vector3((col+fposmod(row,2.)*.5)*pitch*1.73,.016,row*pitch*1.5)
			if Vector2(mid.x,mid.z).length()>3.22:
				continue
			var hue := CREAM.lerp(Color("#e4c794"),.68*absf(sin(row*7.9+col*4.22)))
			if absf(row)==4 or absf(col)==3:
				hue = SLATE.lightened(.14+.1*absf(cos(row+col)))
			elif absf(row) + absf(col) < 3:
				hue = BRASS.lightened(.18)
			for i in 6:
				var a := TAU*(i+.5)/6.
				var b := TAU*(i+1.5)/6.
				var p := mid+Vector3(cos(a),0,sin(a))*pitch*.954
				var q := mid+Vector3(cos(b),0,sin(b))*pitch*.954
				_tri(_inlay,mid,p,q,hue)
				var v := mid.lerp(p,.87)
				var w := mid.lerp(q,.87)
				_quad(_inlay,p,q,w,v,hue.darkened(.13))
	for i in 60:
		var a := TAU*i/60.
		var b := TAU*(i+1)/60.
		var p := Vector3(cos(a),0,sin(a))
		var q := Vector3(cos(b),0,sin(b))
		var up := Vector3.UP*.024
		_quad(_inlay,p*3.35+up,q*3.35+up,q*3.43+up,p*3.43+up,BRASS)

func _beam(st: SurfaceTool,a: Vector3,b: Vector3,w: float,c: Color) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Vector3.RIGHT if absf(axis.y)>.95 else Vector3.UP).normalized()*w*.5
	var up := axis.cross(side).normalized()*w*.5
	var corners := [side+up,-side+up,-side-up,side-up]
	for i in 4:
		var p: Vector3 = corners[i]
		var q: Vector3 = corners[(i+1)%4]
		_quad(st,a+p,b+p,b+q,a+q,c.darkened(.1*float(i%2)))

func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	_tri(st,a,b,c,tint)
	_tri(st,a,c,d,tint)

func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	for p in [a,b,c]:
		st.set_color(tint)
		st.add_vertex(p)
