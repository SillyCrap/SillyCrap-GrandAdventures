extends RefCounted
## Octagonal drum, flared tiled skirts, gilded hip rolls and lamp-lit bays.
## Roof skins stay separately addressable for Jade's graded glazes and the bog.
const Paint := preload("res://scripts/visual/painted_mesh.gd")
const RED := Color("#ab3022")
const OX := Color("#681f1b")
const FIR := Color("#382029")
const BRASS := Color("#e7a249")
const JADE := Color("#246062")
const SNOW := Color("#deebf4")
const SPILL := preload("res://scripts/visual/dusk_spill.gd")
const GALLERY := preload("res://shaders/closed_room_interior.gdshader")
const WEATHER_GLASS := preload("res://shaders/closed_room_glass.gdshader")
const SIDES := 8
const HALF := PI / SIDES
const STEPS := 6
static var _light: StandardMaterial3D
static var _cache := {}
static var _room_material: ShaderMaterial
static var _glass_material: ShaderMaterial

var wood := Paint.new()
var light := Paint.new()
var room := Paint.new()
var glass := SurfaceTool.new()


func build(host: Node3D, base: float, tiers: int) -> void:
	# Cache mesh resources only. A district can resize and re-tile its copy.
	var key := Vector2(base,tiers)
	if not _cache.has(key):
		_cache[key] = _build_meshes(base,tiers)
	var meshes: Array = _cache[key]
	for tier in tiers:
		var eave := Node3D.new()
		eave.name = "SweptEave%d" % tier
		var skin := MeshInstance3D.new()
		skin.mesh = meshes[tier]
		skin.material_override = Mats.roof("green" if tier == tiers-1 else "grey")
		eave.add_child(skin)
		host.add_child(eave)
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.name = ["PaintedGalleries","LanternsAndScreens","SharedGalleryInteriors","RecessedGalleryGlass"][i]
		mi.mesh = meshes[tiers+i]
		if i != 0:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mi)

	# One short exterior pool per tower, not one light per pane.
	var glow:=SPILL.window(host,Vector3(0.,1.72,base*.5+.34))
	glow.light_color=Color("#ffb56c")
	glow.spot_range=2.65
	SPILL.tag(glow,.12,.93,3.15)


func _build_meshes(base: float, tiers: int) -> Array:
	var meshes := []
	var y := .6
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tiers:
		var r := base * .5 * (1.0 - t*.086)
		var h := 2.4 - .15*t
		var lip := r + .96 - .045*t
		var last := t == tiers-1
		_gallery(r, y, h, t)
		y += h
		var tiles := Paint.new()
		_roof(tiles,lip, .09 if last else r-base*.043-.07, y, last)
		meshes.append(tiles.finish())
		y += .5
	# The last roof neck meets a stack of diminishing bronze rings.
	_band(y+.70,.22,y+2.60,.028,BRASS)
	for i in 5:
		var top := y+.85+i*.29
		var width := .36-.05*i
		_band(top-.075,width*.55,top,width,OX)
		_band(top,width,top+.085,width*.5,BRASS)
	if _light == null:
		_light = StandardMaterial3D.new()
		_light.vertex_color_use_as_albedo = true
		_light.vertex_color_is_srgb = true
		_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	meshes.append(wood.finish())
	meshes.append(light.finish(_light))
	if _room_material==null:
		_room_material=ShaderMaterial.new()
		_room_material.shader=GALLERY
		_room_material.set_shader_parameter("timber",Mats.wood_texture())
	if _glass_material==null:
		_glass_material=ShaderMaterial.new()
		_glass_material.shader=WEATHER_GLASS
	meshes.append(room.finish(_room_material))
	var panes:=glass.commit()
	panes.surface_set_material(0,_glass_material)
	meshes.append(panes)
	return meshes


# Radius is measured to a flat. Each bay faces its own radial axis.
func _band(y0: float, r0: float, y1: float, r1: float, color: Color) -> void:
	for i in SIDES:
		var frame := Basis(Vector3.UP,i*TAU/SIDES)
		var left := frame.z-frame.x*tan(HALF)
		var right := frame.z+frame.x*tan(HALF)
		wood.quad(left*r0+Vector3.UP*y0, left*r1+Vector3.UP*y1,
			right*r1+Vector3.UP*y1, right*r0+Vector3.UP*y0, color)


func _gallery(r: float, y: float, h: float, tier: int) -> void:
	# The drum is closed to players, but its middle band is cut into
	# real openings instead of glowing cards laid over an opaque wall.
	var half_h:=h*.235
	var aperture_y:=y+h*.51
	_band(y-.11,r+.08,aperture_y-half_h,r+.08,OX)
	_band(aperture_y+half_h,r+.08,y+h,r+.08,OX)
	_gallery_room(r,y,h,tier)
	var ledge := r + (.44 if tier else .24)
	_band(y-.07,r+.07,y,ledge,FIR)
	_band(y,ledge,y+.13,ledge,RED)
	_band(y+.13,ledge,y+.18,r+.08,BRASS)
	_band(y+h-.31,r+.15,y+h-.14,r+.25,JADE)
	_band(y+h-.14,r+.25,y+h,r+.37,RED)
	var bay := r*tan(HALF)
	var w := bay*1.22
	for i in SIDES:
		var frame := Basis(Vector3.UP,i*TAU/SIDES)
		var center := frame.z*(r+.108)+Vector3.UP*(y+h*.51)
		var post := frame.z*r-frame.x*bay+Vector3.UP*(y+h*.5)
		wood.box(post+frame.z*.078, Vector3(.19,h,.24), RED, frame)
		wood.box(post+Vector3.UP*(h*.5-.30)+frame.z*.14,Vector3(.36,.14,.40),BRASS,frame)
		var sill := center-Vector3.UP*half_h
		var outer:= (r+.08)*tan(HALF)
		for side:float in [-1.,1.]:
			var pier:float=outer-w*.5
			wood.box(frame.z*(r+.038)+Vector3.UP*aperture_y+frame.x*side*(outer+w*.5)*.5,
				Vector3(pier+.007,2.*half_h,.083),OX,frame)
			wood.box(center+frame.x*(w*.5)*side,Vector3(.068,2.*half_h+.078,.11),FIR,frame)
		_add_glass(center-frame.z*.041,frame,w,h*.470)
		for k in [-1,0,1]:
			wood.box(center+frame.x*w*.25*k+frame.z*.022,Vector3(.047,h*.49,.045),FIR,frame)
		wood.box(center+frame.z*.035,Vector3(w,.052,.048),FIR,frame)
		wood.box(sill-Vector3.UP*.07,Vector3(w+.24,.095,.17),RED,frame)
		# An open red balcony between the lower tiers.
		if tier > 0:
			var end := (r+.36)*tan(HALF)
			var rail := frame.z*(r+.36)+Vector3.UP*(y+.36)
			wood.box(rail,Vector3(2*end+.04,.084,.09),RED,frame)
			for k in [-1,0]:
				wood.box(rail+frame.x*end*k-Vector3.UP*.135,Vector3(.073,.36,.074),OX,frame)


func _add_glass(center:Vector3,frame:Basis,w:float,h:float)->void:
	for uv:Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
		glass.set_color(Color(0.,0.,0.,1.))
		glass.set_normal(frame.z)
		glass.set_uv(uv)
		glass.add_vertex(center+frame*Vector3((uv.x-.5)*w,(uv.y-.5)*h,0.))


func _gallery_room(r:float,y:float,h:float,tier:int)->void:
	# One actual octagonal room per floor. Its scroll cabinet, ledger
	# table, lantern and central stair housing exist once, not per view.
	var shell:=r+.03
	var core:=r*.26
	var ceiling:=y+h-.09
	for i in SIDES:
		var a:=Basis(Vector3.UP,i*TAU/SIDES)
		var lhs:Vector3=a.z-a.x*tan(HALF)
		var rhs:Vector3=a.z+a.x*tan(HALF)
		room.tri(Vector3.UP*(y+.08),rhs*shell+Vector3.UP*(y+.08),lhs*shell+Vector3.UP*(y+.08),Color("#9b7358"))
		room.tri(Vector3.UP*ceiling,lhs*shell+Vector3.UP*ceiling,rhs*shell+Vector3.UP*ceiling,Color("#584639"))
		room.quad(lhs*core+Vector3.UP*y,lhs*core+Vector3.UP*ceiling,rhs*core+Vector3.UP*ceiling,
			rhs*core+Vector3.UP*y,Color("#83614a") if i%2 else Color("#987058"))
	var orient:=Basis(Vector3.UP,float(tier%4)*PI*.5+.30)
	var loc:=orient*Vector3(r*.37,y,-r*.49)
	var cabinet:=Color("#885544")
	var frame:=Color("#533729")
	room.box(loc+Vector3.UP*(h*.30),Vector3(r*.52,h*.43,r*.24),cabinet,orient)
	for k in [-1,0,1]:
		room.box(loc+Vector3.UP*(h*.30)+orient.z*(r*.125)+orient.x*k*r*.14,
			Vector3(r*.088,h*.27,.035),Color("#b48b59"),orient)
	room.box(loc+Vector3.UP*h*.54,Vector3(r*.59,.075,r*.29),frame,orient)
	var table:=orient*Vector3(-r*.50,y,r*.33)
	room.box(table+Vector3.UP*h*.31,Vector3(r*.48,.065,r*.34),Color("#ac7750"),orient)
	for a:float in [-1.,1.]:
		for b:float in [-1.,1.]:
			room.box(table+orient*Vector3(a*r*.19,h*.165,b*r*.12),Vector3(.065,h*.30,.067),frame,orient)
	# Scroll bundle and lamp stand give the same silhouette through two or more panes.
	room.box(table+Vector3.UP*(h*.31+.065),Vector3(r*.29,.068,r*.19),Color("#dac297"),orient)
	room.box(table+Vector3.UP*(h*.31+.17)+orient.x*r*.13,Vector3(.12,.24,.112),Color("#e5a552"),orient)


func _roof(tiles: Paint, outer: float, inner: float, y: float, crown: bool) -> void:
	for i in SIDES:
		var frame := Basis(Vector3.UP,i*TAU/SIDES)
		var prev := PackedVector3Array()
		var rise := 1.26 if crown else .58
		for k in 5:
			var t := k*.25
			var r := lerpf(outer,inner,t)
			var row := PackedVector3Array()
			for j in STEPS+1:
				var u := 2.0*j/STEPS-1.0
				var curl := pow(absf(u),4.0)*.35*(1.0-t)*(1.0-t)
				var p := frame*Vector3(r*u*tan(HALF),y+rise*t*t+curl,r)
				row.append(p)
				if j>0:
					if k>0:
						tiles.quad(prev[j-1],row[j-1],p,prev[j],Color.WHITE)
					else:
						var a := row[j-1]
						var drop := Vector3.DOWN*.135
						wood.quad(a+drop,a,p,p+drop,OX)
						var hub := Vector3.UP*(y+.04)
						wood.quad(a+drop,p+drop,p.lerp(hub,.66),a.lerp(hub,.66),FIR)
						wood.beam(a,p,.064,.067,BRASS)
			if k>0:
				wood.beam(prev[0],row[0],.11,.10,BRASS)
			else:
				var tip := row[0]
				wood.beam(tip,tip+frame*Vector3(-.077,.21,.18),.108,.103,BRASS)
				_lamp(tip-Vector3.UP*.10)
			prev = row


func _lamp(at: Vector3) -> void:
	wood.beam(at,at-Vector3.UP*.38,.033,.033,FIR)
	var center := at-Vector3.UP*.57
	for i in 8:
		var a := Basis(Vector3.UP,TAU*i/8).z
		var b := Basis(Vector3.UP,TAU*(i+1)/8).z
		var hi := center+Vector3.UP*.205
		var lo := center-Vector3.UP*.205
		var neck := center+Vector3.UP*.068
		var heel := center-Vector3.UP*.068
		light.quad(neck+a*.18,hi+a*.107,hi+b*.107,neck+b*.18,Color("#ff5725"))
		light.quad(heel+a*.18,neck+a*.18,neck+b*.18,heel+b*.18,Color("#ff812b"))
		light.quad(lo+a*.10,heel+a*.18,heel+b*.18,lo+b*.10,Color("#d82c16"))
	wood.box(center+Vector3.UP*.212,Vector3(.21,.065,.21),BRASS)
	wood.box(center-Vector3.UP*.211,Vector3(.20,.068,.20),BRASS)
	wood.box(center-Vector3.UP*.33,Vector3(.055,.20,.055),RED)
