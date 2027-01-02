extends RefCounted
## Two actor-specific, contact-free props. Render only while the move
## owns the pose. All points are relative to the actual mounted skeleton.
const DETAIL := preload("res://scripts/visual/how_fine.gd")
const DROPS := 7
const ROWS := 6
var cape: MeshInstance3D
var cloth: ImmediateMesh
var canvas: StandardMaterial3D
var _uv := PackedVector2Array()
var paint: StandardMaterial3D
var drops: MultiMeshInstance3D
var beads: Array[Transform3D] = []
var _source := Vector3.INF
var _head := -1
var _paw := -1
var _left := -1
var _right := -1
var _previous := 0.
var _cols := 16
var grid := PackedVector3Array()


func _init(sk: Skeleton3D, key: String) -> void:
	paint = StandardMaterial3D.new()
	if key == "gomez":
		_head = sk.find_bone(&"head")
		_left = sk.find_bone(&"paw_digits.L")
		_right = sk.find_bone(&"paw_digits.R")
		_cols = 12 if DETAIL.lite else 20
		grid.resize((_cols+1)*(ROWS+1))
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = .78
		# Reuse a clean patch of the original coat atlas. Mirror within
		# that island to keep the nap continuous and avoid an extra texture.
		var cast := sk.get_node_or_null("CastMaterials")
		if cast and cast.body:
			var suit: Material = cast.body.get_active_material(0)
			if suit is BaseMaterial3D and suit.albedo_texture:
				canvas = paint.duplicate() as StandardMaterial3D
				canvas.albedo_texture = suit.albedo_texture
				canvas.albedo_color = Color(1.30,1.29,1.24)
				for r in ROWS+1:
					for k in _cols+1:
						_uv.append(Vector2(.211+.082*pingpong(k*4./_cols,1.),.753+.102*pingpong(r*.40,1.)))
		cloth = ImmediateMesh.new()
		cape = MeshInstance3D.new()
		cape.name = "GomezCoatMantle"
		cape.mesh = cloth
		cape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cape.visibility_range_end = DETAIL.swap(32.,16.)
		cape.hide()
		sk.add_child(cape)
	elif key == "cat_frantic":
		_paw = sk.find_bone(&"paw_digits.L")
		paint.albedo_color = Color("ffab21")
		paint.roughness = .19
		paint.emission_enabled = true
		paint.emission = Color("a75306")
		paint.emission_energy_multiplier = .38
		var bead := SphereMesh.new()
		bead.radius = 1.
		bead.height = 2.
		bead.radial_segments = 8
		bead.rings = 4
		bead.material = paint
		drops = MultiMeshInstance3D.new()
		drops.name = "WhiskersHoneyFlick"
		drops.multimesh = MultiMesh.new()
		drops.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		drops.multimesh.mesh = bead
		drops.multimesh.instance_count = DROPS
		beads.resize(DROPS)
		drops.visibility_range_end = DETAIL.swap(24.,13.)
		drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.hide()
		sk.add_child(drops)


func clear() -> void:
	if cape and cape.visible:
		cape.hide()
		cloth.clear_surfaces()
	if drops and drops.visible:drops.hide()
	_source = Vector3.INF
	_previous = 0.


func pose(sk: Skeleton3D, clip: String, t: float) -> void:
	if cape and _head >= 0:
		_mantle(sk, clip, t)
	elif drops and _paw >= 0:
		_honey(sk, t)


func _honey(sk: Skeleton3D, t: float) -> void:
	if t <= .425 or t >= .985:
		clear()
		return
	if not _source.is_finite() or t < _previous:
		_source = sk.get_bone_global_pose(_paw).origin
	_previous = t
	var u := inverse_lerp(.425,.985,t)
	for j in DROPS:
		var spread := float(j-3)/3.
		var along := float((j*3)%7)/6.
		var v := Vector3(.48*spread,.34+along*.44,.28+.20*cos(2.3*j))
		var point := _source+v*u-Vector3.UP*.68*u*u
		var radius := (.016+.016*along)*smoothstep(0.,.13,u)*(1.-smoothstep(.59,1.,u))
		var axes := Basis(Vector3.UP, float(j)) * Basis(Vector3.RIGHT, 1.4*u)
		var size := maxf(.0001,radius)
		beads[j] = Transform3D(axes*Basis.from_scale(Vector3(1.,1.54,1.)*size),point)
		drops.multimesh.set_instance_transform(j,beads[j])
	drops.show()


# An ink-blue, brass-edged fold of the trench coat. The free corner
# wraps across the muzzle under the hat brim, then swings out behind
# the shoulder. The hem trails the collar and opens into three folds.
func _mantle(sk: Skeleton3D, clip: String, t: float) -> void:
	if t <= .015 or t >= .987:
		clear()
		return
	var side := -1. if clip.ends_with("_r") else 1.
	var anchor := sk.get_bone_global_pose(_head).origin
	if clip.begins_with("moves/switchback"):
		anchor.y -= .064
	var spread := smoothstep(.015,.17,t)*(1.-smoothstep(.81,.987,t))
	for r in ROWS+1:
		var v := .967*float(r)/(ROWS-1) if r < ROWS else 1.
		var time := t-.086*v
		var draw := smoothstep(.018,.203,time)*(1.-smoothstep(.205,.395,time))
		var lift := smoothstep(.20,.47,time)*(1.-smoothstep(.50,.89,time))
		for k in _cols+1:
			var u := float(k)/_cols
			var corner := smoothstep(.37,.91,u)*draw
			var f := u*TAU*3.
			var angle := lerpf(2.34,4.30+.39*lift+2.68*draw,u)+.085*v*sin(f-6.*t)
			var width := .157+.06*v+v*lift*(.24+.17*u)+.039*v*cos(f)
			var depth := .149+.14*v+.18*lift*v+.164*corner+.033*v*cos(f)
			var drop := (.41-.072*cos(f)-.13*lift*u)*v
			var offset := Vector3(side*sin(angle)*width,-.075+.057*corner-drop,cos(angle)*depth)
			offset.y += v*(.069*sin(4.*PI*u-9.*time)+.085*lift)
			grid[r*(_cols+1)+k] = anchor+Vector3(0.,-.115,-.044).lerp(offset,spread)
	_draw_mantle(false)


# Cuffs pull the top edge taut. The dog-eared hem lags behind a turn
# and flaps independently on each side. The same mesh serves his check.
func glide(sk: Skeleton3D, age: float, spread: float, bank: float) -> void:
	if spread<=0. or _left<0 or _right<0:
		clear()
		return
	var collar := sk.get_bone_global_pose(_head).origin+Vector3(0.,-.051,-.154)
	var left := sk.get_bone_global_pose(_left).origin
	var right := sk.get_bone_global_pose(_right).origin
	for r in ROWS+1:
		var v := .957*float(r)/(ROWS-1) if r<ROWS else 1.
		for k in _cols+1:
			var u := 2.*k/_cols-1.
			var edge := absf(u)
			var grip := left if u<0. else right
			var seam := collar.lerp(grip,edge)
			var wave := sin(14.*age-5.*v+u*3.)
			var pleat := cos(3.*PI*u+.18*wave)
			var torn := .135 if k in [2,_cols-4] else (.037 if k%3==0 else 0.)
			var train := .89-.36*edge+.07*pleat-torn*v*v
			var point := seam
			point.x += (.35*u-.19*bank*v)*v
			point.y += v*(-.22+.062*pleat+.054*wave)+.102*sin(PI*v)
			point.z -= train*v
			# Draw out from the collar before the far corners catch air.
			grid[r*(_cols+1)+k] = collar.lerp(point,spread*(1.-.48*v*(1.-spread)))
	_draw_mantle(true)


func _draw_mantle(wide: bool) -> void:
	cloth.clear_surfaces()
	var woven := wide and canvas!=null
	cloth.surface_begin(Mesh.PRIMITIVE_TRIANGLES,canvas if woven else paint)
	for r in ROWS:
		for k in _cols:
			var i := r*(_cols+1)+k
			var a := grid[i]
			var b := grid[i+1]
			var c := grid[i+_cols+1]
			var d := grid[i+_cols+2]
			var ink := Color("192039").lerp(Color("385877"),.5+.5*cos(TAU*3.*k/_cols))
			var lining := Color("f1bd69") if r==ROWS-1 else ink
			if r==ROWS-1:ink = Color("ad6a36")
			if wide:
				# Worn canvas, mismatched repairs and an exposed ink lining.
				var shade := .5+.5*cos(6.*PI*k/_cols)
				ink = Color("624033").lerp(Color("aa8054"),shade)
				if woven:ink = Color("b9b2ab").lerp(Color("fff6e4"),shade)
				if k==2 and r in [2,3]:ink=Color("7ec6ff") if woven else Color("476675")
				if k in [_cols-5,_cols-4] and r==2:ink=Color("ff9667") if woven else Color("b85d37")
				lining = ink if r<ROWS-1 else Color("e5ac5d")
				if r==ROWS-1:ink=Color("526091") if woven else Color("20334b")
			cloth.surface_set_normal((c-a).cross(b-a).normalized())
			cloth.surface_set_color(ink)
			if woven:cloth.surface_set_uv(_uv[i])
			cloth.surface_add_vertex(a)
			if woven:cloth.surface_set_uv(_uv[i+1])
			cloth.surface_add_vertex(b)
			cloth.surface_set_color(lining)
			if woven:cloth.surface_set_uv(_uv[i+_cols+1])
			cloth.surface_add_vertex(c)
			if woven:cloth.surface_set_uv(_uv[i+_cols+1])
			cloth.surface_add_vertex(c)
			cloth.surface_set_color(ink)
			if woven:cloth.surface_set_uv(_uv[i+1])
			cloth.surface_add_vertex(b)
			cloth.surface_set_color(lining)
			if woven:cloth.surface_set_uv(_uv[i+_cols+2])
			cloth.surface_add_vertex(d)
	cloth.surface_end()
	cape.show()
