extends Node3D
class_name TownExt
## What you see from Lantern Town, round about and overhead (the town itself: scripts/world/lantern_place.gd):
##  - the valley city: hundreds of tiled roofs stepping down into the valley and up the slopes, with a great
##    pagoda rising in the middle (one MultiMesh, so it's cheap);
##  - cliff temples: orange-roofed pavilions perched on stilts along the canyon tops and the summit walls, and the paths up to them;
##  - the sky: far flocks, lanterns, the great dolphins and the clouds.

var level
var pavilions: Array = []
var skyline: MultiMeshInstance3D
var paths: Array = []               # [points] of each mountain-side path
var sky: SkyLife                   # far penguin flocks and sky lanterns
var dolphins: SkyDolphins          # the great sky dolphins
var clouds: SkyClouds              # cartoon clouds and high wisps
var perch_gold: Node3D              # the reward at the top of the terrace path


func build(level_) -> TownExt:
	level = level_
	name = "TownExt"
	_skyline()
	_cliff_temples()
	_mountain_paths()
	sky = SkyLife.new().build()
	add_child(sky)
	dolphins = SkyDolphins.new().build()
	add_child(dolphins)
	clouds = SkyClouds.new().build()
	add_child(clouds)
	return self


## A small set of distinct building forms around the snowy bazaar. Each house
## gets a local material batch, so the windows, posts and brackets are not
## individual draw calls, and an out-of-view house can still be culled.
const CLOSED_ROOM := preload("res://scripts/visual/closed_room.gd")

static func market_house(w: float, profile: String, tall_guard: bool) -> Node3D:
	var house := Node3D.new()
	house.name = "Market_" + profile
	var batch: Dictionary = {}
	var cube := BoxMesh.new().surface_get_arrays(0)
	var timber := Mats.market_architecture("joinery")
	var red := Mats.lacquer()
	var plaster := Mats.market_architecture("lime")
	var stone := Mats.town_footing()
	var metal := Mats.gold()
	var slate := Mats.market_architecture("grey")
	var front := 1.25
	var wh := 2.88
	var porch := 2.43
	var ridge := 0.0
	var cap_y := 3.05
	var lift := 0.38
	var height := 1.40
	var tiles: Material = slate
	match profile:
		"Teahouse":
			wh=2.59; porch=2.78; cap_y=2.93; height=.94; lift=.49
			tiles=Mats.market_architecture("green")
		"Inn":
			wh=2.86; porch=2.71; cap_y=3.06; height=1.05; lift=.43
			tiles=Mats.market_architecture("green")
		"Granary":
			wh=3.52; front=1.82; porch=2.34; cap_y=3.82; height=2.20; lift=.08
		"Cookshop":
			wh=2.64; porch=2.42; cap_y=2.94; height=.70; lift=.17
			tiles=Mats.market_architecture("red")
		"Lodge":
			wh=3.14; porch=2.50; cap_y=3.42; height=1.18; lift=.53
	var boards := Mats.market_architecture("weatherboard")
	var wall_mat: Material = boards if profile in ["Granary","Lodge"] else plaster
	var frame: Material = red if profile in ["Teahouse","Inn"] else timber
	var wall_depth := front+2.25
	var wall_centre := (front-2.25)*.5
	var gallery:=CLOSED_ROOM.new()
	var ground_holes:Array[Rect2]=[]
	var upper_holes:Array[Rect2]=[]
	_market_box(batch,cube,stone,Vector3(w+.58,.29,4.87),Vector3(0,.045,.03))
	_market_box(batch,cube,timber,Vector3(w+.2,.13,porch-front+.10),Vector3(0,.235,(porch+front)*.5))
	
	_market_box(batch,cube,frame,Vector3(w+.22,.25,wall_depth+.11),Vector3(0,cap_y-.18,wall_centre))
	# A deep front girder actually rests on the veranda posts, catches
	# the curved soffit above, and carries the curtain rod below.
	_market_box(batch,cube,frame,Vector3(w+.14,.25,.36),Vector3(0,cap_y-.17,porch-.24))
	_market_box(batch,cube,timber,Vector3(w+.24,.078,.085),Vector3(0,cap_y-.28,porch-.105))
	_market_solid(house,Vector3(w+.22,wh+.21,wall_depth+.09),Vector3(0,(wh+.21)*.5,wall_centre))
	_market_solid(house,Vector3(w+.44,.185,4.85),Vector3(0,.092,.04))
	for x in [-w*.46,w*.46]:
		_market_box(batch,cube,frame,Vector3(.21,cap_y-.30,.23),Vector3(x,cap_y*.5,porch-.28))
		_market_box(batch,cube,stone,Vector3(.31,.24,.34),Vector3(x,.30,porch-.28))
		_market_box(batch,cube,frame,Vector3(.14,.76,.18),Vector3(x*.93,cap_y-.62,porch-.28),Basis(Vector3.FORWARD,-signf(x)*.55))
		_market_box(batch,cube,frame,Vector3(.16,wh,.16),Vector3(x,.21+wh*.5,-2.23))
		var flank := signf(x)*w*.49
		_market_box(batch,cube,frame,Vector3(.17,.14,wall_depth-.14),Vector3(flank,wh*.66,wall_centre))
		for z in [-1.68,-.24,front-.24]:
			_market_box(batch,cube,frame,Vector3(.17,.67,.19),Vector3(flank,cap_y-.49,z),Basis(Vector3.RIGHT,-.56))
		for bend in 3:
			var gamma := float(bend)*.39
			_market_box(batch,cube,stone,Vector3(.24,.12,.30),Vector3(flank,.095,-1.70+1.37*bend),Basis(Vector3.UP,gamma))
	# Low roofs hug the compact headwall but extend out over the porch.
	var roof_width := w+.74
	var roof_centre := (porch+.32-2.62)*.5
	var roof_depth := porch+.32+2.62
	var ratio := .93 if profile=="Granary" else (.59 if profile=="Teahouse" else .46)
	ridge=cap_y+height
	_market_roof(batch,tiles,timber,Vector3(0,cap_y,roof_centre),roof_width,roof_depth,height,lift,ratio)
	_market_box(batch,cube,slate,Vector3(roof_width*ratio+.17,.15,.19),Vector3(0,ridge+.03,roof_centre))
	match profile:
		"Teahouse":
			for x in [-w*.31,0.0,w*.31]:
				_market_window(batch,cube,gallery,ground_holes,frame,Vector3(x,1.65,front+.04),w*.24,1.39,2)
			_market_box(batch,cube,timber,Vector3(w*.81,.125,.45),Vector3(0,1.07,front+.20))
			_market_box(batch,cube,red,Vector3(w*.67,.19,.12),Vector3(0,cap_y-.48,porch-.22))
		"Granary":
			for x in [-w*.30,w*.30]:
				_market_box(batch,cube,red,Vector3(w*.25,1.90,.09),Vector3(x,1.18,front+.07))
				_market_box(batch,cube,timber,Vector3(w*.24,.13,.12),Vector3(x,1.18,front+.15),Basis(Vector3.FORWARD,-signf(x)*.33))
			_market_window(batch,cube,gallery,ground_holes,timber,Vector3(0,2.71,front+.04),w*.50,.57,4)
			_market_box(batch,cube,timber,Vector3(.14,1.50,.14),Vector3(w*.43,cap_y+.51,front+.04))
		"Cookshop":
			_market_window(batch,cube,gallery,ground_holes,timber,Vector3(-w*.12,1.65,front+.04),w*.58,1.06,4,true)
			_market_box(batch,cube,timber,Vector3(w*.68,.15,.58),Vector3(-w*.12,1.07,front+.24))
			_market_box(batch,cube,red,Vector3(w*.17,1.87,.09),Vector3(w*.35,1.17,front+.05))
			# Masonry kitchen flue, not an identical chimney on every shop.
			var flue := Vector3(w*.32,2.70,-1.11)
			_market_box(batch,cube,stone,Vector3(.69,2.88,.70),flue)
			_market_box(batch,cube,stone,Vector3(.88,.17,.89),flue+Vector3.UP*1.42)
		_:
			_market_window(batch,cube,gallery,ground_holes,frame,Vector3(-w*.27,1.62,front+.04),w*.30,1.16,2)
			_market_window(batch,cube,gallery,ground_holes,frame,Vector3(w*.27,1.62,front+.04),w*.30,1.16,2)
			_market_box(batch,cube,red,Vector3(w*.15,1.95,.08),Vector3(0,1.18,front+.055))
	var mid:=Vector3(0,.21+wh*.5,wall_centre)
	var size:=Vector3(w-.07,wh,wall_depth)
	for part:AABB in CLOSED_ROOM.shell(mid,size,ground_holes):
		_market_box(batch,cube,wall_mat,part.size,part.get_center())
	gallery.furnish(mid,size,1 if profile in ["Cookshop","Teahouse"] else (2 if profile=="Granary" else 0))
	# A few inns and lodges have stepped-back upper rooms. One with an
	# asymmetrical transverse cap and one with a long skyline-facing gallery.
	if profile in ["Inn","Lodge"]:
		var upper := w*(.71 if profile=="Inn" else .58)
		var off := .42 if profile=="Inn" else -.52
		var up := 2.44 if profile=="Inn" else 2.89
		var rez := -0.99
		var d := 2.45
		var y := cap_y+.24
		
		_market_solid(house,Vector3(upper,up,d),Vector3(off,y+up*.5,rez))
		var balcony := rez+d*.50+.49
		_market_box(batch,cube,timber,Vector3(upper+.58,.16,1.20),Vector3(off,y+.62,balcony))
		_market_box(batch,cube,frame,Vector3(upper+.58,.13,.12),Vector3(off,y+1.42,balcony+.55))
		for i in 5:
			var x := off+(-.49+i*.245)*upper
			_market_box(batch,cube,frame,Vector3(.07,.76,.08),Vector3(x,y+1.03,balcony+.54))
		for x in [-upper*.26,upper*.26]:
			_market_window(batch,cube,gallery,upper_holes,frame,Vector3(off+x,y+up*.62,rez+d*.5+.04),upper*.31,.92,2)
		var upper_mid:=Vector3(off,y+up*.5,rez)
		var upper_size:=Vector3(upper,up,d)
		for part:AABB in CLOSED_ROOM.shell(upper_mid,upper_size,upper_holes):
			_market_box(batch,cube,plaster if profile=="Inn" else boards,part.size,part.get_center())
		gallery.furnish(upper_mid,upper_size,0)
		var cap := 1.12 if profile=="Inn" else 1.66
		var turn := PI*.5 if profile=="Lodge" else 0.0
		var roof_span := upper+.64 if turn==0.0 else d+1.10
		var roof_run := d+1.55 if turn==0.0 else upper+1.07
		var crown := Vector3(off,y+up,rez+.19)
		_market_roof(batch,tiles,timber,crown,roof_span,roof_run,cap,.47,.48,turn)
		_market_box(batch,cube,slate,Vector3(roof_span*.48+.15,.15,.20),crown+Vector3.UP*(cap+.035),Basis(Vector3.UP,turn))
		ridge=y+up+cap
	elif tall_guard:
		# Preserve the original inaccessible roof bulk above the perimeter
		# wall where the lower single-volume roof still reaches two heights.
		_market_solid(house,Vector3(w*.67,.55,2.1),Vector3(0,cap_y+.32,roof_centre))
	_market_box(batch,cube,metal,Vector3(.11,.33,.14),Vector3(0,cap_y-.25,porch-.27))
	var mesh := ArrayMesh.new()
	for mat in batch:
		var builder: SurfaceTool = batch[mat]
		builder.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)
	var skin := MeshInstance3D.new(); skin.name="MarketArchitectureBatch"; skin.mesh=mesh
	house.add_child(skin)
	gallery.install(house)
	_market_cloth(house,w,porch,cap_y,profile)
	# Small props are the existing Town and Market / Signs and Camping kit.
	# Keep them inside the shop frontage, not on the walking line.
	if profile == "Granary":
		Kit.place(house,"market_goods",Vector3(-w*.27,.30,2.01),.18,minf(w*.24,1.08))
	elif profile == "Cookshop":
		Kit.place(house,"firewood",Vector3(w*.33,.31,1.98),-.06,.65)
	house.set_meta("eave_anchor",Vector3(0,cap_y-.12,porch-.25))
	house.set_meta("roof_ridge",ridge+.18)
	if profile in ["Inn","Cookshop"]:
		var win_x:=w*(-.12 if profile=="Cookshop" else .27)
		preload("res://scripts/visual/dusk_spill.gd").window(house,Vector3(win_x,1.64,front+.22))
	return house


static func _market_solid(host: Node3D, size: Vector3, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size=size
	collider.shape=box; collider.position=pos
	body.add_child(collider)
	host.add_child(body)


static func _market_box(batch: Dictionary, cube: Array, mat: Material, size: Vector3, pos: Vector3, yaw: Basis = Basis.IDENTITY) -> void:
	var surf := _market_surface(batch,mat)
	var points: PackedVector3Array = cube[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = cube[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = cube[Mesh.ARRAY_TEX_UV]
	var tangents: PackedFloat32Array = cube[Mesh.ARRAY_TANGENT]
	var tx := yaw.scaled_local(size)
	for idx in cube[Mesh.ARRAY_INDEX]:
		surf.set_normal(yaw * normals[idx])
		surf.set_tangent(Plane(yaw * Vector3(tangents[idx*4],tangents[idx*4+1],tangents[idx*4+2]),tangents[idx*4+3]))
		surf.set_uv(uvs[idx])
		surf.add_vertex(tx*points[idx]+pos)


static func _market_surface(batch: Dictionary, mat: Material) -> SurfaceTool:
	if not batch.has(mat):
		var surf := SurfaceTool.new(); surf.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch[mat]=surf
	return batch[mat]


static func _market_window(batch: Dictionary, cube: Array, gallery, holes:Array[Rect2], frame: Material, pos: Vector3, w: float, h: float, divisions: int, honey:=false) -> void:
	holes.append(CLOSED_ROOM.aperture(pos,w,h))
	gallery.pane(pos-Vector3.BACK*.074,w,h,honey)
	for s:float in [-1.,1.]:
		_market_box(batch,cube,frame,Vector3(.061,h+.098,.131),pos+Vector3(s*w*.5,0.,.002))
		_market_box(batch,cube,frame,Vector3(w+.085,.061,.131),pos+Vector3(0.,s*h*.5,.002))
	for i in divisions+1:
		_market_box(batch,cube,frame,Vector3(.057,h+.09,.075),pos+Vector3(w*(float(i)/divisions-.5),0,.036))
	for v in [-.5,.0,.5]:
		_market_box(batch,cube,frame,Vector3(w+.08,.07,.075),pos+Vector3(0,h*v,.037))


static func _market_roof(batch: Dictionary, tiles: Material, trim: Material, mid: Vector3, w: float, d: float,
		rise: float, lift: float, ridge: float, yaw := 0.0) -> void:
	var ts := _market_surface(batch,tiles)
	var bottom := _market_surface(batch,trim)
	var r := Basis(Vector3.UP,yaw)
	var corners := [Vector3(-w*.5,0,d*.5),Vector3(w*.5,0,d*.5),Vector3(w*.5,0,-d*.5),Vector3(-w*.5,0,-d*.5)]
	var peak := [Vector3(-w*ridge*.5,rise,0),Vector3(w*ridge*.5,rise,0),Vector3(w*ridge*.5,rise,0),Vector3(-w*ridge*.5,rise,0)]
	const NX := 8
	const NY := 4
	for f in 4:
		var j := (f+1)%4
		var grid: Array[Vector3]=[]
		for v in NY+1:
			var t := float(v)/NY
			for u in NX+1:
				var q := float(u)/NX
				var low: Vector3 = corners[f].lerp(corners[j],q)
				var high: Vector3 = peak[f].lerp(peak[j],q)
				var p := low.lerp(high,t)
				# Short, smooth upturns at the ends only.
				p.y=rise*pow(t,1.54)+lift*pow(1-t,2.0)*lerpf(1.0,.24,sin(q*PI))
				grid.append(mid+r*p)
		for v in NY:
			for u in NX:
				var a:=v*(NX+1)+u
				var b:=a+1
				var c:=a+NX+2
				var e:=a+NX+1
				_market_triangle(ts,grid[a],grid[c],grid[b])
				_market_triangle(ts,grid[a],grid[e],grid[c])
				if v == 0:
					var down:=Vector3.DOWN*.105
					_market_triangle(bottom,grid[a],grid[b],grid[b]+down)
					_market_triangle(bottom,grid[a],grid[b]+down,grid[a]+down)
					_market_triangle(bottom,mid+Vector3.UP*.05,grid[a]+down,grid[b]+down)


static func _market_triangle(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	var normal := (c-a).cross(b-a)
	if normal.length_squared()<.000001:
		return
	normal=normal.normalized()
	for p in [a,b,c]:
		st.set_normal(normal)
		st.set_tangent(Plane(Vector3.RIGHT if absf(normal.x)<.95 else Vector3.FORWARD,1.0))
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)


static var _market_fabric: ShaderMaterial


static func _market_cloth(house: Node3D,w: float,porch: float,y: float,profile: String) -> void:
	if _market_fabric==null:
		var shader := Shader.new()
		shader.code="""shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fiber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fiber_roughness : filter_linear_mipmap, repeat_enable;
varying vec4 dye;
void vertex(){
	dye = COLOR;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.z += UV.y * sin(TIME*2.1 + at.x*.91 + at.z*.16) * .072;
	VERTEX.y += UV.y * sin(TIME*3.7 + at.x*1.8) * .023;
}
void fragment(){
	float stitch = step(.948,UV.y)*.32 + step(.976,abs(UV.x*2.0-1.0))*.26;
	vec2 grain_uv=UV*vec2(2.6,1.8);
	float thread=dot(texture(fiber,grain_uv).rgb,vec3(.2126,.7152,.0722));
	ALBEDO = mix(dye.rgb * (.68+thread*.85),vec3(.71,.39,.16),stitch);
	ROUGHNESS = mix(.78,.98,texture(fiber_roughness,grain_uv).r);
}"""
		_market_fabric=ShaderMaterial.new()
		_market_fabric.shader=shader
		_market_fabric.set_shader_parameter("fiber",preload("res://assets/shared/world_detail/wool_016_color.webp"))
		_market_fabric.set_shader_parameter("fiber_roughness",preload("res://assets/shared/world_detail/wool_016_roughness.webp"))
	var surf := SurfaceTool.new(); surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lengths: Array[float]
	var hues: Array[Color]
	match profile:
		"Teahouse":
			lengths=[.47,.59,.52,.62,.48]
			hues=[Color("#8e3025"),Color("#8e3025"),Color("#ad5438")]
		"Cookshop":
			lengths=[.49,.52,.62,.55]
			hues=[Color("#a04425"),Color("#ad6041"),Color("#a04425")]
		"Inn":
			lengths=[.82,.46,.45,.80]
			hues=[Color("#9d4c33"),Color("#386069"),Color("#386069")]
		_:
			lengths=[.62,.82]
			hues=[Color("#5f4654"),Color("#75483a")]
	var broad := w*.89/lengths.size() if lengths.size()>2 else w*.19
	for stripe in lengths.size():
		var end := lengths[stripe]
		var centre := (stripe-(lengths.size()-1)*.5)*broad*1.025 if lengths.size()>2 else (stripe*2-1)*w*.38
		var front := porch-.13
		var grid: Array[Vector3]=[]
		for row in 4:
			var v:=float(row)/3
			for column in 7:
				var u:=float(column)/6
				var pleat := sin(u*TAU*2.0+stripe*.8)
				var z := front + .17*sin(v*PI*.6)+.055*pleat*v
				grid.append(Vector3(centre + (u-.5)*broad,y-.27-(end+.058*pleat)*v,z))
		for row in 3:
			for column in 6:
				var base := row*7+column
				for i in [base,base+1,base+8,base,base+8,base+7]:
					var u := float(i%7)/6
					var v := floorf(float(i)/7.0)/3.0
					surf.set_uv(Vector2(u,v))
					var hue: Color=hues[stripe%hues.size()]
					surf.set_color(hue)
					surf.add_vertex(grid[i])
	surf.generate_normals()
	var panel := MeshInstance3D.new()
	panel.name="HangingMarketTextiles"; panel.mesh=surf.commit(); panel.material_override=_market_fabric
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	house.add_child(panel)


# ------------------------------------------------------------------ the valley city

const SouthCity := preload("res://scripts/visual/valley_city.gd")


static func far_house_mesh() -> ArrayMesh:
	return SouthCity.house_mesh()


func _skyline() -> void:
	skyline = SouthCity.new().build(self)


# ------------------------------------------------------------------ cliff temples

## A pavilion perched on a cliff: a platform on tall wooden stilts, red pillars, a railing, and one or two
## tiers of orange glazed roof.
func _pavilion(at: Vector3, size: float, tiers: int, stilts: float, yaw := 0.0) -> Node3D:
	var root := Node3D.new(); root.position = at; root.rotation.y = yaw
	var wood := Mats.dark_wood()
	Architecture._box(root, Vector3(size + 1.0, 0.3, size + 1.0), Vector3(0, 0.15, 0), wood)
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			Architecture._box(root, Vector3(0.22, stilts, 0.22), Vector3(sx * size, -stilts * 0.5, sz * size), wood)
	var y := 0.3
	for t in tiers:
		var s := size * (1.0 - t * 0.25)
		for sx in [-0.5, 0.5]:
			for sz in [-0.5, 0.5]:
				Architecture._pillar(root, Vector3(sx * s, y, sz * s), 2.2, 0.12)
		y += 2.2
		var r := Architecture.roof(s, s, 0.9, 0.9, 0.6, Mats.roof("gold"))
		r.position.y = y
		root.add_child(r)
		y += 0.6
	Architecture._box(root, Vector3(size + 0.9, 0.08, 0.06), Vector3(0, 1.1, (size + 0.9) * 0.5), Mats.lacquer())
	add_child(root)
	pavilions.append(root)
	return root


func _cliff_temples() -> void:
	var top: float = level.WALL_TOP
	var c0: float = level.CANYON_Z0; var c1: float = level.CANYON_Z1
	# along the canyon's rims, looking down into it
	_pavilion(Vector3(-5.5, top + 1.5, c0 - 3.0), 3.2, 2, 6.0, PI * 0.5)
	_pavilion(Vector3(6.0, top + 1.0, c0 - 9.0), 2.6, 1, 5.0, -PI * 0.5)
	_pavilion(Vector3(-6.5, top + 0.5, c1 + 4.0), 2.8, 1, 4.0, PI * 0.5)
	_pavilion(Vector3(5.0, top + 2.0, c1 + 1.5), 3.6, 2, 7.0, -PI * 0.5)
	# above the way to the summit, on the walls either side
	_pavilion(Vector3(-15.0, top + 0.5, -140.0), 3.0, 2, 5.0, PI * 0.5)
	_pavilion(Vector3(15.5, top + 0.5, -158.0), 2.6, 1, 4.0, -PI * 0.5)
	_pavilion(Vector3(-14.5, top + 1.0, -172.0), 3.4, 3, 6.0, PI * 0.5)


# ------------------------------------------------------------------ mountain-side paths

## A path of stone steps from point to point (stairs where it climbs, flagstones where it's level), with a
## railing of carved stone "log" posts and rails along the open side. [walkable]: a smooth ramp under the steps
## so the pets can climb it.
func path(points: Array, width := 1.8, open_side := 1.0, walkable := true, finish := &"") -> void:
	paths.append(points)
	var stone := Mats.stone()
	# Batch rigid geometry per path, so the individual flights still cull.
	var stairs := SurfaceTool.new()
	var rails := SurfaceTool.new()
	stairs.begin(Mesh.PRIMITIVE_TRIANGLES)
	rails.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_steps := false
	var has_rails := false
	var block := BoxMesh.new()
	var post := CylinderMesh.new()
	post.radial_segments = 10
	post.rings = 0
	post.top_radius = .09
	post.bottom_radius = .10
	post.height = 1.10
	var bar := CylinderMesh.new()
	bar.radial_segments = 8
	bar.rings = 0
	bar.top_radius = .06
	bar.bottom_radius = .06
	bar.height = 1.
	for i in points.size() - 1:
		var a: Vector3 = points[i]; var b: Vector3 = points[i + 1]
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var run := flat.length()
		if run < 0.05:
			continue
		var dir := flat / run
		var side := dir.cross(Vector3.UP) * open_side                     # the open (railed) side
		var yaw := atan2(dir.x, dir.z)
		var rise := b.y - a.y
		if walkable:                                                     # the ramp you actually walk on
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new(); var sh := BoxShape3D.new()
			var slope_len := sqrt(run * run + rise * rise)
			sh.size = Vector3(width, 0.3, slope_len + 0.2)
			cs.shape = sh
			body.add_child(cs)
			body.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -atan2(rise, run)), (a + b) * 0.5 - Vector3(0, 0.15, 0))
			add_child(body)
		# The west lookout uses real timber geometry over the same walkable ramp.
		var kit_drew := false
		if finish == &"cliff_stairs":
			kit_drew = _lookout_stair_finish(a, yaw, run, rise, width)
		elif finish == &"platform_wood":
			kit_drew = _lookout_landing_finish(a, b, yaw, run, width)
		# the steps you see
		var n := maxi(1, int(run / 0.5)) if absf(rise) > 0.1 else maxi(1, int(run / 1.2))
		for k in (0 if kit_drew else n):
			var t0 := float(k) / n; var t1 := float(k + 1) / n
			var p0 := a.lerp(b, t0); var p1 := a.lerp(b, t1)
			var centre := (p0+p1)*.5
			centre.y = maxf(p0.y,p1.y)-.11
			var dims := Vector3(width,.22,run/n+.04)
			has_steps = true
			stairs.append_from(block,0,Transform3D(Basis(Vector3.UP,yaw).scaled_local(dims),centre))
		var posts := maxi(1, int(run / 1.6))
		var prev := Vector3.ZERO
		for k in (0 if kit_drew and finish == &"cliff_stairs" else posts + 1):
			var p := a.lerp(b, float(k) / posts) + side * (width * .5 - .1)
			has_rails = true
			rails.append_from(post,0,Transform3D(Basis.IDENTITY,p+Vector3.UP*.55))
			if k > 0:
				var along := Basis.looking_at((p-prev).normalized(),Vector3.UP)*Basis(Vector3.RIGHT,PI*.5)
				along = along.scaled_local(Vector3(1,p.distance_to(prev),1))
				for h: float in [.5,.95]:
					rails.append_from(bar,0,Transform3D(along,(p+prev)*.5+Vector3.UP*h))
			prev = p
		if walkable:
			# Leave clearance at entry and exit only. Adjacent rails need
			# to overlap where a slope changes into a landing.
			var length := a.distance_to(b)
			var inset := minf(.65,length*.3)
			var start := inset if i == 0 else -.10
			var end := inset if i == points.size()-2 else -.10
			var rb := StaticBody3D.new()
			var rcs := CollisionShape3D.new()
			var rsh := BoxShape3D.new()
			rsh.size = Vector3(.17,1.13,length-start-end)
			rcs.shape = rsh
			rb.add_child(rcs)
			var centre := (a+b)*.5 + (b-a).normalized()*(start-end)*.5
			centre += side*(width*.5-.06) + Vector3.UP*.54
			rb.transform = Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-atan2(rise,run)),centre)
			add_child(rb)
	if has_steps:
		var steps := MeshInstance3D.new()
		steps.mesh = stairs.commit()
		steps.material_override = stone
		add_child(steps)
	if has_rails:
		var log_mat := StandardMaterial3D.new()
		log_mat.albedo_color = Color(.74,.7,.62)
		log_mat.roughness = .95
		var railing := MeshInstance3D.new()
		railing.mesh = rails.commit()
		railing.material_override = log_mat
		add_child(railing)


## Fit the banked kit flight to the existing lookout ramp without importing its collision.
## The wood mesh's +X points uphill; deform only its run, leaving the original baked UVs intact.
func _lookout_stair_finish(a: Vector3, yaw: float, run: float, rise: float, width: float) -> bool:
	var art := Kit.place(self, "cliff_stairs", a, yaw - PI * 0.5, 1.2590747)
	if art == null:
		return false
	var instance := art.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var material := instance.get_active_material(0)
	var shell := instance.mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = shell[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = shell[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = shell[Mesh.ARRAY_TANGENT]
	var y_scale := rise / 0.64
	var z_scale := width / 0.36
	for i in positions.size():
		var v := positions[i]
		# The last quarter of the source mesh is its level rock cap, not more stairs.
		# Keep that cap short enough to end on the turn rather than through its deck.
		var x_scale := run * (0.945 / 0.915 if v.x <= 0.305 else 0.095 / 0.325)
		var local_x := (v.x + 0.61) * x_scale if v.x <= 0.305 else run * 0.945 + (v.x - 0.305) * x_scale
		positions[i] = Vector3(local_x, (v.y - 0.06) * y_scale - 0.04, v.z * z_scale)
		var n := normals[i]
		normals[i] = Vector3(n.x / x_scale, n.y / y_scale, n.z / z_scale).normalized()
		if i * 4 + 3 < tangents.size():
			var t := Vector3(tangents[i * 4] * x_scale, tangents[i * 4 + 1] * y_scale, tangents[i * 4 + 2] * z_scale).normalized()
			tangents[i * 4] = t.x; tangents[i * 4 + 1] = t.y; tangents[i * 4 + 2] = t.z
	shell[Mesh.ARRAY_VERTEX] = positions
	shell[Mesh.ARRAY_NORMAL] = normals
	shell[Mesh.ARRAY_TANGENT] = tangents
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shell)
	instance.mesh = fitted
	instance.set_surface_override_material(0, material)
	return true


func _lookout_landing_finish(a: Vector3, b: Vector3, yaw: float, run: float, width: float) -> bool:
	var art := Kit.place(self, "platform_wood", (a + b) * 0.5 - Vector3.UP * 0.95, yaw, 0.8845613)
	if art == null:
		return false
	# Keep the deck's top near the existing plate; its rail and walk collision are unchanged.
	art.scale = Vector3((width + 0.04) / 0.7751409, 3.45, (run + 0.06) / 0.8845613)
	# This dormant kit model is only used here; bring its fresh orange timber in line
	# with the older stair without adding a material layer or another sampled texture.
	var instance := art.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var timber := instance.get_active_material(0) as BaseMaterial3D
	if timber != null:
		timber.albedo_color = Color(0.77, 0.74, 0.70)
	return true


## Stone pillars holding a path up off the ground below.
func _piers(points: Array, below: float) -> void:
	for p in points:
		var h: float = p.y - below
		if h < 0.5:
			continue
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.6, h, 0.6); bm.material = Mats.stone()
		m.mesh = bm; m.position = Vector3(p.x, below + h * 0.5, p.z)
		add_child(m)


func _mountain_paths() -> void:
	var t: float = level.TERRACE_TOP
	# up the terrace's west wall: a switchback of steps to a little lookout perch (a gold nugget for the climb)
	var lane1 := [Vector3(-12.9, t, -28.5), Vector3(-12.9, t + 4.6, -37.0)]
	var lane2 := [Vector3(-10.9, t + 4.6, -38.0), Vector3(-10.9, t + 9.2, -29.6), Vector3(-10.9, t + 9.2, -28.6)]   # (starts clear of the landing's crossing)
	path(lane1, 1.8, 1.0, true, &"cliff_stairs")                                       # (railed on the side over the terrace...)
	path([Vector3(-13.9, t + 4.6, -38.8), Vector3(-9.8, t + 4.6, -38.8)], 3.6, -1.0, true, &"platform_wood")   # the turn: a landing, railed at the back
	path(lane2, 2.2, -1.0)                                      # (...and this one too, once it's above the first)
	path([Vector3(-9.3, t + 4.6, -40.4), Vector3(-9.3, t + 4.6, -37.2)], 0.4, 1.0, false)   # a rail across the landing's open end...
	var stop := StaticBody3D.new(); stop.position = Vector3(-9.0, t + 5.2, -38.8)                    # ...that stops you, just past it
	var scs := CollisionShape3D.new(); var ssh := BoxShape3D.new(); ssh.size = Vector3(0.2, 1.2, 3.6); scs.shape = ssh
	stop.add_child(scs); add_child(stop)
	_piers([lane2[1], lane2[2], lane1[1]], t)
	var perch := _pavilion(Vector3(-11.9, t + 9.2, -27.4), 2.6, 1, 0.0, 0.0)
	var floor_ := StaticBody3D.new(); floor_.position = Vector3(-11.9, t + 9.05, -27.4)
	var fcs := CollisionShape3D.new(); var fsh := BoxShape3D.new(); fsh.size = Vector3(3.8, 0.3, 3.4); fcs.shape = fsh
	floor_.add_child(fcs)
	for wall in [[Vector3(0, 0.75, -1.75), Vector3(3.8, 1.2, 0.2)], [Vector3(1.95, 0.75, 0), Vector3(0.2, 1.2, 3.4)]]:   # railed in
		var wcs := CollisionShape3D.new(); var wsh := BoxShape3D.new(); wsh.size = wall[1]; wcs.shape = wsh; wcs.position = wall[0]
		floor_.add_child(wcs)
	add_child(floor_)
	_piers([Vector3(-11.9, t + 9.0, -27.4)], t)
	perch_gold = GoldNugget.new().build(Vector3(-11.9, t + 9.2, -27.0))
	add_child(perch_gold)
	# scenery: stairways along the canyon tops between the cliff temples, and up the summit walls
	var top: float = level.WALL_TOP
	var c0: float = level.CANYON_Z0; var c1: float = level.CANYON_Z1
	path([Vector3(-5.5, top + 1.5, c0 - 5.5), Vector3(-8.5, top + 0.3, c0 - 12.0), Vector3(-6.5, top + 0.5, c1 + 6.0)], 1.4, 1.0, false)
	path([Vector3(5.0, top + 2.0, c1 + 4.0), Vector3(8.0, top + 0.3, c0 - 15.0), Vector3(6.0, top + 1.0, c0 - 11.5)], 1.4, -1.0, false)
	path([Vector3(-15.0, top + 0.5, -143.0), Vector3(-14.0, top + 0.3, -160.0), Vector3(-14.5, top + 1.0, -169.0)], 1.4, 1.0, false)


# ------------------------------------------------------------------ the lie of the land


# ------------------------------------------------------------------ gardens, pots and statues


## All the snow caps, evergreens and winter berries use one unit sphere.

