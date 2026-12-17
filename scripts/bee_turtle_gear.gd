extends Node3D
## Wearable geometry only. Instanced below the living turtle, never below the walkable court.
const RED := Color(0.57, 0.22, 0.16)
const INDIGO := Color(0.24, 0.39, 0.43)
const FLAX := Color(0.67, 0.52, 0.30)
const THREAD := Color(0.74, 0.62, 0.39)

# Shell sections from the canonical turtle GLB in model coordinates at y=.507,
# .44, .37, .30, .23, front camera-side / right flank respectively.
const FRONT := [
	[0.531,0.598,0.659,0.684,0.692,0.677,0.751,0.540,0.737],
	[0.528,0.533,0.566,0.597,0.589,0.567,0.533,0.590,0.592],
	[0.484,0.512,0.532,0.542,0.560,0.591,0.621,0.607,0.584],
	[0.509,0.555,0.566,0.570,0.565,0.560,0.593,0.522,0.514],
	[0.480,0.475,0.472,0.470,0.447,0.601,0.616,0.577,0.480],
]
const SIDE := [
	[0.534,0.510,0.513,0.526,0.501,0.489,0.471,0.472,0.423],
	[0.518,0.514,0.536,0.513,0.496,0.492,0.480,0.486,0.500],
	[0.530,0.498,0.493,0.491,0.479,0.476,0.510,0.528,0.549],
	[0.569,0.537,0.486,0.457,0.437,0.521,0.517,0.535,0.534],
	[0.496,0.498,0.502,0.506,0.514,0.526,0.520,0.535,0.535],
]
const FABRIC := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
void vertex() {
	float slack=UV.y*UV.y;
	vec2 away=normalize(VERTEX.xz);
	VERTEX.xz+=away*slack*(sin(TIME*0.81+UV.x*7.1)*0.007+sin(TIME*1.13-UV.x*2.7)*0.004);
}
void fragment() {
	vec2 cloth=UV*vec2(151.0,169.0);
	vec2 thread=sin(cloth*6.2831853);
	float crossing=sin(cloth.x*6.2831853)*cos(cloth.y*6.2831853);
	float damp=sin(UV.x*18.0+sin(UV.y*9.3))*cos(UV.y*16.3)*0.11;
	float near_cloth=1.0-smoothstep(12.0,32.0,-VERTEX.z);
	ALBEDO=COLOR.rgb*(0.91+damp+near_cloth*crossing*0.095);
	NORMAL_MAP=vec3(0.5+thread.x*0.19*near_cloth,0.5+thread.y*0.19*near_cloth,1.0);
	NORMAL_MAP_DEPTH=0.71;
	ROUGHNESS=0.94;
	SPECULAR=0.22;
}
"""
var _pendants: Array[Node3D] = []
static var _cloth: ShaderMaterial
static var _brass: StandardMaterial3D
static var _soot: StandardMaterial3D


static func mount(turtle: Node3D) -> void:
	if turtle.has_node("HandmadeTurtleHarness"):
		return
	var gear = load("res://scripts/bee_turtle_gear.gd").new()
	gear.name = "HandmadeTurtleHarness"
	turtle.add_child(gear)
	gear._build()


func _build() -> void:
	if _cloth == null:
		var shader := Shader.new()
		shader.code = FABRIC
		_cloth = ShaderMaterial.new()
		_cloth.shader = shader
	_brass = _metal(Color(0.46,0.28,0.10),0.68,0.43)
	_soot = _metal(Color(0.20,0.111,0.044),0.46,0.61)
	_drape(FRONT, 2.18, 2.72, RED, 4)
	_drape(SIDE, 0.86, 1.21, INDIGO, 9)
	# Large front bell, a smaller neighbor partly on the other flank, and a short third.
	_hang_bell(2.75, 0.478, 0.575, 0.062, 0.126, 0.126)
	_hang_bell(2.12, 0.475, 0.511, 0.071, 0.135, 0.106)
	_hang_bell(0.96, 0.472, 0.532, 0.060, 0.112, 0.095)


func _drape(grid: Array, a: float, b: float, base: Color, key: int) -> void:
	var textile := _start()
	var thread := _start()
	var hem := _start()
	var count := _sheet(textile,grid,a,b,Vector4(0,0,1,1),0.0,base,key,22,15,0)
	count = _sheet(textile,grid,a,b,Vector4(0.09,0.37,0.50,0.86),0.012,INDIGO if key==4 else FLAX,key,9,8,count)
	count = _sheet(textile,grid,a,b,Vector4(0.55,0.48,0.94,0.96),0.014,FLAX if key==4 else RED,key,9,8,count)
	_sheet(textile,grid,a,b,Vector4(0.39,0.12,0.70,0.41),0.010,FLAX.darkened(0.20) if key==4 else RED.darkened(0.12),key,7,7,count)
	var cord := PackedVector3Array()
	for i in range(17):
		var u := float(i)/16
		var point := _at(grid,a,b,u,0.045,key) + Vector3.UP*0.005
		var out := Vector3(point.x,0.0,point.z).normalized()
		cord.append(point + out * 0.013)
	var bottom := PackedVector3Array()
	for i in range(23):
		var u := float(i)/22
		var point := _at(grid,a,b,u,0.992,key)
		bottom.append(point)
		if i % 2 == key % 2:
			var shift := Vector3(sin(u*19.0)*0.008,-0.010-0.014*absf(sin(float(i)*2.1)),cos(u*42.0)*0.005)
			_tube(thread,point,point+shift,0.0018,4)
	_braid(hem,cord,0.010)
	for i in bottom.size()-1:
		_tube(thread,bottom[i],bottom[i+1],0.0024,5)
	for region: Vector4 in [Vector4(0.09,0.37,0.50,0.86),Vector4(0.55,0.48,0.94,0.96),Vector4(0.39,0.12,0.70,0.41)]:
		for k in 11:
			var t := (float(k) + 0.18) / 11.0
			for edge in 4:
				var u := lerpf(region.x+0.018,region.z-0.018,t) if edge < 2 else (region.x+0.014 if edge==2 else region.z-0.014)
				var v := (region.y+0.016 if edge==0 else region.w-0.016) if edge < 2 else lerpf(region.y+0.021,region.w-0.021,t)
				var p := _at(grid,a,b,u,v,key)
				var q := _at(grid,a,b,u+0.018,v+0.015,key)
				p += Vector3(p.x,0,p.z).normalized()*0.016
				q += Vector3(q.x,0,q.z).normalized()*0.016
				_tube(thread,p,q,0.0015,4)
	for u in [0.04,0.49,0.93]:
		var p := _at(grid,a,b,u,0.059,key)
		var out := Vector3(p.x,0,p.z).normalized()
		var stop := PackedVector3Array([p-out*0.022+Vector3.UP*0.035,p+out*0.019+Vector3.UP*0.014,
			p+out*0.024-Vector3.UP*0.018,p-out*0.014-Vector3.UP*0.029])
		_braid(hem,stop,0.007)
	_finish(self,textile,_cloth,"LayeredMendedPoncho")
	var linen := _metal(THREAD,0.0,0.97)
	_finish(self,thread,linen,"RealStitchedHems")
	_finish(self,hem,Mats.fiber_finish(true),"TwistedHarnessLashes")


static func _at(grid: Array, a: float, b: float, u: float, v: float, key: int) -> Vector3:
	var x := clampf(u,0.0,1.0)*8.0
	var row := clampf(v,0.0,1.0)*4.0
	var ix := floori(x)
	var jx := mini(8,ix+1)
	var ir := floori(row)
	var jr := mini(4,ir+1)
	var lower := lerpf(float(grid[ir][ix]),float(grid[ir][jx]),x-ix)
	var upper := lerpf(float(grid[jr][ix]),float(grid[jr][jx]),x-ix)
	var trace := lerpf(lower,upper,row-ir)
	var a0 := lerpf(a,b,u) + v*v*0.018*sin(u*9.2+key)
	var skirt := 0.071 if key == 4 else 0.055
	var envelope := (0.65 if key==4 else 0.52) + v*skirt*0.26
	var r := lerpf(trace+0.011,maxf(trace+0.018,envelope),smoothstep(0.10,0.52,v))
	r += smoothstep(0.17,1.0,v)*(skirt*0.32 + 0.020*sin(u*12.0+v*1.85) + 0.013*sin(u*27.0-v*2.1))
	var hem := v*v*v*(0.014*sin(u*19.0+key)+0.016*absf(u-0.51))
	return Vector3(cos(a0)*r,lerpf(0.507,0.23,v)-hem,sin(a0)*r)


static func _sheet(st: SurfaceTool, grid: Array, a: float, b: float, uv: Vector4, offset: float,
		tint: Color, key: int, nx: int, ny: int, base: int) -> int:
	for j in ny+1:
		for i in nx+1:
			var sx := float(i)/nx
			var sy := float(j)/ny
			var u := lerpf(uv.x,uv.z,sx)
			var v := lerpf(uv.y,uv.w,sy)
			if offset > 0.0:
				u += 0.011*sin(sy*7.0+key)*(1.0-absf(sx-0.5))
				v += 0.009*sin(sx*8.0+key)*(1.0-absf(sy-0.5))
			var p := _at(grid,a,b,u,v,key)
			p += Vector3(p.x,0,p.z).normalized()*offset
			st.set_uv(Vector2(u,v))
			st.set_color(tint.darkened(maxf(0.0,0.066*sin(v*7.6+u*19.1)+v*0.081)))
			st.add_vertex(p)
	for j in ny:
		for i in nx:
			var k := base+j*(nx+1)+i
			for n in [k,k+1,k+nx+1,k+1,k+nx+2,k+nx+1]:
				st.add_index(n)
	return base+(nx+1)*(ny+1)


func _hang_bell(a: float, y: float, hull: float, standoff: float, hang: float, width: float) -> void:
	var out := Vector3(cos(a),0,sin(a))
	var pin := out*hull + Vector3.UP*y
	var base := pin + out*standoff
	var tether := PackedVector3Array([pin-out*0.015+Vector3.UP*0.021,
		pin+out*0.025+Vector3.UP*0.038,base+Vector3.UP*0.028,base,base-Vector3.UP*0.015])
	var tie := _start()
	_braid(tie,tether,0.008)
	_finish(self,tie,Mats.fiber_finish(true),"BellRigging")
	var hinge := Node3D.new()
	hinge.name = "SwayingCastBell"
	hinge.position = base
	add_child(hinge)
	_pendants.append(hinge)
	var cord := _start()
	_braid(cord,PackedVector3Array([Vector3.ZERO,Vector3.DOWN*hang*0.5,Vector3.DOWN*hang]),0.005)
	_finish(hinge,cord,Mats.fiber_finish(true),"BellCord")
	var crown := Vector3.DOWN*hang
	var outer := _start()
	var inner := _start()
	var profile := [
		Vector2(0.008,0), Vector2(width*0.20,-0.007), Vector2(width*0.31,-0.020),
		Vector2(width*0.34,-0.034), Vector2(width*0.42,-0.054),Vector2(width*0.50,-0.062),
		Vector2(width*0.51,-0.067),Vector2(width*0.43,-0.069),Vector2(width*0.38,-0.056),
		Vector2(width*0.29,-0.030),Vector2(width*0.14,-0.016),Vector2(0.005,-0.014),
	]
	for k in profile.size()-1:
		var p: Vector2 = profile[k]
		var q: Vector2 = profile[k+1]
		var st := outer if k <= 6 else inner
		for j in 20:
			var e := TAU*float(j)/20
			var f := TAU*float(j+1)/20
			_face(st,crown+Vector3(cos(e)*p.x,p.y,sin(e)*p.x),crown+Vector3(cos(f)*p.x,p.y,sin(f)*p.x),
				crown+Vector3(cos(e)*q.x,q.y,sin(e)*q.x),crown+Vector3(cos(f)*q.x,q.y,sin(f)*q.x))
	_finish(hinge,outer,_brass,"LathedBronzeBell")
	_finish(hinge,inner,_soot,"HollowBellSkirt")
	var tongue := _start()
	_tube(tongue,crown+Vector3.DOWN*0.023,crown+Vector3.DOWN*0.085,0.0044,7)
	_finish(hinge,tongue,_soot,"VisibleBellClapperStem")
	var ball := SphereMesh.new()
	ball.radius=width*0.108
	ball.height=ball.radius*1.96
	ball.radial_segments=9
	ball.rings=6
	var clapper := MeshInstance3D.new()
	clapper.name="BellClapper"
	clapper.mesh=ball
	clapper.material_override=_soot
	clapper.position=crown+Vector3.DOWN*0.081
	clapper.layers=2
	hinge.add_child(clapper)


static func _braid(st: SurfaceTool, pins: PackedVector3Array, r: float) -> void:
	for i in pins.size()-1:
		var a := pins[i]
		var b := pins[i+1]
		var axis := (b-a).normalized()
		var x := axis.cross(Vector3.RIGHT if absf(axis.y)>0.98 else Vector3.UP).normalized()
		var z := axis.cross(x).normalized()
		var n := maxi(2,ceili(a.distance_to(b)/0.014))
		_tube(st,a,b,r*0.82,6)
		for strand in 2:
			for j in n:
				var t := float(j)/n
				var q := float(j+1)/n
				var phase := (float(strand)*PI + float(i)*TAU) + t*TAU*float(n)*0.34
				var next := phase + TAU*0.34
				var p1 := a.lerp(b,t)+(x*cos(phase)+z*sin(phase))*r*0.75
				var p2 := a.lerp(b,q)+(x*cos(next)+z*sin(next))*r*0.75
				_tube(st,p1,p2,r*0.36,4)


static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float, n: int) -> void:
	if a.distance_squared_to(b) < 0.000000001:
		return
	var y := (b-a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.y)>0.98 else Vector3.UP).normalized()
	var z := y.cross(x)
	for i in n:
		var s:=TAU*float(i)/n
		var t:=TAU*float(i+1)/n
		var p:=(x*cos(s)+z*sin(s))*r
		var q:=(x*cos(t)+z*sin(t))*r
		_face(st,a+p,b+p,a+q,b+q)


static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var width := maxf(a.distance_to(c),0.0001)*18.0
	var height := maxf(a.distance_to(b),0.0001)*7.0
	var positions := PackedVector3Array([a,b,c,b,d,c])
	var coords := PackedVector2Array([Vector2.ZERO,Vector2(0,height),Vector2(width,0),Vector2(0,height),Vector2(width,height),Vector2(width,0)])
	for i in positions.size():
		st.set_uv(coords[i])
		st.add_vertex(positions[i])


static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _finish(parent: Node3D, st: SurfaceTool, mat: Material, label: String) -> void:
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name=label
	mi.mesh=st.commit()
	mi.material_override=mat
	mi.layers=2
	parent.add_child(mi)


static func _metal(c: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=c
	m.metallic=metallic
	m.roughness=roughness
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m


func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec()*0.001
	for i in _pendants.size():
		var hinge := _pendants[i]
		hinge.rotation.z=sin(t*(0.83+0.07*i)+i*1.67)*0.069
		hinge.rotation.x=cos(t*0.71+i*1.27)*0.047
