extends Node3D
## Curved open-front market rows, with load-bearing porches and native terrain sidewalks.
## Shop metadata supplies the seller anchors; the shops are not inventory vendors.
const MATERIALS := preload("res://scripts/mats.gd")
## [Pad position, yaw (local +Z is storefront), display sign, goods].
const PLAN:=preload("res://scripts/high_lake_market_plan.gd")
const SOUTH_WET:=preload("res://scripts/high_lake_south_wet_plan.gd")
const MARKET_ROWS:=PLAN.MARKET_ROWS
const LANTERN:=preload("res://scripts/props/lantern.gd")
const DUSK:=preload("res://scripts/visual/dusk_spill.gd")
const SELLER_LOCAL:=PLAN.SELLER_LOCAL
const WALK_OFFSET:=PLAN.WALK_OFFSET
var _batch := {}
var _palette := {}
var _roof_finish := {}
var _roof_shell_colors := {}
var _slate:Material
var _plaster:Material
var _glow_glass:Material
var _frame := Transform3D.IDENTITY
var _wood: Material
var _edge: Material
var _stone: Material
var _leaf: Material
var _snow: Material
var _lit: Material
var _display_kinds:PackedStringArray
var _native_planters:Array[Transform3D]=[]
static var _weft_normal:ImageTexture
static var _weft_color:ImageTexture
const DISPLAY_TYPES:=[&"fern_pots",&"chestnut_roasting",&"trail_bells",&"pine_ice",
	&"honey_teapot",&"wrapped_wool",&"pickling_jars",&"paper_lanterns"]
const LAMP_STOCK:=[0,2,4,6]

func build(terrain) -> Node3D:
	name="HighLakeSnowJungleShops"
	_wood=MATERIALS.wood()
	_edge=MATERIALS.dark_wood()
	_stone=MATERIALS.stone()
	_snow=_paint(Color("#d8e4e9"))
	_leaf=_paint(Color("#345b46"))
	_lit=MATERIALS.lantern_paper()
	_slate=MATERIALS.snowy(MATERIALS.stone_texture(),.61,.38,Color("#b5aaa0"),false,.87,1.05)
	_plaster=MATERIALS.snowy(MATERIALS.plaster_texture(),.76,.16,Color("#c3a786"),false,.85,.48)
	_glow_glass=_paint(Color("#976039"))
	_glow_glass.emission_enabled=true
	_glow_glass.emission=Color("#ff9e50")
	_glow_glass.emission_energy_multiplier=.37
	for i in MARKET_ROWS.size():
		_place(terrain,MARKET_ROWS[i],i)
	for i in PLAN.POPUPS.size():
		_popup(terrain,PLAN.counter(i+MARKET_ROWS.size()),i)
	_frame=Transform3D.IDENTITY
	_walk(terrain,0)
	_walk(terrain,4)
	_winding_joins(terrain)
	add_child(load("res://scripts/props/high_lake_market_passage.gd").new().build(terrain))
	add_child(load("res://scripts/props/high_lake_market_ledge.gd").new().build(terrain))
	add_child(load("res://scripts/props/high_lake_market_architecture.gd").new().build(terrain))
	add_child(load("res://scripts/props/high_lake_south_wet_passage.gd").new().build(terrain))
	for material: Material in _batch:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=(_batch[material] as SurfaceTool).commit()
		mesh.material_override=material
		add_child(mesh)
	_batch.clear()
	_install_native_planters()
	set_meta("distinct_counter_displays",_display_kinds)
	set_meta("priced_counter_count",PLAN.PRICE.size())
	return self

func _popup(terrain,row:Array,index:int)->void:
	var pad:Vector3=row[0]
	_frame=Transform3D(Basis(Vector3.UP,float(row[1])),Vector3(pad.x,PLAN.DECK_Y,pad.z))
	var awning:Color=[Color("#693d32"),Color("#396366"),Color("#4f5c37"),Color("#795d42")][index]
	var binding:=_paint(Color("#d9b779"))
	var clay:=_paint(Color("#577c72"))
	var food:=_paint(Color("#c98d4b"))
	var chalk:=_paint(Color("#d2c4a1"))
	_box(Vector3(0.,-.13,.14),Vector3(2.07,.26,1.96),_wood)
	_solid("HillsideBoothFloor",Vector3(0.,-.13,.14),Vector3(2.07,.26,1.96))
	for x:float in [-.82,.82]:
		for z:float in [-.61,.84]:
			var p:=Vector3(x,0.,z)
			var at:=_frame*p
			var depth:float=maxf(.26,at.y-terrain.land_face_y(at.x,at.z)+.15)
			_box(p-Vector3.UP*depth*.5,Vector3(.38,depth,.39),_slate)
			var h:float=2.32-z*.10
			_box(p+Vector3.UP*(h*.49),Vector3(.105,h,.11),_edge)
	_box(Vector3(0.,2.286,.11),Vector3(2.32,.115,1.98),_wood,-.10)
	_box(Vector3(0.,2.402,.09),Vector3(2.30,.043,1.81),_snow,-.10)
	_fabric_hem(2.22,2.22,1.045,awning,index+8,.185)
	for x:float in [-.91,.91]:
		_bar(Vector3(x,2.08,.78),Vector3(x,2.31,1.04),.055,binding)
	_box(Vector3(0.,1.84,-.565),Vector3(1.67,.26,.11),_edge)
	_label(Vector3(0.,1.856,-.505),str(row[2]),.0090,Color("#edd6a6"))
	_box(Vector3(0.,.43,.69),Vector3(1.82,.83,.37),_wood)
	_box(Vector3(0.,.864,.69),Vector3(1.93,.084,.48),_edge)
	_solid("HillsideBoothCounter",Vector3(0.,.44,.69),Vector3(1.82,.87,.39))
	_label(Vector3(0.,.64,.903),str(row[3]),.0062,Color("#e4c999"))
	_label(Vector3(0.,.40,.899),"%d GOLD"%PLAN.PRICE[index+8],.0072,Color("#efc879"))
	_box(Vector3(.04,.89,.68),Vector3(1.16,.025,.34),binding)
	match index:
		0: # Copper cider kettles and a squat row of cups.
			_pot(Vector3(-.47,1.021,.69),.18,.225,food,true)
			for k in 4:_pot(Vector3(-.13+.18*k,.954,.70),.064,.126,clay,false)
		1: # Honey cakes line two grill trays, including their browned edges.
			for k in 5:
				var p:=Vector3(-.64+.29*k,.923,.69)
				_disc(p,.118,.037,food)
				_disc(p+Vector3.UP*.021,.085,.016,binding)
		2: # Folded directions, a large trail sheet and a tiny brass compass.
			for k in 4:_box(Vector3(-.53+.29*k,.933,.695),Vector3(.23,.04,.28),chalk,.06*sin(k))
			_disc(Vector3(.61,.956,.69),.083,.038,binding)
		3: # Porcelain and celadon mugs don't need a new heavy house mesh.
			for k in 5:
				var p:=Vector3(-.58+.28*k,.996,.69)
				_pot(p,.083,.16,clay if k%2 else chalk,false)
				_bar(p+Vector3(.067,.04,0.),p+Vector3(.12,.015,0.),.024,clay)
				_bar(p+Vector3(.12,.015,0.),p+Vector3(.067,-.035,0.),.024,clay)
	var lamp:=LANTERN.new().build(_frame*Vector3(.88,2.263,1.039),.23,index in [0,3])
	lamp.name="WorkingBoothPaperLantern%d"%index
	lamp.scale=Vector3.ONE*.49
	add_child(lamp)
	if lamp.lamp:
		lamp.lamp.shadow_enabled=false
		lamp.lamp.omni_range=4.7
		DUSK.tag(lamp.lamp,.085,.72,3.6)
	_display_kinds.append(str([&"cider_kettles",&"griddled_rice_cakes",&"trail_map_folds",&"kiln_glazed_mugs"][index]))

func _cloth_finish(tint:Color)->StandardMaterial3D:
	if _palette.has("cloth_"+tint.to_html()):return _palette["cloth_"+tint.to_html()]
	if _weft_normal==null:_woven_maps()
	var fabric:=StandardMaterial3D.new()
	fabric.albedo_texture=_weft_color
	fabric.normal_texture=_weft_normal
	fabric.normal_enabled=true
	fabric.albedo_color=tint
	fabric.roughness=.96
	fabric.normal_scale=.72
	fabric.cull_mode=BaseMaterial3D.CULL_DISABLED
	_palette["cloth_"+tint.to_html()]=fabric
	return fabric

static func _woven_maps()->void:
	# One small shared diffuse/normal pair, not a wood texture tinted
	# to pass as cloth. Warp and weft take alternating crossings.
	const SIZE:=64
	var albedo:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	var high:=Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var u:=float(x)*TAU/8.
			var v:=float(y)*TAU/8.
			var wax:=pow(.5+.5*cos(u),2.0)
			var weft:=pow(.5+.5*cos(v),2.0)
			var across:float=.63 if (floori(float(x)/8.0)+floori(float(y)/8.0))%2==0 else .37
			var h:float=lerpf(wax,weft,across)*.72+.28*maxf(wax,weft)
			var dye:=.68+.29*h+.018*sin(u*3.4+v*5.3)
			albedo.set_pixel(x,y,Color(dye,dye,dye))
			high.set_pixel(x,y,Color(h,h,h))
	high.bump_map_to_normal_map(2.0)
	high.generate_mipmaps()
	albedo.generate_mipmaps()
	_weft_normal=ImageTexture.create_from_image(high)
	_weft_color=ImageTexture.create_from_image(albedo)

func _fabric_hem(width:float,height:float,z:float,color:Color,seed_:int,drop:float)->void:
	var cloth:=SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	const S:=22
	const H:=4
	var pts:=PackedVector3Array()
	for i in range(S+1):
		var u:=float(i)/S
		for j in range(H+1):
			var t:=float(j)/H
			var length:=drop*(.92+.18*sin(u*TAU*4.+float(seed_)*.38)+.085*sin(u*TAU*9.))
			var hang:=Vector3((u-.5)*width,height-length*t,z+.05*sin(u*TAU*5.+seed_)*t+.035*t*t)
			pts.append(hang)
	for i in S:
		for j in H:
			var k:=i*(H+1)+j
			for idx in [k,k+1,k+H+1,k+1,k+H+2,k+H+1]:
				cloth.set_uv(Vector2(float(floori(float(idx)/(H+1)))*.5,float(idx%(H+1))*.43))
				cloth.add_vertex(pts[idx])
	cloth.generate_normals()
	_append(cloth.commit(),_cloth_finish(color),Transform3D.IDENTITY)
	var edge:=_cloth_finish(color.lightened(.22))
	for i in range(0,S,2):
		var p:=pts[i*(H+1)+H]
		var q:=pts[(i+1)*(H+1)+H]
		_bar(p,q,.012,edge)

func _place(terrain,row:Array,index:int)->void:
	var pad:Vector3=row[0]
	var yaw:float=row[1]
	var north:=index>=4
	var floor_y:float=PLAN.DECK_Y
	_frame=Transform3D(Basis(Vector3.UP,yaw),Vector3(pad.x,floor_y,pad.z))
	var w:float=[4.21,4.45,3.78,4.65,4.95,4.05,4.30,4.1][index]
	var d:float=[3.28,3.18,3.47,3.21,3.45,3.56,3.07,3.32][index]
	# Planks on four load-bearing stone footings, each fitted to the grade.
	_box(Vector3(0.,-.17,.35),Vector3(w+.52,.34,d+1.42),_wood)
	_solid("ShopPorch",Vector3(0.,-.17,.35),Vector3(w+.52,.34,d+1.42))
	# Frost & Frond sits on the outside of the hillside bend. Retain the
	# lower public road and build a real closed masonry bearing beneath the
	# shop, rather than raising the entire terrain cell into the road.
	if index==0:
		var bottom:=floor_y-.38
		for x:float in [-1.95,0.,1.95]:
			for z:float in [-1.35,.25,1.85]:
				var foot:=_frame*Vector3(x,0.,z)
				bottom=minf(bottom,terrain.land_face_y(foot.x,foot.z)-.22)
		var rise:=floor_y-.33-bottom
		var size:=Vector3(w-.16,rise,d+.02)
		var center:=Vector3(0.,-.33-rise*.5,.25)
		_box(center,size,_slate)
		_solid("FrostFrondMasonryBearing",center,size)
		for course in range(1,ceili(rise/.54)):
			var y:float=-.33-float(course)*.54
			_box(Vector3(0.,y,.25),Vector3(size.x+.035,.026,size.z+.035),_stone)
	for x:float in [-1.9,1.9]:
		for z:float in [-1.24,1.88]:
			var at:=_frame*Vector3(x,0.,z)
			var depth:float=maxf(.36,floor_y-terrain.land_face_y(at.x,at.z)+.10)
			_box(Vector3(x,-.22-depth*.5,z),Vector3(.53,depth,.66),_stone)
	# On the high north bench the exposed porch lip needs a real bearing,
	# not a floating edge in front of the old cut above the mine.
	if north:
		_box(Vector3(0.,-.29,2.19),Vector3(w+.48,.34,.46),_slate)
		for k in 5:
			var x:float=(k-2)*(w-.45)*.23
			var z:=2.19
			var foot:=_frame*Vector3(x,0.,z)
			var bottom:float=terrain.land_face_y(foot.x,foot.z)
			var rise:=floor_y-bottom-.20
			if rise<.29:continue
			if load("res://scripts/high_lake_landform.gd").sample(Vector2(foot.x,foot.z),
				load("res://scripts/high_lake_rail_plan.gd").OPEN).x<3.3:continue
			_box(Vector3(x,-.27-rise*.5,z),Vector3(.66,rise+.13,.57),_slate)
			for course in range(1,ceili(rise/.49)):
				_box(Vector3(x,-.27-course*.49,z+.292),Vector3(.66,.023,.026),_stone)
	for j in 3:
		var z:=2.43+.25*j
		var at:=_frame*Vector3(0.,0.,z)
		var g:float=terrain.land_face_y(at.x,at.z)-floor_y
		var top:float=lerpf(-.01,g,float(j+1)/3.)
		_box(Vector3(0.,top-.12,z),Vector3(2.55,.24,.32),_stone)
		_solid("PorchStep",Vector3(0.,top-.12,z),Vector3(2.55,.24,.32))
	var rear:float=-d*.5+.12
	_box(Vector3(0.,.32,rear),Vector3(w,.64,.29),_slate)
	_box(Vector3(0.,1.52,rear),Vector3(w,1.80,.13),_wood)
	_box(Vector3(0.,2.50,rear),Vector3(w,.32,.32),_edge)
	_solid("ShopBack",Vector3(0.,1.32,rear),Vector3(w,2.64,.22))
	for side:float in [-1.,1.]:
		var x:=side*w*.5
		_wall_bay(w,d,side,index)
		_solid("ShopSide",Vector3(x,1.38,-.12),Vector3(.22,2.76,d))
		for z:float in [rear,1.52]:
			_post(Vector3(x,0.,z),2.83,.255)
	_box(Vector3(0.,2.64,1.51),Vector3(w+.1,.28,.24),_edge)
	_box(Vector3(0.,.45,1.16),Vector3(w-.85,.91,.68),_wood)
	_box(Vector3(0.,.92,1.19),Vector3(w-.65,.13,.81),_edge)
	_solid("ServiceCounter",Vector3(0.,.48,1.18),Vector3(w-.66,.96,.76))
	_shop_crown(w,d,index)
	var cloth:=Color(["#50736d","#a76c36","#7e4830","#365e53","#a45931","#b69c66","#755246","#6b7a56"][index])
	if index in [1,3,5,6]:
		_box(Vector3(0.,2.41,2.00),Vector3(w-.24,.062,1.18),_cloth_finish(cloth),-.16)
		_fabric_hem(w-.25,2.375,2.57,cloth,index,.225)
	else:
		# Projecting, tiled lower canopy: supported by stepped timber brackets.
		_roof(Vector3(.0,2.28,2.12),w-.30,.95,.26,.17,"green" if index%2==0 else "grey")
		_box(Vector3(0.,2.16,2.58),Vector3(w-.16,.086,.11),_edge)
	for k in range(3):
		var off:float=(k-1)*(w*.37)
		_bracket(Vector3(off,2.43,1.54),1.0 if k!=1 else .73)
	var sign_pos:=Vector3(0.,2.93,1.89)
	_box(sign_pos,Vector3(w-.78,.56,.13),_edge)
	_box(sign_pos+Vector3(0.,0.,.074),Vector3(w-.94,.42,.04),_wood)
	var title:String=row[2]
	_label(sign_pos+Vector3(0.,0.,.107),title,minf(.0098,.112/title.length()),Color("#ffe2ac"))
	_box(Vector3(1.55,1.23,1.59),Vector3(.71,.70,.12),_edge)
	var goods:String=row[3]
	_label(Vector3(1.55,1.23,1.66),goods.replace(" ","\n"),.0037,Color("#ffdc9a"))
	_lantern(Vector3(-w*.42,2.79,2.38),index in LAMP_STOCK,index)
	_lantern(Vector3(w*.42,2.72,2.38),false,index+8)
	var colors: Array[Material]=[_paint(Color("#9c612f")),_paint(Color("#b87947")),_paint(Color("#567964")),_paint(Color("#cfb06a"))]
	# Distinct warm, cluttered counter silhouettes plus a back-wall product rack.
	for shelf in 3:
		var y:=.75+shelf*.52
		_box(Vector3(-.25,y,rear+.25),Vector3(w-1.,.12,.48),_edge)
		for i in 9:
			var x:float=-w*.5+.59+i*(w-1.18)/8.
			var h:=.14+.08*float((i*3+shelf+int(north))%4)
			var m:Material=colors[(i+shelf)%colors.size()]
			if (i+shelf)%3==0:
				_box(Vector3(x,y+.06+h*.5,rear+.31),Vector3(.20,h,.20),m)
			else:
				_pot(Vector3(x,y+.06+h*.5,rear+.31),.10,h,m,true)
	_counter_display(index,w)
	_box(Vector3(-1.22,.74,1.577),Vector3(.69,.24,.027),_edge)
	_label(Vector3(-1.22,.74,1.597),"%d GOLD"%PLAN.PRICE[index],.00345,Color("#fff0c9"))
	# Use the original textured snowy nursery mesh, not the old flat
	# polygon boughs. Keep the garden pots on the house margins and
	# rely on the separately surveyed native groves for tall trees.
	for side:float in [-1.,1.]:
		for j in 2:
			var base:=Vector3(side*(w*.5+.39),.19,1.70-j*2.49)
			_planter(base,.29,.39,Color("#697d69") if (index+j)%3==0 else Color("#986849"))
			_native_pot_plant(base+Vector3.UP*.182,.72+j*.22,side*.65+index*.42+j*.9)

func _planter(at:Vector3,radius:float,height:float,tint:Color)->void:
	var clay:=MATERIALS.snowy(MATERIALS.plaster_texture(),2.0,.05,tint,false,.78,.27)
	var rim:=MATERIALS.snowy(MATERIALS.plaster_texture(),2.8,.06,tint.lightened(.16),false,.70,.23)
	var shape:=CylinderMesh.new()
	shape.top_radius=radius
	shape.bottom_radius=radius*.72
	shape.height=height
	shape.radial_segments=24
	shape.rings=2
	_append(shape,clay,Transform3D(Basis.IDENTITY,at))
	var top:=CylinderMesh.new()
	top.top_radius=radius*1.045
	top.bottom_radius=radius*1.025
	top.height=.05
	top.radial_segments=24
	_append(top,rim,Transform3D(Basis.IDENTITY,at+Vector3.UP*(height*.48)))
	var foot:=CylinderMesh.new()
	foot.top_radius=radius*.81
	foot.bottom_radius=radius*.77
	foot.height=.055
	foot.radial_segments=24
	_append(foot,rim,Transform3D(Basis.IDENTITY,at-Vector3.UP*(height*.44)))

func _native_pot_plant(at:Vector3,height:float,yaw:float)->void:
	var asset:Array=Terrain.kit_mesh("bush_snow")
	if asset.is_empty():
		_boughs(at,height,false)
		return
	var mesh:Mesh=asset[0]
	var box:=mesh.get_aabb()
	var sy:=height/box.size.y
	var spread:=minf(sy,.59/maxf(box.size.x,box.size.z))
	var xf:=Basis(Vector3.UP,yaw).scaled(Vector3(spread,sy,spread))
	_native_planters.append(_frame*Transform3D(xf,at-Vector3.UP*box.position.y*sy))

func _install_native_planters()->void:
	var asset:Array=Terrain.kit_mesh("bush_snow")
	if asset.is_empty() or _native_planters.is_empty():return
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=asset[0]
	multi.instance_count=_native_planters.size()
	for i in _native_planters.size():multi.set_instance_transform(i,_native_planters[i])
	var node:=MultiMeshInstance3D.new()
	node.name="TexturedWinterNurseryPots"
	node.multimesh=multi
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	set_meta("textured_nursery_pots",_native_planters.size())

## Silhouettes read first at walking distance: trays, lanterns, knobs,
## and a clear gap in front of the seller. All stock is cosmetic.
func _counter_display(shop:int,w:float)->void:
	_display_kinds.append(String(DISPLAY_TYPES[shop]))
	var clay:=_paint(Color("#a75d43"))
	var brass:=_paint(Color("#b58d48"))
	var oxblood:=_paint(Color("#793533"))
	var enameled:=_paint(Color("#537f72"))
	var porcelain:=_paint(Color("#ded8b7"))
	var charcoal:=_paint(Color("#404548"))
	var basket:=_paint(Color("#9d744c"))
	var ledger:=_paint(Color("#bd8d52"))
	var left:float=-w*.30
	var right:float=w*.30
	# A folded runner tucked fully on the worktop; leave both porch and counter collision unchanged.
	_box(Vector3(-.43,.995,1.23),Vector3(.67,.025,.60),oxblood if shop%2==0 else enameled)
	match shop:
		0: # Frost & Frond: a nursery shelf, not a generic jar display.
			for i in 4:
				var at:=Vector3(left+i*.39,1.10,1.25)
				_pot(at,.157,.21,clay,false)
				_disc(at+Vector3.UP*.109,.139,.018,_edge)
				_boughs(at+Vector3.UP*.11,.27+.14*sin(i*1.2+.4),false)
				for leaf in 4:
					var bend:=TAU*float(leaf)/4.+i*.66
					_leaf_blade(at+Vector3(sin(bend)*.09,.16,cos(bend)*.09),.30,bend,leaf==1)
			_box(Vector3(right,1.06,1.21),Vector3(.48,.13,.42),basket)
			_boughs(Vector3(right,1.11,1.21),.29,false)
		1: # Chestnuts: a black iron roaster and a shallow heap of nuts.
			var pan:=Vector3(left+.12,1.10,1.21)
			_disc(pan,.31,.16,charcoal)
			_radial(pan+Vector3.UP*.083,.29,.245,.060,charcoal)
			_box(pan+Vector3(-.38,.03,0.),Vector3(.23,.068,.064),_edge)
			for k in 13:
				var a:=float(k)*2.4
				var r:=sqrt(float(k)/13.)*.21
				_orb(pan+Vector3(cos(a)*r,.098+absf(sin(k*.7))*.048,sin(a)*r),
					Vector3(.073,.059,.067),[clay,basket,_edge][k%3])
			for k in 3:
				var bag:=Vector3(right-.16+float(k)*.18,1.073,1.24)
				_radial(bag,.067,.084,.16,ledger)
				_radial(bag+Vector3.UP*.083,.074,.027,.036,porcelain)
		2: # Three cast bells on a small wooden display frame.
			for x in [left-.09,right+.12]:_box(Vector3(x,1.36,1.16),Vector3(.073,.76,.076),_edge)
			_box(Vector3(.04,1.72,1.16),Vector3(w*.64,.079,.09),_wood)
			for k in 4:
				var q:=Vector3(-.73+k*.48,1.47+sin(k*.93)*.045,1.16)
				var r:=.105+.021*k
				_disc(q+Vector3.UP*.176,.022,.18,charcoal)
				_radial(q,r,.056,.23,brass)
				_disc(q-Vector3.UP*.11,r*1.05,.042,brass)
				_orb(q-Vector3.UP*.154,Vector3(.037,.043,.037),charcoal)
		3: # Pine ice: a mound of shaved ice in a wooden tub, with two scoops ready.
			var tub:=Vector3(left+.06,1.117,1.23)
			_radial(tub,.28,.31,.24,basket)
			_disc(tub+Vector3.UP*.09,.305,.039,brass)
			for k in 7:
				var at:=tub+Vector3((k%3-1)*.135,.147+sin(k*2.37)*.021,(k/3.-.8)*.127)
				_orb(at,Vector3(.136,.119,.128),porcelain if k%3==0 else enameled)
			_box(Vector3(right,1.15,1.22),Vector3(.063,.29,.065),_wood,-.63)
			_orb(Vector3(right,1.24,1.08),Vector3(.094,.055,.114),brass)
		4: # Honey tea: rounded kettle, bamboo handle and a pair of saucers.
			var kettle:=Vector3(left+.09,1.22,1.18)
			_orb(kettle,Vector3(.29,.228,.252),enameled)
			_disc(kettle+Vector3.UP*.206,.178,.062,enameled)
			_orb(kettle+Vector3.UP*.25,Vector3(.045,.045,.045),brass)
			_bar(kettle+Vector3(.20,-.02,0.),kettle+Vector3(.43,.113,.022),.077,enameled)
			_bar(kettle+Vector3(.40,.091,.021),kettle+Vector3(.52,.139,.069),.049,enameled)
			var high:=kettle+Vector3.UP*.38
			_bar(kettle+Vector3(-.16,.07,0.),high+Vector3.LEFT*.12,.031,basket)
			_bar(high+Vector3.LEFT*.12,high+Vector3.RIGHT*.12,.031,basket)
			_bar(high+Vector3.RIGHT*.12,kettle+Vector3(.16,.09,0.),.031,basket)
			for k in 3:
				var at:=Vector3(right-.24+k*.19,1.029,1.31-.09*(k%2))
				_disc(at,.097,.026,porcelain)
				_radial(at+Vector3.UP*.059,.047,.068,.091,porcelain)
				_disc(at+Vector3.UP*.102,.059,.011,brass)
		5: # Dyed wool folded with deliberately uneven edges and a tied roll.
			var wool:=_paint(Color("#6d828d"))
			for i in 4:
				var at:=Vector3(left+.16*sin(i*.64),1.038+i*.076,1.22-.019*i)
				_box(at,Vector3(.58-.05*i,.079,.36),[wool,oxblood,enameled][i%3],.052*cos(i))
				_box(at+Vector3(.14,.002,.0),Vector3(.036,.086,.365),porcelain,.052*cos(i))
			for k in 2:
				var at:=Vector3(right-.18+k*.26,1.081,1.22)
				_orb(at,Vector3(.13,.091,.229),wool)
				_box(at+Vector3(.005,.075,0.),Vector3(.21,.035,.045),ledger)
		6: # Pickled roots: crock lids, fabric seals and a cut-root tasting board.
			var lidcloth:=_paint(Color("#b4a67a"))
			for k in 4:
				var at:=Vector3(left+k*.355,1.16,1.19+.058*(k%2))
				_orb(at,Vector3(.156,.163+.025*(k%2),.145),[enameled,clay,porcelain][k%3])
				_radial(at+Vector3.UP*.16,.111,.13,.061,lidcloth)
				_disc(at+Vector3.UP*.133,.117,.025,brass)
				_box(at+Vector3(.0,-.006,.135),Vector3(.104,.075,.012),ledger,.1)
			var board:=Vector3(right,1.022,1.23)
			_box(board,Vector3(.34,.054,.34),_wood)
			for k in 4:
				_orb(board+Vector3(-.11+k*.069,.050,sin(k*2.1)*.092),Vector3(.049,.026,.042),clay)
		7: # Lantern repair: two belly lanterns and a row of dry paper shades.
			for k in 2:
				var q:=Vector3(left+k*.48,1.275+.045*k,1.16)
				_orb(q,Vector3(.177,.245,.176),_lit)
				_disc(q+Vector3.UP*.232,.093,.043,_edge)
				_disc(q-Vector3.UP*.225,.10,.045,_edge)
				_bar(q+Vector3.UP*.26,q+Vector3.UP*.34,.020,brass)
			for k in 3:
				_radial(Vector3(right,1.061+k*.061,1.27),.214,.176,.061,porcelain)

func _disc(at:Vector3,r:float,h:float,mat:Material)->void:
	_radial(at,r,r,h,mat)

func _radial(at:Vector3,bottom:float,top:float,h:float,mat:Material)->void:
	var shape:=CylinderMesh.new()
	shape.bottom_radius=bottom
	shape.top_radius=top
	shape.height=h
	shape.radial_segments=14
	shape.rings=0
	_append(shape,mat,Transform3D(Basis.IDENTITY,at))

func _orb(at:Vector3,scale:Vector3,mat:Material)->void:
	var shape:=SphereMesh.new()
	shape.radius=1.
	shape.height=2.
	shape.radial_segments=12
	shape.rings=6
	_append(shape,mat,Transform3D(Basis.IDENTITY.scaled(scale),at))

func _bar(a:Vector3,b:Vector3,r:float,mat:Material)->void:
	var shape:=BoxMesh.new()
	shape.size=Vector3(r*2.,r*2.,a.distance_to(b))
	_append(shape,mat,Transform3D(Basis.looking_at(b-a,Vector3.BACK if absf((b-a).normalized().dot(Vector3.RIGHT))>.94 else Vector3.RIGHT),(a+b)*.5))

## The stone sidewalk winds past the entries independently of the main trail.
## Every vertex follows the native height field. No new collision steps.
func _walk(_terrain,first:int)->void:
	var centerline:=PLAN.sidewalk(first)
	centerline.push_front(centerline[0]+(centerline[0]-centerline[1]).normalized()*2.25)
	centerline.append(centerline[-1]+(centerline[-1]-centerline[-2]).normalized()*2.25)
	var walk:=SurfaceTool.new()
	walk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices:=PackedVector3Array()
	for i in centerline.size():
		var p:=centerline[i]
		var tangent:=centerline[mini(i+1,centerline.size()-1)]-centerline[maxi(i-1,0)]
		var edge:=Vector2(tangent.z,-tangent.x).normalized()
		var taper:=smoothstep(0.,3.,minf(i,centerline.size()-1-i))
		for j in 5:
			var at:=Vector2(p.x,p.z)+edge*(float(j-2)*.48*(taper*.88+.12)+.04*cos(float(i)*.51+j))
			vertices.append(Vector3(at.x,PLAN.DECK_Y+.014,at.y))
	var stone_faces:=PackedVector3Array()
	for i in range(centerline.size()-1):
		var timber_surface:bool=first==4 and PLAN.water_crossings().any(func(c:Vector3)->bool:
			return centerline[i].lerp(centerline[i+1],.5).slide(Vector3.UP).distance_to(c.slide(Vector3.UP))<.76)
		for j in 4:
			var k:=i*5+j
			for index in [k,k+1,k+5,k+1,k+6,k+5]:
				var p:=vertices[index]
				stone_faces.append(p)
				if timber_surface:continue
				walk.set_uv(Vector2(p.x,p.z)*.57)
				walk.add_vertex(p)
	walk.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.name="SouthMarketWalk" if first==0 else "NorthMarketWalk"
	mi.mesh=walk.commit()
	mi.material_override=MATERIALS.snowy(MATERIALS.stone_texture(),.68,.28,Color("#c9b7a4"),true,.87,1.11)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body:=StaticBody3D.new()
	body.name="NorthMarketPaving" if first==4 else "SouthMarketPaving"
	var collision:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(stone_faces)
	collision.shape=shape
	body.add_child(collision)
	add_child(body)

func _winding_joins(terrain) -> void:
	var mat:=MATERIALS.snowy(MATERIALS.stone_texture(),.62,.31,Color("#c6b8a6"),true,.88,.98)
	var damp_mat:=MATERIALS.jade_watergate_stone("wet")
	for route:Array in PLAN.SOUTH_JOIN+PLAN.NORTH_JOIN:
		var line:Array[Vector3]=PLAN.rounded_join(route).duplicate()
		if route==PLAN.SOUTH_JOIN[0]:
			# Preserve the surveyed public approach at its original
			# physical joins. Fillet the tunnel and the market reveal.
			line.assign(route.slice(0,3))
			line.append_array(PLAN.rounded_join(route.slice(3)))
		var mesh:=SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var damp:=SurfaceTool.new()
		damp.begin(Mesh.PRIMITIVE_TRIANGLES)
		var retaining:=SurfaceTool.new()
		retaining.begin(Mesh.PRIMITIVE_TRIANGLES)
		var retaining_faces:=0
		var wet_faces:=0
		var faces:=PackedVector3Array()
		var sides:=PackedVector3Array()
		var distances:=PackedFloat32Array()
		var run:=0.0
		for j in line.size():
			if j>0:run+=line[j-1].slide(Vector3.UP).distance_to(line[j].slide(Vector3.UP))
			distances.append(run)
			var knot:Vector3=line[j]
			var a:Vector3=line[maxi(0,j-1)]
			var b:Vector3=line[mini(line.size()-1,j+1)]
			var near:float=terrain.land_face_y(knot.x,knot.z)
			if (j==0 or j==line.size()-1) and not is_equal_approx(knot.y,PLAN.DECK_Y):
				knot.y=clampf(near,knot.y-.10,knot.y+.10)+.009
			var side:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)
			var width:=1.33
			if route==PLAN.SOUTH_JOIN[0] and j==3:
				# Match the first vault floor ring exactly: no overlapping
				# coplanar collision and no lip across the entrance.
				side=(SOUTH_WET.KNOTS[1]-SOUTH_WET.KNOTS[0]).slide(Vector3.UP).normalized().cross(Vector3.UP)
				width=2.06
			for s:float in [-1.0,1.0]:
				var edge:=knot+side*width*s
				if route==PLAN.SOUTH_JOIN[0] and j>=4:
					# Open terrain road uses the native collision floor.
					# Only the cave has a separate paving collider, because
					# its original heightfield ground has been cut away.
					var wet_profile:=SOUTH_WET.profile(Vector2(knot.x,knot.z))
					var ground:float=terrain.land_face_y(edge.x,edge.z)
					var before:=Vector2(knot.x,knot.z).distance_to(Vector2(-17.6,-760.2))<1.4 or wet_profile.z<.001
					if before:
						sides.append(edge)
						continue
					var mouth_blend:float=smoothstep(.62,2.1,wet_profile.x)
					if ground<knot.y+1.0:
						edge.y=lerpf(edge.y,ground+.025,mouth_blend)
					if wet_profile.x>2.1:
						edge.y=ground+.025
				sides.append(edge)
		for j in line.size()-1:
			var a:=j*2
			var q:=[sides[a],sides[a+1],sides[a+3],sides[a+2]]
			if (q[2]-q[0]).cross(q[1]-q[0]).dot(Vector3.UP)<0.:q=[q[0],q[3],q[2],q[1]]
			var middle:Vector3=line[j].lerp(line[j+1],.5)
			var wet:=SOUTH_WET.profile(Vector2(middle.x,middle.z))
			var in_wet_passage:bool=route==PLAN.SOUTH_JOIN[0] and wet.x<1.27 and wet.z>.001 and wet.z<.999
			var coat:SurfaceTool=damp if in_wet_passage else mesh
			var physical:bool=route!=PLAN.SOUTH_JOIN[0] or j<3
			for k in [0,1,2,0,2,3]:
				var p:Vector3=q[k]
				if physical:faces.append(p)
				coat.set_uv(Vector2(p.x,p.z)*.54);coat.add_vertex(p)
				if in_wet_passage:wet_faces+=1
			if route!=PLAN.SOUTH_JOIN[0] and j%4==0 and not in_wet_passage:
				for side:int in [0,1]:
					var at:Vector3=(sides[a+side]+sides[a+side+2])*.5
					var depth:float=maxf(.34,at.y-terrain.land_face_y(at.x,at.z))
					_box(at-Vector3.UP*depth*.5,Vector3(.36,depth,.45),_stone)
		mesh.generate_normals()
		var display:=MeshInstance3D.new()
		display.name="StoneMarketSidewalkConnector"
		display.mesh=mesh.commit()
		display.material_override=mat
		add_child(display)
		if wet_faces>0:
			damp.generate_normals()
			var wet_view:=MeshInstance3D.new()
			wet_view.name="WetTunnelPaving"
			wet_view.mesh=damp.commit()
			wet_view.material_override=damp_mat
			wet_view.visible=false # the vault owns the single wet floor
			add_child(wet_view)
		if retaining_faces>0:
			retaining.generate_normals()
			var footing:=MeshInstance3D.new()
			footing.name="CurvedRoadStoneBed"
			footing.mesh=retaining.commit()
			footing.material_override=MATERIALS.snowy(MATERIALS.stone_texture(),.64,.18,Color("#a49b8e"),false,.89,.65)
			add_child(footing)
		var body:=StaticBody3D.new()
		body.name="StoneMarketSidewalkFloor"
		var col:=CollisionShape3D.new()
		var slab:=ConcavePolygonShape3D.new()
		slab.backface_collision=false
		slab.set_faces(faces)
		col.shape=slab
		body.add_child(col)
		add_child(body)


func _post(at:Vector3,height:float,width:float)->void:
	_box(at+Vector3.UP*.11,Vector3(width+.16,.22,width+.18),_slate)
	_box(at+Vector3.UP*.24,Vector3(width+.07,.10,width+.09),_wood)
	_box(at+Vector3.UP*(height*.5+.07),Vector3(width,height-.37,width),_edge)
	_box(at+Vector3.UP*(height-.21),Vector3(width+.16,.13,width+.18),_wood)
	_box(at+Vector3.UP*(height-.11),Vector3(width+.26,.10,width+.26),_edge)

func _wall_bay(w:float,d:float,side:float,index:int)->void:
	var x:float=side*w*.5
	_box(Vector3(x,.33,-.12),Vector3(.26,.66,d),_slate)
	_box(Vector3(x,2.48,-.12),Vector3(.27,.39,d+.09),_edge)
	for j in 2:
		var z:float=-d*.5+.77+j*(d*.49)
		_box(Vector3(x-side*.042,1.52,z),Vector3(.117,1.79,d*.48),_plaster if index in [1,2,4,7] else _wood)
		_box(Vector3(x+side*.066,.75,z),Vector3(.095,.16,d*.44),_edge)
		_box(Vector3(x+side*.073,2.28,z),Vector3(.106,.20,d*.46),_wood)
		if j==1 and index not in [3,5]:
			_lattice(Vector3(x+side*.126,1.60,z),side*PI*.5,.92,.92,j+index)
		else:
			_box(Vector3(x+side*.035,1.51,z),Vector3(.10,1.27,d*.35),_wood)
	_post(Vector3(x,.09,-.17),2.66,.208)

func _lattice(at:Vector3,yaw:float,w:float,h:float,variant:int)->void:
	var save:=_frame
	_frame=save*Transform3D(Basis(Vector3.UP,yaw),at)
	# Dark jamb and real depth: the glowing face is behind the wood grid.
	_box(Vector3(0.,0.,-.015),Vector3(w+.20,h+.19,.11),_edge)
	_box(Vector3(0.,0.,.049),Vector3(w-.055,h-.073,.025),_glow_glass)
	for side:float in [-1.,1.]:
		_box(Vector3(side*w*.5,0.,.122),Vector3(.12,h+.13,.19),_wood)
		_box(Vector3(0.,side*h*.5,.134),Vector3(w+.13,.12,.218),_edge)
	_box(Vector3(0.,-h*.5-.077,.165),Vector3(w+.34,.101,.29),_slate)
	for j in [1,2,3]:
		var x:float=(j-2)*w*.247
		_box(Vector3(x,0.,.101),Vector3(.032,h-.068,.059),_edge)
	for j in [1,2,3]:
		var y:float=(j-2)*h*.247
		_box(Vector3(0.,y,.106),Vector3(w-.072,.036,.064),_wood)
	if variant%2==0:
		for side:float in [-1.,1.]:
			_box(Vector3(side*w*.255,h*.31,.133),Vector3(w*.39,.043,.055),_edge)
	_frame=save

func _bracket(at:Vector3,s:float)->void:
	for j in 3:
		var q:=at+Vector3(0.,j*.097*s,(j*.13+.026)*s)
		_box(q,Vector3((.23+j*.09)*s,.106*s,(.36+j*.15)*s),_edge if j%2==0 else _wood)
	_box(at+Vector3(0.,-.12*s,.175*s),Vector3(.125,.42,.144)*s,_wood,.58)

func _shop_crown(w:float,d:float,index:int)->void:
	var rise:float=[1.24,.98,1.41,.91,1.08,1.29,1.08,1.26][index]
	var tiles:="green" if index in [0,3,4,6] else "grey"
	var eaves:=2.78
	var loft:=index in [2,4,7]
	if loft:
		var x:float=[-.63,.61,-.32][[2,4,7].find(index)]
		var loft_w:float=w*(.69 if index!=4 else .75)
		var loft_d:float=d*(.74 if index!=7 else .86)
		var h:float=1.00 if index==2 else 1.23
		var zz:float=-.37 if index!=7 else -.15
		_roof(Vector3(0.,2.67,-.09),w+.09,d+.12,.29,.54,tiles)
		_box(Vector3(x,2.76+h*.5,zz),Vector3(loft_w,h,loft_d),_plaster if index==2 else _wood)
		_box(Vector3(x,2.82,zz+loft_d*.51),Vector3(loft_w+.11,.19,.15),_edge)
		for side:float in [-1.,1.]:
			var nx:float=x+side*loft_w*.43
			_box(Vector3(nx,2.79+h*.5,zz+loft_d*.52),Vector3(.17,h+.11,.20),_edge)
			_bracket(Vector3(nx,2.69+h,zz+loft_d*.53),.75)
			_lattice(Vector3(x+side*loft_w*.223,2.81+h*.51,zz+loft_d*.53),0.,loft_w*.34,h*.59,index)
		_roof(Vector3(x,2.79+h,zz),loft_w,loft_d,rise,.53,tiles)
	else:
		_roof(Vector3(0.,eaves,-.11),w,d,rise,.57,tiles)
		if index in [0,5,6]:
			var sx:float=(w*.30 if index!=5 else -w*.28)
			_box(Vector3(sx,3.03,-1.03),Vector3(.46,1.02,.56),_slate)
			_box(Vector3(sx,3.58,-1.03),Vector3(.64,.16,.73),_edge)
			_box(Vector3(sx+.023,3.67,-1.01),Vector3(.53,.043,.59),_snow)
	# A separate, deep back beam and end grain read clearly in silhouette.
	_box(Vector3(0.,2.68,-d*.5-.11),Vector3(w+.48,.17,.24),_edge)
	for side:float in [-1.,1.]:
		_box(Vector3(side*(w*.5+.22),2.69,1.61),Vector3(.14,.16,.23),_wood)

func _roof(at:Vector3,w:float,d:float,rise:float,hang:float,tiles:="green")->void:
	if not _roof_finish.has(tiles):
		_roof_finish[tiles]=MATERIALS.roof(tiles)
	var tile:Material=_roof_finish[tiles]
	var width:float=w+hang*2.
	var depth:float=d+hang*2.
	var ridge:float=maxf(width-depth,width*.25)
	var half_r:=ridge*.5
	var spans:=[
		[Vector3(-width*.5,0.,depth*.5),Vector3(width*.5,0.,depth*.5),-half_r,half_r],
		[Vector3(width*.5,0.,-depth*.5),Vector3(-width*.5,0.,-depth*.5),half_r,-half_r],
		[Vector3(-width*.5,0.,-depth*.5),Vector3(-width*.5,0.,depth*.5),-half_r,-half_r],
		[Vector3(width*.5,0.,depth*.5),Vector3(width*.5,0.,-depth*.5),half_r,half_r]]
	var shell:=SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face:Array in spans:
		var grid:=PackedVector3Array()
		for j in 10:
			var v:=float(j)/9.
			for i in 18:
				var u:=float(i)/17.
				var p:Vector3=(face[0] as Vector3).lerp(face[1],u).lerp(Vector3(lerpf(face[2],face[3],u),rise,0.),v)
				p.y=rise*pow(v,1.8)+.39*pow(absf(u*2.-1.),5.)*pow(1.-v,2.)
				grid.append(p+at)
		for j in 9:
			for i in 17:
				var a0:=j*18+i
				for indices:Array in [[a0,a0+18,a0+1],[a0+1,a0+18,a0+19]]:
					var p:Vector3=grid[indices[0]]
					var q:Vector3=grid[indices[1]]
					var r:Vector3=grid[indices[2]]
					var raw:Vector3=(r-p).cross(q-p)
					if raw.length_squared()<.000002:continue
					var flip:=raw.y<0.
					for value:Vector3 in [p,r,q] if flip else [p,q,r]:
						shell.set_uv(Vector2(value.x,value.z)*.58)
						shell.add_vertex(value)
	shell.generate_normals()
	# Keep the shell's coherent triangles independent of the tile/block
	# batches: this is the weather skin, not the loft's flat ceiling.
	var cover:=MeshInstance3D.new()
	cover.name="CurvedTiledRoof"
	cover.mesh=shell.commit()
	cover.transform=_frame
	if not _roof_shell_colors.has(tiles):
		var solid:=StandardMaterial3D.new()
		solid.cull_mode=BaseMaterial3D.CULL_DISABLED
		solid.albedo_texture=MATERIALS.painted("tiles")
		solid.albedo_color=Color("#719789") if tiles=="green" else Color("#78858d")
		solid.normal_texture=MATERIALS.painted("tiles_n")
		solid.normal_enabled=solid.normal_texture!=null
		solid.normal_scale=.6
		solid.roughness=.83
		_roof_shell_colors[tiles]=solid
	cover.material_override=_roof_shell_colors[tiles]
	add_child(cover,true)
	_box(at+Vector3.UP*(rise+.059),Vector3(ridge+.36,.13,.20),tile)
	for side:float in [-1.,1.]:
		_radial(at+Vector3(side*(half_r+.14),rise+.18,0.),.058,.026,.25,_edge)
	var strips:=maxi(5,roundi(width/.38))
	for side:float in [-1.,1.]:
		var z:float=side*depth*.5
		for j in range(strips+1):
			var u:=float(j)/strips
			var x:float=lerpf(-width*.5,width*.5,u)
			var edge_y:float=.39*pow(absf(u*2.-1.),5.)
			_box(at+Vector3(x,edge_y-.085,z-side*.035),Vector3(.099,.14,.181),_wood)
			# Short individual raised tiles near the eave, not a flat snow bar.
			for step in range(2):
				var v:float=.055+step*.135
				var px:float=lerpf(x,lerpf(-ridge*.5,ridge*.5,u),v)
				var py:float=rise*pow(v,1.8)+edge_y*pow(1.-v,2.)
				var r:=at+Vector3(px,py+.039,z*(1.-v))
				_box(r,Vector3(.079,.059,depth*.075),tile,-side*.15)
				if step==0 and (j*7+strips)%5<=2:
					_box(r+Vector3(.036,.040,-side*.036),Vector3(.19+.04*cos(j*.74),.055,depth*.066),_snow,side*.13)

func _label(at:Vector3,line:String,size:float,tint:Color)->void:
	var label:=Label3D.new()
	label.text=line
	label.font_size=33
	label.pixel_size=size
	label.outline_size=4
	label.modulate=tint
	label.transform=_frame*Transform3D(Basis.IDENTITY,at)
	add_child(label)

func _lantern(at:Vector3,glow:bool,index:int)->void:
	_box(at+Vector3(0.,.065,-.19),Vector3(.065,.098,.43),_edge)
	var cord:=.22+float(index%3)*.061
	var lamp:=LANTERN.new().build(_frame*at,cord,glow)
	lamp.name="SwingingMarketPaperLantern%d"%index
	var size:float=.53+.115*float(index%4)
	lamp.scale=Vector3(size,1.0,size)
	add_child(lamp)
	if lamp.lamp:
		lamp.lamp.shadow_enabled=false
		lamp.lamp.omni_range=4.35
		lamp.lamp.omni_attenuation=1.60
		DUSK.tag(lamp.lamp,.13,.95,4.35)

func _boughs(at:Vector3,height:float,pine:bool)->void:
	_pot(at+Vector3.UP*(height*.48),.024,height,_edge,false)
	for i in 5:
		for j in 4:
			var angle:=TAU*j/4.+i*1.2
			var shift:=Vector3(cos(angle),0.,sin(angle))*(.15+.10*(1.-i/5.))
			var p:=at+shift+Vector3.UP*(height*(.27+i*.15))
			_leaf_blade(p,height*(.51-i*.059) if pine else height*(.44-i*.041),angle,i%2==0)

func _leaf_blade(at:Vector3,size:float,yaw:float,frost:bool)->void:
	var leaf:=SphereMesh.new()
	leaf.radius=.5
	leaf.height=1.
	leaf.radial_segments=10
	leaf.rings=5
	var turn:=Basis.from_euler(Vector3(.29,yaw,-.26))
	_append(leaf,_leaf,Transform3D(turn.scaled_local(Vector3(size,.14*size,.42*size)),at))
	if frost:
		_append(leaf,_snow,Transform3D(turn.scaled_local(Vector3(.67*size,.081*size,.26*size)),at+Vector3.UP*.067*size))

func _box(at:Vector3,size:Vector3,mat:Material,tilt:=0.)->void:
	var box:=BoxMesh.new()
	box.size=size
	_append(box,mat,Transform3D(Basis(Vector3.RIGHT,tilt),at))

func _pot(at:Vector3,radius:float,height:float,mat:Material,lid:bool)->void:
	var jar:=CylinderMesh.new()
	jar.top_radius=radius*.89
	jar.bottom_radius=radius
	jar.height=height
	jar.radial_segments=18
	jar.rings=0
	_append(jar,mat,Transform3D(Basis.IDENTITY,at))
	if lid:
		_box(at+Vector3.UP*(height*.54),Vector3(radius*1.75,.04,radius*1.75),_edge)

func _append(mesh:Mesh,mat:Material,at:Transform3D)->void:
	if not _batch.has(mat):
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batch[mat]=surface
	(_batch[mat] as SurfaceTool).append_from(mesh,0,_frame*at)

func _solid(label:String,at:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new()
	body.name=label
	body.transform=_frame*Transform3D(Basis.IDENTITY,at)
	var collider:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	collider.shape=box
	body.add_child(collider)
	add_child(body,true)

func _paint(tint:Color)->StandardMaterial3D:
	if _palette.has(tint):return _palette[tint]
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=.86
	_palette[tint]=mat
	return mat

