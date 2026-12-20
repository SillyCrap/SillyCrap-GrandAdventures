extends Node3D
## Small fictional mountain checkpoint prop; no collision or save/trigger behavior.
## Reuses one seven-surface mesh for all fires. Local footprint is under 1 m.
const SIDES := 28
const BRONZE := 0
const GOLD := 1
const JADE := 2
const DARK := 3
const HONEY := 4
const LEAF := 5
const FROST := 6
const VAPOR := preload("res://shaders/spatial_vapor.gdshader")
static var _shell: ArrayMesh
static var _coal_mesh: Mesh
static var _ember_material: StandardMaterial3D
static var _cool_material: StandardMaterial3D
static var _plume_mat: ShaderMaterial
static var _plume_mesh: BoxMesh
var _ember: MeshInstance3D
var _vapor: MeshInstance3D
var _ignited := false
var _parts: Array[SurfaceTool] = []

func _ready() -> void:
	name = "HoneyTeaBrazier"
	if _shell == null:
		_make_mesh()
	var shell := MeshInstance3D.new()
	shell.mesh = _shell
	add_child(shell)
	_ember = MeshInstance3D.new()
	_ember.mesh = _coal_mesh
	_ember.position = Vector3(-.07, .553, .022)
	_ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ember)
	_vapor = MeshInstance3D.new()
	_vapor.mesh = _plume_mesh
	_vapor.material_override = _plume_mat
	_vapor.position = Vector3(-.11, 1.230, .018)
	_vapor.scale = Vector3(.76, 1.36, .76)
	_vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vapor.visibility_range_end = 28.0
	add_child(_vapor)
	set_ignited(_ignited)

func set_ignited(on: bool) -> void:
	_ignited = on
	if _ember:
		_ember.material_override = _ember_material if on else _cool_material
	if _vapor:
		_vapor.visible = on

func _metal(hex: String, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.metallic = metal
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _make_mesh() -> void:
	_parts.clear()
	for _i in 7:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts.append(st)
	# Triple footed bronze censer bowl with a raised jade collar and lid.
	_lathe(Vector3.ZERO, [[.001,.13],[.028,.18],[.049,.17],[.082,.15],[.105,.20],[.126,.25],
		[.166,.315],[.246,.358],[.326,.365],[.385,.338],[.430,.285],[.461,.239],
		[.482,.233],[.499,.259]], BRONZE, SIDES)
	_lathe(Vector3.ZERO, [[.168,.315],[.183,.333],[.201,.344],[.225,.354],[.235,.354]],JADE,SIDES)
	_lathe(Vector3.ZERO, [[.322,.364],[.334,.371],[.349,.364],[.357,.360]],GOLD,SIDES)
	_lathe(Vector3.ZERO, [[.438,.272],[.447,.274],[.462,.248],[.472,.248]],GOLD,SIDES)
	_lathe(Vector3.ZERO, [[.491,.265],[.510,.274],[.526,.273],[.546,.224],[.550,.174]],BRONZE,SIDES)
	_lathe(Vector3.ZERO, [[.521,.249],[.530,.261],[.538,.253]],GOLD,SIDES)
	_lathe(Vector3.ZERO, [[.535,.177],[.552,.189],[.557,.171],[.540,.157],[.538,.001]],DARK,SIDES)
	# Raised lotus-petal accents on the frost-blue collar and three spread paws.
	for i in 12:
		var angle := TAU*float(i)/12.0
		var radial := Vector3(cos(angle),0,sin(angle))
		var tangent := Vector3(-sin(angle),0,cos(angle))
		var p := radial*.366+Vector3.UP*.278
		_tube(PackedVector3Array([p-tangent*.040,p-tangent*.032+Vector3.UP*.022,
				p+Vector3.UP*.041,p+tangent*.032+Vector3.UP*.022,p+tangent*.040]),.004,GOLD,5)
		_ellipsoid(p-tangent*.000+Vector3.DOWN*.011, Vector3(.012,.010,.012), GOLD,8,4)
	for i in 3:
		var a := TAU*(float(i)+.08)/3.0
		var r := Vector3(cos(a),0,sin(a))
		_tube(PackedVector3Array([r*.226+Vector3.UP*.162,r*.226+Vector3.UP*.109,
			r*.263+Vector3.UP*.061,r*.300+Vector3.UP*.049]),.035,BRONZE,9)
		_ellipsoid(r*.314+Vector3.UP*.034, Vector3(.064,.030,.056),BRONZE,10,6)
		_ellipsoid(r*.342+Vector3.UP*.032, Vector3(.024,.016,.026),GOLD,7,4)
	# Flowing tool-like offshoot, entirely contained inside the station's log-ring footprint.
	var curve := _bezier(Vector3(.24,.263,.015),Vector3(.59,.257,.12),
		Vector3(.490,.50,.125),Vector3(.408,.602,.150),12)
	var top := _bezier(curve[-1],Vector3(.351,.693,.185),
		Vector3(.430,.756,.248),Vector3(.451,.822,.284),10)
	for i in range(1,top.size()): curve.append(top[i])
	_tube(curve,.024,BRONZE,10)
	_tube(_bezier(Vector3(.272,.266,.036),Vector3(.34,.266,.054),
		Vector3(.39,.277,.073),Vector3(.428,.305,.077),8),.041,JADE,12)
	_tube(_bezier(Vector3(.404,.696,.201),Vector3(.417,.736,.23),
		Vector3(.440,.779,.261),Vector3(.451,.822,.284),7),.033,JADE,12)
	_tube(PackedVector3Array([Vector3(.446,.807,.276),Vector3(.451,.822,.284)]),.041,GOLD,12)
	_tube(PackedVector3Array([Vector3(.449,.818,.282),Vector3(.452,.826,.286)]),.024,DARK,12)
	# Matching loop handle (not another stem).
	var h := _bezier(Vector3(-.310,.385,.050),Vector3(-.495,.433,.058),
		Vector3(-.491,.232,.058),Vector3(-.326,.242,.046),13)
	_tube(h,.019,GOLD,9)
	_ellipsoid(Vector3(-.417,.344,.059),Vector3(.026,.050,.029),JADE,10,6)
	# Honeycomb cells: hollow gold rims, dark lower edges and small amber pools.
	var comb_pitch := .065
	for row in 3:
		var count := 3 if row<2 else 2
		for k in count:
			var h_center := Vector3(-.132+float(k)*comb_pitch+float(row%2)*comb_pitch*.5,
				.574+float(row)*.039, .147-float(row)*.048)
			_hex_cell(h_center,.033)
	# A little jade-green fictional sprig held by two copper pins behind the cells.
	var vine := _bezier(Vector3(-.116,.565,-.10),Vector3(-.137,.639,-.126),
		Vector3(-.164,.653,-.149),Vector3(-.200,.693,-.160),9)
	_tube(vine,.008,LEAF,7)
	for i in 5:
		var b: Vector3 = vine[2+i]
		var side: float = -1.0 if i%2==0 else 1.0
		_leaf(b,b+Vector3(side*.053,.027,-.025),.023)
		_ellipsoid(b+Vector3(side*.031,.022,-.011),Vector3(.010,.013,.011),HONEY,8,4)
	_ellipsoid(vine[-1],Vector3(.018,.021,.016),HONEY,10,4)
	# Snow tucked into the coldest outside edge, not on the warm bowl.
	for i in 4:
		_ellipsoid(Vector3(-.24+.053*i,.040,-.137-.034*i),Vector3(.035,.011,.020),FROST,8,4)
	var materials := [
		_metal("#986440",.52,.34), _metal("#dda858",.62,.30),
		_metal("#377a68",.12,.29), _metal("#302723",.10,.61),
		_metal("#ffb138",.22,.30), _metal("#576b35",.05,.63), _metal("#e2ebec",0.0,.81),
	]
	_shell = ArrayMesh.new()
	for i in _parts.size():
		_parts[i].set_material(materials[i])
		_parts[i].commit(_shell)
	_parts.clear()
	var charcoal := SphereMesh.new()
	charcoal.radius = .100
	charcoal.height = .045
	charcoal.radial_segments = 12
	charcoal.rings = 5
	_coal_mesh = charcoal
	_cool_material = _metal("#372c21",.1,.82)
	_ember_material = _metal("#e49a36",.16,.60)
	_ember_material.emission_enabled = true
	_ember_material.emission = Color("#fa8c2e")
	_ember_material.emission_energy_multiplier = .66
	_plume_mat = ShaderMaterial.new()
	_plume_mat.shader = VAPOR
	_plume_mat.set_shader_parameter("column", true)
	_plume_mat.set_shader_parameter("shade", Color("#a77349"))
	_plume_mat.set_shader_parameter("light_tint", Color("#f6d4a3"))
	_plume_mat.set_shader_parameter("density", 6.5)
	_plume_mat.set_shader_parameter("rise", .78)
	_plume_mat.set_shader_parameter("view_end", 28.0)
	_plume_mesh = BoxMesh.new()
	_plume_mesh.size = Vector3.ONE

func _v(st: SurfaceTool, p: Vector3, normal: Vector3) -> void:
	st.set_normal(normal.normalized())
	st.add_vertex(p)

func _lathe(origin: Vector3, rows: Array, mat: int, detail: int) -> void:
	var st := _parts[mat]
	for j in range(rows.size()-1):
		var a: Array = rows[j]
		var b: Array = rows[j+1]
		for i in detail:
			var v := float(i)*TAU/detail
			var w := float(i+1)*TAU/detail
			var n0 := Vector3(cos(v),0,sin(v))
			var n1 := Vector3(cos(w),0,sin(w))
			var n_y := -float(b[1]-a[1]) / maxf(.005,float(b[0]-a[0]))
			var p := origin+n0*float(a[1])+Vector3.UP*float(a[0])
			var q := origin+n1*float(a[1])+Vector3.UP*float(a[0])
			var r := origin+n1*float(b[1])+Vector3.UP*float(b[0])
			var z := origin+n0*float(b[1])+Vector3.UP*float(b[0])
			_v(st,p,n0+Vector3.UP*n_y);_v(st,q,n1+Vector3.UP*n_y);_v(st,r,n1+Vector3.UP*n_y)
			_v(st,p,n0+Vector3.UP*n_y);_v(st,r,n1+Vector3.UP*n_y);_v(st,z,n0+Vector3.UP*n_y)

func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, pieces: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(pieces+1):
		var t := float(i)/pieces
		var r := 1.0-t
		out.append(a*r*r*r+b*3.0*r*r*t+c*3.0*r*t*t+d*t*t*t)
	return out

func _tube(points: PackedVector3Array, thickness: float, mat: int, detail: int) -> void:
	var st := _parts[mat]
	var prev := Vector3.ZERO
	var us: Array[Vector3] = []
	var vs: Array[Vector3] = []
	for j in points.size():
		var t := (points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		var u := prev.slide(t).normalized()
		if u.length_squared()<.01:
			u = (Vector3.BACK if absf(t.z)<.89 else Vector3.RIGHT).slide(t).normalized()
		prev = u
		us.append(u)
		vs.append(u.cross(t).normalized())
	for j in range(points.size()-1):
		for i in detail:
			var a := float(i)*TAU/detail
			var b := float(i+1)*TAU/detail
			var n0 := us[j]*cos(a)+vs[j]*sin(a)
			var n1 := us[j]*cos(b)+vs[j]*sin(b)
			var n2 := us[j+1]*cos(b)+vs[j+1]*sin(b)
			var n3 := us[j+1]*cos(a)+vs[j+1]*sin(a)
			var p := points[j]+n0*thickness
			var q := points[j]+n1*thickness
			var r := points[j+1]+n2*thickness
			var s := points[j+1]+n3*thickness
			_v(st,p,n0);_v(st,q,n1);_v(st,r,n2)
			_v(st,p,n0);_v(st,r,n2);_v(st,s,n3)

func _ellipsoid(origin: Vector3, radii: Vector3, mat: int, sides: int, stacks: int) -> void:
	var st := _parts[mat]
	for j in stacks:
		var a := lerpf(-PI*.5,PI*.5,float(j)/stacks)
		var b := lerpf(-PI*.5,PI*.5,float(j+1)/stacks)
		for i in sides:
			var t := float(i)*TAU/sides
			var z := float(i+1)*TAU/sides
			var p := Vector3(cos(t)*cos(a),sin(a),sin(t)*cos(a))
			var q := Vector3(cos(z)*cos(a),sin(a),sin(z)*cos(a))
			var r := Vector3(cos(z)*cos(b),sin(b),sin(z)*cos(b))
			var s := Vector3(cos(t)*cos(b),sin(b),sin(t)*cos(b))
			_v(st,origin+p*radii,p/radii);_v(st,origin+q*radii,q/radii);_v(st,origin+r*radii,r/radii)
			_v(st,origin+p*radii,p/radii);_v(st,origin+r*radii,r/radii);_v(st,origin+s*radii,s/radii)

func _hex_cell(c: Vector3, radius: float) -> void:
	var rings := PackedVector3Array()
	var y := Vector3(0,.76,-.65)
	for i in 7:
		var t := PI/6.0+TAU*float(i)/6.0
		rings.append(c+Vector3.RIGHT*(cos(t)*radius)+y*(sin(t)*radius))
	_tube(rings,.0055,GOLD,6)
	var st := _parts[HONEY]
	var n := Vector3(0,.65,.76)
	var recessed := c - n*.014
	for j in 6:
		var a := recessed.lerp(rings[j]-n*.010,.86)
		var b := recessed.lerp(rings[j+1]-n*.010,.86)
		_v(st,recessed,n);_v(st,b,n);_v(st,a,n)
		_v(st,a,n);_v(st,b,n);_v(st,rings[j+1]-n*.003,n)
		_v(st,a,n);_v(st,rings[j+1]-n*.003,n);_v(st,rings[j]-n*.003,n)

func _leaf(start: Vector3, tip: Vector3, width: float) -> void:
	var p := start.lerp(tip,.54)
	var r := Vector3.UP.cross(tip-start).normalized()*width
	var n := Vector3(.08,.82,.57)
	var vein := p+Vector3.UP*.009
	var st := _parts[LEAF]
	_v(st,start,n);_v(st,p-r,n);_v(st,vein,n)
	_v(st,vein,n);_v(st,p-r,n);_v(st,tip,n)
	_v(st,start,n);_v(st,vein,n);_v(st,p+r,n)
	_v(st,vein,n);_v(st,tip,n);_v(st,p+r,n)
