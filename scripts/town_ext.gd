extends Node3D
class_name TownExt
## What you see from Lantern Town, round about and overhead (the town itself: scripts/world/lantern_place.gd):
##  - the valley city: hundreds of tiled roofs stepping down into the valley and up the slopes, with a great
##    pagoda rising in the middle (one MultiMesh, so it's cheap);
##  - the sky: far flocks, lanterns, the great dolphins and the clouds.

var level
var skyline: Node3D
var sky: SkyLife                   # far penguin flocks and sky lanterns
var dolphins: SkyDolphins          # the great sky dolphins
var clouds: SkyClouds              # cartoon clouds and high wisps
var perch_gold: Node3D              # the reward on the lookout over the town (canyon_place.gd puts it there)


func build(level_) -> TownExt:
	level = level_
	name = "TownExt"
	_skyline()
	sky = SkyLife.new().build(true)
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

## (scripts/world/valley_city.gd: terraces, walls, stairs and houses, worked out beforehand)
func _skyline() -> void:
	skyline = load("res://scripts/world/valley_city.gd").put_up(); add_child(skyline)


# ------------------------------------------------------------------ the lie of the land


# ------------------------------------------------------------------ gardens, pots and statues


## All the snow caps, evergreens and winter berries use one unit sphere.

