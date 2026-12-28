extends Node3D
## Unplaced woodland cottage. Local +Z is the approach; parent provides graded
## terrain, trees and the route. No map registration, portal, or save state.
const ROOMS:=preload("res://scripts/visual/window_rooms.gd")
var bark: ShaderMaterial
var snow: StandardMaterial3D
var oak: StandardMaterial3D
var trim: StandardMaterial3D
var stone: StandardMaterial3D
var soot: StandardMaterial3D
var gold: StandardMaterial3D
var house_glass: ShaderMaterial
var _static_detail_finishes: Array[Material] = []

func build() -> Node3D:
	name="StifflesAndLarryHiddenHome"
	var bs:=Shader.new()
	bs.code=BARK
	bark=ShaderMaterial.new()
	bark.shader=bs
	bark.set_shader_parameter("bark_scan",load("res://assets/textures/painted/timber.png"))
	bark.set_shader_parameter("bark_normal",load("res://assets/textures/painted/timber_n.png"))
	snow=_paint(Color("#e5edf0"),.84)
	snow.albedo_texture=load("res://assets/shared/world_detail/snow_02_color.webp")
	snow.normal_enabled=true
	snow.normal_texture=load("res://assets/shared/world_detail/snow_02_normal.webp")
	snow.normal_scale=.46
	oak=_paint(Color("#6e4c33"),.88)
	oak.albedo_texture=load("res://assets/textures/painted/planks.png")
	oak.normal_enabled=true
	oak.normal_texture=load("res://assets/textures/painted/planks_n.png")
	oak.normal_scale=.72
	trim=oak.duplicate()
	trim.albedo_color=Color("#bd9060")
	stone=_paint(Color("#6e6961"),.92)
	stone.albedo_texture=load("res://assets/textures/cloud_dock_stone/headwall_albedo.webp")
	stone.normal_enabled=true
	stone.normal_texture=load("res://assets/textures/cloud_dock_stone/footing_normal.webp")
	stone.normal_scale=.63
	soot=_paint(Color("#282820"),.96)
	gold=_paint(Color("#ffb258"),.38)
	gold.emission_enabled=true
	gold.emission=Color("#ff941c")
	gold.emission_energy_multiplier=1.28
	_cottage()
	_privy()
	_sign()
	_table()
	_fence()
	_yard_details()
	_bake_opaque()
	return self

# Material batches keep the shared open-world cost small. Leave cutouts,
# vapor and lamp nodes separate; collision belongs to the local bodies.
func _bake_opaque() -> void:
	var batches: Dictionary={}
	var meshes: Array[MeshInstance3D]=[]
	_collect_for_bake(self,Transform3D.IDENTITY,batches,meshes)
	for material: Material in batches:
		var st:SurfaceTool=batches[material]
		var piece:=_part(st.commit(),material,Vector3.ZERO)
		piece.name="CottageFinish"
	for mesh: MeshInstance3D in meshes: mesh.free()

func _collect_for_bake(node: Node3D, frame: Transform3D,batches: Dictionary,meshes: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if not child is Node3D: continue
		var local: Transform3D=frame*child.transform
		var mesh:=child as MeshInstance3D
		if mesh and mesh.mesh and (mesh.material_override in [bark,snow,oak,trim,stone,soot,gold] or mesh.material_override in _static_detail_finishes):
			var key:Material=mesh.material_override
			if not batches.has(key):
				var st:=SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				batches[key]=st
			for face in mesh.mesh.get_surface_count():
				batches[key].append_from(mesh.mesh,face,local)
			meshes.append(mesh)
		_collect_for_bake(child,local,batches,meshes)

static func _paint(c:Color,rough:float) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=rough
	return m

func _part(mesh:Mesh, mat:Material, at:Vector3) -> MeshInstance3D:
	var p:=MeshInstance3D.new()
	p.mesh=mesh
	p.position=at
	p.material_override=mat
	add_child(p)
	return p

func _box(at:Vector3, size:Vector3, mat:Material, tilt:=Vector3.ZERO) -> MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	var p:=_part(m,mat,at)
	p.rotation=tilt
	return p

func _block(at:Vector3,size:Vector3,label:String) -> void:
	var body:=StaticBody3D.new()
	body.name=label
	body.position=at
	var c:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=size
	c.shape=shape
	body.add_child(c)
	add_child(body)

func _ellipsoid(at:Vector3,size:Vector3,m:Material) -> MeshInstance3D:
	var sphere:=SphereMesh.new()
	sphere.radial_segments=13
	sphere.rings=6
	var p:=_part(sphere,m,at)
	p.scale=size
	return p

func _beam(a:Vector3,b:Vector3,width:float,mat:Material) -> void:
	var p:=_box((a+b)*.5,Vector3(width,a.distance_to(b),width),mat)
	p.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _root(points:Array[Vector3],thickness:Array[float],salt:float,frost:bool) -> void:
	const R:=19
	const STEPS:=8
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var track:=PackedVector3Array()
	var section:=PackedFloat32Array()
	for j in points.size()-1:
		var a:Vector3=points[maxi(0,j-1)]
		var b:Vector3=points[j]
		var c:Vector3=points[j+1]
		var d:Vector3=points[mini(j+2,points.size()-1)]
		for k in STEPS:
			var t:=float(k)/STEPS
			track.append(b.cubic_interpolate(c,a,d,t))
			section.append(lerpf(thickness[j],thickness[j+1],t))
	track.append(points[-1])
	section.append(thickness[-1])
	for j in track.size():
		var p:Vector3=track[j]
		var dir:Vector3=(track[mini(j+1,track.size()-1)]-track[maxi(0,j-1)]).normalized()
		var right:=dir.cross(Vector3.UP).normalized()
		if right.length_squared()<.1: right=Vector3.RIGHT
		var up:=right.cross(dir).normalized()
		var t:=float(j)/STEPS
		for i in R:
			var a:=TAU*float(i)/R
			var spiral:=1.0+.20*sin(a*3.0+salt+t*.44)+.10*cos(a*5.0-salt)+.048*sin(a*11.+t*.71+salt)
			var r:float=section[j]*spiral
			var top:=maxf(0.,up.y*sin(a))
			var wool:=.09+.70*top*top+.14*sin(t*2.36+salt)+.10*cos(a*5.0-t*2.65)
			st.set_color(Color(.40+.29*sin(a*4.0+salt),.52+.22*cos(a*3.0+t*.65),wool if frost else .12))
			st.set_uv(Vector2(float(i)/R,t*.29))
			st.add_vertex(p+(right*cos(a)+up*sin(a))*r)
	for j in track.size()-1:
		for i in R:
			var a:=j*R+i
			var b:=j*R+(i+1)%R
			for k in [a,b,a+R,b,b+R,a+R]: st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	_part(st.commit(),bark,Vector3.ZERO)

func _cottage() -> void:
	# One joined trunk: buttress flares, a low snow roof and broken crown.
	var trunk:=Vector3(0,0,-1.93)
	var profile:=[[0.,3.22,2.46],[.22,3.42,2.69],[1.02,3.14,2.65],[2.04,3.06,2.65],
		[2.57,3.45,2.59],[2.83,2.98,2.31],[3.19,2.09,1.70],[3.57,1.28,1.05],
		[4.62,1.05,.83],[5.29,.89,.76],[6.1,.86,.69]]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N:=80
	for j in profile.size():
		var row: Array=profile[j]
		for i in N:
			var a:=TAU*float(i)/N
			var rib:=1.0+.11*sin(a*7.0+j*.13)+.055*cos(a*13.0-j*.27)+.057*sin(a*3.0-.2)+.022*cos(a*27.+j*.49)
			var jag:=pow(.5+.5*sin(a*3.+.5),1.7)*1.17+sin(a*13.0)*.14+sin(a*23.)*.07
			var y:float=float(row[0])+.07*sin(a*5.)+.04*cos(a*11.)+(jag if j==profile.size()-1 else 0.)
			var snow_ink:=clampf((1.0-absf(float(j)-5.85)*.40)*(.99+.18*cos(a*4.+.7))+.10*sin(a*11.),0.,1.)
			st.set_uv(Vector2(float(i)/N, y*.23))
			st.set_color(Color(.50+.27*cos(a*11.0+j*.2),.52+.25*sin(a*5.0-j*.13),snow_ink))
			st.add_vertex(trunk+Vector3(cos(a)*float(row[1])*rib,y,sin(a)*float(row[2])*rib))
	for j in profile.size()-1:
		for i in N:
			var a:=j*N+i
			var b:=j*N+(i+1)%N
			for k in [a,a+N,b,b,a+N,b+N]: st.add_index(k)
	st.generate_normals()
	st.generate_tangents()
	_part(st.commit(),bark,Vector3.ZERO)
	_ellipsoid(trunk+Vector3.UP*5.84,Vector3(.76,.12,.61),soot)
	_block(trunk+Vector3(0,1.21,0),Vector3(4.55,2.42,3.81),"CottageCore")
	_block(Vector3(0,1.09,.80),Vector3(2.54,2.18,.27),"FrontWall")
	for side in [-1.0,1.0]:
		_block(Vector3(side*2.50,1.10,-.80),Vector3(1.62,2.20,2.80),"RootWall")
	for side in [-1.0,1.0]:
		var i:float=side
		_root([Vector3(i*.74,5.36,-1.12),Vector3(i*1.11,3.78,-.87),Vector3(i*1.78,2.83,.25),
			Vector3(i*2.49,2.39,1.02),Vector3(i*2.62,1.42,1.06),Vector3(i*3.25,.26,1.74),Vector3(i*3.77,.03,1.96)],
			[.19,.35,.39,.39,.33,.36,.045],i*4.5,true)
		_root([Vector3(i*1.43,2.88,-2.58),Vector3(i*2.94,1.81,-3.04),Vector3(i*3.74,.74,-3.31),
			Vector3(i*4.41,.04,-3.43)],[.31,.44,.41,.048],i*2.4,true)
		# Irregular snow is part of the continuous roof mantle, not
		# a row of white pebbles pasted on the roots.
		for g in 3:
			var a:=float(g)*.37
			_ellipsoid(Vector3(i*(2.30+a*.38),2.32-a*.60,1.10+a*.21),Vector3(.32,.075,.20),snow)
	_snow_mantle(trunk)
	_window(Vector3(-1.94,1.42,.54),.89,1.05,-.16)
	_window(Vector3(1.92,1.42,.54),.89,1.05,.16)
	_door(Vector3(0,0.09,1.10),1.28,2.03,false)
	_box(Vector3(0,.025,1.24),Vector3(1.66,.11,.49),stone)
	_ellipsoid(Vector3(.03,.022,1.64),Vector3(.91,.073,.28),stone)
	var chim:=Vector3(-1.77,3.09,-2.49)
	for k in 9:
		_box(chim+Vector3(.024*sin(k*2.7),float(k)*.231,.027*cos(k*1.4)),
			Vector3(.56+(k%3)*.034,.212,.52),stone,Vector3(0, k*.05,0))
	_box(chim+Vector3.UP*2.10,Vector3(.74,.147,.68),stone)
	_ellipsoid(chim+Vector3.UP*2.18,Vector3(.49,.07,.35),snow)
	_wisp(chim+Vector3.UP*2.18,Color("#bfced0"),1.30)
	_lamp(Vector3(.99,1.98,1.16),.51)

# Deep, continuous snow draped over the stump's shoulder, with a
# scalloped lip and thin real icicles. No new walking collision.
func _snow_mantle(trunk:Vector3)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SPOKES:=72
	const RINGS:=7
	for j in range(RINGS+2):
		var t:=minf(float(j)/RINGS,1.)
		for k in SPOKES:
			var a:=TAU*float(k)/SPOKES
			var scallop:=1.+.045*sin(a*7.+.7)+.035*cos(a*11.)+.026*sin(a*17.)
			var radius:=lerpf(.96,3.63,t)*scallop
			var zradius:=lerpf(.78,2.72,t)*scallop
			var y:=lerpf(3.53,2.63,pow(t,1.23))+.11*sin(a*5.+t*2.0)+.07*cos(a*9.-t*1.7)
			if j==RINGS+1:
				y-=.20+.065*sin(a*7.)
				radius*=.985
				zradius*=.985
			var q:=trunk+Vector3(cos(a)*radius,y,sin(a)*zradius)
			st.set_uv(Vector2(q.x,q.z)*.48)
			st.add_vertex(q)
	for j in RINGS+1:
		for k in SPOKES:
			var a:=j*SPOKES+k
			var b:=j*SPOKES+(k+1)%SPOKES
			for v in [a,a+SPOKES,b,b,a+SPOKES,b+SPOKES]:st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var cap:=_part(st.commit(),snow,Vector3.ZERO)
	cap.name="DeepScallopedStumpSnow"
	var ice:=_paint(Color("#d3e7ed"),.25)
	ice.metallic=.08
	_static_detail_finishes.append(ice)  # fourteen fixed icicles share this exact opaque finish
	for k in 14:
		var a:=.34+float(k)*.174
		var h:=.11+.23*pow(.5+.5*sin(k*4.31),1.5)
		var cone:=CylinderMesh.new()
		cone.top_radius=.028+.021*absf(sin(k*2.1))
		cone.bottom_radius=.005
		cone.height=h
		cone.radial_segments=7
		var at:=trunk+Vector3(cos(a)*3.60,2.46+.085*sin(a*5.)-h*.5,sin(a)*2.68)
		_part(cone,ice,at)

func _door(at:Vector3,w:float,h:float,privy:bool) -> void:
	_box(at+Vector3(0,h*.51,-.02),Vector3(w+.16,h+.11,.13),soot)
	for i in 6:
		var x:float=w*(float(i)/5.-.5)*.85
		var arc:=h*(1.0-.12*pow(absf(x)/maxf(w*.48,.1),2.0))
		_box(at+Vector3(x,arc*.5,.062),Vector3(w*.164,arc,.11),oak if i%3!=1 else trim)
	for side in [-1.,1.]:
		_box(at+Vector3(w*.57*side,h*.48,.139),Vector3(.14,h*.97,.16),trim,Vector3(0,0,side*.036))
	_beam(at+Vector3(-w*.57,h*.95,.14),at+Vector3(0,h*1.035,.14),.14,trim)
	_beam(at+Vector3(0,h*1.035,.14),at+Vector3(w*.57,h*.95,.14),.14,trim)
	for y in [.30,.69]:
		_box(at+Vector3(0,h*y,.143),Vector3(w*.94,.089,.075),oak,Vector3(0,0,-.019))
	_ellipsoid(at+Vector3(w*.26,h*.48,.209),Vector3(.075,.075,.075),stone)
	if privy:
		# A crescent silhouette scorched through the upper door plank.
		_decal(at+Vector3(0,h*.75,.128),Vector2(.22,.22),
			"<svg xmlns='http://www.w3.org/2000/svg' width='96' height='96'><path fill='#1e1b18' d='M60 8 A40 40 0 1 0 84 68 A34 34 0 0 1 60 8Z'/></svg>")

func _window(at:Vector3,w:float,h:float,yaw:float) -> void:
	var holder:=Node3D.new()
	holder.rotation.y=yaw
	holder.position=at
	add_child(holder)
	var glass:=SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	ROOMS.add_pane(glass,Vector3(0,0,.035),w,h,Basis.IDENTITY,false,.23,false,ROOMS.REFUGE,at.x)
	var pane:=ROOMS.install(holder,glass)
	if house_glass==null:
		var warm_shader:=Shader.new()
		warm_shader.code=ROOMS.ROOM.code.replace(
			"vec3 lit = mix(day_lit,lamp_lit,.17+.75*dusk);",
			"vec3 lit = mix(day_lit*1.12,lamp_lit*1.55+vec3(.19,.072,.022),.69+.26*dusk);")
		house_glass=ShaderMaterial.new()
		house_glass.shader=warm_shader
		house_glass.set_shader_parameter("painted_rooms",ROOMS.ART)
		house_glass.set_shader_parameter("room_occupants",ROOMS.ACTORS)
		house_glass.set_shader_parameter("connected_spans",ROOMS.CONNECTED_SPANS)
	pane.material_override=house_glass
	for x in [-w*.5,0.,w*.5]:
		reparent_local(_box(Vector3(x,0,.061),Vector3(.091,h+.13,.12),trim),holder)
	for y in [-h*.5,0.,h*.5]:
		reparent_local(_box(Vector3(0,y,.062),Vector3(w+.13,.086,.12),trim),holder)
	reparent_local(_box(Vector3(0,-h*.55,.13),Vector3(w+.31,.13,.33),oak),holder)
	reparent_local(_ellipsoid(Vector3(0,-h*.59,.18),Vector3(w*.55,.065,.17),snow),holder)

static func reparent_local(n:Node3D,parent:Node3D) -> void:
	n.reparent(parent,false)

func _lamp(at:Vector3,energy:float) -> void:
	_box(at,Vector3(.18,.25,.18),gold)
	_box(at+Vector3.UP*.16,Vector3(.25,.074,.22),oak)
	_box(at-Vector3.UP*.16,Vector3(.22,.067,.22),oak)
	_beam(at+Vector3.UP*.20,at+Vector3(0,.30,-.21),.045,oak)
	var light:=OmniLight3D.new()
	light.position=at+Vector3(0.0,0.05,.17)
	light.light_color=Color("#ffae53")
	light.light_energy=energy
	light.omni_range=3.2
	add_child(light)

func _privy() -> void:
	var c:=Vector3(5.53,0,-.10)
	_block(c+Vector3(0,.94,0),Vector3(1.49,1.88,1.64),"PrivyWall")
	for side in [-1.,1.]:
		for i in 8:
			var z:float=(float(i)-3.5)*.213
			_box(c+Vector3(side*.75,.99,z),Vector3(.11,2.01+.09*sin(i*3.8),.204),oak if i%3!=1 else trim)
			_box(c+Vector3(side*.77,1.06,z*.90),Vector3(.056,.075,.25),trim)
	for i in 8:
		_box(c+Vector3((float(i)-3.5)*.197,1.01,-.86),Vector3(.189,2.04,.11),oak)
	_door(c+Vector3(0,.13,.814),1.06,1.68,true)
	_box(c+Vector3(0,.06,1.09),Vector3(1.24,.17,.45),stone)
	for side in [-1.,1.]:
		_box(c+Vector3(side*.47,2.33,.0),Vector3(1.13,.183,2.10),oak,Vector3(0,0,-side*.48))
		_box(c+Vector3(side*.48,2.43,.0),Vector3(1.13,.125,2.05),snow,Vector3(0,0,-side*.48))
		_beam(c+Vector3(0,2.64,1.04),c+Vector3(side*.99,2.08,1.05),.118,trim)
	_ellipsoid(c+Vector3(.07,2.68,.33),Vector3(.49,.10,.50),snow)
	_lamp(c+Vector3(-1.02,1.52,.87),.34)
	_wisp(c+Vector3(.43,.45,.98),Color("#9ba94b"),.78)
	_wisp(c+Vector3(.61,1.26,.84),Color("#a1a65a"),.49)

func _yard_details()->void:
	# These are tucked beside the root and porch, outside the walking
	# lane. Real wood grain, exposed end cuts and a crooked repair plank.
	var endgrain:=_paint(Color("#9c805f"),.94)
	endgrain.albedo_texture=load("res://assets/textures/painted/timber.png")
	_static_detail_finishes.append(endgrain)  # fixed exposed cuts, not a texture or UV substitute
	for k in 8:
		var x:float=-3.20+float(k%4)*.325
		var y:float=.17+floorf(float(k)/4.)*.26
		var z:float=-.05+.11*sin(k*2.5)
		var cylinder:=CylinderMesh.new()
		cylinder.top_radius=.13+.024*cos(k*1.32)
		cylinder.bottom_radius=.145
		cylinder.height=.76+.13*sin(k*2.3)
		cylinder.radial_segments=11
		var log:=_part(cylinder,oak,Vector3(x,y,z))
		log.rotation_degrees=Vector3(90,0,12*sin(k*.65))
		var disk:=CylinderMesh.new()
		disk.top_radius=.115;disk.bottom_radius=.115;disk.height=.012;disk.radial_segments=11
		var cut:=_part(disk,endgrain,Vector3(x,y,z+cylinder.height*.5+.004))
		cut.rotation_degrees.x=90.
	_box(Vector3(4.77,.40,-.06),Vector3(.12,.84,.24),oak,Vector3(.20,0,-.26))
	for k in 4:
		_ellipsoid(Vector3(-.86+float(k)*.57,.015,1.80+.08*sin(k*1.9)),Vector3(.28,.12,.20),stone)

func _fence() -> void:
	for side in [-1.0,1.0]:
		var k:float=side
		for i in 3:
			var p:=Vector3(k*(5.08+i*.98),.0,3.22+.20*sin(i+side))
			_box(p+Vector3.UP*.48,Vector3(.17,1.02,.17),oak,Vector3(.06*cos(i),0,k*.13*sin(i+1)))
			_ellipsoid(p+Vector3.UP*.99,Vector3(.12,.06,.10),snow)
			if i==1 or (i==2 and side<0.):
				_beam(p+Vector3(-k*.91,.68,-.05),p+Vector3(0,.62,.02),.114,trim)
				if i==1: _beam(p+Vector3(-k*.91,.34,-.05),p+Vector3(0,.31,.02),.102,oak)

func _table() -> void:
	var c:=Vector3(-4.83,0,1.19)
	for x in [-.56,.56]:
		for z in [-.31,.31]:
			_beam(c+Vector3(x*1.15,0,z*1.15),c+Vector3(x,.72,z),.14,oak)
	for i in 4:
		_box(c+Vector3(0,.77,(float(i)-1.5)*.228),Vector3(1.56+.09*sin(i*2.),.105,.211),oak if i%2==0 else trim)
	_block(c+Vector3(0,.76,0),Vector3(1.66,.15,.98),"MuddyTable")
	_ellipsoid(c+Vector3(.24,.825,-.04),Vector3(.44,.015,.25),_paint(Color("#43382a"),.89))
	var honey:=_paint(Color("#a76322"),.31)
	var pot:=CylinderMesh.new()
	pot.top_radius=.142
	pot.bottom_radius=.193
	pot.height=.33
	pot.radial_segments=14
	var at:=c+Vector3(.20,.99,.03)
	_part(pot,honey,at)
	_ellipsoid(at+Vector3.UP*.166,Vector3(.161,.045,.161),gold)
	for i in 2:
		_box(at+Vector3(0,.012+i*.10,.153),Vector3(.27,.023,.022),oak)

func _sign() -> void:
	var at:=Vector3(-4.51,1.70,4.03)
	_box(at+Vector3(0,-.79,-.12),Vector3(.21,1.77,.23),oak,Vector3(0,0,-.10))
	var signwood:=trim.duplicate() as StandardMaterial3D
	signwood.albedo_color=Color("#d0b68d")
	signwood.roughness=.95
	_static_detail_finishes.append(signwood)  # fixed sign boards; leave labels and decal separate
	for i in 4:
		_box(at+Vector3(.033*sin(i*1.9),(float(i)-1.5)*.232,-.048),Vector3(1.84+.11*sin(i*2.),.236,.15),
			signwood,Vector3(0,0,.026*sin(i+1)))
	for row:Array in [["STIFFLES",.235,Color("#a82924")],["AND LARRY",-.008,Color("#2d5b42")]]:
		var label:=Label3D.new()
		label.text=row[0]
		label.font_size=59
		label.pixel_size=.0033
		label.outline_size=4
		label.modulate=row[2]
		label.outline_modulate=Color("#ead2a6")
		label.position=at+Vector3(0,row[1],.105)
		label.rotation.z=-.042 if row[1]>.1 else .021
		add_child(label)
	_decal(at+Vector3(0,-.248,.109),Vector2(1.62,.36),CHARACTERS)
	_ellipsoid(at+Vector3(.05,.485,-.03),Vector3(.89,.105,.13),snow)
	_ellipsoid(at+Vector3(-.53,.47,-.01),Vector3(.34,.082,.16),snow)

func _decal(at:Vector3,size:Vector2,svg:String) -> void:
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK: return
	var m:=StandardMaterial3D.new()
	m.albedo_texture=ImageTexture.create_from_image(image)
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad:=QuadMesh.new()
	quad.size=size
	var art:=_part(quad,m,at)
	art.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _wisp(at:Vector3,color:Color,width:float) -> void:
	var q:=QuadMesh.new()
	q.size=Vector2(width,width*1.68)
	var shader:=Shader.new()
	shader.code=WISP
	var m:=ShaderMaterial.new()
	m.shader=shader
	m.set_shader_parameter("tint",color)
	var strand:=_part(q,m,at+Vector3.UP*width*.58)
	strand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

const CHARACTERS := """
<svg xmlns="http://www.w3.org/2000/svg" width="540" height="156" viewBox="0 0 540 156" fill="none" stroke-linecap="round" stroke-linejoin="round">
<g stroke="#775132" stroke-width="8"><path d="M88 56 Q51 31 83 14 Q123 -1 136 46 M165 44 Q202 6 221 18 Q237 34 192 58"/>
<path d="M92 49 Q73 81 97 92 Q97 119 130 133 Q173 143 181 118 Q184 97 170 86 Q197 72 175 53 Q145 35 92 49Z"/>
<path d="M106 106 Q123 116 136 108 L119 138 L108 131 M149 110 Q163 119 171 110 M80 86 L63 80 M194 68 L220 66"/>
<path d="M307 137 Q342 119 351 93 Q334 75 350 54 L335 23 Q340 4 361 31 L377 52 L395 46 L408 13 Q428 5 419 36 L413 60 Q437 70 440 104 L424 140"/>
<path d="M346 93 Q367 105 385 99 L393 117 L381 131 M413 76 L420 78 M353 74 L360 76"/>
</g><path d="M90 59 L104 56 M146 59 L160 60" stroke="#f5d28f" stroke-width="14"/>
<path d="M100 61 L102 63 M150 62 L152 64 M361 77 L363 79 M415 80 L417 82" stroke="#494136" stroke-width="9"/>
<path d="M335 118 Q379 131 430 114 M412 127 L450 143 M413 128 L436 152" stroke="#9e3d31" stroke-width="11"/>
<path d="M100 123 l-17 12 m8 -23 l-20 12 m369 -50 l24 -10 m-22 23 l30 -4" stroke="#bd7248" stroke-width="5"/>
</svg>
"""
const BARK := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bark_scan:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D bark_normal:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 local_at;
void vertex(){ local_at=VERTEX; }
float h(vec2 p){vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1121,.1376));q+=dot(q,q.yzx+31.3);return fract((q.x+q.y)*q.z);}
float n(vec2 p){vec2 i=floor(p),a=fract(p);a=a*a*(3.-2.*a);return mix(mix(h(i),h(i+vec2(1,0)),a.x),mix(h(i+vec2(0,1)),h(i+1.),a.x),a.y);}
float bark_height(vec2 uv){
	float warp=n(uv*vec2(17.,4.7))*.34+n(uv*vec2(31.,13.))*.095;
	vec2 q=vec2(uv.x*46.+warp*17.,uv.y*6.7);
	float plates=n(q)*.62+n(q*vec2(2.3,1.44))*.25+n(q*vec2(6.8,4.1))*.13;
	float fissure=pow(1.-abs(sin((q.x+n(q*.36)*1.6)*3.14159)),9.);
	return plates-.37*fissure;
}
void fragment(){
	float ridges=bark_height(UV);
	vec2 scan_uv=vec2(UV.x*8.2+n(UV*vec2(10.,3.))*.27,UV.y*3.7);
	vec3 scan=texture(bark_scan,scan_uv).rgb;
	vec3 wood=mix(vec3(.11,.081,.052),vec3(.40,.32,.238),smoothstep(.16,.75,ridges));
	wood*=.60+scan*.78;
	float salt=n(local_at.xz*5.8);
	float melt=smoothstep(.40,.84,COLOR.b+(salt-.44)*.27);
	float moss=(1.-melt)*smoothstep(.52,.83,n(local_at.xz*1.6+vec2(3.0,.4)))*smoothstep(.10,.52,COLOR.b);
	wood=mix(wood,vec3(.22,.27,.12),moss*.53);
	vec3 crust=mix(vec3(.62,.70,.76),vec3(.91,.94,.96),salt);
	ALBEDO=mix(wood,crust,melt);
	ROUGHNESS=mix(.91,.79,melt);
	float dx=(bark_height(UV+vec2(.0016,0.))-ridges);
	float dy=(bark_height(UV+vec2(0.,.0036))-ridges);
	vec2 scan_normal=texture(bark_normal,scan_uv).rg*2.-1.;
	vec2 slope=clamp(vec2(-dx*2.9,-dy*2.9)+scan_normal*.31,vec2(-.76),vec2(.76))*(1.-melt*.89);
	NORMAL_MAP=vec3(slope*.5+.5,.92);
	NORMAL_MAP_DEPTH=.86;
}

"""
const WISP := """
shader_type spatial;
render_mode unshaded,skip_vertex_transform,cull_disabled,depth_draw_never,blend_mix,shadows_disabled;
uniform vec4 tint:source_color=vec4(.8,.8,.8,1.);
void vertex(){ VERTEX=(MODELVIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz+vec3(VERTEX.xy,0.); }
void fragment(){
	float d=abs(UV.x-.5+sin(UV.y*12.5+TIME*1.21)*.14+sin(UV.y*24.-TIME*.89)*.063);
	float roll=(1.-smoothstep(.052,.26,d))*smoothstep(.015,.25,UV.y)*(1.-smoothstep(.63,.98,UV.y));
	ALBEDO=tint.rgb;
	ALPHA=roll*.28*(.56+.44*sin(UV.y*11.+TIME*2.4));
}
"""
