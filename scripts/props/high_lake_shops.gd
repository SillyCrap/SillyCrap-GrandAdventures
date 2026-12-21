extends Node3D
## Curved open-front market rows, with load-bearing porches and native terrain sidewalks.
## Shop metadata supplies the seller anchors; the shops are not inventory vendors.
const MATERIALS := preload("res://scripts/mats.gd")
const BUILDINGS := preload("res://scripts/architecture.gd")
## [Pad position, yaw (local +Z is storefront), display sign, goods].
const PLAN:=preload("res://scripts/high_lake_market_plan.gd")
const MARKET_ROWS:=PLAN.MARKET_ROWS
const MARKET_SELLERS:=PLAN.MARKET_SELLERS
const SELLER_LOCAL:=PLAN.SELLER_LOCAL
const WALK_OFFSET:=PLAN.WALK_OFFSET
var _batch := {}
var _palette := {}
var _roof_finish := {}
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
	_frame=Transform3D.IDENTITY
	_walk(terrain,0)
	_walk(terrain,4)
	_winding_joins(terrain)
	for material: Material in _batch:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=(_batch[material] as SurfaceTool).commit()
		mesh.material_override=material
		add_child(mesh)
	_batch.clear()
	return self

func _place(terrain,row:Array,index:int)->void:
	var pad:Vector3=row[0]
	var yaw:float=row[1]
	var north:=index>=4
	var actual:float=terrain.land_face_y(pad.x,pad.z)
	var floor_y:float=maxf(pad.y,actual)+.12
	_frame=Transform3D(Basis(Vector3.UP,yaw),Vector3(pad.x,floor_y,pad.z))
	var w:float=[4.21,4.45,3.78,4.65,4.95,4.05,4.30,4.1][index]
	var d:float=[3.28,3.18,3.47,3.21,3.45,3.56,3.07,3.32][index]
	# Planks on four load-bearing stone footings, each fitted to the grade.
	_box(Vector3(0.,-.17,.35),Vector3(w+.52,.34,d+1.42),_wood)
	_solid("ShopPorch",Vector3(0.,-.17,.35),Vector3(w+.52,.34,d+1.42))
	for x:float in [-1.9,1.9]:
		for z:float in [-1.24,1.88]:
			var at:=_frame*Vector3(x,0.,z)
			var depth:float=maxf(.36,floor_y-terrain.land_face_y(at.x,at.z)+.10)
			_box(Vector3(x,-.22-depth*.5,z),Vector3(.53,depth,.66),_stone)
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
	var cloth:=_paint(Color(["#50736d","#a76c36","#7e4830","#365e53","#a45931","#b69c66","#755246","#6b7a56"][index]))
	if index in [1,3,5,6]:
		_box(Vector3(0.,2.41,2.00),Vector3(w-.24,.076,1.18),cloth,-.16)
		for k in 8:
			var x:float=(k-3.5)*(w-.24)/8.
			var hem:float=.145+.052*cos(k*1.17+index)
			_box(Vector3(x,2.34-hem*.5,2.57+.018*sin(k*.88)),Vector3((w-.24)/8.-.02,hem,.059),cloth)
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
	_lantern(Vector3(-w*.42,2.01,2.46),index in MARKET_SELLERS)
	_lantern(Vector3(w*.42,2.08,2.46),false)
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
	for i in 5:
		var x:=float(i)*.40-1.3
		var tray:=Vector3(x,1.09,1.19)
		match index:
			0:
				_pot(tray,.11,.16,colors[1],false)
				_boughs(tray+Vector3.UP*.08,.30+.06*i,false)
			1:
				_box(tray,Vector3(.28,.15,.28),colors[0])
				for j in 3:
					_pot(tray+Vector3((j-1)*.057,.11,.02),.034,.076,colors[(i+1)%4],false)
			2:
				_pot(tray,.13,.16,colors[3],false)
				_pot(tray+Vector3.UP*.12,.026,.098,_edge,false)
			3:
				_pot(tray,.12,.17,colors[(i+1)%4],true)
				_box(tray+Vector3.UP*.17,Vector3(.045,.17,.04),_wood,.28)
			4:
				_pot(tray,.15,.21,colors[i%4],false)
				_box(tray+Vector3(.14,.015,0.),Vector3(.103,.10,.060),colors[i%4])
			5:
				_box(tray,Vector3(.27,.13,.27),colors[i%4],.10)
				_box(tray+Vector3.UP*.079,Vector3(.27,.032,.27),colors[(i+1)%4],-.15)
			6:
				_pot(tray,.13,.19,colors[(i+2)%4],true)
			7:
				_pot(tray,.108,.20,_lit,false)
				_pot(tray+Vector3.UP*.12,.071,.047,_edge,false)
	# Local planted pots and tiered broad evergreens frame the windows without
	# putting any collision in the trail. Snow clings above the darker foliage.
	for side:float in [-1.,1.]:
		for j in 2:
			var base:=Vector3(side*(w*.5+.39),.19,1.70-j*2.49)
			_pot(base,.29,.39,colors[(j+2)%4],false)
			_boughs(base+Vector3.UP*.18,.97+j*.47,north)
		_boughs(Vector3(side*(w*.5+.27),2.32,.26),.77,north)
		for j in 5:
			var at:=Vector3(side*(w*.5+.32),1.61-j*.23,1.12+.14*sin(j*1.13))
			_leaf_blade(at,.38+.04*j,side*.28+j*.44,j%3==0)

	# An evergreen layer over the eaves gives these shops their own little
	# woodland canopy; keep trunks behind the porch and branches off the road.
	var grove_side:= -1.0 if north else 1.0
	for k in 2:
		var p:=Vector3(grove_side*(3.38-k*.44),0.,-1.27-k*.91)
		var world:=_frame*p
		p.y=terrain.land_face_y(world.x,world.z)-world.y
		_boughs(p,3.85-k*.51,k%2==0)
		for limb in 4:
			var q:=p+Vector3(-grove_side*(.21+.27*limb),2.87+.20*sin(limb*.75),.14+.35*limb)
			_leaf_blade(q,1.38-.12*limb,limb*.86,limb%2==0)

## The stone sidewalk winds past the entries independently of the main trail.
## Every vertex follows the native height field. No new collision steps.
func _walk(terrain,first:int)->void:
	var points:Array[Vector3]=[]
	for i in range(first,first+4):
		var r:Array=MARKET_ROWS[i]
		var at:Vector3=r[0]
		var f:=Basis(Vector3.UP,float(r[1]))*Vector3.BACK
		points.append(at+f*WALK_OFFSET)
	# Extend past the first and last front so the ribbon tapers into snow.
	points.push_front(points[0]+(points[0]-points[1]).normalized()*2.25)
	points.append(points[-1]+(points[-1]-points[-2]).normalized()*2.25)
	var centerline:Array[Vector3]=[]
	for k in range(points.size()-1):
		var a:=points[maxi(0,k-1)]
		var b:=points[k]
		var c:=points[k+1]
		var d:=points[mini(k+2,points.size()-1)]
		var n:=ceili(b.distance_to(c)/.58)
		for j in n:
			centerline.append(b.cubic_interpolate(c,a,d,float(j)/n))
	centerline.append(points[-1])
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
			var h:float=terrain.land_face_y(at.x,at.y)
			vertices.append(Vector3(at.x,h+.037,at.y))
	for i in range(centerline.size()-1):
		for j in 4:
			var k:=i*5+j
			for index in [k,k+1,k+5,k+1,k+6,k+5]:
				var p:=vertices[index]
				walk.set_uv(Vector2(p.x,p.z)*.57)
				walk.add_vertex(p)
	walk.generate_normals()
	var mi:=MeshInstance3D.new()
	mi.name="SouthMarketWalk" if first==0 else "NorthMarketWalk"
	mi.mesh=walk.commit()
	mi.material_override=MATERIALS.snowy(MATERIALS.stone_texture(),.68,.28,Color("#c9b7a4"),true,.87,1.11)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _winding_joins(terrain) -> void:
	var mat:=MATERIALS.snowy(MATERIALS.stone_texture(),.62,.31,Color("#c6b8a6"),true,.88,.98)
	for route:Array in PLAN.SOUTH_JOIN+PLAN.NORTH_JOIN:
		var mesh:=SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces:=PackedVector3Array()
		var sides:=PackedVector3Array()
		for j in route.size():
			var knot:Vector3=route[j]
			var a:Vector3=route[maxi(0,j-1)]
			var b:Vector3=route[mini(route.size()-1,j+1)]
			var near:float=terrain.land_face_y(knot.x,knot.z)
			if j==0 or j==route.size()-1:
				knot.y=clampf(near,knot.y-.10,knot.y+.10)+.009
			var side:Vector3=(b-a).slide(Vector3.UP).normalized().cross(Vector3.UP)
			sides.append(knot-side*1.33)
			sides.append(knot+side*1.33)
		for j in route.size()-1:
			var a:=j*2
			var q:=[sides[a],sides[a+1],sides[a+3],sides[a+2]]
			if (q[2]-q[0]).cross(q[1]-q[0]).dot(Vector3.UP)<0.:q=[q[0],q[3],q[2],q[1]]
			for k in [0,1,2,0,2,3]:
				var p:Vector3=q[k]
				faces.append(p)
				mesh.set_uv(Vector2(p.x,p.z)*.54);mesh.add_vertex(p)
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
	var roof:=BUILDINGS.roof(w,d,rise,hang,.39,tile)
	# Bake the shared Architecture roof's tile, underlay and ornaments into
	# each material batch rather than keeping dozens of small draw calls.
	for node in roof.get_children():
		var part:=node as MeshInstance3D
		if not part or not part.mesh:continue
		var mat:Material=part.get_active_material(0)
		if mat is ShaderMaterial and mat!=tile:
			mat=_edge if part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else tile
		_append(part.mesh,mat,Transform3D(Basis.IDENTITY,at)*part.transform)
	roof.free()
	var width:float=w+hang*2.
	var depth:float=d+hang*2.
	var ridge:float=maxf(width-depth,width*.25)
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

func _lantern(at:Vector3,glow:bool)->void:
	_box(at+Vector3.UP*.30,Vector3(.044,.41,.04),_edge)
	_pot(at,.18,.32,_lit,false)
	for h in [-.179,.179]:
		_pot(at+Vector3.UP*h,.096,.065,_edge,false)
	if glow:
		var light:=OmniLight3D.new()
		light.position=_frame*(at-Vector3.FORWARD*.14)
		light.light_color=Color("#ffac52")
		light.light_energy=.72
		light.omni_range=4.7
		light.shadow_enabled=false
		add_child(light)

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
	leaf.radial_segments=6
	leaf.rings=3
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
	jar.radial_segments=10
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
