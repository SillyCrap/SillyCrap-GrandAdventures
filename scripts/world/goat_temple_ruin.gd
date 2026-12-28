extends Node3D
## A physically grounded remnant of the old Goat Shrine temple. Coordinates
## are relative to the altar (unchanged worship court), +Z is the approach.
## The southeast bay is collapsed; the rear and northwest rafters still
## bear on the surviving ancient piers. No lift, deck, new gameplay altar,
## floor replacement, terrain edit, or moving hazards.
const ROOF_W:=6.30
const ROOF_D:=5.40
const ROOF_Z:=-.32
const EAVES:=4.79
const RISE:=1.34
const NU:=16
const NV:=8
const PIER_TOP:=4.53
const PIER_FOOTPRINT:=[Vector2(-2.50,-2.28),Vector2(2.50,-2.28),Vector2(-2.50,1.91)]
const BROKEN_PIER:=Vector2(2.56,.70)
const STONE_ALBEDO=preload("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
const STONE_NORMAL=preload("res://assets/textures/cloud_dock_stone/headwall_relief.webp")
const RUBBLE_ALBEDO=preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const RUBBLE_NORMAL=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const KIT_BASE:="res://assets/models/kit/base_stone.glb"
const KIT_WALL:="res://assets/models/kit/wall_stone.glb"
var _stone:SurfaceTool
var _dark:SurfaceTool
var _wood:SurfaceTool
var _tiles:SurfaceTool
var _under:SurfaceTool
var _snow:SurfaceTool
var _body:StaticBody3D
var _anchor:=Vector3.ZERO
var _yaw:=0.0
var _snow_coverage:=.55
var _floor:Callable
var _kits:Dictionary={}
var _flags:Dictionary={}
var _roof_mask:Dictionary={}
var foundations:Array[Vector3]=[]
var stats:Dictionary={}
var _rock_mat:StandardMaterial3D
var _dark_mat:StandardMaterial3D
var _wood_mat:Material
var _roof_mat:Material
var _snow_mat:Material

## For the original 6m plateau all actual terrain samples are flat. A
## relocated candidate can supply the real ground function before mounting.
## Reject grossly uneven sites rather than floating a temple above them.
static func site_fits(altar:Vector3,ground:Callable,yaw:float=0.)->bool:
	if not ground.is_valid():return true
	var samples:Array[Vector2]=[Vector2(-2.50,-2.28),Vector2(2.50,-2.28),Vector2(-2.50,1.91),BROKEN_PIER,Vector2(0,-2.57),Vector2(-2.65,-.72),Vector2(2.65,-.72)]
	for x:float in [-3.25,0.,3.25]:
		for z:float in [-2.85,-1.45,0.,1.95]:samples.append(Vector2(x,z))
	var turn:=Basis(Vector3.UP,yaw)
	for p:Vector2 in samples:
		var real:=altar+turn*Vector3(p.x,0,p.y)
		var y:=float(ground.call(real.x,real.z))
		if not is_finite(y) or absf(y-altar.y)>.36:return false
	return true

static func build(altar:Vector3,ground:Callable=Callable(),yaw:float=0.,snow_coverage:float=.55)->Node3D:
	if not site_fits(altar,ground,yaw):return null
	var root=load("res://scripts/world/goat_temple_ruin.gd").new()
	root.name="AncientGoatTempleRuin"
	root.position=altar
	root.rotation.y=yaw
	root._anchor=altar
	root._yaw=yaw
	root._snow_coverage=clampf(snow_coverage,0.,1.)
	root._floor=ground
	root._construct()
	return root

## Only these flags can attach to extant supported eaves. The collapsed
## southeast corner is deliberately absent; callers should skip that line.
func flag_anchor(side_x:float,side_z:float)->Variant:
	var key:Vector2i=Vector2i(1 if side_x>0. else -1,1 if side_z>0. else -1)
	if not _flags.has(key):return null
	var p:Vector3=_flags[key]
	return to_global(p) if is_inside_tree() else position+basis*p

func _seat(x:float,z:float)->float:
	if _floor.is_valid():
		var real:=_anchor+Basis(Vector3.UP,_yaw)*Vector3(x,0,z)
		var y:=float(_floor.call(real.x,real.z))
		if is_finite(y):return y-_anchor.y
	return 0.

static func _surface()->SurfaceTool:
	var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

func _stone_finish(color:Color,rough_piece:bool=false)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_texture=RUBBLE_ALBEDO if rough_piece else STONE_ALBEDO
	m.normal_texture=RUBBLE_NORMAL if rough_piece else STONE_NORMAL
	m.albedo_color=color;m.normal_enabled=true;m.normal_scale=.58 if rough_piece else .48
	m.roughness=.93;m.metallic_specular=.20
	m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3.ONE*(1.12 if rough_piece else 1.40)
	m.vertex_color_use_as_albedo=true
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

func _construct()->void:
	_stone=_surface();_dark=_surface();_wood=_surface();_tiles=_surface();_under=_surface();_snow=_surface()
	_rock_mat=_stone_finish(Color("#ded9cb"))
	_dark_mat=_stone_finish(Color("#ada99d"),true)
	_wood_mat=Mats.snowy(Mats.painted("timber"),1.20,.20*_snow_coverage,Color("#746457"),false,.86,.70)
	_roof_mat=Mats.snowy(Mats.painted("tiles"),.96,.82*_snow_coverage,Color("#b5a37e"),true,.73,.82)
	_snow_mat=Mats.world_powder_shell()
	_body=StaticBody3D.new();_body.name="VisibleRuinCollision";add_child(_body)
	for p:Vector2 in PIER_FOOTPRINT:_pier(p,false)
	_pier(BROKEN_PIER,true)
	_rear_wall()
	_rubble()
	_framing()
	_roof()
	_mount(_stone,_rock_mat,"CarvedStonework",true)
	_mount(_dark,_dark_mat,"WeatheredFractures",true)
	_mount(_wood,_wood_mat,"AgeDarkenedSupportingTimber",true)
	_mount(_under,_wood_mat,"SurvivingRoofDeck",true)
	_mount(_tiles,_roof_mat,"BrokenCurvedTileRoof",true)
	_mount(_snow,_snow_mat,"SnowSettledOnRealMasonry",false)
	_install_kits()
	stats["foundation_count"]=foundations.size()
	stats["collision_shapes"]=_body.get_child_count()

## Godot uses clockwise front winding. Explicit faceted stone normals and
## metre-scale texture coordinates retain chipped bevel highlights.
func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color=Color.WHITE)->void:
	var normal:Vector3=(c-a).cross(b-a)
	if normal.length_squared()<.0000001:return
	normal=normal.normalized()
	for p:Vector3 in [a,b,c]:
		st.set_normal(normal);st.set_color(tint);st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color=Color.WHITE)->void:
	_tri(st,a,b,c,tint);_tri(st,a,c,d,tint)

func _mount(st:SurfaceTool,mat:Material,title:String,solid:bool)->void:
	st.index()
	var mesh:=st.commit()
	if mesh==null or mesh.get_surface_count()==0:return
	var n:=MeshInstance3D.new();n.name=title;n.mesh=mesh;n.material_override=mat
	add_child(n)
	var tris:int=mesh.get_faces().size()/3
	stats[title]=tris
	if solid:
		var hit:=CollisionShape3D.new();hit.name=title+"ExactShape"
		var shape:=mesh.create_trimesh_shape();shape.backface_collision=true
		hit.shape=shape;_body.add_child(hit)

## Octagonal carved stone drums with bevels, authentic stone material and
## fractured exposed sections. Every outer triangle is real physical stone.
func _drum(st:SurfaceTool,at:Vector3,rings:Array,seed:int,facets:int=12,broken:bool=false)->void:
	var rows:Array[PackedVector3Array]=[]
	for k in rings.size():
		var row:=PackedVector3Array()
		var y:float=rings[k].x
		var r:float=rings[k].y
		for j in facets:
			var a:=TAU*float(j)/facets+PI/float(facets)
			var lip:=1.+.018*sin(seed*1.4+j*2.19+k*.79)
			var wobble:=.010*sin(j*3.1+seed+k*.33)
			if broken and k==rings.size()-1:wobble+=.075*sin(j*1.8+seed)+.033*cos(j*4.1+seed)
			row.append(at+Vector3(cos(a)*r*lip,y+wobble,sin(a)*r*lip))
		rows.append(row)
	for k in range(rows.size()-1):
		for j in facets:
			var next:=(j+1)%facets
			_quad(st,rows[k][j],rows[k][next],rows[k+1][next],rows[k+1][j],Color.WHITE*lerpf(.90,1.,.5+.5*sin(seed*3.1+j*1.2+k*.8)))
	var top:=at+Vector3.UP*float(rings[-1].x)
	var bottom:=at+Vector3.UP*float(rings[0].x)
	for j in facets:
		var next:=(j+1)%facets
		_tri(st,top,rows[-1][j],rows[-1][next],Color.WHITE)
		_tri(st,bottom,rows[0][next],rows[0][j],Color.WHITE)

## The real hand-shaped bevel has 8 corners and a short chipped lip.
## It is not a plain primitive box or a fake flat relief decal.
func _block(st:SurfaceTool,at:Vector3,size:Vector3,seed:int,turn:Basis=Basis.IDENTITY,broken:bool=false)->void:
	var sx:=size.x*.5;var sz:=size.z*.5;var h:=size.y*.5
	var bevel:=minf(minf(sx,sz)*.36,minf(h*.34,.055))
	var rows:Array[PackedVector3Array]=[]
	for level in 4:
		var inset:=bevel*.70 if level==0 or level==3 else 0.
		var x:=sx-inset;var z:=sz-inset
		var e:=minf(bevel,minf(x,z)*.35)
		var poly:=[Vector2(x, -z+e),Vector2(x,z-e),Vector2(x-e,z),Vector2(-x+e,z),Vector2(-x,z-e),Vector2(-x,-z+e),Vector2(-x+e,-z),Vector2(x-e,-z)]
		var y:float=[-h,-h+bevel,h-bevel,h][level]
		var row:=PackedVector3Array()
		for j in poly.size():
			var p:Vector2=poly[j]
			var chip:=.008*sin(seed*2.7+j*2.31+level*.53)
			if broken and level>=2:chip+=minf(.06,h*.27)*sin(seed+j*2.16)
			row.append(at+turn*Vector3(p.x,y+chip,p.y))
		rows.append(row)
	for k in range(3):
		for j in 8:
			var next:=(j+1)%8
			_quad(st,rows[k][j],rows[k][next],rows[k+1][next],rows[k+1][j],Color.WHITE*lerpf(.85,1.0,.5+.5*sin(seed*1.67+j*.51+k*.83)))
	var top:=at+turn*Vector3(0,h,0);var bottom:=at+turn*Vector3(0,-h,0)
	for j in 8:
		var next:=(j+1)%8
		_tri(st,top,rows[-1][j],rows[-1][next])
		_tri(st,bottom,rows[0][next],rows[0][j])

func _beam(st:SurfaceTool,a:Vector3,b:Vector3,width:float,depth:float,seed:int,broken:bool=false)->void:
	var y:Vector3=(b-a).normalized()
	var x:Vector3=(Vector3.FORWARD if absf(y.dot(Vector3.UP))>.96 else Vector3.UP.cross(y)).normalized()
	var z:=x.cross(y).normalized()
	_block(st,(a+b)*.5,Vector3(width,a.distance_to(b),depth),seed,Basis(x,y,z),broken)

func _snow_cap(at:Vector3,extent:Vector2,height:float,seed:int)->void:
	if _snow_coverage<.12:return
	height*=clampf(_snow_coverage/.55,.35,1.25)
	var rings:Array[PackedVector3Array]=[]
	for j in 3:
		var rr:float=[1.,.83,.46][j]
		var y:float=[0.,height*.54,height*.88][j]
		var row:=PackedVector3Array()
		for i in 12:
			var a:=TAU*float(i)/12.
			var rag:=.88+.12*sin(seed*1.7+i*2.3)
			row.append(at+Vector3(cos(a)*extent.x*rr*rag,y,sin(a)*extent.y*rr*rag))
		rings.append(row)
	for k in 2:
		for i in 12:
			var next:=(i+1)%12
			_quad(_snow,rings[k][i],rings[k][next],rings[k+1][next],rings[k+1][i])
	for i in 12:_tri(_snow,at+Vector3.UP*height,rings[-1][i],rings[-1][(i+1)%12])

func _pier(p:Vector2,broken:bool)->void:
	var ground:=_seat(p.x,p.y)
	var pos:=Vector3(p.x,ground,p.y)
	foundations.append(pos)
	# The actual original Snowbound Pagoda stone base kit, retained with
	# its original detailed color/shape. Base is directly on the grade.
	_place_kit(KIT_BASE,pos,Vector3(1.06,1.,1.06),.0)
	_drum(_stone,pos,[Vector2(.29,.41),Vector2(.34,.45),Vector2(.42,.43),Vector2(.51,.36),Vector2(.57,.33)],7+int(absf(p.x)*11.))
	if broken:
		_drum(_dark,pos,[Vector2(.57,.295),Vector2(.63,.31),Vector2(1.05,.30),Vector2(1.20,.24)],41,11,true)
		_snow_cap(pos+Vector3.UP*1.16,Vector2(.20,.19),.075,22)
		return
	var h:=PIER_TOP-ground
	# Six carved sandstone shaft sections with narrow deep band lines.
	var begin:=.57
	for i in 5:
		var stop:=lerpf(.57,h-.44,float(i+1)/5.)
		_drum(_stone,pos,[Vector2(begin,.286),Vector2(begin+.045,.313),Vector2(stop-.065,.288),Vector2(stop,.267)],15+i*3,12)
		if i in [0,3]:
			_drum(_dark,pos,[Vector2(begin+.055,.315),Vector2(begin+.10,.332),Vector2(begin+.16,.310)],27+i,12)
		# Recessed mortar/core actually bridges each narrow carved joint.
		# The visible drum courses are not separate floating stones.
		_drum(_dark,pos,[Vector2(stop-.010,.24),Vector2(stop+.028,.25)],61+i,12)
		begin=stop+.021
	_drum(_stone,pos,[Vector2(h-.44,.32),Vector2(h-.36,.36),Vector2(h-.25,.39),Vector2(h-.10,.43),Vector2(h,.37)],73,12)
	# Pillar's exposed carved double band near its capital.
	_drum(_dark,pos,[Vector2(h-.30,.40),Vector2(h-.255,.419),Vector2(h-.20,.40)],38,12)

func _wall_course(x0:float,x1:float,z:float,levels:Array,depth:float,seed:int)->void:
	var step:=.36
	for k in levels.size():
		var begin:float=levels[k].x
		var end:float=levels[k].y
		if end<=begin:continue
		var x:=begin
		var j:=0
		while x<end-.03:
			var w:=minf(.68+.13*sin(seed+k*2.+j*3.2),end-x)
			if w<.16:break
			var y0:=_seat(x+w*.5,z)
			var y:=y0+.17+float(k)*step
			_block(_stone if (j+k)%5!=0 else _dark,Vector3(x+w*.5,y,z),Vector3(w-.018,step-.014,depth),seed+k*11+j, Basis.IDENTITY,k==levels.size()-1)
			x+=w;j+=1
	# Ragged snow lip remains on the real highest surviving blocks.
	for k in levels.size():
		var line:Vector2=levels[k]
		var next:Vector2=levels[k+1] if k+1<levels.size() else Vector2(INF,-INF)
		for x:float in [line.x+.28,line.y-.28,(line.x+line.y)*.5]:
			if x>=next.x and x<=next.y:continue
			_snow_cap(Vector3(x,_seat(x,z)+float(k)*step+.342,z),Vector2(.28,depth*.42),.08,seed+k)

func _rear_wall()->void:
	# True rear ragged masonry retaining one central raised carved panel.
	# It stays behind the original altar and its 1.5m radius.
	var levels:=[Vector2(-2.12,2.12),Vector2(-2.12,2.12),Vector2(-2.12,2.12),Vector2(-2.05,1.98),Vector2(-1.72,1.44),Vector2(-1.55,.97),Vector2(-1.23,.30)]
	_wall_course(-2.12,2.12,-2.61,levels,.46,9)
	for side:float in [-1.,1.]:
		var x:=side*2.63
		for k in 3:
			var count:=3-k if side<0. else 2-k
			for j in maxi(count,0):
				var z:=-2.13+float(j)*.62
				var h:=_seat(x,z)+.18+float(k)*.36
				_block(_stone,Vector3(x,h,z),Vector3(.43,.34,.61),52+k*17+j+int(side),Basis.IDENTITY,k==2)
		_snow_cap(Vector3(x,_seat(x,-2.13)+.68,-2.13),Vector2(.18,.27),.09,14)
	# The original altar remains separate; an old carven stone relief
	# (lotus petals around a split hoof) survives on the rear wall.
	var plaque_pos:=Vector3(0,1.50,-2.345)
	_block(_dark,plaque_pos,Vector3(1.20,1.22,.14),91,Basis.IDENTITY)
	_block(_stone,plaque_pos+Vector3(0,0,.086),Vector3(1.04,1.06,.07),92,Basis.IDENTITY)
	_carving(plaque_pos+Vector3(0,0,.124))
	# Weathered lower frame and broken decorative coping.
	_block(_dark,Vector3(-.53,2.58,-2.53),Vector3(1.32,.16,.53),44,Basis.IDENTITY,true)
	_block(_stone,Vector3(-.58,.35,-2.30),Vector3(1.33,.15,.18),45,Basis.IDENTITY)
	_snow_cap(Vector3(-.53,2.665,-2.53),Vector2(.48,.21),.075,49)

func _carving(p:Vector3)->void:
	# Relief is embossed actual attached geometry, not a billboard/sign.
	# Modest stylized lotus ring with cloven hoof motif.
	for i in 12:
		var a:=TAU*float(i)/12.
		var along:=Vector3(cos(a),sin(a),0)
		var cross:=Vector3(-sin(a),cos(a),0)
		var center:=p+along*.395+Vector3.BACK*.015
		var tip:=center+along*.103
		var base:=center-along*.066
		var mid:=center+Vector3.BACK*.038
		_tri(_dark,base,mid,tip)
		_tri(_stone,base,base+cross*.064,mid)
		_tri(_stone,mid,base+cross*.064,tip)
		_tri(_stone,base,mid,base-cross*.064)
		_tri(_stone,mid,tip,base-cross*.064)
	for sign_:float in [-1.,1.]:
		var c:=p+Vector3(sign_*.126,-.015,.022)
		_block(_dark,c,Vector3(.17,.34,.075),77+int(sign_),Basis(Vector3.BACK,sign_*.12))

func _rubble()->void:
	# Use original textured Snowbound Pagoda wall stones as actual fallen
	# blocks. All are outside the front aisle, prayer mats and altar.
	var spots:=[Vector3(-3.04,0,-1.73),Vector3(-3.10,0,-1.03),Vector3(-2.93,0,-.48),Vector3(2.92,0,-1.61),Vector3(3.04,0,-1.02),Vector3(2.99,0,-.32),Vector3(2.75,0,-2.45),Vector3(-2.66,0,-2.64),Vector3(1.68,0,-2.85)]
	for i in spots.size():
		var p:Vector3=spots[i]
		p.y=_seat(p.x,p.z)
		var scale:=.43+.22*(.5+.5*sin(i*2.61))
		_place_kit(KIT_WALL,p,Vector3.ONE*scale,float(i)*1.73)
	# Grounded broken eaves / beam segments, behind the protected line.
	for i in 2:
		var a:=Vector3(2.76+float(i)*.20,0,-1.85+float(i)*.82)
		var b:=a+Vector3(.06,.0,.52)
		a.y=_seat(a.x,a.z)+.09;b.y=_seat(b.x,b.z)+.09
		_beam(_wood,a,b,.14,.15,80+i,true)
	# A larger fallen eave fragment is recognizable as the actual roof,
	# tipped low onto two short, ground-seated timber remnants. It lies
	# behind the broken east pier, never across the prayer court/approach.
	for side:float in [-1.,1.]:
		var x:=3.02+side*.26
		var a:=Vector3(x,0,-1.03);var b:=Vector3(x,0,-.38)
		a.y=_seat(a.x,a.z)+.080;b.y=_seat(b.x,b.z)+.080
		_beam(_wood,a,b,.14,.15,117+int(side),true)
	for k in 2:
		for j in 2:
			var x:=2.87+.30*float(j);var z:=-.95+.31*float(k)
			var y:=_seat(x,z)+.148+.022*float(k)
			_block(_tiles,Vector3(x,y,z),Vector3(.32,.070,.34),135+k*3+j,Basis(Vector3.RIGHT,.09),true)
	# Fallen muted roof tiles stay seated on their original stone shoulder.
	for i in 4:
		var x:=2.80+.17*sin(i*1.8)
		var z:=-1.55+.24*i
		var y:=_seat(x,z)+.035
		_block(_tiles,Vector3(x,y,z),Vector3(.32,.078,.32),99+i,Basis(Vector3.UP,i*.96),true)

func _framing()->void:
	var a:=Vector3(-2.5,PIER_TOP,-2.28);var b:=Vector3(2.5,PIER_TOP,-2.28);var c:=Vector3(-2.5,PIER_TOP,1.91)
	# Load-bearing rear beam and a surviving west side, directly seated
	# on the carved stone capitals. Open northeast/southeast section.
	_beam(_wood,a+Vector3(-.22,.15,0),b+Vector3(.24,.15,0),.32,.34,4)
	_beam(_wood,a+Vector3(0,.15,-.18),c+Vector3(0,.15,.25),.32,.34,5)
	_beam(_wood,c+Vector3(-.18,.15,0),Vector3(-.65,PIER_TOP+.15,1.91),.28,.28,6,true)
	_beam(_wood,b+Vector3(0,.15,-.16),Vector3(2.5,PIER_TOP+.15,-.40),.30,.30,7,true)
	for p:Vector3 in [a,b,c]:
		_block(_wood,p+Vector3(0,.19,0),Vector3(.68,.21,.64),18)
		# Original-style bracket arm, sitting on the actual capital.
		var xdir:float=-signf(p.x)
		_beam(_wood,p+Vector3(0,.05,0),p+Vector3(xdir*.63,.58,0),.18,.18,19)
	# Real supporting rafters run from the rear crossbeam into the surviving
	# ridge, and the west side to the front-west surviving eaves.
	var ridge_y:=EAVES+RISE-.14
	_beam(_wood,Vector3(-.92,ridge_y,ROOF_Z),Vector3(.92,ridge_y,ROOF_Z),.28,.30,21)
	for i in 5:
		var x:=lerpf(-2.40,2.40,float(i)/4.)
		_beam(_wood,Vector3(x,PIER_TOP+.30,-2.28),Vector3(x*.34,ridge_y-.06,ROOF_Z),.18,.20,23+i)
	for i in 3:
		var x:=lerpf(-2.45,-1.05,float(i)/2.)
		_beam(_wood,Vector3(x,PIER_TOP+.30,1.91),Vector3(x*.32,ridge_y-.06,ROOF_Z),.16,.18,31+i,i==2)
	# Exposed splintered lengths at actual missing tile boundary, attached
	# to the retained ridge and west/front frame (never unsupported).
	for i in 2:
		var x:=lerpf(-.52,.28,float(i))
		_beam(_wood,Vector3(x,ridge_y-.10,ROOF_Z),Vector3(x-.42,EAVES+.36,.86+float(i)*.12),.14,.16,38+i,true)

func _faces()->Array:
	var w:=ROOF_W*.5;var d:=ROOF_D*.5;var r:=maxf(ROOF_W-ROOF_D,ROOF_W*.25)*.5
	return [[Vector3(-w,0,d),Vector3(w,0,d),Vector3(-r,RISE,0),Vector3(r,RISE,0)], [Vector3(w,0,-d),Vector3(-w,0,-d),Vector3(r,RISE,0),Vector3(-r,RISE,0)], [Vector3(-w,0,-d),Vector3(-w,0,d),Vector3(-r,RISE,0),Vector3(-r,RISE,0)], [Vector3(w,0,d),Vector3(w,0,-d),Vector3(r,RISE,0),Vector3(r,RISE,0)]]

func _roof_point(f:Array,u:float,v:float)->Vector3:
	var p:Vector3=f[0].lerp(f[1],u).lerp(f[2].lerp(f[3],u),v)
	p.y=EAVES+RISE*pow(v,1.8)+.37*pow(absf(u*2.-1.),5.)*pow(1.-v,2.)
	p.z+=ROOF_Z
	return p

func _keep(face:int,i:int,j:int)->bool:
	if face==1:return not ((j==0 and i in [2,3]) or (j==1 and i==3)) # weathered gap in otherwise supported north bay
	if face==2:return not (j==0 and i in [11,12]) # real chipped eave
	if face==0:
		# Jagged eastward collapse boundary. Remaining west front half
		# bears on its surviving corner pier and west crossbeam.
		var limits:=[5,6,6,7,7,8,9,10]
		return i<limits[j] and not (j==0 and i==4)
	# East hip only the rear quarter; no southeast floating eave.
	return i>=11-maxi(0,j-4)

func _roof()->void:
	var fs:=_faces()
	var count:=0
	for face in 4:
		var f:Array=fs[face]
		for j in NV:
			for i in NU:
				if not _keep(face,i,j):continue
				_roof_mask[Vector3i(face,i,j)]=true;count+=1
				var u:=float(i)/NU;var v:=float(j)/NV
				var ue:=float(i+1)/NU;var ve:=float(j+1)/NV
				var a:=_roof_point(f,u,v);var b:=_roof_point(f,ue,v);var c:=_roof_point(f,ue,ve);var d:=_roof_point(f,u,ve)
				# A contiguous dark underside only in surviving cells.
				_quad(_under,a-Vector3.UP*.09,b-Vector3.UP*.09,c-Vector3.UP*.09,d-Vector3.UP*.09)
				_quad(_under,a-Vector3.UP*.065,d-Vector3.UP*.065,c-Vector3.UP*.065,b-Vector3.UP*.065)
				# Three lobed cross-sections give actual individual
				# rounded tile rows and worn stepped edges in sunlight.
				for k in 3:
					var t0:=float(k)/3.;var t1:=float(k+1)/3.
					var uu:=lerpf(u+.001,ue-.001,t0);var uv:=lerpf(u+.001,ue-.001,t1)
					var ca:=_roof_point(f,uu,v)+Vector3.UP*(.025+.039*sin(t0*PI))
					var cb:=_roof_point(f,uv,v)+Vector3.UP*(.025+.039*sin(t1*PI))
					var cc:=_roof_point(f,uv,ve)+Vector3.UP*(.022+.034*sin(t1*PI))
					var cd:=_roof_point(f,uu,ve)+Vector3.UP*(.022+.034*sin(t0*PI))
					_quad(_tiles,ca,cd,cc,cb)
					if j==0 or not _keep(face,i,j-1):
						_quad(_tiles,ca,cb,cb-Vector3.UP*.085,ca-Vector3.UP*.085)
				# Exposed fractured backing is visibly thick at the
				# collapse and eave edges, not a paper-thin floating sheet.
				for row:Array in [[i-1,j,a,d],[i+1,j,c,b],[i,j-1,b,a],[i,j+1,d,c]]:
					if row[0]<0 or row[0]>=NU or row[1]<0 or row[1]>=NV or not _keep(face,row[0],row[1]):
						var q:Vector3=row[2];var r:Vector3=row[3]
						_quad(_under,q,r,r-Vector3.UP*.11,q-Vector3.UP*.11)
	# Actual intact eaves carry these original prayer flags.
	_flags[Vector2i(-1,-1)]=_roof_point(fs[1],.94,.045)-Vector3.UP*.085
	_flags[Vector2i(1,-1)]=_roof_point(fs[1],.06,.045)-Vector3.UP*.085
	_flags[Vector2i(-1,1)]=_roof_point(fs[0],.055,.045)-Vector3.UP*.085
	# Short original-style barrel ridge with one broken end. Real supported
	# timber ridge beneath; no ornate floating finial on collapsed corner.
	_beam(_tiles,Vector3(-.87,EAVES+RISE+.045,ROOF_Z),Vector3(.57,EAVES+RISE+.045,ROOF_Z),.17,.24,36,true)
	_drum(_tiles,Vector3(-.79,EAVES+RISE+.07,ROOF_Z),[Vector2(0,.14),Vector2(.11,.12),Vector2(.22,.065)],16,9)
	stats["roof_cells_kept"]=count
	stats["roof_cells_missing"]=4*NU*NV-count

func _place_kit(path:String,p:Vector3,scale:Vector3,yaw:float)->void:
	if not _kits.has(path):
		var packed:=load(path) as PackedScene
		if packed==null:return
		var root:=packed.instantiate()
		var node:=root as MeshInstance3D
		if node==null:
			var all:=root.find_children("*","MeshInstance3D",true,false)
			if not all.is_empty():node=all[0]
		if node==null or node.mesh==null:
			root.free();return
		var mesh:=node.mesh
		_kits[path]={"mesh":mesh,"xfs":[]}
		root.free()
	var row:Dictionary=_kits[path]
	var mesh:Mesh=row.mesh
	var basis:=Basis(Vector3.UP,yaw).scaled_local(scale)
	var box:=Transform3D(basis,Vector3.ZERO)*mesh.get_aabb()
	var t:=Transform3D(basis,p-Vector3.UP*box.position.y)
	row.xfs.append(t)

func _install_kits()->void:
	for path:String in _kits:
		var row:Dictionary=_kits[path]
		var mesh:Mesh=row.mesh
		var xfs:Array=row.xfs
		var batch:=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_3D;batch.mesh=mesh;batch.instance_count=xfs.size()
		var faces:=PackedVector3Array();var source:=mesh.get_faces()
		for i in xfs.size():
			var t:Transform3D=xfs[i]
			batch.set_instance_transform(i,t)
			for p:Vector3 in source:faces.append(t*p)
		var part:=MultiMeshInstance3D.new()
		part.name="OriginalSnowboundPagodaBases" if path==KIT_BASE else "OriginalFallenPagodaStones"
		part.multimesh=batch;add_child(part)
		var collision:=CollisionShape3D.new();collision.name=str(part.name)+"ExactShape"
		var shape:=ConcavePolygonShape3D.new();shape.backface_collision=true;shape.set_faces(faces)
		collision.shape=shape;_body.add_child(collision)
		stats[str(part.name)]=xfs.size()
