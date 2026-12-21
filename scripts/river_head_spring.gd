extends Node3D
## Upstream extension of the existing river, in head-local metres:
## X heads into the unoccupied western shoulder; Y is upstream.
const CENTER := Vector2(3.60,10.90)
const RADII := Vector2(2.82,3.24)
const RISE := 2.30
const LIP := 7.75
const TOE := 5.15
const FEED := 3.20
const BUBBLES := Vector2(4.63,12.02)
var _frame: Transform3D
var _base: float
var _finish: ShaderMaterial
var _ground := PackedVector3Array()

static func station(s: float) -> Vector2:
	var u:=smoothstep(FEED,LIP,s)
	var center:=2.58*u
	return Vector2(center,s)

static func level(s: float) -> float:
	# Horizontal spill at the crest, accelerating curtain, quiet runout.
	return lerpf(.086,RISE,smoothstep(TOE-.10,LIP-.72,s))

static func width(s: float) -> float:
	return lerpf(1.04,1.79,smoothstep(FEED,LIP,s)) + .11*sin(s*1.35)*smoothstep(FEED,TOE,s)

static func basin_radius(a: float) -> float:
	return 1.0+.07*sin(a*3.0+.48)+.055*cos(a*5.0-1.24)

static func grade(at: Vector2, h: float, base: float) -> float:
	if at.y<2.12 or at.y>16.7 or at.x< -1.75 or at.x>8.2:
		return h
	var d:=(at-CENTER)/RADII
	var r:=d.length()/basin_radius(atan2(d.y,d.x))
	var bowl:=base+RISE-.94+1.96*smoothstep(.63,1.15,r)
	var bulk:=(1.0-smoothstep(.94,1.61,r))*smoothstep(6.3,8.5,at.y)
	var shaped:=lerpf(h,bowl,bulk)
	if at.y<LIP+.86:
		var center:=station(at.y).x
		var wet_dist:=absf(at.x-center)
		var trough:=level(at.y)+base-.67+maxf(0.,wet_dist-width(at.y)*.68)*.56
		var cut := ((1.0-smoothstep(width(at.y)*.92,width(at.y)+1.70,wet_dist))*
			smoothstep(2.12,3.21,at.y)*(1.0-smoothstep(LIP,LIP+.86,at.y)))
		shaped=lerpf(shaped,minf(shaped,trough),cut)
	return shaped

func build(terrain, at: Vector2, up: Vector2, water_y: float) -> Node3D:
	name="GlacierMeltwaterSource"
	var across:=up.orthogonal()
	_frame=Transform3D(Basis(Vector3(across.x,0,across.y),Vector3.UP,
		Vector3(up.x,0,up.y)),Vector3(at.x,0,at.y))
	_base=water_y
	_ground=terrain.visual_surface_vertices()
	_finish=ShaderMaterial.new()
	_finish.shader=preload("res://shaders/river_head_spring.gdshader")
	var mouth:=_water_at(BUBBLES,RISE)
	_finish.set_shader_parameter("upwell",Vector2(mouth.x,mouth.z))
	_basin(terrain)
	_spillway(terrain)
	# Talus overlaps the rear edge of the pool, hiding the underground
	# opening while leaving the actual upwelling visible above it.
	for row: Array in [
			[Vector2(5.85,13.62),"rocks_b",4.8,.08,.82],
			[Vector2(3.25,14.10),"rocks_c",4.4,1.74,.82],
			[Vector2(6.26,11.53),"rocks_c",3.25,2.16,.80],
			[Vector2(1.15,12.87),"rocks_d",3.25,.92,.61],
			[Vector2(5.23,8.65),"rocks_d",2.42,.12,.73],
			[Vector2(1.0,9.91),"rocks_d",1.68,.55,.64],
			[Vector2(.45,7.03),"rocks_b",2.71,2.17,.82],
			[Vector2(3.56,6.23),"rocks_c",2.71,.77,.65],
			[Vector2(2.28,4.43),"rocks_d",1.50,1.92,.61],
			[Vector2(-1.32,4.22),"rocks_d",1.28,.42,.57]]:
		var p:=_water_at(row[0],0.)
		p.y=terrain.visual_surface_y(p.x,p.z,_ground)-.22
		Kit.place(self,row[1],p,row[3],row[2],"",row[4])
	var toe:=_water_at(station(TOE),level(TOE))
	var spray := WaterFx.splash(self,toe+Vector3.UP*.06,1.95,"water",Vector3(-up.x,0,-up.y),true)
	for node in spray.get_children():
		if node is AudioStreamPlayer3D:
			node.volume_db=-13.0
	var shots := spray.get_node("Droplets") as CPUParticles3D
	shots.amount=34
	shots.initial_velocity_min=1.24
	shots.initial_velocity_max=2.71
	var mist:=spray.get_node("Mist") as CPUParticles3D
	mist.amount=16
	mist.lifetime=1.70
	var boil:=WaterFx.current_spray(self,mouth+Vector3.UP*.012,.52,Vector3(-up.x,0,-up.y),.82)
	boil.amount=6
	boil.emission_box_extents=Vector3(.22,.025,.20)
	boil.spread=43.
	set_meta("upwell",mouth)
	set_meta("crest",_water_at(station(LIP),RISE))
	set_meta("receiver",toe)
	set_meta("river_join",_water_at(station(FEED),level(FEED)))
	_ground=PackedVector3Array()
	return self

func _water_at(p: Vector2, lift: float) -> Vector3:
	return _frame*Vector3(p.x,_base+lift,p.y)

func _basin(terrain) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SPOKES:=52
	const RINGS:=9
	for ring in range(RINGS+1):
		var f:=float(ring)/RINGS
		for i in SPOKES:
			var a:=float(i)*TAU/SPOKES
			var loc:=CENTER+Vector2(cos(a),sin(a))*RADII*f*basin_radius(a)*1.105
			var p:=_water_at(loc,RISE)
			var bed: float=terrain.visual_surface_y(p.x,p.z,_ground)
			var depth:=smoothstep(-.045,.39,p.y-bed)
			st.set_color(Color(clampf((p.y-bed)/1.35,0.,1.),0.,0.,depth))
			st.set_uv(loc)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	for ring in RINGS:
		for i in SPOKES:
			var j: int=ring*SPOKES+i
			var k: int=ring*SPOKES+(i+1)%SPOKES
			for a in [j,j+SPOKES,k,k,j+SPOKES,k+SPOKES]: st.add_index(a)
	_surface(st,"HeadSpringBasin")

func _spillway(terrain) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ACROSS:=11
	const ROWS:=34
	var travel:=0.
	var last:=_water_at(station(LIP+.68),RISE)
	for row in ROWS:
		var s:=lerpf(LIP+.68,FEED-.07,float(row)/(ROWS-1))
		var mid:=_water_at(station(s),level(s))
		travel+=mid.distance_to(last)
		var ford:=smoothstep(TOE-.13,TOE+.35,s)*(1.-smoothstep(LIP-.93,LIP-.46,s))
		for i in ACROSS:
			var uv:=float(i)/(ACROSS-1)
			var u:=uv*2.0-1.0
			var p:=_water_at(station(s)+Vector2(u*width(s),0.),level(s))
			var bed:float=terrain.visual_surface_y(p.x,p.z,_ground)
			p.y=lerpf(p.y,minf(p.y,bed-.07),smoothstep(.76,1.0,absf(u)))
			st.set_color(Color(.38,1.,ford,(1.-smoothstep(.71,1.0,absf(u)))*
				smoothstep(FEED-.071,FEED+.29,s)*(1.-smoothstep(LIP+.26,LIP+.68,s))))
			st.set_uv(Vector2(uv,travel))
			st.add_vertex(p)
		last=mid
	for row in ROWS-1:
		for i in ACROSS-1:
			var a:=row*ACROSS+i
			for id in [a,a+1,a+ACROSS,a+1,a+ACROSS+1,a+ACROSS]: st.add_index(id)
	st.generate_normals()
	_surface(st,"HeadSpringSpill")

func _surface(st: SurfaceTool, label: String) -> void:
	var m:=MeshInstance3D.new()
	m.name=label
	m.mesh=st.commit()
	m.material_override=_finish
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
