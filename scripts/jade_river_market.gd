extends Node3D

# A low meltwater runnel at the base of the city, separate from the upland river.
const WEST := -140.0
const EAST := -98.0
const BRIDGE_X := -119.0
const ROAD := [Vector2(-119.0,-64.0),Vector2(-113.0,-62.0),Vector2(-105.2,-61.8),
	Vector2(-98.0,-62.25),Vector2(-96.1,-65.0),Vector2(-96.45,-70.4),Vector2(-94.2,-74.0),
	Vector2(-90.5,-74.0),Vector2(-85.0,-74.0)]
var stone:Material
var trim:Material
var wood:Material

static func stream_z(x:float)->float:
	return -33.55 + 0.56*sin((x+119.0)*0.12) - 0.28*sin((x+119.0)*0.23)

static func stream_y(x:float)->float:
	return lerpf(-33.48,-32.89,clampf((x-WEST)/(EAST-WEST),0.0,1.0))

static func grade(x:float,z:float,base:float)->float:
	if x<WEST-3.0 or x>EAST+3.0 or z<-37.9 or z>-24.1:
		return base
	var k:=smoothstep(WEST-3.0,WEST+1.0,x)*(1.0-smoothstep(EAST-1.0,EAST+3.0,x))
	var toward:=z-stream_z(x)
	var h:=lerpf(base,-32.0,k*(smoothstep(1.9,3.7,toward)*(1.0-smoothstep(6.0,8.4,toward))))
	h=lerpf(h,-31.93,k*(1.0-smoothstep(1.08,2.66,absf(z+28.05))))
	var bank:=1.0-smoothstep(2.37,4.13,absf(toward))
	var bed:=stream_y(x)-0.95+0.28*smoothstep(0.70,2.70,absf(toward))
	h=lerpf(h,minf(h,bed),k*bank)
	return h

static func clear(x:float,z:float)->bool:
	return x>WEST-0.7 and x<EAST+0.7 and z>-38.6 and z<-26.1

func build(terrain:Terrain)->Node3D:
	name="JadeRiverMarket"
	stone=Mats.snowy(Mats.stone_texture(),0.50,0.11,Color("#b5af9d"),false,0.90,0.57)
	trim=Mats.snowy(Mats.stone_texture(),0.69,0.16,Color("#e7d9bc"),false,0.94,0.44)
	wood=Mats.dark_wood()
	_runnel()
	_bridge()
	var inner:Array[Vector2]=[]
	inner.assign(ROAD)
	_flagstones(terrain,inner,1.42,"MarketToCliffSteps")
	_flagstones(terrain,[Vector2(-119,-62),Vector2(-119,-54),Vector2(-119,-45),Vector2(-119,-38.15)],1.75,"SouthGateMarketStreet")
	_flagstones(terrain,[Vector2(-138,-28.0),Vector2(-131,-28.0),Vector2(-123,-27.95),Vector2(-119,-28.0),
		Vector2(-114,-28.0),Vector2(-105,-28.0),Vector2(-100,-28.0)],1.0,"RiversideMarketWalk")
	_gate(Vector3(-119,-32,-38.25),"WATER GATE","")
	_gate(Vector3(-93.75,-32,-74),"CLIFF STEPS","east")
	# Two waterside pavilions, on the same bank as the causeway.
	for p in [Vector3(-129.2,-31.94,-27.9),Vector3(-108.4,-31.94,-27.85)]:
		var roof:=Architecture.roof(3.0,2.2,0.62,0.50,0.39,Mats.roof("green"))
		roof.position=p+Vector3.UP*2.7; add_child(roof)
		for x in [-1.32,1.32]:
			for z in [-0.77,0.77]:
				_box(p+Vector3(x,1.30,z),Vector3(0.14,2.60,0.14),wood)
		_box(p+Vector3(0,0.44,0.46),Vector3(2.6,0.88,0.53),wood,true)
		Kit.place(self,"market_goods",p+Vector3(0,0.07,0.62),0.0,1.35,"")
		for k in [-0.82,0.82]:
			add_child(HangingLantern.new().build(p+Vector3(k,2.35,-0.68),0.29,false))
	for p in [Vector3(-113,-31.9,-61.25),Vector3(-102,-31.9,-61.25),Vector3(-95.35,-31.8,-71.1)]:
		_box(p+Vector3.UP*1.0,Vector3(0.15,2.0,0.15),wood)
		add_child(HangingLantern.new().build(p+Vector3.UP*2.12,0.28,false))
	return self

func _gate(at:Vector3,label:String,turn:String)->void:
	var gate:=Architecture.paifang(10.8,5.15)
	gate.position=at
	if turn=="east": gate.rotation.y=PI*0.5
	add_child(gate)
	var sign:=Label3D.new()
	sign.text=label; sign.font_size=56; sign.pixel_size=0.011
	sign.outline_size=6; sign.modulate=Color("#f5e3aa")
	sign.position=Vector3(0,4.11,0.36)
	gate.add_child(sign)

func _flagstones(terrain:Terrain,path:Array,half:float,label:String)->void:
	var verts:=terrain.visual_surface_vertices()
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=0
	for j in path.size()-1:
		var a:Vector2=path[j]; var b:Vector2=path[j+1]
		var d:Vector2=(b-a).normalized()
		var side:=Vector2(-d.y,d.x)
		var steps:=ceili(a.distance_to(b)/1.08)
		for i in range(0 if j==0 else 1,steps+1):
			var angle:Vector2=side
			if i==steps and j<path.size()-2:
				var f:Vector2=(path[j+2]-b).normalized()
				angle=(side+Vector2(-f.y,f.x)).normalized()
			for k in [-1.0,0.0,1.0]:
				var q:Vector2=a.lerp(b,float(i)/steps)+angle*(half*float(k))
				var y:float=terrain.visual_surface_y(q.x,q.y,verts)
				st.set_uv(q*0.24)
				st.add_vertex(Vector3(q.x,y+0.085,q.y))
			n+=1
	for i in n-1:
		for k in 2:
			var a:=i*3+k; var b:=a+3
			for v in [a,b,a+1,a+1,b,b+1]: st.add_index(v)
	st.generate_normals()
	var m:=MeshInstance3D.new(); m.name=label; m.mesh=st.commit(); m.material_override=trim
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _runnel()->void:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 45:
		var x:=lerpf(WEST,EAST,float(i)/44.0)
		for j in [-1.0,1.0]:
			var width:=lerpf(1.78,2.24,0.5+0.5*sin(float(i)*0.39))
			st.set_uv(Vector2(x,float(j)*0.5+0.5))
			st.add_vertex(Vector3(x,stream_y(x),stream_z(x)+width*float(j)))
	for i in 44:
		for k in [2*i,2*i+2,2*i+1,2*i+1,2*i+2,2*i+3]: st.add_index(k)
	st.generate_normals()
	var m:=MeshInstance3D.new(); m.name="MarketMeltwater"; m.mesh=st.commit()
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new(); var sh:=Shader.new()
	sh.code="""shader_type spatial;
	render_mode cull_disabled;
	float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453); }
	float n21(vec2 p) {
		vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
		return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);
	}
	void fragment() {
		vec2 current=vec2(UV.x+TIME*0.48,UV.y*3.6);
		float swell=n21(current*vec2(0.76,2.8));
		float ripples=n21(current*vec2(4.1,8.0)+vec2(swell*1.92,0));
		float shore=1.0-smoothstep(0.0,0.17,min(UV.y,1.0-UV.y));
		float flecks=smoothstep(0.77,0.97,ripples)*(0.10+shore*0.19);
		ALBEDO=mix(vec3(0.09,0.27,0.31),vec3(0.29,0.54,0.57),0.17+swell*0.25+shore*0.15+flecks);
		ROUGHNESS=0.30+shore*0.42+ripples*0.08;
		SPECULAR=0.46;
	}"""
	mat.shader=sh; m.material_override=mat; add_child(m)
	for i in 24:
		var x:=WEST+float(i)*1.8+0.55
		var z:=stream_z(x)
		for side in [-1.0,1.0]:
			var lim:=2.25+0.19*sin(float(i)*0.72+float(side))
			var foot:=Vector3(x,stream_y(x)-0.10,z+lim*float(side))
			if absf(x-BRIDGE_X)>2.55:
				var r:=_box(foot,Vector3(1.90,0.84,0.49),stone)
				r.rotation.y=0.07*cos(float(i)*0.39)*float(side)
	# The cutstone inlets visibly terminate the channel at both ends.
	for x in [WEST,EAST]:
		var c:=Vector3(x,stream_y(x),stream_z(x))
		for p in [-1.79,1.79]: _box(c+Vector3(0,0.60,p),Vector3(1.40,1.96,0.68),stone)
		_box(c+Vector3(0,1.38,0),Vector3(1.45,1.04,4.20),trim)
		var shade:=StandardMaterial3D.new(); shade.albedo_color=Color("#263d40"); shade.roughness=0.99
		_box(c+Vector3(-0.17,-0.03,0),Vector3(0.26,2.0,3.18),shade)

static func bridge_height(z:float)->float:
	var t:=clampf((z+39.1)/11.6,0.0,1.0)
	return -32.27+0.70*sin(PI*t)

func _bridge()->void:
	var top:=SurfaceTool.new(); top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=24
	for j in n+1:
		var z:=-39.1+float(j)*11.6/n
		for x in [-1.99,1.99]:
			top.add_vertex(Vector3(BRIDGE_X+float(x),bridge_height(z),z))
	for j in n:
		var a:=j*2
		for ix in [a,a+1,a+2,a+1,a+3,a+2]: top.add_index(ix)
	top.generate_normals()
	var m:=MeshInstance3D.new(); m.name="StoneWaterGateBridge"
	m.mesh=top.commit(); m.material_override=trim; add_child(m)
	var sb:=StaticBody3D.new(); sb.name="WaterGateBridgeDeck"
	var c:=CollisionShape3D.new(); c.shape=m.mesh.create_trimesh_shape()
	sb.add_child(c); add_child(sb)
	# The arch ring is visible from each bank, while the water runs under the deck.
	for side in [-1.0,1.0]:
		_arch_skin(float(side))
		for j in 14:
			var t:=float(j)/13.0
			var a:=PI*t
			var z:=-33.28-3.43*cos(a)
			var y:=-33.89+1.94*sin(a)
			var p:=Vector3(BRIDGE_X+2.01*float(side),y,z)
			var arch:=_box(p,Vector3(0.63,0.71,0.66),stone)
			arch.rotation.x=-atan2(1.94*cos(a),3.43*sin(a))
		for j in range(1,13):
			var z:=-37.43+float(j)*8.26/13.0
			_box(Vector3(BRIDGE_X+1.82*float(side),bridge_height(z)+0.29,z),Vector3(0.29,0.57,0.60),stone,true)
			_box(Vector3(BRIDGE_X+1.82*float(side),bridge_height(z)+0.62,z),Vector3(0.40,0.11,0.64),trim)


func _arch_skin(side:float)->void:
	var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 19:
		var a:=float(j)*PI/18.0
		var z:=-33.28-3.43*cos(a)
		var x:=BRIDGE_X+1.78*side
		for y in [-33.77+1.94*sin(a),bridge_height(z)-0.04]:
			st.set_uv(Vector2(z,y)*0.55)
			st.add_vertex(Vector3(x,y,z))
	for j in 18:
		var a:=j*2
		var ids := [a,a+2,a+1,a+1,a+2,a+3] if side>0.0 else [a,a+1,a+2,a+1,a+3,a+2]
		for k in ids: st.add_index(k)
	st.generate_normals()
	var m:=MeshInstance3D.new(); m.mesh=st.commit(); m.material_override=stone
	add_child(m)

func _box(at:Vector3,size:Vector3,mat:Material,collide:=false)->Node3D:
	var root:=Node3D.new(); root.position=at; add_child(root)
	var m:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size; mesh.material=mat
	m.mesh=mesh; root.add_child(m)
	if collide:
		var b:=StaticBody3D.new(); var c:=CollisionShape3D.new(); var shape:=BoxShape3D.new()
		shape.size=size; c.shape=shape; b.add_child(c); root.add_child(b)
	return root
