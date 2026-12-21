extends Node3D
const LAND := preload("res://scripts/high_lake_landform.gd")
const WATER := preload("res://shaders/high_lake_water.gdshader")
const UPWELL := Vector2(14.65,-832.05)
var _terrain
var _finish: ShaderMaterial

func build(terrain) -> Node3D:
	name="HighLakeAdventure"
	_terrain=terrain
	_finish=ShaderMaterial.new()
	_finish.shader=WATER
	_finish.set_shader_parameter("upwell",UPWELL)
	_lake()
	_receiver()
	_cascade()
	_bridge()
	_dress()
	_pine_shore()
	_snow_swamp()
	var house_path: String="res://scripts/props/stump_hidden_home.gd"
	if ResourceLoader.exists(house_path):
		var home: Node3D=load(house_path).new().build()
		home.position=LAND.HOME
		add_child(home)
	return self

func _lake() -> void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SPOKES:=112
	const ROWS:=24
	for j in range(ROWS+1):
		for i in SPOKES:
			var at:=LAND.edge(float(i)*TAU/SPOKES,float(j)/ROWS*1.21)
			var depth:float=LAND.LAKE_Y-_terrain.land_face_y(at.x,at.y)
			var cover:=smoothstep(-.045,.32,depth)*(1.0-smoothstep(.93,1.045,float(j)/ROWS*1.21))
			mesh.set_color(Color(clampf(depth/2.45,0.,1.),0.,0.,cover))
			mesh.set_uv(at)
			mesh.set_normal(Vector3.UP)
			mesh.add_vertex(Vector3(at.x,LAND.LAKE_Y,at.y))
	for j in ROWS:
		for i in SPOKES:
			var a:=j*SPOKES+i
			var b:=j*SPOKES+(i+1)%SPOKES
			for n in [a,a+SPOKES,b,b,a+SPOKES,b+SPOKES]: mesh.add_index(n)
	_surface(mesh,"HighMountainLake")
	var upwell_at:=Vector3(UPWELL.x,LAND.LAKE_Y+.012,UPWELL.y)
	var rise:=WaterFx.current_spray(self,upwell_at,1.03,Vector3(.8,0,.58),.87)
	rise.amount=7
	rise.emission_box_extents=Vector3(.31,.03,.28)

func _cascade() -> void:
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=PackedVector3Array()
	for i in LAND.FLOW.size()-1:
		var a: Vector3=LAND.FLOW[i]
		var b: Vector3=LAND.FLOW[i+1]
		var n:=ceili(a.distance_to(b)/.39)
		for k in n: rows.append(a.lerp(b,float(k)/n))
	rows.append(LAND.FLOW.back())
	const COLUMNS:=11
	var course:=0.
	var widest_lip: Vector3=LAND.FLOW[2]
	for i in rows.size():
		var world:=rows[i]
		var from:=rows[maxi(0,i-1)]
		var toward:=rows[mini(i+1,rows.size()-1)]
		var direction:=(toward-from).normalized()
		var across:=direction.cross(Vector3.UP).normalized()
		course+=world.distance_to(from)
		var steep:=smoothstep(.16,.86,-direction.y)
		var pct:=float(i)/(rows.size()-1)
		var width:=1.98+.20*sin(course*.45)+.70*steep
		for j in COLUMNS:
			var u:=float(j)/(COLUMNS-1)
			var offset:=u*2.0-1.0
			var p:=world+across*offset*width
			var bed:float=_terrain.land_face_y(p.x,p.z)
			p.y=lerpf(p.y,minf(p.y,bed-.075),smoothstep(.75,1.,absf(offset)))
			var blend:=smoothstep(.015,.105,pct)*(1.0-smoothstep(.88,1.0,pct))
			var edge:=(1.0-smoothstep(.61,1.0,absf(offset)))*blend
			mesh.set_uv(Vector2(u,course))
			mesh.set_color(Color(.36,1.0,steep,edge))
			mesh.add_vertex(p)
	for i in rows.size()-1:
		for j in COLUMNS-1:
			var a:=i*COLUMNS+j
			for index in [a,a+1,a+COLUMNS,a+1,a+COLUMNS+1,a+COLUMNS]: mesh.add_index(index)
	mesh.generate_normals()
	var fall_surface:=_surface(mesh,"HighMountainCascade")
	var brighter:=_finish.duplicate() as ShaderMaterial
	brighter.set_shader_parameter("whitewater_gain",1.56)
	fall_surface.material_override=brighter
	var landing: Vector3=LAND.FLOW[5]
	var fall:=WaterFx.splash(self,landing+Vector3.UP*.05,2.65,"water",Vector3(.62,0,.78),true)
	fall.get_node("Droplets").amount=32
	fall.get_node("Mist").amount=16
	for node in fall.get_children():
		if node is AudioStreamPlayer3D: node.volume_db=-15.0
	var lip:=WaterFx.current_spray(self,widest_lip+Vector3.UP*.02,1.54,Vector3(.7,0,.69),1.48)
	lip.amount=8
	var ledge: Vector3=LAND.FLOW[4]
	var bounce:=WaterFx.current_spray(self,ledge+Vector3.UP*.036,.69,Vector3(.60,0,.80),1.62)
	bounce.amount=11
	set_meta("upper_cascade_crest",LAND.FLOW[1])
	set_meta("upper_cascade_receiver",landing)

func _bridge() -> void:
	var crossing:=RopeBridge.new().build(LAND.BRIDGE_EAST,LAND.BRIDGE_WEST,.49,true)
	crossing.name="LakeOutletBridge"
	add_child(crossing)
	_landing_ramp(crossing,true)
	_landing_ramp(crossing,false)

func _landing_ramp(bridge: RopeBridge,east: bool) -> void:
	# Extend the sloping approach across the otherwise vertical first
	# deck edge. Feather each end BELOW the surface it transfers to;
	# neither direction meets a solid rectangular riser.
	var mouth:=bridge.a if east else bridge.b
	var into:=((bridge.b-bridge.a) if east else (bridge.a-bridge.b)).slide(Vector3.UP).normalized()
	var across:=into.cross(Vector3.UP).normalized()
	var length:=bridge.a.distance_to(bridge.b)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:=PackedVector3Array()
	var rows:=PackedVector3Array()
	for run:float in [-3.8,-2.4,-1.2,-.60,.0,.50,1.05,1.60,2.16]:
		for side:float in [-1.0,1.0]:
			var base:=mouth+into*run+across*side*.891
			var terrain_y:float=_terrain.land_face_y(base.x,base.z)
			var t:=clampf(run/length,0.,1.)
			var deck_y:=bridge.point(t if east else 1.-t).y-.031
			var eased:=smoothstep(-2.4,-.22,run)
			var y:=lerpf(terrain_y-.058,deck_y+.046,eased)
			y-=smoothstep(.65,2.16,run)*.092
			rows.append(Vector3(base.x,y,base.z))
	for i in rows.size()/2-1:
		var a:=i*2
		for j in [a,a+2,a+1,a+1,a+2,a+3]:
			var at:=rows[j]
			faces.append(at)
			st.set_uv(Vector2(at.dot(across)*.36,at.dot(into)*.55))
			st.add_vertex(at)
	st.generate_normals()
	var visible:=MeshInstance3D.new()
	visible.mesh=st.commit()
	visible.material_override=load("res://scripts/mats.gd").dark_wood()
	visible.name="OutletLandingBoards"
	add_child(visible)
	var floor:=StaticBody3D.new()
	floor.name="OutletDeckThreshold"
	var collision:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(faces)
	collision.shape=shape
	floor.add_child(collision)
	add_child(floor)

# Perspective grouping, not a ring of identical trees. Leave the outlet,
# the southern viewing gap and the east bank approaches open.
func _pine_shore() -> void:
	var kit: Array=load("res://scripts/terrain.gd").pine_kit()
	if kit.is_empty(): return
	var poses:Array[Transform3D]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=6741
	var mesh:Mesh=kit[0]
	for arc in [[-.98,-.31,13],[-2.98,-1.84,19],[2.44,3.68,19],[1.86,2.38,7]]:
		var n:int=arc[2]
		for i in n:
			var a:=lerpf(arc[0],arc[1],float(i)/maxi(n-1,1))+rng.randf_range(-.061,.061)
			var p:=LAND.edge(a,rng.randf_range(1.066,1.240))
			var d:=LAND.footway(p).x
			if d<3.0 or LAND.sample(p,LAND.FLOW).x<5.4: continue
			var at:=_seated(p,1.12)-Vector3.UP*.17
			if at.y<LAND.LAKE_Y+.15:continue
			if absf(_terrain.land_face_y(p.x+2.0,p.y)-_terrain.land_face_y(p.x-2.0,p.y))>6.7:continue
			var scale:float=float(kit[1])*rng.randf_range(4.7,8.1)
			var basis:=Basis(Vector3.UP,a*5.8).scaled(Vector3.ONE*scale)
			poses.append(Transform3D(basis,at))
	if not poses.is_empty():
		load("res://scripts/pine_render_chunks.gd").add_to(self,mesh,poses,"BackcountrySnowPineStands",180.0)
	set_meta("shore_pines_added",poses.size())

func _snow_swamp() -> void:
	var mush:=ShaderMaterial.new()
	mush.shader=preload("res://shaders/stump_swamp.gdshader")
	mush.set_shader_parameter("mud_scan",load("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
	var water:=mush.duplicate() as ShaderMaterial
	water.set_shader_parameter("puddle",true)
	water.render_priority=1
	for index in LAND.THAW_POOLS.size():
		var row: Array=LAND.THAW_POOLS[index]
		var center: Vector2=row[0]
		var radii: Vector2=row[1]
		var rim:=SurfaceTool.new()
		var surface:=SurfaceTool.new()
		rim.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		const W:=34
		const N:=7
		for j in range(N+1):
			var f:=float(j)/N
			for i in W:
				var a:=float(i)*TAU/W
				var natural:=1.0+.11*sin(a*3.0+index)+.07*cos(a*5.0-1.7)
				var radial:=Vector2(cos(a),sin(a))*radii*f*natural
				var p:=center+radial
				var land:=center+radial*1.47
				var ground:=_ground(land)
				rim.set_uv(Vector2(ground.x,ground.z))
				rim.set_color(Color(0.0,0.0,0.0,1.0-smoothstep(.70,1.0,f)))
				rim.set_normal(Vector3.UP)
				rim.add_vertex(ground+Vector3.UP*.027)
				var depth: float=LAND.THAW_Y-_terrain.land_face_y(p.x,p.y)
				surface.set_uv(p)
				surface.set_normal(Vector3.UP)
				surface.set_color(Color(clampf(depth*1.8,0.,1.),0.,0.,
					smoothstep(-.013,.12,depth)*(1.-smoothstep(.79,1.0,f))))
				surface.add_vertex(Vector3(p.x,LAND.THAW_Y,p.y))
		for j in N:
			for i in W:
				var a:=j*W+i
				var b:=j*W+(i+1)%W
				for k in [a,a+W,b,b,a+W,b+W]:
					rim.add_index(k)
					surface.add_index(k)
		_surface(rim,"ThawMud%d"%index).material_override=mush
		_surface(surface,"SnowSwampPuddle%d"%index).material_override=water
		for a in [0.72,1.74,2.23,4.84]:
			var p:=center+Vector2(cos(a+index),sin(a+index))*radii*1.04
			if LAND.footway(p).x<2.7: continue
			Kit.place(self,"grass_patch",_ground(p)-Vector3.UP*.062,a+.5,.59)
	# A short, uneven dry board over the muddy verge to the privy. Leave
	# the main cottage approach and footway untouched.
	var wood: Material=load("res://scripts/mats.gd").dark_wood()
	for i in 6:
		var p:=Vector2(94.07+sin(i*.57)*.35,-764.60-i*.70)
		var at:=_ground(p)+Vector3.UP*.037
		var board:=MeshInstance3D.new()
		var plank:=BoxMesh.new()
		plank.material=wood
		plank.size=Vector3(1.03,.075,.288+.07*cos(i*1.62))
		board.mesh=plank
		board.position=at
		board.rotation.y=.19*cos(i*.91)
		add_child(board)

func _surface(mesh: SurfaceTool, label: String) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh.commit()
	node.material_override=_finish
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _receiver() -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W:=48
	const N:=6
	for j in range(N+1):
		var r:=float(j)/N
		for i in W:
			var a:=float(i)*TAU/W
			var p:=LAND.TOE+Vector2(cos(a),sin(a))*LAND.TOE_RADIUS*r*1.07
			var deep:float=LAND.TOE_Y-_terrain.land_face_y(p.x,p.y)
			var opacity:=smoothstep(-.01,.31,deep)*(1.-smoothstep(.84,1.,r))
			st.set_color(Color(clampf(deep*.51,0.,1.),0.,0.,opacity))
			st.set_uv(p)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x,LAND.TOE_Y,p.y))
	for j in N:
		for i in W:
			var a:=j*W+i
			var b:=j*W+(i+1)%W
			for k in [a,a+W,b,b,a+W,b+W]: st.add_index(k)
	var draw:=_surface(st,"HighMountainPlungePool")
	var pool:=_finish.duplicate() as ShaderMaterial
	pool.set_shader_parameter("upwell",Vector2(LAND.FLOW[5].x,LAND.FLOW[5].z))
	draw.material_override=pool

func _dress() -> void:
	# Layered rock around the cascade and its receiver, away from the dry
	# hiking forks. The outlet disappears into an actual sheltered crevice.
	for row: Array in [
			[Vector2(9.70,-831.65),"boulders",7.45,.48],[Vector2(12.85,-835.15),"rocks_b",7.6,1.91],[Vector2(18.54,-833.36),"rocks_d",5.3,.61],
			[Vector2(30.4,-784.9),"rocks_d",5.7,.65],[Vector2(30.40,-777.30),"rocks_c",3.9,2.07],
			[Vector2(62.9,-796.1),"rocks_d",4.22,.62],[Vector2(71.3,-788.94),"rocks_c",3.6,.36],
			[Vector2(55.90,-769.38),"rocks_d",4.21,2.02],[Vector2(49.70,-770.64),"rocks_b",4.68,1.23],
			[Vector2(50.98,-766.80),"rocks_c",4.15,.90],[Vector2(45.80,-768.83),"rocks_d",4.8,1.52],
			[Vector2(48.16,-760.20),"rocks_c",3.15,1.63],[Vector2(42.85,-765.20),"rocks_d",4.42,.16],
			[Vector2(49.86,-764.88),"rocks_d",3.76,1.61],[Vector2(44.36,-760.64),"rocks_c",2.32,.93],
			[Vector2(37.49,-757.85),"rocks_b",3.47,1.28],[Vector2(35.25,-754.45),"rocks_c",4.28,1.57],
			[Vector2(36.68,-753.24),"rocks_d",3.26,.95],[Vector2(42.23,-753.78),"rocks_d",3.19,2.18],
			[Vector2(74.5,-758.06),"rocks_c",3.02,.86],[Vector2(82.25,-763.60),"rocks_d",4.4,1.3]]:
		var p:Vector2=row[0]
		if p.y < -775. and p.x < 80. and p.distance_to(UPWELL)>4.9:
			p=_dry_shore(p,1.02)
		Kit.place(self,row[1],_seated(p,float(row[2])*.31)-Vector3.UP*.26,row[3],row[2],"",.79)
	for entry: Array in [
			[Vector2(24.5,-799.3),6.2],[Vector2(29.24,-805.7),5.8],[Vector2(37.3,-804.64),7.5],
			[Vector2(51.7,-805.04),7.15],[Vector2(66.52,-801.43),5.65],[Vector2(73.2,-796.25),6.86],
			[Vector2(84.4,-775.4),8.35],[Vector2(81.61,-773.65),7.9],[Vector2(84.46,-770.97),7.35],
			[Vector2(80.13,-767.52),7.72],[Vector2(85.5,-764.85),6.88],[Vector2(98.90,-763.79),7.27],
			[Vector2(101.04,-772.74),6.8],[Vector2(98.5,-776.8),8.85],[Vector2(90.03,-778.21),7.7],
			[Vector2(101.50,-767.6),6.42],[Vector2(81.7,-782.02),6.0],[Vector2(56.70,-759.78),4.3]]:
		var p:Vector2=entry[0]
		if p.y < -775. and p.x < 78.:
			p=_dry_shore(p,1.13)
		Kit.place(self,"pines",_seated(p,.48)-Vector3.UP*.26,p.x*.79,entry[1])
	for p:Vector2 in [Vector2(65.25,-761.13),Vector2(69.7,-757.75),Vector2(75.7,-756.9),
			Vector2(79.94,-766.55),Vector2(72.8,-781.9),Vector2(78.7,-796.9),Vector2(63.9,-804.2)]:
		var dry:=_dry_shore(p,1.065) if p.y < -775. and p.x<81. else p
		Kit.place(self,"bush_snow",_ground(dry)-Vector3.UP*.18,dry.x*.83,1.66)
	# Stone bars break up the long climb; there is no trail marker for the
	# home itself. The handmade sign is readable only at the clearing.
	for p:Vector2 in [Vector2(59.5,-752.86),Vector2(71.4,-761.28),Vector2(68.8,-769.43)]:
		Kit.place(self,"rocks_d",_ground(p)-Vector3.UP*.24,p.y*.14,1.46,"",.68)

func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x,_terrain.land_face_y(p.x,p.y),p.y)

## Existing rock assets are broad and the high terrain is triangular.
## Seat their bases to several actual supporting samples instead of one
## center vertex on a slope, avoiding visibly suspended outer toes.
func _seated(p: Vector2, radius: float) -> Vector3:
	var samples: Array[float]=[]
	for v in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(.71,.71),Vector2(-.71,-.71)]:
		var q:=p+(v as Vector2)*radius
		samples.append(_terrain.land_face_y(q.x,q.y))
	samples.sort()
	return Vector3(p.x,minf(_terrain.land_face_y(p.x,p.y),samples[1]*.68+samples[2]*.32),p.y)

static func _dry_shore(p: Vector2, desired: float) -> Vector2:
	var r:=LAND.lake_r(p)
	if r>=desired or r<.05: return p
	return LAND.CENTER+(p-LAND.CENTER)*(desired/r)
