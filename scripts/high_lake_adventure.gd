extends Node3D
const WATERFALL_AUDIO := preload("res://scripts/ambient/waterfall_soundscape.gd")
const LAND := preload("res://scripts/high_lake_landform.gd")
const WATER := preload("res://shaders/high_lake_water.gdshader")
const UPWELL := Vector2(-48.0,-813.0)
var _terrain
var _finish: ShaderMaterial
var _market_tree_lanes:Array=[]
var _market_tree_pads:Array[Vector3]=[]

func build(terrain) -> Node3D:
	name="HighLakeAdventure"
	_terrain=terrain
	_finish=ShaderMaterial.new()
	_finish.shader=WATER
	# Draw broad standing water before the translucent feeder. Writing
	# depth from the feeder's transparent tail cuts a rectangular hole
	# in the lake when the two surfaces overlap.
	_finish.render_priority=-3
	_finish.set_shader_parameter("upwell",UPWELL)
	preload("res://scripts/high_lake_photo_backdrop.gd").install(self,true)
	_lake()
	_receiver()
	_cascade()
	add_child(load("res://scripts/high_lake_grand_falls.gd").new().build(terrain))
	add_child(load("res://scripts/visual/high_lake_cliff_detail.gd").new().build(terrain))
	_bridge()
	add_child(preload("res://scripts/high_lake_descent.gd").new().build(terrain))
	add_child(load("res://scripts/high_lake_path_lanterns.gd").new().build(terrain))
	var shops=load("res://scripts/props/high_lake_shops.gd").new().build(terrain)
	add_child(shops)
	add_child(load("res://scripts/props/high_lake_falls_lift.gd").new().build(terrain))
	_shop_groves()
	add_child(preload("res://scripts/high_lake_shore_residents.gd").new().build(terrain))
	_dress()
	_pine_shore()
	add_child(load("res://scripts/visual/high_lake_forest_detail.gd").new().build(terrain,self))
	add_child(preload("res://scripts/high_lake_shoreline.gd").new().build(terrain))
	add_child(preload("res://scripts/high_lake_snow_play.gd").new().build(terrain))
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
		var bridge_fan:=1.0-smoothstep(11.8,28.,absf(world.x-LAND.BRIDGE_SOUTH.x))
		var width:=lerpf(3.62+.26*sin(course*.36)+2.35*steep,17.6,bridge_fan)
		if world.x > -111.0 and world.x < -46.0:
			var lip_fan:=1.0-smoothstep(.7,7.1,absf(world.x-LAND.LOWER_CREST.x))
			width=lerpf(3.32,LAND.LOWER_WIDTH,lip_fan)
			width=lerpf(width,9.5,smoothstep(-56.8,-46.0,world.x))
		if world.x > -118.5 and world.x < -110.0 and world.y<156.0:
			width = lerpf(width,3.47,smoothstep(-117.5,-110.0,world.x))
		for j in COLUMNS:
			var u:=float(j)/(COLUMNS-1)
			var offset:=u*2.0-1.0
			var p:=world+across*offset*width
			var bed:float=_terrain.land_face_y(p.x,p.z)
			p.y=lerpf(p.y,minf(p.y,bed-.075),smoothstep(.75,1.,absf(offset)))
			var blend:=smoothstep(.015,.105,pct)*(1.0-smoothstep(.88,1.0,pct))
			var edge:=(1.0-smoothstep(.74,1.0,absf(offset)))*blend
			if world.x > -114.0 and world.x < -54.0:
				edge*=smoothstep(-.09,.31,p.y-bed)
			# The low stepped sill aerates much more strongly than the
			# feeder above; the standing lake still draws first.
			var lower:=smoothstep(-62.7,-60.0,world.x)*(1.0-smoothstep(-55.65,-52.8,world.x))
			mesh.set_uv(Vector2(u,course))
			mesh.set_color(Color(.36,1.0,maxf(steep,lower*.91),edge))
			mesh.add_vertex(p)
	for i in rows.size()-1:
		for j in COLUMNS-1:
			var a:=i*COLUMNS+j
			for index in [a,a+1,a+COLUMNS,a+1,a+COLUMNS+1,a+COLUMNS]: mesh.add_index(index)
	mesh.generate_normals()
	var fall_surface:=_surface(mesh,"HighMountainCascade")
	var brighter:=_finish.duplicate() as ShaderMaterial
	brighter.set_shader_parameter("whitewater_gain",1.56)
	brighter.set_shader_parameter("lower_spill",Vector4(LAND.LOWER_CREST.x,LAND.LOWER_CREST.z,LAND.LOWER_CREST.y,LAND.LAKE_Y))
	brighter.render_priority=-1
	fall_surface.material_override=brighter
	var landing: Vector3=LAND.FLOW[5]
	var fall:=WaterFx.splash(self,landing+Vector3.UP*.05,2.65,"water",Vector3(.62,0,.78),false)
	fall.get_node("Droplets").amount=32
	fall.get_node("Mist").amount=16
	# One real upper plunge source replaces the old quieter WaterFx loop.
	# The overlapping Grand Falls mist is still visual-only.
	WATERFALL_AUDIO.mark(self,landing+Vector3.UP*.20,8.15,LAND.FLOW[2].y-landing.y)
	var lip:=WaterFx.current_spray(self,widest_lip+Vector3.UP*.02,1.54,Vector3(.7,0,.69),1.48)
	lip.amount=8
	var ledge: Vector3=LAND.FLOW[4]
	var bounce:=WaterFx.current_spray(self,ledge+Vector3.UP*.036,.69,Vector3(.60,0,.80),1.62)
	bounce.amount=11
	set_meta("upper_cascade_crest",LAND.FLOW[1])
	set_meta("upper_cascade_receiver",landing)
	_lower_falls_finish()

func _lower_falls_finish() -> void:
	var root:=Node3D.new()
	root.name="TrestleLowerSpill"
	add_child(root)
	_lower_slate_sill(root)
	var toe:Vector3=LAND.LOWER_TOE
	var splash:=WaterFx.splash(root,toe+Vector3(1.11,.03,0),8.8,"water",Vector3.RIGHT,false)
	WATERFALL_AUDIO.mark(root,toe+Vector3.UP*.20,LAND.LOWER_WIDTH*2.0,LAND.LOWER_CREST.y-toe.y)
	var drops:=splash.get_node("Droplets") as CPUParticles3D
	drops.amount=23
	drops.emission_box_extents=Vector3(.71,.11,3.85)
	drops.initial_velocity_min=.59
	drops.initial_velocity_max=1.72
	drops.lifetime=.65
	var mist:=splash.get_node("Mist") as CPUParticles3D
	mist.amount=19
	mist.lifetime=2.0
	mist.emission_box_extents=Vector3(.92,.11,3.56)
	mist.initial_velocity_min=.43
	mist.initial_velocity_max=.98
	mist.direction=Vector3(.62,.60,0).normalized()
	for k in 3:
		var ring:=splash.get_node("Ring%d"%k) as MeshInstance3D
		ring.scale=Vector3(.29,1.,.64)
	# The cream-tinted broad face and real aeration stay on the registry's
	# main water mesh. The rock lip is the authored terrain underneath.
	root.set_meta("crest",LAND.LOWER_CREST)
	root.set_meta("receiver",LAND.LOWER_TOE)
	root.set_meta("lake_level",LAND.LAKE_Y)

# Local rock nose, deliberately under rail height. Its entire base is
# buried in the existing land. Water rolls off its top into the lake.
func _lower_slate_sill(root:Node3D) -> void:
	var rock:=SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS:=20
	# Anchor the nose behind the curtain, never down through its face.
	const PROFILE:=[Vector2(-4.05,-.88),Vector2(-2.91,-.29),
		Vector2(-1.40,-.15),Vector2(-.55,-.20),Vector2(-.76,-1.34),Vector2(-1.88,-1.72)]
	var points:=PackedVector3Array()
	var crest:Vector3=LAND.LOWER_CREST
	for i in range(SEGMENTS+1):
		var u:=float(i)/SEGMENTS*2.0-1.0
		var z:=crest.z+u*7.4
		var wave:=.17*sin(u*8.4)+.12*cos(u*19.2)
		var shoulder:=smoothstep(.53,.87,absf(u))
		var margin:=1.0-smoothstep(.78,1.0,absf(u))
		for j in PROFILE.size():
			var line:Vector2=PROFILE[j]
			var x:=crest.x+line.x+wave*(.65+.22*j)
			var floor:float=_terrain.land_face_y(x,z)-.14
			var y:=lerpf(floor,crest.y+line.y+margin*shoulder*.19,margin)
			if j==0:y=minf(y,floor)
			elif j==PROFILE.size()-1:y=minf(y,floor+.08)
			points.append(Vector3(x,y,z))
	for i in SEGMENTS:
		for j in PROFILE.size()-1:
			var n:=i*PROFILE.size()+j
			for k in [n,n+1,n+PROFILE.size(),n+1,n+PROFILE.size()+1,n+PROFILE.size()]:
				var v:=points[k]
				rock.set_uv(Vector2(v.z,v.y)*.3)
				rock.add_vertex(v)
	rock.generate_normals()
	var sill:=MeshInstance3D.new()
	sill.name="TrestleSlateWaterLip"
	sill.mesh=rock.commit()
	sill.material_override=Mats.snowy(Mats.stone_texture(),2.10,.01,Color("#515d61"),true,.88,.70)
	root.add_child(sill)

func _bridge() -> void:
	var crossing=load("res://scripts/props/high_lake_stone_crossing.gd").new()
	add_child(crossing.build(LAND.BRIDGE_SOUTH,LAND.BRIDGE_NORTH,_terrain))

# Perspective grouping, not a ring of identical trees. Leave the outlet,
# the southern viewing gap and the east bank approaches open.
func _pine_shore() -> void:
	var kit: Array=load("res://scripts/terrain.gd").pine_kit()
	if kit.is_empty(): return
	var poses:Array[Transform3D]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=6741
	var mesh:Mesh=kit[0]
	for arc in [[-.98,-.31,13],[-2.98,-1.84,19],[2.44,3.68,19],[1.86,2.38,7],
			[-1.61,-1.05,15],[.12,.98,17]]:
		var n:int=arc[2]
		for i in n:
			var a:=lerpf(arc[0],arc[1],float(i)/maxi(n-1,1))+rng.randf_range(-.061,.061)
			var p:=LAND.edge(a,rng.randf_range(1.066,1.240))
			var d:=LAND.footway(p).x
			if d<3.0 or LAND.sample(p,LAND.FLOW).x<5.4: continue
			var height:=rng.randf_range(4.7,8.1)
			var scale:float=float(kit[1])*height
			var pose:=_shore_pine_landing(p,a*5.8,scale,height,i)
			if not pose.origin.is_finite():continue
			if poses.any(func(prior:Transform3D)->bool:return Vector2(prior.origin.x,prior.origin.z).distance_squared_to(Vector2(pose.origin.x,pose.origin.z))<7.5):continue
			poses.append(pose)
	if not poses.is_empty():
		load("res://scripts/pine_render_chunks.gd").add_to(self,mesh,poses,"BackcountrySnowPineStands",41.0)
	set_meta("shore_pines_added",poses.size())
	set_meta("shore_pine_seats",poses)

func _snow_swamp() -> void:
	var mush:=ShaderMaterial.new()
	mush.shader=preload("res://shaders/stump_swamp.gdshader")
	mush.set_shader_parameter("mud_scan",load("res://assets/shared/world_detail/stony_dirt_path_color.webp"))
	mush.set_shader_parameter("mud_normal",preload("res://assets/shared/world_detail/stony_dirt_path_normal.webp"))
	mush.set_shader_parameter("mud_roughness",preload("res://assets/shared/world_detail/stony_dirt_path_roughness.webp"))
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
		var p:=Vector2(LAND.HOME.x+3.07+sin(i*.57)*.35,LAND.HOME.z+5.40-i*.70)
		var at:=_ground(p)+Vector3.UP*.037
		var board:=MeshInstance3D.new()
		var plank:=BoxMesh.new()
		plank.material=wood
		plank.size=Vector3(1.03,.075,.288+.07*cos(i*1.62))
		board.mesh=plank
		board.position=at
		board.rotation.y=.19*cos(i*.91)
		add_child(board)
		for side:float in [-1.,1.]:
			var base:Vector3=at+Basis(Vector3.UP,board.rotation.y)*Vector3(side*.35,-.045,0.)
			var y:float=_terrain.land_face_y(base.x,base.z)
			var depth:float=maxf(.10,base.y-y+.09)
			var peg:=MeshInstance3D.new()
			var stake:=BoxMesh.new()
			stake.material=wood
			stake.size=Vector3(.115,depth,.115)
			peg.mesh=stake
			peg.position=Vector3(base.x,base.y-depth*.5,base.z)
			add_child(peg)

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
	pool.render_priority=-2
	pool.set_shader_parameter("upwell",Vector2(LAND.FLOW[5].x,LAND.FLOW[5].z))
	draw.material_override=pool

func _dress() -> void:
	# Sidewall and boulder roof hide the origin but keep the face visible.
	for row: Array in [
			[Vector2(-140.5,-857.4),"boulders",12.4,.44],[Vector2(-146.5,-855.5),"rocks_b",8.1,1.91],
			[Vector2(-136.7,-851.9),"rocks_d",8.4,.61],[Vector2(-154.4,-845.9),"rocks_d",7.7,.65],
			[Vector2(-146.4,-837.5),"rocks_b",6.7,2.07],[Vector2(-157.2,-835.6),"rocks_b",7.2,.62],
			[Vector2(-151.8,-819.4),"rocks_c",5.7,.90],[Vector2(-139.2,-828.3),"rocks_d",6.2,1.52],
			[Vector2(-111.,-820.),"rocks_c",4.7,1.63],[Vector2(-88.,-807.),"rocks_d",4.42,.16],
			[Vector2(-85.,-824.),"rocks_c",4.9,1.61],[Vector2(-54.,-821.),"rocks_d",4.4,.93]]:
		var p:Vector2=row[0]
		preload("res://scripts/high_lake_escarpment.gd").seat_rock(self,_terrain,p,row[1],row[2],row[3],.79)
	for n in 19:
		var a:=lerpf(-1.55,1.55,float(n)/18.)
		var p:=LAND.edge(a,1.14+.07*sin(n*.71))
		if not LAND.clear_plants(p):
			Kit.place(self,"bush_snow",_ground(p)-Vector3.UP*.18,p.x*.83,1.5+.45*sin(n*2.1))
	_forest()

func _shop_groves() -> void:
	var market=load("res://scripts/high_lake_market_plan.gd")
	var kit:Array=load("res://scripts/terrain.gd").pine_kit()
	if kit.is_empty():return
	var poses:Array[Transform3D]=[]
	_market_tree_lanes=[market.sidewalk(0),market.sidewalk(4),market.PASSAGE]+market.NORTH_JOIN+market.SOUTH_JOIN
	for k in market.MARKET_ROWS.size()+market.POPUPS.size():
		_market_tree_pads.append(market.counter(k)[0])
	var rng:=RandomNumberGenerator.new()
	rng.seed=20381
	for i in market.MARKET_ROWS.size():
		var row:Array=market.MARKET_ROWS[i]
		var a:Vector3=row[0]
		var forward:=Basis(Vector3.UP,float(row[1])).z
		for j in 38:
			var at:=a-forward*(5.6+floori(float(j)/4.)*2.5)+forward.cross(Vector3.UP)*(float(j%4)-1.5)*2.38
			var p:=Vector2(at.x,at.z)+Vector2(rng.randf_range(-.75,.75),rng.randf_range(-.75,.75))
			if _market_canopy_clear(p,1.4):continue
			if LAND.footway(p).x<4.2 or _terrain.land_face_y(p.x,p.y)<LAND.LAKE_Y+.38:continue
			var height:=rng.randf_range(4.2,8.0)
			var tall:float=float(kit[1])*height
			var yaw:=rng.randf()*TAU
			var seated:=_fit_market_pine(p,yaw,tall,height)
			if not seated.origin.is_finite():continue
			if poses.any(func(prior:Transform3D)->bool:return Vector2(prior.origin.x,prior.origin.z).distance_squared_to(Vector2(seated.origin.x,seated.origin.z))<6.25):continue
			var foot:=seated.origin
			poses.append(seated)
			var shrub:=Vector2(foot.x+.5,foot.z+.71)
			if j%3==0 and not _market_canopy_clear(shrub,.40):
				Kit.place(self,"bush_snow",_ground(shrub)-Vector3.UP*.12,i*.34,1.62)
	var previous_count:=poses.size()
	# Extend groves onto the snowy benches above the market and into
	# pockets between the lake trail's traverses, not a uniform grid.
	for patch:Array in [
		[Rect2(-111.,-889.,30.,48.),18,6.2,10.4],
		[Rect2(-92.,-810.,30.,48.),16,5.5,9.2],
		[Rect2(-62.,-880.,45.,36.),18,3.3,5.9],
		[Rect2(-60.,-794.,34.,36.),12,4.4,7.7]]:
		var bounds:Rect2=patch[0]
		var target:int=patch[1]
		var added:=0
		for try_index in range(target*16):
			if added>=target:break
			var p:=bounds.position+Vector2(rng.randf(),rng.randf())*bounds.size
			var height:=rng.randf_range(patch[2],patch[3])
			var scale:float=kit[1]*height
			var ground:float=_terrain.land_face_y(p.x,p.y)
			if ground<LAND.LAKE_Y+.65 or _market_canopy_clear(p,minf(2.5,height*.35)):continue
			if poses.any(func(prior:Transform3D)->bool:return Vector2(prior.origin.x,prior.origin.z).distance_squared_to(p)<16.):continue
			var seated:=_fit_market_pine(p,rng.randf()*TAU,scale,height)
			if not seated.origin.is_finite():continue
			poses.append(seated)
			added+=1
	if not poses.is_empty():
		load("res://scripts/pine_render_chunks.gd").add_to(self,kit[0],poses,"SnowJungleMarketTreeCanopy",32.0)
	set_meta("market_tree_count",poses.size())
	set_meta("market_tree_seats",poses)
	set_meta("market_tree_extension_count",poses.size()-previous_count)

func _market_canopy_clear(p:Vector2,radius:float)->bool:
	if LAND.clear_plants(p) or LAND.footway(p).x<3.05+radius:return true
	for pad:Vector3 in _market_tree_pads:
		if p.distance_to(Vector2(pad.x,pad.z))<3.30+radius:return true
	for lane:Array in _market_tree_lanes:
		if LAND.sample(p,lane).x<2.1+radius:return true
	if p.x>-80. and p.x<-24. and p.y>-850. and p.y<-780.:
		if LAND.sample(p,LAND.RAIL.OPEN).x<4.0+radius:return true
	return false

func _fit_market_pine(p:Vector2,yaw:float,scale:float,height:float) -> Transform3D:
	var basis:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale)
	var feet:Array=load("res://scripts/terrain.gd").BEE_PINE_FEET
	var spot:=_ground(p)
	for spread:float in [1.,.78,.60,.46,.32]:
		var pose:=Transform3D(Basis(basis.x*spread,basis.y,basis.z*spread),spot)
		var low:=INF
		var high:=-INF
		for foot:Vector3 in feet:
			var base:=pose*foot
			var q:=Vector2(base.x,base.z)
			if _market_canopy_clear(q,.15) or _terrain.land_face_y(q.x,q.y)<LAND.LAKE_Y+.38:
				low=INF
				break
			var delta:float=_terrain.land_face_y(q.x,q.y)-base.y
			low=minf(low,delta)
			high=maxf(high,delta)
		if is_finite(low) and high-low<=minf(1.36,height*.20):
			pose.origin.y+=low-.15
			return pose
	return Transform3D(basis,Vector3.INF)

func _forest() -> void:
	var kit: Array=load("res://scripts/terrain.gd").pine_kit()
	if kit.is_empty(): return
	var trees: Array[Transform3D]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=43817
	for j in 19:
		for i in 9:
			var z:float=-914.+float(j)*7.66+rng.randf_range(-2.85,2.85)
			var x:float=103.+i*9.5+rng.randf_range(-3.2,3.2)+sin(z*.06)*5.2
			var p:=Vector2(x,z)
			if rng.randf()<.19 or LAND.clear_plants(p): continue
			if p.distance_to(Vector2(LAND.HOME.x,LAND.HOME.z))<13.8:continue
			if absf(_terrain.land_face_y(x-1.7,z)-_terrain.land_face_y(x+1.7,z))>5.6:continue
			var height:=rng.randf_range(5.0,9.6)
			var scale:float=float(kit[1])*height
			var at:=Vector3.INF
			for offset:Vector2 in [Vector2.ZERO, Vector2(1.8,0), Vector2(-1.8,0), Vector2(0,2.1),
				Vector2(0,-2.1), Vector2(2.6,1.9), Vector2(-2.6,-1.9)]:
				var q:=p+offset
				if LAND.clear_plants(q) or LAND.footway(q).x<4.1 or q.distance_to(Vector2(LAND.HOME.x,LAND.HOME.z))<13.8:continue
				var candidate:=_pine_seat(q,kit[0],scale,height)
				if not candidate.is_finite():continue
				var clear:=true
				for tree:Transform3D in trees:
					if Vector2(tree.origin.x,tree.origin.z).distance_squared_to(q)<6.25:
						clear=false
						break
				if clear:
					at=candidate
					break
			if not at.is_finite():continue
			trees.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),at))
			if i%3==0 and j%3==0:
				Kit.place(self,"bush_snow",at+Vector3(.95,.02,.69),j*.91,1.3)
	# Closer sheltering pines around the back and sides of the stump.
	# Leave the main discovery lane and both thaw basins open.
	for row in 2:
		for i in 12:
			var a:=lerpf(3.21,6.23,float(i)/11.)+row*.085
			var radius:=10.6+row*4.25
			var p:=Vector2(LAND.HOME.x,LAND.HOME.z)+Vector2(cos(a),sin(a))*radius
			if LAND.footway(p).x<3.6:continue
			if LAND.THAW_POOLS.any(func(pool:Array)->bool:return p.distance_to(Vector2(pool[0]))<4.5):continue
			var height:=rng.randf_range(7.2,10.8)
			var scale:float=float(kit[1])*height
			var at:=_pine_seat(p,kit[0],scale,height)
			if not at.is_finite():continue
			if trees.any(func(prior:Transform3D)->bool:return Vector2(prior.origin.x,prior.origin.z).distance_squared_to(p)<7.3):continue
			trees.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),at))
	# Staggered, full lower boughs on the lake-facing side of the clearing.
	# Keep the crooked approach open; the view only opens up at its last bend.
	var veil: Array[Vector4]=[]
	for row in range(2):
		for i in range(16):
			var angle:float=lerpf(1.02,3.47,float(i)/15.)+row*.068
			var radius:float=16.7+row*6.4
			var p:=Vector2(LAND.HOME.x,LAND.HOME.z)+Vector2(cos(angle),sin(angle))*radius
			if LAND.footway(p).x<3.45:continue
			var height:float=rng.randf_range(8.4,11.6)
			var scale:float=float(kit[1])*height
			var at:=Vector3.INF
			var radial:=Vector2(cos(angle),sin(angle))
			var tangent:=Vector2(-radial.y,radial.x)
			for offset:Vector2 in [Vector2.ZERO, radial*1.85, radial*-1.45, tangent*1.42, tangent*-1.68,
				radial*2.7+tangent*1.5, radial*3.3-tangent*1.38]:
				var q:=p+offset
				if LAND.footway(q).x<3.45 or q.distance_to(Vector2(LAND.HOME.x,LAND.HOME.z))<14.5:continue
				var candidate:=_pine_seat(q,kit[0],scale,height)
				if not candidate.is_finite():continue
				var clear:=true
				for tree:Vector4 in veil:
					if Vector2(tree.x,tree.z).distance_squared_to(q)<5.0:
						clear=false
						break
				if clear:
					at=candidate
					break
			if not at.is_finite():continue
			trees.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),at))
			veil.append(Vector4(at.x,at.y+(kit[0] as Mesh).get_aabb().position.y*scale,at.z,height))
	# Low overlapping boughs close the diagonal sightline from the south
	# lookout without blocking the route around the back of these trees.
	for p: Vector2 in [Vector2(129.0,-875.6),Vector2(131.2,-879.8),Vector2(128.0,-871.4),
		Vector2(109.9,-823.),Vector2(107.6,-820.),Vector2(108.6,-816.8)]:
		var height:=10.1
		var scale:float=float(kit[1])*height
		var at:=_pine_seat(p,kit[0],scale,height)
		if not at.is_finite():continue
		trees.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale),at))
		veil.append(Vector4(at.x,at.y+(kit[0] as Mesh).get_aabb().position.y*scale,at.z,height))
		Kit.place(self,"bush_snow",_ground(p+Vector2(1.,.7))-Vector3.UP*.13,p.x*.12,1.75)
	set_meta("cottage_screen_pines", veil)
	if not trees.is_empty():
		load("res://scripts/pine_render_chunks.gd").add_to(self,kit[0],trees,"EastSnowSwampForest",185.0)
	set_meta("forest_pines_added",trees.size())

func _shore_pine_landing(p:Vector2,yaw:float,scale:float,height:float,index:int) -> Transform3D:
	var radial:=(p-LAND.CENTER).normalized()
	var tangent:=Vector2(-radial.y,radial.x)
	var phase:=1.0 if index%2==0 else -1.0
	var basis:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale)
	for offset:Vector2 in [Vector2.ZERO,radial*1.8,radial*3.8,tangent*1.8*phase,tangent*-2.1*phase,
		radial*5.6+tangent*2.1*phase,radial*6.8-tangent*2.8*phase,
		radial*8.4+tangent*3.5*phase,radial*9.6-tangent*3.5*phase]:
		var q:=p+offset
		if LAND.lake_r(q)<1.055 or LAND.clear_plants(q) or _terrain.land_face_y(q.x,q.y)<LAND.LAKE_Y+.22:continue
		for spread:float in [1.0,.83,.67,.53,.44]:
			var shape:=Basis(basis.x*spread,basis.y,basis.z*spread)
			var pose:=Transform3D(shape,_ground(q))
			var low:=INF
			var high:=-INF
			# This mesh has four trunks, not one at its AABB bottom.
			# Place the actual feet after rotation and scaling.
			for foot:Vector3 in load("res://scripts/terrain.gd").BEE_PINE_FEET:
				var base:=pose*foot
				var ground:float=_terrain.land_face_y(base.x,base.z)
				var footprint:=Vector2(base.x,base.z)
				if ground<LAND.LAKE_Y+.29 or LAND.footway(footprint).x<1.86:
					low=INF
					break
				low=minf(low,ground-base.y)
				high=maxf(high,ground-base.y)
			if is_finite(low) and high-low<clampf(height*.245,.95,1.72):
				pose.origin.y+=low-.14
				return pose
	return Transform3D(basis,Vector3.INF)

func _pine_seat(p:Vector2,mesh:Mesh,scale:float,height:float) -> Vector3:
	var v:=_ground(p)
	var low:=v.y
	var high:=v.y
	var rad:=minf(1.25,.36+.106*height)
	for i in 8:
		var a:=TAU*float(i)/8.0
		var q:=p+Vector2(cos(a),sin(a))*rad
		var y:float=_terrain.land_face_y(q.x,q.y)
		low=minf(low,y)
		high=maxf(high,y)
	# Don't put trees into the banks of the grade cuts. Land-face sampling
	# uses the actual rendered triangle, not the interpolated height grid.
	if high-low>minf(1.64,height*.255) or high-v.y>.88:return Vector3.INF
	v.y-=mesh.get_aabb().position.y*scale+maxf(.12,v.y-low+.14)
	return v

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
