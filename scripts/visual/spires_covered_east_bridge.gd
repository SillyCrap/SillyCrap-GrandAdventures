extends StaticBody3D
## Roofed east-gorge route off the back galleries. The two original rope
## bridges and the west wind flight remain independent.
const APPROACH_Z := -9.02
const OPENING_HALF := 1.44
const LIP := 11.7
const Y := 2.3
const WIDTH := OPENING_HALF * 2.0
const N := 12
const TIMBER_SHADER := preload("res://shaders/pirate_dock_timber.gdshader")
const TIMBER_COLOR := preload("res://assets/textures/painted/timber.png")
const TIMBER_NORMAL := preload("res://assets/textures/painted/timber_n.png")
const STONE_COLOR := preload("res://assets/textures/cloud_dock_stone/footing_albedo.webp")
const STONE_NORMAL := preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
var _a: Vector3
var _b: Vector3
var _side: Vector3
var _bits := {}

static func install(town:Node3D,mountain:Node) -> Node3D:
	var link:=new()
	var center:=town.get_node("WalterFlightLookout") as Node3D
	var east:=town.get_node("EastCliffHomes") as Node3D
	link.name="CoveredEastWindbridge"
	town.add_child(link)
	link._build(center.transform*Vector3(LIP,Y,APPROACH_Z),east.transform*Vector3(-LIP,Y,APPROACH_Z),mountain)
	return link

func route_point(t:float) -> Vector3:
	return _a.lerp(_b,t)+Vector3.UP*(1.50*4.0*t*(1.0-t))

func _build(a:Vector3,b:Vector3,mountain:Node) -> void:
	_a=a
	_b=b
	_side=(_b-_a).slide(Vector3.UP).normalized().cross(Vector3.UP)
	for i in N:
		var t:=float(i)/N
		var u:=float(i+1)/N
		var p:=route_point(t)
		var q:=route_point(u)
		var forward:=(q-p).normalized()
		var up:=_side.cross(forward)
		var mid:=(p+q)*.5
		_chunk("plank",mid-up*.163,Vector3(WIDTH,.326,p.distance_to(q)+.072),Basis(-_side,up,forward),true)
		for tooth in 9:
			var f:=lerpf(t,u,(tooth+.5)/9.)
			var j:=route_point(f)
			# The visible planks follow the deck with gentle edge wear.
			_chunk("wood_edge",j-up*.038,Vector3(WIDTH+.032,.065,p.distance_to(q)/9.+.018),Basis(-_side,up,forward))
		for s:float in [-1.0,1.0]:
			var edge:=_side*s*(WIDTH*.5-.07)
			_chunk("",mid+edge+Vector3.UP*.57,Vector3(.13,1.23,p.distance_to(q)+.06),Basis(-_side,up,forward),true)
			for h:float in [.28,.69,1.13]:
				_beam("red",p+edge+Vector3.UP*h,q+edge+Vector3.UP*h,.10 if h<1. else .15)
			_beam("wood_edge",p+edge-Vector3.UP*.31,q+edge-Vector3.UP*.31,.40)
			var rib_p:=_arch(t)+edge
			var rib_q:=_arch(u)+edge
			_beam("frame",rib_p,rib_q,.56)
			_beam("red",rib_p+Vector3.UP*.40,rib_q+Vector3.UP*.40,.17)
			if absf(rib_p.y-p.y)>.70:
				_beam("frame",p+edge-Vector3.UP*.32,rib_p,.34)
			if i%2==0 and absf(rib_q.y-q.y)>1.24:
				_beam("frame",rib_p,q+edge-Vector3.UP*.32,.28)
			_post(p,edge,3.17 if i in [0,5,6,7] else 2.94)
		_canopy(p,q,3.52 if i in [5,6] else 3.13,.67 if i in [5,6] else .51,2.16 if i in [5,6] else 1.94)
		if i in [1,3,5,6,8,10]:
			var light_home:=mid+_side*(1.23 if i%2==0 else -1.23)
			_chunk("frame",light_home+Vector3.UP*2.85,Vector3(.041,.49,.041))
			_chunk("gold",light_home+Vector3.UP*2.56,Vector3(.23,.28,.23))
			_chunk("red",light_home+Vector3.UP*2.40,Vector3(.27,.065,.27))
	for e in [0.,1.]:
		var toward:=(_b-_a).slide(Vector3.UP).normalized()*(1.0 if e==0.0 else -1.0)
		var p:=route_point(e)
		for s:float in [-1.,1.]:
			_post(p,_side*s*(WIDTH*.5-.07),3.28)
		_tower(p,toward, mountain)
	var plaque:=Label3D.new()
	plaque.name="EastCrossingSign"
	plaque.text="EAST COVERED BRIDGE"
	plaque.font_size=36
	plaque.pixel_size=.007
	plaque.outline_size=4
	plaque.modulate=Color("#ffe0a4")
	plaque.position=_a+Vector3.UP*2.57-(_b-_a).slide(Vector3.UP).normalized()*.24
	add_child(plaque)
	plaque.rotation.y=atan2(_a.x-_b.x,_a.z-_b.z)
	_emit()

func _arch(t:float) -> Vector3:
	# Deep paired ribs with open lattice below the deck, not a third rope.
	return _a.lerp(_b,t)-Vector3.UP*(14.6-14.0*pow(sin(PI*t),.73))

func _post(p:Vector3,edge:Vector3,h:float) -> void:
	_chunk("red",p+edge+Vector3.UP*h*.5,Vector3(.19,h,.19))
	_chunk("frame",p+edge+Vector3.UP*.16,Vector3(.27,.31,.27))
	_chunk("gold",p+edge+Vector3.UP*(h-.33),Vector3(.24,.10,.24))

func _tower(p:Vector3,toward:Vector3,mountain:Node) -> void:
	var frame:=Basis(_side,Vector3.UP,toward if _side.cross(Vector3.UP).dot(toward)>0. else -toward)
	# Broad battered shoulder descends into its sampled cliff, including the
	# outermost point of the pad, where no ground exists at deck height.
	var shoulder:=p-toward*1.45
	var floor_y:float=mountain.land_face_y(shoulder.x,shoulder.z)-1.1
	var spring:=p.y-14.6
	var tiers:=[Vector2(floor_y,spring-3.),Vector2(spring-3.,spring+2.1),Vector2(spring+2.1,p.y-.27)]
	for i in tiers.size():
		var y:Vector2=tiers[i]
		if y.y<=y.x:
			continue
		_chunk("foundation",Vector3(shoulder.x,(y.x+y.y)*.5,shoulder.z),
			Vector3(6.3-i*.8,y.y-y.x,7.25-i*.95),frame)
		_chunk("stone_trim",Vector3(shoulder.x,y.y-.20,shoulder.z),
			Vector3(6.5-i*.8,.40,7.48-i*.95),frame)
	for s:float in [-1.,1.]:
		var rib:=p+_side*s*1.37-Vector3.UP*14.60
		var shoulder_k:=rib-toward*2.85+Vector3.DOWN*1.7
		_beam("frame",rib+toward*.22,shoulder_k,.74)
	# Two signature eave towers mark the upper approach. Lower bay remains open.
	var center:=p+toward*.55
	_canopy(center-toward*2.10,center+toward*2.10,3.22,.90,2.63)
	_chunk("red",center+Vector3.UP*4.11,Vector3(2.96,1.04,2.94),frame)
	for s:float in [-1.,1.]:
		for q:float in [-1.,1.]:
			_chunk("frame",center+_side*s*1.41+toward*q*1.39+Vector3.UP*4.25,Vector3(.16,1.13,.16))
		_chunk("gold",center+_side*s*1.492+Vector3.UP*4.17,Vector3(.077,.45,1.54),frame)
	_canopy(center-toward*1.68,center+toward*1.68,4.72,.79,1.95)

func _canopy(a:Vector3,b:Vector3,base:float,rise:float,w:float) -> void:
	# Four tile strips per side, a curved transverse profile and whitened
	# upper bands. This is visual-only, with 3m headroom at the eaves.
	var along:=(b-a).normalized()
	var across:=along.cross(Vector3.UP).normalized()
	var mid:=(a+b)*.5+Vector3.UP*base
	var len:=a.distance_to(b)
	for sign_:float in [-1.,1.]:
		for i in 4:
			var t:=float(i)/4.
			var u:=float(i+1)/4.
			var p:=mid+across*w*sign_*t+Vector3.UP*rise*pow(1.-t,1.60)
			var q:=mid+across*w*sign_*u+Vector3.UP*rise*pow(1.-u,1.60)
			var run:=(q-p).normalized()*sign_
			var span_up:=run.cross(along)
			if span_up.y<0.:
				span_up=-span_up
			var frame:=Basis(-run,span_up,along).orthonormalized()
			_chunk("roof",(p+q)*.5,Vector3(p.distance_to(q)+.064,.106,len+.09),frame)
			if i<2:
				_chunk("snow",(p+q)*.5+span_up*.065,Vector3(p.distance_to(q)*.76,.040,len+.12),frame)
	var crown:=mid+Vector3.UP*(rise+.09)
	_beam("roof",crown-along*len*.505,crown+along*len*.505,.17)

func _beam(key:String,a:Vector3,b:Vector3,w:float) -> void:
	var length := a.distance_to(b)
	if length<.05:
		return
	var y:=(b-a)/length
	var x:=(Vector3.RIGHT if absf(y.x)<.70 else Vector3.UP).cross(y).normalized()
	_chunk(key,(a+b)*.5,Vector3(w,length,w),Basis(x,y,x.cross(y)))

func _chunk(key:String,p:Vector3,size:Vector3,b:=Basis.IDENTITY,solid:=false) -> void:
	if not key.is_empty():
		if not _bits.has(key):
			_bits[key]=[]
		_bits[key].append(Transform3D(b.scaled_local(size),p))
	if solid:
		var collider:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=size
		collider.shape=shape
		collider.transform=Transform3D(b,p)
		add_child(collider)

static func _timber(tint: Color, weather: float, relief: float) -> ShaderMaterial:
	# Geometry already uses unit cubes scaled per MultiMesh instance:
	# the scanned grain runs across a deck board, but along a post or rail.
	var m:=ShaderMaterial.new()
	m.shader=TIMBER_SHADER
	m.set_shader_parameter("grain_color",TIMBER_COLOR)
	m.set_shader_parameter("grain_detail",TIMBER_NORMAL)
	m.set_shader_parameter("shade",tint)
	m.set_shader_parameter("alpine_wear",weather)
	m.set_shader_parameter("relief",relief)
	return m


static func _cut_stone() -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_texture=STONE_COLOR
	m.albedo_color=Color("#9ca6ab")
	m.normal_texture=STONE_NORMAL
	m.normal_enabled=true
	m.normal_scale=.74
	m.roughness=.94
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE*.74
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _emit() -> void:
	var palette:={
		"plank":_timber(Color("#aa927d"),.62,.95),
		"wood_edge":_timber(Color("#d4bb9d"),.72,1.25),
		"frame":_timber(Color("#99816a"),.58,.95),
		"red":_timber(Color("#bd6857"),.14,.82),
		"roof":Mats.roof("grey"),
		"foundation":preload("res://scripts/visual/spires_gorge.gd").stone_finish(true),
		"stone_trim":_cut_stone(),"gold":Mats.gold(),"snow":Mats.world_powder_shell()}
	var block:=BoxMesh.new()
	for key:String in _bits:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=block
		mm.instance_count=_bits[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,_bits[key][i])
		var vis:=MultiMeshInstance3D.new()
		vis.name=key.capitalize()
		vis.multimesh=mm
		vis.material_override=palette[key]
		add_child(vis)
	_bits.clear()
