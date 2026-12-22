extends Node3D
## A moored, cloud-buoyant junk. Part I has no physics, boarding or transport.
const FINISH := preload("res://scripts/pirate_dock_finishes.gd")
const TIMBER := [Color("#543532"), Color("#674238"), Color("#6d493b"), Color("#80513b")]
const RED := Color("#733738")
const JADE := Color("#365a54")
const BRASS := Color("#c18e51")
const ROPE := Color("#a28b62")
var parts: Dictionary = {}

func build(at: Vector3) -> Node3D:
	name = "ReservedPartIIPirateShip"
	position = at
	_hull()
	_cabin()
	_sail(-3.2,5.7,2.3)
	_sail(1.5,8.4,3.15)
	_sail(5.3,4.5,1.52)
	_cats_pennant()
	_beam(Vector3(7.2,1.6,0),Vector3(10.05,2.82,0),.16,TIMBER[0])
	_beam(Vector3(-7.15,1.92,0),Vector3(-8.52,2.47,0),.14,BRASS)
	_flush()
	return self

func _width(t: float) -> float:
	return pow(maxf(0.,1.-pow(absf(t),2.15)),.58)*(2.55+.22*t)

func _node(t: float,v: float,side: float) -> Vector3:
	var y := -.98+.39*t*t+v*(2.25+.68*pow(absf(t),3.6))
	var width := _width(t)*pow(v,.56)*(.95+.05*sin(v*PI))
	return Vector3(t*8.55,y,side*width)

func _hull() -> void:
	var strata: Dictionary = {}
	for plank in 12:
		var tint: Color = TIMBER[plank%4] if plank!=10 else RED
		if not strata.has(tint): strata[tint]=_sheet()
		var st: SurfaceTool=strata[tint]
		var low := float(plank)/12.
		var top := float(plank+1)/12.
		for side in [-1.,1.]:
			for i in 36:
				var u := i/36.
				var w := (i+1)/36.
				var a := _node(lerpf(-1.,1.,u),low,side)
				var b := _node(lerpf(-1.,1.,w),low,side)
				var c := _node(lerpf(-1.,1.,w),top,side)
				var d := _node(lerpf(-1.,1.,u),top,side)
				_quad(st,a,b,c,d,side>0.)
	for tint: Color in strata:
		_show(strata[tint],FINISH.finish("timber",tint),"ContinuousCarvelStrake")
	for side in [-1.,1.]:
		for i in 28:
			var a := _node(lerpf(-.995,.995,i/28.),1.,side)
			var b := _node(lerpf(-.995,.995,(i+1)/28.),1.,side)
			_beam(a+Vector3.UP*.09,b+Vector3.UP*.09,.23,TIMBER[0])
			_beam(a+Vector3.UP*.69,b+Vector3.UP*.69,.12,RED)
			if i%2==0: _beam(a,a+Vector3.UP*.68,.12,TIMBER[0])
		for i in range(2,11):
			var t := lerpf(-.88,.88,i/12.)
			var p := _node(t,.78,side)
			_beam(p-Vector3(.16,0.,0.),p+Vector3(.16,0.,0.),.13,BRASS)
	var deck := _sheet()
	for i in 36:
		var a := lerpf(-1.,1.,i/36.)
		var b := lerpf(-1.,1.,(i+1)/36.)
		_quad(deck,_node(a,1.,-1.),_node(b,1.,-1.),_node(b,1.,1.),_node(a,1.,1.),false)
	_show(deck,FINISH.finish("timber",TIMBER[3]),"RaisedForeAndAftDeck")
	# Twin steering sweeps and a pair of brass-lined, cloud-facing housings.
	for side in [-1.,1.]:
		_beam(Vector3(-4.6,1.61,side*2.12),Vector3(-7.2,-.38,side*3.02),.11,TIMBER[0])
		_box(Vector3(-6.84,-.08,side*2.89),Vector3(.74,.13,.31),JADE,Basis(Vector3.FORWARD,.55))
		_beam(Vector3(-6.2,1.68,side*1.67),Vector3(-6.9,2.68,side*1.67),.12,RED)
		_lantern(Vector3(-6.9,2.49,side*1.67))

func _cabin() -> void:
	_box(Vector3(-5.65,2.21,0),Vector3(2.93,1.42,2.48),TIMBER[1])
	for side in [-1.,1.]:
		for i in 3:
			var p := Vector3(-6.53+i*.78,2.32,side*1.251)
			_box(p,Vector3(.57,.49,.05),BRASS)
			for x in [-.16,.0,.16]: _box(p+Vector3(x,0.,side*.032),Vector3(.027,.46,.023),TIMBER[0])
			_box(p+Vector3(0,.03,side*.031),Vector3(.55,.035,.027),TIMBER[0])
	var st := _sheet()
	for side in [-1.,1.]:
		for i in 16:
			var a := -7.43+i*.22
			var b := a+.22
			for j in 9:
				var u := j/9.
				var v := (j+1)/9.
				_quad(st,_roof(a,u,side),_roof(b,u,side),_roof(b,v,side),_roof(a,v,side),side<0.)
		for i in 17:
			var x := -7.43+i*.22
			for j in 6:
				_beam(_roof(x,j/6.,side)+Vector3.UP*.025,_roof(x,(j+1)/6.,side)+Vector3.UP*.025,.066,JADE)
		_beam(_roof(-7.43,1.,side),_roof(-3.91,1.,side),.12,TIMBER[0])
	_show(st,FINISH.finish("timber",JADE),"CurvedJunkCabinTiles")
	_beam(Vector3(-7.62,3.76,0),Vector3(-3.67,3.76,0),.12,JADE)

func _roof(x: float,u: float,s: float) -> Vector3:
	return Vector3(x,3.75-.65*sin(u*1.82)+.17*pow(absf((x+5.67)/1.76),5.)*u*u,s*u*1.64)

func _sail(x: float,h: float,w: float) -> void:
	var foot := Vector3(x,1.28,0)
	_beam(foot,foot+Vector3(-.41,h+.9,0),.17,TIMBER[0])
	var cloth := _sheet()
	for j in 13:
		var y := j/13.
		var k := (j+1)/13.
		for i in 18:
			var a := lerpf(-1.,1.,i/18.)
			var b := lerpf(-1.,1.,(i+1)/18.)
			_quad(cloth,_sail_pt(foot,h,w,y,a),_sail_pt(foot,h,w,y,b),_sail_pt(foot,h,w,k,b),_sail_pt(foot,h,w,k,a),false)
	_show(cloth,FINISH.finish("cloth",Color("#7b3838")),"BattenedJunkSail")
	for y in [0.,.16,.32,.48,.64,.80,1.]:
		for i in 12:
			_beam(_sail_pt(foot,h,w,y,lerpf(-1.,1.,i/12.)),_sail_pt(foot,h,w,y,lerpf(-1.,1.,(i+1)/12.)),.047,TIMBER[0])
	for side in [-1.,1.]:
		_beam(foot+Vector3(-.41,h+.82,0),Vector3(clampf(x-.9,-7.,7.),1.54,side*1.80),.026,ROPE)

func _sail_pt(p: Vector3,h: float,w: float,t: float,s: float) -> Vector3:
	var width := w*(1.-.49*t)
	return p+Vector3(-.56*t+.62*sin((s+1.)*PI*.5)*(1.-.36*t),.95+h*t+.33*s*t,s*width)

func _cats_pennant() -> void:
	var p := Vector3(1.14,10.73,0.)
	_beam(p-Vector3.UP*.35,p+Vector3.UP*1.05,.081,TIMBER[0])
	var st := _sheet()
	var m := FINISH.finish("cloth",Color("#222829"))
	for j in 7:
		var a := j/7.
		var b := (j+1)/7.
		var pa := p+Vector3(-a*2.30,.82-.17*a,sin(a*2.5)*.26)
		var pb := p+Vector3(-b*2.30,.82-.17*b,sin(b*2.5)*.26)
		_quad(st,pa,pb,pb-Vector3.UP*(.58-.16*b),pa-Vector3.UP*(.58-.16*a),false)
	_show(st,m,"CatBurglarsPennant")
	# Cream stitched ears and whiskers on the big readable profile.
	var spot:=p+Vector3(-1.07,.48,.25)
	_box(spot,Vector3(.25,.157,.028),BRASS)
	for side in [-1.,1.]:
		_box(spot+Vector3(side*.078,.12,0),Vector3(.11,.102,.028),BRASS,Basis(Vector3.FORWARD,side*.38))
		for j in 2:
			var a:=spot+Vector3(side*.09,.006-j*.037,.009)
			_beam(a,a+Vector3(side*.213,.05-j*.052,0),.015,BRASS)

func _lantern(at: Vector3) -> void:
	var light := MeshInstance3D.new()
	var form := SphereMesh.new()
	form.radius=.14;form.height=.35;form.radial_segments=16;form.rings=8
	light.mesh=form
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("#e8a74e")
	mat.emission_enabled=true
	mat.emission=Color("#ffb35c")
	mat.emission_energy_multiplier=.65
	light.material_override=mat
	light.position=at
	add_child(light)

func _sheet() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,flip: bool) -> void:
	for v: Vector3 in ([a,c,b,a,d,c] if flip else [a,b,c,a,c,d]):
		st.set_uv(Vector2(v.x*.19+v.z*.19,v.y*.24))
		st.add_vertex(v)

func _show(st: SurfaceTool,m: Material,label_: String) -> void:
	st.generate_normals()
	var piece := MeshInstance3D.new()
	piece.name=label_
	piece.mesh=st.commit()
	piece.material_override=m
	add_child(piece)

func _beam(a: Vector3,b: Vector3,diameter: float,tint: Color) -> void:
	var y := (b-a).normalized()
	if a.distance_squared_to(b)<.00001:return
	var x := y.cross(Vector3.BACK).normalized()
	if x.length_squared()<.01:x=y.cross(Vector3.RIGHT).normalized()
	_box((a+b)*.5,Vector3(diameter,(b-a).length()+.011,diameter),tint,Basis(x,y,x.cross(y)))

func _box(at: Vector3,size: Vector3,color: Color,basis := Basis.IDENTITY) -> void:
	if not parts.has(color): parts[color]=[]
	parts[color].append(Transform3D(basis.scaled_local(size),at))

func _flush() -> void:
	for color: Color in parts:
		var box := BoxMesh.new()
		box.material=FINISH.finish("rope" if color==ROPE else "timber",color)
		var multi := MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=box
		multi.instance_count=parts[color].size()
		for i in multi.instance_count:multi.set_instance_transform(i,parts[color][i])
		var detail := MultiMeshInstance3D.new()
		detail.multimesh=multi
		add_child(detail)
	parts.clear()
