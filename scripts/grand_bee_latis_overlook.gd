@tool
extends Node3D
## Dormant in the campaign. Only an opted-in offline developer visit can
## open the real threshold and step onto its safe test apron.
const BRONZE := Color("#82603e")
const STONE := Color("#65605c")
const GOLD := Color("#cf9346")
const LIME := Color("#cfac74")
const TILE := Color("#40534d")
const SKYLINE := Color("#716149")

var dev_gate_apron := false
## City arrival scene opts into this skyline without changing the earlier dev apron.
@export var grand_arrival_art := false
var honey_city_finish := false
const HONEY_FINISH := preload("res://scripts/bee_latis_honey_cascade.gd")
var honey_glazed_homes := 0
var honey_glazed_roofs := 0
var honey_glazed_rocks := 0
var _gate_mesh: MeshInstance3D
var _gate_body: StaticBody3D
var _gate_metal: SurfaceTool

var _rock:SurfaceTool
var _built:SurfaceTool
var _warm:SurfaceTool
var _fall:SurfaceTool
var _cloud:SurfaceTool
const CLOSED_ROOM:=preload("res://scripts/visual/closed_room.gd")
var _sealed_galleries:=CLOSED_ROOM.new()

func _ready() -> void:
	_gate_metal=_surface()
	_rock=_surface()
	_built=_surface()
	_warm=_surface()
	_fall=_surface()
	_cloud=_surface()
	_threshold()
	_finish(_gate_metal,"CarvedGateScreen",.83)
	_gate_mesh = get_node("CarvedGateScreen") as MeshInstance3D
	if dev_gate_apron:
		_build_dev_apron()
	if grand_arrival_art:
		_grand_city()
	else:
		_city()
	_cloudbanks()
	_sealed_galleries.install(self)
	_finish(_rock,"CaveFrameAndIslands",.98)
	_finish(_built,"TieredEavesAndCarvedHoneycomb",.83)
	_finish(_warm,"GlazedAmberAndWindowGlow",.59,.24)
	_finish(_fall,"HoneyCascades",.36,.30)
	_finish(_cloud,"LowCloudBanks",1.0,.18)

func _surface() -> SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st

func _finish(st:SurfaceTool,n:String,r:float,emission:=0.0) -> void:
	st.generate_normals()
	if honey_city_finish and n=="HoneyCascades":
		st.index()
	var inst:=MeshInstance3D.new()
	inst.name=n
	inst.mesh=st.commit()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=r
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if emission>0:
		m.emission_enabled=true
		m.emission=Color("#f9c883")
		m.emission_energy_multiplier=emission
	var honey_trim := honey_city_finish and n in ["CarvedComb","HoneyFinialsAndLanterns"]
	if honey_city_finish and n=="HoneyCascades":
		var syrup:=ShaderMaterial.new()
		syrup.shader=preload("res://shaders/bee_latis_honey_fluid.gdshader")
		inst.material_override=syrup
	elif grand_arrival_art and (n in ["CaveFrameAndIslands","TieredEavesAndCarvedHoneycomb","HoneyCascades"] or honey_trim):
		var coat:=ShaderMaterial.new()
		coat.shader=preload("res://shaders/bee_city_surface.gdshader")
		coat.set_shader_parameter("detail_map",preload("res://assets/textures/painted/rock.png") if n=="CaveFrameAndIslands" else preload("res://assets/textures/painted/timber.png"))
		coat.set_shader_parameter("meters_to_uv",.33 if n=="CaveFrameAndIslands" else .69)
		coat.set_shader_parameter("texture_strength",.87 if n=="CaveFrameAndIslands" else .62)
		coat.set_shader_parameter("flowing_honey",n=="HoneyCascades")
		coat.set_shader_parameter(&"honey_finish",honey_city_finish)
		coat.set_shader_parameter(&"batch_finish",1 if n=="CaveFrameAndIslands" else (2 if honey_trim else 0))
		coat.set_shader_parameter(&"surface_roughness",r if honey_city_finish else .88)
		inst.material_override=coat
	else:
		inst.material_override=m
	add_child(inst)

func _honey(color: Color, material_id: float) -> Color:
	return Color(color.r,color.g,color.b,material_id) if honey_city_finish else color


func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color) -> void:
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color) -> void:
	_tri(st,a,c,b,tint)
	_tri(st,a,d,c,tint)

func _ring(at:Vector3,radius:Vector2,sides:int,angle:=0.0) -> PackedVector3Array:
	var points:=PackedVector3Array()
	for i in sides:
		var a:=i*TAU/sides+angle
		points.append(at+Vector3(cos(a)*radius.x,0,sin(a)*radius.y))
	return points

func _walls(st:SurfaceTool,low:PackedVector3Array,hi:PackedVector3Array,tint:Color,seed:=3) -> void:
	for i in low.size():
		var j:=(i+1)%low.size()
		_quad(st,low[i],low[j],hi[j],hi[i],tint.lerp(tint.darkened(.35),.5+.36*sin(seed+i*1.2)))

func _cap(st:SurfaceTool,mid:Vector3,points:PackedVector3Array,tint:Color) -> void:
	for i in points.size():
		_tri(st,mid,points[(i+1)%points.size()],points[i],tint)

func _shaft(st:SurfaceTool,at:Vector3,r:Vector2,h:float,c:Color,top_scale:=1.0,sides:=6) -> void:
	var mid:=at+Vector3.UP*h
	var roof:=_ring(mid,r*top_scale,sides)
	var foot:=_ring(at,r,sides)
	_walls(st,foot,roof,c)
	if honey_city_finish and st==_rock:
		HONEY_FINISH.rock_glaze(_fall,[roof,foot],at.x*.83+at.z*.37,false)
		honey_glazed_rocks+=1
	_cap(st,mid,roof,c.lightened(.08))

func _beam(st:SurfaceTool,a:Vector3,b:Vector3,w:float,d:float,c:Color,cap_ends:=true) -> void:
	var axis:=(b-a).normalized()
	var cross:=axis.cross(Vector3.UP)
	if cross.length_squared()<.03:
		cross=Vector3.RIGHT
	cross=cross.normalized()*w*.5
	var third:=axis.cross(cross).normalized()*d*.5
	var low:=PackedVector3Array([a-cross-third,a+cross-third,a+cross+third,a-cross+third])
	var hi:=PackedVector3Array([b-cross-third,b+cross-third,b+cross+third,b-cross+third])
	_walls(st,low,hi,c)
	if cap_ends:
		_quad(st,hi[0],hi[1],hi[2],hi[3],c)
		_quad(st,low[3],low[2],low[1],low[0],c.darkened(.14))

func _solid_box(n:String,center:Vector3,size:Vector3) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=n
	body.position=center
	var box:=BoxShape3D.new()
	box.size=size
	var col:=CollisionShape3D.new()
	col.shape=box
	body.add_child(col)
	add_child(body)
	return body

func _threshold() -> void:
	# The scene has one supported approach and four explicit stops; no exits,
	# slips through the screen, teleport nodes, animation, or borrowed flags.
	_solid_box("OverlookBed",Vector3(0,-.43,2.15),Vector3(7.1,.86,9.4))
	_gate_body = _solid_box("ClosedBeeLatisGate",Vector3(0,3.05,-2.36),Vector3(6.0,6.1,.32))
	_solid_box("LeftCarvedShoulder",Vector3(-3.29,4,1.98),Vector3(.58,8,9.1))
	_solid_box("RightCarvedShoulder",Vector3(3.29,4,1.98),Vector3(.58,8,9.1))
	_solid_box("Backfill",Vector3(0,2,7.0),Vector3(7.1,4,.28))
	for i in 12:
		var z:=6.35-i*.76
		_beam(_built,Vector3(-3.53,-.13,z),Vector3(3.53,-.13,z),.72,.26,STONE.lightened(.09+.08*sin(i*1.67)))
		_beam(_built,Vector3(-3.01,-.04,z),Vector3(3.01,-.04,z),.46,.09,BRONZE.darkened(.22+.10*cos(i*3.01)))
	# Refraction isn't faked: silhouette is real geometry through narrow screen gaps.
	for i in 13:
		var x:=-2.75+i*.458
		var h:=3.36+1.98*sqrt(maxf(0.0,1.0-pow(x/3.0,2.0)))
		_beam(_gate_metal,Vector3(x,.1,-2.29),Vector3(x,h,-2.29),.11,.17,BRONZE.darkened(.38))
	for h:float in [.38,1.27,2.71]:
		_beam(_gate_metal,Vector3(-2.96,h,-2.24),Vector3(2.96,h,-2.24),.13,.16,BRONZE.darkened(.22))
	for side:float in [-1.0,1.0]:
		for i in 6:
			var y:=.66+i*.64
			_shaft(_rock,Vector3(side*(3.56+.30*cos(i*1.93)),y-.68,-2.19),Vector2(.98,.96),1.05,STONE.darkened(.18+sin(i*3.01)*.08),.85,5)
			_shaft(_rock,Vector3(side*(4.52+.38*sin(i*1.41)),y-.75,-3.15),Vector2(1.36,1.8),1.8,STONE.darkened(.32),.86,6)
		_beam(_built,Vector3(side*3.0,.0,-2.23),Vector3(side*3.0,3.47,-2.23),.30,.44,BRONZE)
		var lp:=Vector3(side*2.58,2.18,-1.96)
		_shaft(_warm,lp,Vector2(.19,.19),.40,GOLD,.91,8)
		_shaft(_built,lp+Vector3.DOWN*.09,Vector2(.24,.24),.075,TILE,1.0,8)
		_shaft(_built,lp+Vector3.UP*.39,Vector2(.25,.25),.16,BRONZE,.38,8)
	var before:=Vector3(-3.0,3.46,-2.21)
	for i in 8:
		var x:=-3.0+float(i+1)*.75
		var p:=Vector3(x,3.45+1.86*sqrt(maxf(0.0,1.0-pow(x/3.0,2.0))),-2.21)
		_beam(_built,before,p,.36,.48,BRONZE)
		_shaft(_rock,before.lerp(p,.5)+Vector3.DOWN*.12,Vector2(.69,1.31),.94,STONE,.91,5)
		before=p
	_hex_badge(Vector3(0,2.9,-2.10),.52,GOLD)
	_beam(_gate_metal,Vector3(-.07,2.80,-2.01),Vector3(.09,2.98,-2.01),.06,.09, Color("#fff0be"))

func open_development_gate() -> void:
	if not dev_gate_apron or not is_instance_valid(_gate_body):
		return
	_gate_body.collision_layer = 0
	_gate_body.collision_mask = 0
	_gate_mesh.hide()


func _build_dev_apron() -> void:
	# A fenced QA landing behind the actual gate. The skyline bridges remain scenic.
	_solid_box("DevApronFloor",Vector3(0,-.43,-4.53),Vector3(6.1,.86,4.22))
	for i in 5:
		var z := -2.63 - i * .82
		_beam(_built,Vector3(-3.05,-.13,z),Vector3(3.05,-.13,z),.79,.26,STONE.lightened(.12 + .061 * sin(i)))
	for x: float in [-2.93,2.93]:
		_solid_box("DevApronSideRail",Vector3(x,.72,-4.48),Vector3(.25,1.64,4.12))
		_beam(_built,Vector3(x,.94,-2.39),Vector3(x,.94,-6.57),.16,.18,BRONZE)
		for z: float in [-2.65,-3.84,-5.03,-6.45]:
			_beam(_built,Vector3(x,0,z),Vector3(x,1.04,z),.17,.17,BRONZE)
	_solid_box("DevApronEndRail",Vector3(0,.72,-6.48),Vector3(6.1,1.64,.22))
	_beam(_built,Vector3(-3.05,.94,-6.48),Vector3(3.05,.94,-6.48),.16,.18,BRONZE)
	for x: float in [-2.93,-1.46,0.,1.46,2.93]:
		_beam(_built,Vector3(x,0,-6.48),Vector3(x,1.04,-6.48),.17,.17,BRONZE)


func _hex_badge(at:Vector3,r:float,c:Color) -> void:
	var poly:=PackedVector3Array()
	for i in 6:
		var a:=i*TAU/6.0
		poly.append(at+Vector3(cos(a)*r,sin(a)*r,0))
	_cap(_gate_metal,at,poly,c)
	for i in 6:
		_beam(_gate_metal,poly[i],poly[(i+1)%6],r*.12,.06,BRONZE)

func _island(at:Vector3,r:Vector2,h:float,seed:int,catch_bowl:=false) -> Array[PackedVector3Array]:
	var ring_a:=_ring(at,r,13,.31)
	var ring_lip:=_ring(at+Vector3(.28,-h*.17,.08),r*.91,13,.31)
	var ring_b:=_ring(at+Vector3(.13,-h*.49,0),r*.76,13,.31)
	var ring_c:=_ring(at+Vector3(-.45,-h,0),r*.27,13,.31)
	for i in 13:
		var wobble:=.81+.23*sin(i*3.07+seed)
		var p:=at+(ring_a[i]-at)*wobble
		p.y+=sin(i*21.7+seed)*.34
		ring_a[i]=p
		var q:=at+(ring_lip[i]-at)*(.93+.12*cos(i*2.19+seed))
		q.y+=cos(i*2.7+seed)*h*.046
		ring_lip[i]=q
		ring_b[i].y+=cos(i*1.57+seed)*h*.09
		ring_c[i].y+=sin(i*.91+seed)*h*.07
	_walls(_rock,ring_lip,ring_a,STONE.lightened(.09),seed)
	_walls(_rock,ring_b,ring_lip,STONE,seed+3)
	_walls(_rock,ring_c,ring_b,SKYLINE.darkened(.12),seed)
	_cap(_rock,at,ring_a,STONE.lightened(.16))
	var rims: Array[PackedVector3Array] = [ring_a,ring_lip,ring_b,ring_c]
	if honey_city_finish:
		if not catch_bowl:
			HONEY_FINISH.rock_glaze(_fall,rims,float(seed)+at.x*.075+at.z*.19,true)
		honey_glazed_rocks+=1
	return rims

func _roof(at:Vector3,r:float,h:float) -> void:
	var upper:=_ring(at+Vector3.UP*h,Vector2.ONE*r*.58,8,PI*.125)
	var mid:=_ring(at+Vector3.UP*(h*.37),Vector2.ONE*r*.76,8,PI*.125)
	var lower:=_ring(at,Vector2.ONE*r,8,PI*.125)
	for i in 8:
		lower[i].y+=h*.23
	_walls(_built,lower,mid,_honey(TILE.darkened(.06),.44))
	_walls(_built,mid,upper,_honey(TILE,.44))
	_cap(_built,at+Vector3.UP*h,upper,_honey(TILE.lightened(.12),.44))
	for i in 8:
		var j:=(i+1)%8
		var e:=lower[i].lerp(lower[j],.5)+Vector3.DOWN*h*.22
		_beam(_built,lower[i],e,.08*r,.055*r,BRONZE,false)
		_beam(_built,e,lower[j],.08*r,.055*r,BRONZE,false)
		_beam(_built,lower[i],mid[i],.055*r,.050*r,BRONZE,false)

	if honey_city_finish and r >= .67:
		# Hang from the visible trim between corners, not through windows.
		var eaves := lower.duplicate()
		for i in eaves.size():
			eaves[i].y -= .105*h
		HONEY_FINISH.hive_glaze(_fall,eaves,at.x*.31+at.y*1.63+at.z*.74,r*.80,true)
		honey_glazed_roofs+=1

func _pagoda(at:Vector3,r:float,floors:int,seed:int) -> void:
	var base:=at
	var finial:=at
	for tier in floors:
		var width:=r*(1.0-.085*tier)
		var rise:=maxf(.70,width*.49)
		_tower_gallery(base,width,rise,tier,seed)
		_shaft(_built,base,Vector2.ONE*width*.83,.15,BRONZE,1.0,8)
		_roof(base+Vector3.UP*rise,width,rise*.62)
		# The next floor overlaps the roof core; divisions are not floating shells.
		finial=base+Vector3.UP*(rise*1.61)
		base.y+=rise*1.43
	var top:=finial
	_shaft(_warm,top,Vector2.ONE*r*.16,r*.48,GOLD,.12,6)
	_shaft(_warm,top+Vector3.UP*(r*.22),Vector2.ONE*r*.096,r*.66,GOLD,.055,6)


func _tower_gallery(base:Vector3,width:float,rise:float,tier:int,seed:int)->void:
	# Preserve the tapered octagonal drum, but give its six exposed
	# bays actual sightlines into one wax-and-timber gallery.
	var radius:=width*.75
	var lower:=_ring(base,Vector2.ONE*radius,8)
	var upper:=_ring(base+Vector3.UP*rise,Vector2.ONE*radius*.96,8)
	_cap(_built,base+Vector3.UP*rise,upper,LIME)
	for i in 8:
		var j:=(i+1)%8
		var floor_a:=lower[i]
		var floor_b:=lower[j]
		var lo_a:=floor_a.lerp(upper[i],.29)
		var lo_b:=floor_b.lerp(upper[j],.29)
		var hi_a:=floor_a.lerp(upper[i],.78)
		var hi_b:=floor_b.lerp(upper[j],.78)
		var face:=_honey(LIME.lerp(LIME.darkened(.24),.44+.33*sin(seed+i*1.2)),.61)
		_quad(_built,floor_a,floor_b,lo_b,lo_a,face)
		_quad(_built,hi_a,hi_b,upper[j],upper[i],face)
		if i in [5,6]:
			_quad(_built,lo_a,lo_b,hi_b,hi_a,face.darkened(.12))
			continue
		var a0:=lo_a.lerp(lo_b,.22)
		var b0:=lo_a.lerp(lo_b,.78)
		var a1:=hi_a.lerp(hi_b,.22)
		var b1:=hi_a.lerp(hi_b,.78)
		_quad(_built,lo_a,a0,a1,hi_a,face)
		_quad(_built,b0,lo_b,hi_b,b1,face)
		var direction:=((a0+b0)*.5-base).slide(Vector3.UP).normalized()
		var axis:=Basis(Vector3.UP,atan2(direction.x,direction.z))
		var ref:Vector3=(a0+a1+b0+b1)*.25
		var inset:=minf(.048,width*.018)
		_sealed_galleries.pane(ref-direction*inset,a1.distance_to(b1)-.005,.49*rise,
			i==1 and tier<2,axis)
		var jamb:=clampf(width*.043,.034,.21)
		for e in [[a0,a1],[b0,b1],[a0,b0],[a1,b1]]:
			_beam(_built,e[0]+direction*jamb*.29,e[1]+direction*jamb*.29,jamb,jamb*.89,BRONZE)
		_beam(_built,a0.lerp(b0,.50)+direction*.025,a1.lerp(b1,.50)+direction*.025,
			jamb*.67,jamb*.67,BRONZE.darkened(.21))
	_sealed_galleries.furnish(base+Vector3.UP*(rise*.50),Vector3(width*.88,rise,width*.88),
		2 if (tier+seed)%3==0 else 1)

func _comb(at:Vector3,r:float,seed:int) -> void:
	for i in 5:
		var stretch:float=[.62,.86,1.0,.91,.70][i]
		var middle:=at+Vector3.UP*(r*.49*i)
		_shaft(_built,middle,Vector2.ONE*r*stretch,r*.48,BRONZE,1.0,12)
		_shaft(_warm,middle+Vector3.UP*(r*.35),Vector2.ONE*r*(stretch+.04),r*.10,GOLD,1.0,12)
		for k in 5:
			var a:float=(k+1)*PI*.1667
			var p:=middle+Vector3(cos(a)*r*stretch,.24*r,sin(a)*r*stretch)
			p.z+=r*.06
			_hex_badge(p,r*.144,GOLD.darkened(.08+.07*cos(i*3.1+k+seed)))
	_roof(at+Vector3.UP*(r*2.41),r*.90,.41*r)
	_shaft(_warm,at+Vector3.UP*(r*2.80),Vector2.ONE*r*.12,r*.38,GOLD,.05,6)

func _falling(at:Vector3,w:float,depth:float,seed:int) -> void:
	if honey_city_finish:
		preload("res://scripts/bee_latis_honey_cascade.gd").append(_fall,at,w,depth,seed)
		return
	for rib in 6:
		var x:=at.x-w*.53+w*.212*rib
		var alpha:=.65+.28*sin(rib*1.32+seed)
		var start:=Vector3(x,at.y,at.z+.12*cos(float(rib)))
		for i in 4:
			var t:=i/4.0
			var t2:=(i+1)/4.0
			var a:=start+Vector3(w*.094*sin(t*3.1+rib),-t*depth,t*t*1.1)
			var b:=start+Vector3(w*.094*sin(t2*3.1+rib),-t2*depth,t2*t2*1.1)
			_beam(_fall,a,b,w*.16*(1.0-t*.54),.08,GOLD.lerp(Color("#fff0aa"),alpha*.30+t*.16),false)

func _span(a:Vector3,b:Vector3,n:int) -> void:
	var along:=b-a
	var across:=Vector3(-along.z,0,along.x).normalized()
	var last:=a
	for i in range(1,n+1):
		var f:=float(i)/n
		var p:=a.lerp(b,f)-Vector3.UP*(sin(f*PI)*along.length()*.069)
		_beam(_built,last,p,1.18,.16,BRONZE.darkened(.14))
		for side:float in [-1.0,1.0]:
			var off:=across*.63*side
			_beam(_built,last+off+Vector3.UP*.43,p+off+Vector3.UP*.43,.046,.057,BRONZE,false)
			if i%3==0:
				_beam(_built,p+off,p+off+Vector3.UP*.49,.082,.09,BRONZE)
		last=p

# Open wax cells are real recessed bowls, not decals or detached yellow disks.
func _wax_cell(at:Vector3,r:float,depth:float,seed:int)->void:
	var outer:=PackedVector3Array()
	var mouth:=PackedVector3Array()
	var back:=PackedVector3Array()
	for k in 6:
		var a:=TAU*float(k)/6.
		var p:=Vector3(cos(a),sin(a),0.)*r
		outer.append(at+p)
		mouth.append(at+p*.80+Vector3.BACK*.055*r)
		back.append(at+p*.62-Vector3.BACK*depth)
	for k in 6:
		var q:=(k+1)%6
		var tone:=Color("#cb8232").lerp(Color("#ffca6e"),.52+.28*sin(float(seed)+k*2.4))
		_quad(_built,outer[k],outer[q],mouth[q],mouth[k],_honey(tone,.18))
		_quad(_built,mouth[k],mouth[q],back[q],back[k],_honey(tone.darkened(.28+.11*sin(k)),.147))
		_tri(_built,at-Vector3.BACK*depth,back[k],back[q],_honey(Color("#7e4425"),.07))

func _wax_face(at:Vector3,r:float,cols:int,rows:int,seed:int)->void:
	for col in cols:
		for row in rows:
			if (col==0 or col==cols-1) and (row==0 or row==rows-1) and (row+col+seed)%3!=0:continue
			var x:=(col-(cols-1)*.5)*r*1.46
			var y:=(row-(rows-1)*.5+(.5 if col%2==1 else 0.))*r*1.69
			var z:=-.085*(x*x+y*y)+.06*sin(col+seed)
			var cell_pos:=at+Vector3(x,y,z)
			_wax_cell(cell_pos,r,r*.38,seed+col*13+row*7)
			if honey_city_finish and row==0 and r>.41 and (col+seed)%3==0:
				_edge_honey(cell_pos+Vector3(.18*r,-.70*r,.025),r,seed+col)

func _edge_honey(at: Vector3, r: float, seed: int) -> void:
	# Short rounded drips grow directly from the recessed wax comb lip.
	# Decorative faces keep their own silhouette; do not cover the stairs.
	var span:=r*(.52+.26*absf(sin(float(seed))))
	var neck:=_ring(at,Vector2(r*.20,r*.133),9,.19)
	var waist:=_ring(at+Vector3(.039,-span*.56,.021),Vector2(r*.103,r*.095),9,.19)
	var bead:=_ring(at+Vector3(.046,-span*.76,.032),Vector2(r*.116,r*.114),9,.19)
	var rounded:=_ring(at+Vector3(.053,-span*.92,.028),Vector2(r*.065,r*.070),9,.19)
	var syrup:=_honey(Color("#b46d1e"),.105)
	_walls(_built,neck,waist,syrup,seed)
	_walls(_built,waist,bead,syrup.lightened(.12),seed+1)
	_walls(_built,bead,rounded,syrup.lightened(.17),seed+3)
	_cap(_built,at+Vector3(.05,-span,.029),rounded,syrup.lightened(.25))


func _hive_pod(at:Vector3,r:float,h:float,seed:int)->void:
	# Woven radial courses, rounded high crown and lower lantern door.
	var profile:=[.50,.69,.84,.95,1.,1.,.97,.92,.82,.71,.54,.33,.065]
	var low:=_ring(at,Vector2.ONE*r*.48,16,.07)
	for i in profile.size():
		var y:=h*float(i+1)/profile.size()
		var scale_:float=profile[i]
		var recess:=_ring(at+Vector3.UP*(y-h*.056),Vector2.ONE*r*scale_*.975,16,.07)
		var bead:=_ring(at+Vector3.UP*y,Vector2.ONE*r*scale_,16,.07)
		if honey_city_finish and i==5:
			HONEY_FINISH.hive_glaze(_fall,bead,float(seed)+at.x*.14+at.z*.23,r)
			honey_glazed_homes+=1
		var straw:=_honey(Color("#b68449").lerp(Color("#d4ab68"),.40+.18*sin(i*2.13+seed)),.31)
		_walls(_built,low,recess,straw,seed+i)
		if i==7 and r>1.8:
			_pod_windows(recess,bead,straw.lightened(.14))
			# The visible upper alcove has one shelf and supply bench.
			# Keep this cheap across the skyline; the hive entrance is unchanged.
			var y0:=recess[0].y-.14
			var core:=Vector3(at.x,y0,at.z)
			var parts:=_sealed_galleries.furniture
			parts.box(core,Vector3(r*1.04,.08,r*.92),Color("#a77b48"))
			parts.box(core+Vector3(0,.22,-r*.29),Vector3(r*.95,.42,.28),Color("#966042"))
			parts.box(core+Vector3(0,.49,-r*.29),Vector3(r*1.02,.085,.36),Color("#c89557"))
			parts.box(core+Vector3(-r*.25,.65,-r*.30),Vector3(.25,.28,.23),Color("#dc9a43"))
			parts.box(core+Vector3(r*.20,.56,-r*.27),Vector3(.36,.12,.28),Color("#d5b48a"))
		else:
			_walls(_built,recess,bead,straw.lightened(.14),seed+i)
		low=bead
	_cap(_built,at+Vector3.UP*h,low,_honey(Color("#c99654"),.31))
	var mouth:=at+Vector3(0,h*.27,r*.976)
	_arch_window(mouth,.31*r,.30*r,Color("#523725"),Color("#e2af66"))


func _pod_windows(lower:PackedVector3Array,upper:PackedVector3Array,straw:Color)->void:
	for i in lower.size():
		var j:=(i+1)%lower.size()
		if i not in [3,5]:
			_quad(_built,lower[i],lower[j],upper[j],upper[i],straw)
			continue
		var a:=lower[i].lerp(lower[j],.06)
		var b:=lower[i].lerp(lower[j],.94)
		var c:=upper[j].lerp(upper[i],.06)
		var d:=upper[j].lerp(upper[i],.94)
		_quad(_built,lower[i],a,d,upper[i],straw)
		_quad(_built,b,lower[j],upper[j],c,straw)
		var normal:=Vector3.UP.cross((b-a).normalized())
		var axes:=Basis(Vector3.UP,atan2(normal.x,normal.z))
		var p:=(a+b+c+d)*.25
		_sealed_galleries.pane(p-normal*.026,minf(a.distance_to(b),c.distance_to(d)),c.y-b.y,true,axes)
		for rim in [[a,b],[b,c],[c,d],[d,a]]:
			_beam(_built,rim[0]+normal*.025,rim[1]+normal*.025,.052,.043,GOLD)


func _arch_window(at:Vector3,r:float,rise:float,shade:Color,edge:Color)->void:
	var stem:=Vector3.UP*rise
	_quad(_built,at+Vector3(-r,0,0),at+Vector3(r,0,0),at+Vector3(r,0,0)+stem,at+Vector3(-r,0,0)+stem,shade)
	var last:=at+stem+Vector3.RIGHT*r
	for k in range(1,9):
		var a:=PI*float(k)/8.
		var next:=at+stem+Vector3(cos(a)*r,sin(a)*r,0)
		_tri(_built,at+stem,last,next,shade)
		_beam(_built,last+Vector3.BACK*.018,next+Vector3.BACK*.018,r*.19,r*.15,edge)
		last=next
	for side in [-1.,1.]:
		var rail:=at+Vector3(side*r,0,.018)
		_beam(_built,rail,rail+stem,r*.18,r*.13,edge)

func _cliff_screen(at:Vector3,side:float)->void:
	# The approach opens between these two outlying honey cliffs. Neither
	# screen overlaps the tested walkway, even at its widest entry bend.
	var base:=at+Vector3.DOWN*4.0
	_island(base,Vector2(5.1,3.4),14.0,14 if side>0 else 23)
	for i in 4:
		var b:=at+Vector3(side*(.24*sin(i*3.1)),-4.3+i*2.38,-.30*i)
		_shaft(_rock,b,Vector2(3.45-.35*i,2.35-.12*i),3.9,Color("#66523b").lightened(.08*i),.88,11)
	var face:=at+Vector3(-side*1.36,.40,2.82)
	_wax_face(face,.57,5,6,31 if side>0 else 47)
	_wax_face(face+Vector3(side*2.1,-4.4,-.08),.40,4,4,52)
	_falling(face+Vector3(.23,-1.8,.11),.60,14.,42)
	var pod:=at+Vector3(-side*3.34,-2.0,.0)
	_hive_pod(pod,1.31,3.45,19)
	_beam(_built,pod+Vector3.UP*3.4,pod+Vector3(side*1.37,4.10,-.34),.11,.11,BRONZE.darkened(.3))

func _city() -> void:
	var plaza:=Vector3(0,-6.2,-45.5)
	_island(plaza,Vector2(14.2,10.5),14.3,5)
	_pagoda(plaza+Vector3(1.4,.34,-4.2),3.75,7,8)
	_pagoda(plaza+Vector3(-6.4,.25,-1.25),2.38,4,2)
	_pagoda(plaza+Vector3(7.53,.20,-3.6),2.27,5,13)
	_pagoda(plaza+Vector3(-3.3,.09,6.5),1.68,2,3)
	_pagoda(plaza+Vector3(4.4,.19,4.5),1.83,3,9)
	_comb(plaza+Vector3(9.2,-1.68,3.35),1.70,2)
	_comb(plaza+Vector3(-8.6,-.80,2.0),1.83,9)
	_falling(plaza+Vector3(-.92,.22,8.2),1.77,15.0,3)
	_falling(plaza+Vector3(-7.85,-.37,5.12),.94,10.4,2)
	# Multiple silhouettes and hanging bridges establish skyline depth.
	var left:=Vector3(-18.7,-7.7,-41.2)
	var right:=Vector3(19.4,-3.7,-51.8)
	var high:=Vector3(-13.0,1.24,-61.2)
	var near:=Vector3(10.3,-8.8,-26.0)
	var far:=Vector3(29.2,-10.2,-68.6)
	for data in [[left,4.8,6.5,3],[right,5.1,8.0,4],[high,4.0,6.6,5],[near,3.9,6.5,3],[far,4.7,7.4,3]]:
		var p:Vector3=data[0]
		var r:float=data[1]
		_island(p,Vector2(r,r*.74),data[2],data[3]*13)
		_pagoda(p+Vector3.UP*.2,r*.34,data[3],data[3]+1)
		_falling(p+Vector3(r*.37,.11,r*.53),r*.11,data[2]+2.1,data[3])
	_span(plaza+Vector3(-11.5,.39,1.9),left+Vector3(3.7,.23,-.23),13)
	_span(plaza+Vector3(11.9,.36,-3.27),right+Vector3(-3.4,.28,1.61),14)
	_span(near+Vector3(-.28,.54,-2.9),plaza+Vector3(5.53,.38,8.07),16)
	_span(high+Vector3(.31,.53,2.38),plaza+Vector3(-6.65,.37,-8.16),18)
	_span(right+Vector3(2.34,.38,-2.1),far+Vector3(-2.8,.34,2.7),15)
	# A broken departure span hints at the future crossing, anchored safely
	# beyond the sealed gate; it has no collision or traversable connection.
	_span(Vector3(0,-1.7,-7.0),Vector3(2.0,-4.4,-14.9),13)

func _grand_city(walkable := false)->void:
	var plaza:=Vector3(0,-6.20,-45.5)
	_island(plaza,Vector2(16.1,12.0),18.5,5)
	# Palace and lower court read together as one stepped landmark and stay
	# several meters past the end of the walkable landing.
	var palace:=Vector3(.25,-5.7,-51.6 if walkable else -50.3)
	_shaft(_rock,palace-Vector3.UP*.70,Vector2(5.5,4.6),.64,STONE,1.,10)
	_pagoda(palace,5.84 if walkable else 4.75,9,8)
	_wax_face(palace+Vector3(0,1.95,3.25),.39,7,4,51)
	_pagoda(Vector3(-7.78,-5.93,-49.2 if walkable else -46.7),2.78,5,12)
	_pagoda(Vector3(8.60,-5.98,-49.8 if walkable else -47.6),2.55,5,17)
	_hive_pod(Vector3(-4.65,-6.10,-39.34),2.15,5.68,9)
	_hive_pod(Vector3(8.05,-6.04,-38.65) if walkable else Vector3(6.75,-6.04,-41.55),2.33,6.12,6)
	_hive_pod(Vector3(-9.9,-6.21,-39.2) if walkable else Vector3(-9.9,-6.21,-40.87),1.56,3.74,11)
	_hive_pod(Vector3(12.14,-6.27,-48.0) if walkable else Vector3(10.98,-6.27,-44.2),1.65,4.14,8)
	_wax_face(Vector3(-6.8,-8.30,-36.8),.51,6,4,4)
	_wax_face(Vector3(8.5,-8.50,-39.0),.54,7,4,8)
	_falling(Vector3(-5.25,-6.25,-35.7),1.64,17.68 if honey_city_finish else 21.,3)
	_falling(Vector3(8.05,-6.35,-36.75),1.39,17.67 if honey_city_finish else 20.,7)

	# Contrasting island neighborhoods: large woven hives, tall comb lofts,
	# and terraced pagodas at varying heights with real suspension spans.
	var west:=Vector3(-20.30,-2.1,-52.8 if walkable else -47.9)
	var east:=Vector3(20.90,-.9,-56.5)
	var left_low:=Vector3(-16.5,-10.4,-31.8)
	var far:=Vector3(-15.6,1.25,-68.2)
	for entry in [[west,Vector2(7.6,5.4),18.,21],[east,Vector2(8.1,6.2),19.,25],[left_low,Vector2(5.0,4.4),13.,15],[far,Vector2(5.7,4.45),13.5,34]]:
		var at:Vector3=entry[0]
		_island(at,entry[1],entry[2],entry[3])
		_falling(at+Vector3(1.7,.05,3.55),.93,float(entry[2])+3.,entry[3])
	for offset in [Vector3(-2.5,0,1.8),Vector3(2.55,0,.5),Vector3(.65,0,-2.1)]:
		_hive_pod(west+offset,2.25 if offset.z>0. else 3.23,6.8 if offset.z>0. else 9.2,11)
	_hive_pod(east+Vector3(-2.4,0,1.35),2.75,8.8,14)
	_hive_pod(east+Vector3(2.85,0,-1.20),2.11,5.9,16)
	_wax_face(east+Vector3(2.6,3.15,2.51),.64,6,7,64)
	_wax_face(west+Vector3(-1.0,-2.0,4.51),.55,6,5,66)
	_pagoda(left_low+Vector3(-.5,0,-1.02),2.63,4,12)
	_hive_pod(left_low+Vector3(2.66,0,1.05),1.58,3.76,21)
	_pagoda(far+Vector3(.2,0,-.6),2.18,5,48)
	_span(Vector3(-11.5,-5.7,-50.9 if walkable else -47.1),west+Vector3(5.86,.2,1.04),19)
	_span(Vector3(13.02,-5.65,-50.51),east+Vector3(-5.5,.19,2.90),18)
	_span(Vector3(-9.0,-5.92,-39.5),left_low+Vector3(3.3,.36,-.8),18)
	_span(west+Vector3(-1.05,.27,-4.3),far+Vector3(-.89,.22,3.6),18)
	_cliff_screen(Vector3(-8.65,4.9,-17.5),-1.)
	_cliff_screen(Vector3(12.1,5.0,-19.8),1.)


func _cloudbanks() -> void:
	# Three tiers of irregular rounded crests from one opaque shaded batch.
	# This local study has no global fog, weather listener or alpha overdraw.
	for layer in 3:
		for i in 14:
			var x:=-43.0+float(i)*6.6
			var z:=-22.0-layer*23.7+4.1*sin(i*2.0+layer)
			var y:=-17.5-layer*2.9+2.1*sin(i*.81-layer)
			var at:=Vector3(x,y,z)
			var rad:=Vector2(5.3+2.5*absf(sin(i*3.6+layer)),4.6+2.8*absf(cos(i*.91+layer)))
			var low:=_ring(at-Vector3.UP*1.6,rad*.77,12)
			var mid:=_ring(at,rad,12)
			var hi:=_ring(at+Vector3.UP*(1.9+.47*cos(i*.51)),rad*.62,12)
			_walls(_cloud,low,mid,Color("#d8b58d"),i)
			_walls(_cloud,mid,hi,Color("#f3dcb5"),i)
			_cap(_cloud,at+Vector3.UP*2.9,hi,Color("#ffedcf"))
