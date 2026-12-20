extends Node3D
## Articulated island resident. The playable form shares the shell, feelers
## and arm joints, but carries the honey-milk bottle only when drinking.
var head := Node3D.new()
var mantle := Node3D.new()
var bottle: Node3D
var shoulders: Array[Node3D] = []
var elbows: Array[Node3D] = []
var eyes: Array[Node3D] = []
var belly: Array[Node3D] = []
var swig := 0.
var age := 0.
var grown := false
var skin: StandardMaterial3D
var gold: StandardMaterial3D
var milk: StandardMaterial3D


func _finish(hex: String,metallic := 0.) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = .43
	m.metallic = metallic
	m.rim_enabled = true
	m.rim = .35
	return m


func _oval(parent: Node3D,p: Vector3,radius: Vector3,m: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radial_segments = 14
	shape.rings = 7
	shape.radius = 1.
	shape.height = 2.
	piece.mesh = shape
	piece.material_override = m
	piece.position = p
	piece.scale = radius
	parent.add_child(piece)
	return piece


func _band(parent: Node3D,p: Vector3,radius: float,thickness: float) -> MeshInstance3D:
	var band := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius-thickness
	t.outer_radius = radius+thickness
	t.ring_segments = 8
	t.rings = 24
	band.mesh = t
	band.material_override = gold
	band.position = p
	parent.add_child(band)
	return band


func build(super_form: bool) -> Node3D:
	grown = super_form
	skin = _finish("f9c454" if grown else "8bb691")
	gold = _finish("ffc441",.54)
	milk = _finish("fff2c3")
	var ink := _finish("251932")
	var shell := _finish("8b3936" if grown else "474563")
	var rim := _finish("ef8a41" if grown else "43918b")
	var white := _finish("fffbee")
	for i in 6:
		var f := i/5.
		var r := lerpf(.09,.32,sqrt(f))
		belly.append(_oval(self,Vector3(0,.114,-.74+.21*i),Vector3(r,.111,.25),rim))
	add_child(mantle)
	mantle.position = Vector3(0,.19,.22)
	_oval(mantle,Vector3(0,.16,.03),Vector3(.31,.34,.27),skin)
	_oval(mantle,Vector3(0,.14,.18),Vector3(.205,.245,.14),milk)
	_oval(self,Vector3(0,.47,-.228),Vector3(.414,.416,.43),shell)
	for s: float in [-1.,1.]:
		_band(self,Vector3(.193*s,.47,-.228),.363,.035).rotation.z=PI*.5
		_band(self,Vector3(.345*s,.47,-.228),.226,.038).rotation.z=PI*.5
		_oval(self,Vector3(.405*s,.47,-.228),Vector3(.045,.111,.111),rim)
	mantle.add_child(head)
	head.position = Vector3(0,.48,.106)
	_oval(head,Vector3.ZERO,Vector3(.316,.245,.274),skin)
	_oval(head,Vector3(0,-.074,.248),Vector3(.106,.039,.027),ink)
	_oval(head,Vector3(0,-.09,.268),Vector3(.07,.02,.012),rim)
	for s: float in [-1.,1.]:
		_oval(head,Vector3(s*.185,-.022,.212),Vector3(.067,.036,.021),rim)
		var stem := _oval(head,Vector3(s*.144,.19,.04),Vector3(.049,.224,.051),skin)
		stem.rotation.z = -s*.28
		var eye := Node3D.new()
		head.add_child(eye)
		eyes.append(eye)
		eye.position = Vector3(s*.19,.34,.06)
		_oval(eye,Vector3.ZERO,Vector3(.136,.144,.128),white)
		_oval(eye,Vector3(-.015*s,0,.103),Vector3(.074,.092,.044),ink)
		_oval(eye,Vector3(.012,.034,.142),Vector3(.021,.028,.011),white)
		_oval(eye,Vector3(0,.119,.079),Vector3(.129,.035,.046),ink).rotation.z=s*(.31 if grown else -.17)
		if grown:
			var arm := Node3D.new()
			mantle.add_child(arm)
			arm.position = Vector3(s*.24,.29,.015)
			shoulders.append(arm)
			_oval(arm,Vector3(s*.145,0,0),Vector3(.213,.162,.162),skin)
			var elbow := Node3D.new()
			arm.add_child(elbow)
			elbows.append(elbow)
			elbow.position = Vector3(s*.303,0,0)
			_oval(elbow,Vector3(0,.125,0),Vector3(.116,.189,.119),skin)
			_band(elbow,Vector3(0,.215,0),.103,.022)
			_oval(elbow,Vector3(0,.32,0),Vector3(.14,.118,.119),skin)
			_oval(elbow,Vector3(-s*.086,.305,.085),Vector3(.069,.066,.061),skin)
	if grown:
		_band(mantle,Vector3(0,.246,.059),.286,.032)
		_oval(mantle,Vector3(0,.218,.347),Vector3(.065,.077,.046),rim)
		bottle = Node3D.new()
		head.add_child(bottle)
		_oval(bottle,Vector3(0,0,.229),Vector3(.122,.122,.187),milk)
		_oval(bottle,Vector3(0,0,.064),Vector3(.055,.055,.096),milk)
		_band(bottle,Vector3(0,0,.056),.062,.014).rotation.x=PI*.5
		_oval(bottle,Vector3(0,.002,.25),Vector3(.129,.128,.066),gold)
		bottle.visible=false
	return self


func pose(dt: float, speed: float, flex := 0., flying := false) -> void:
	age += dt
	swig = maxf(0.,swig-dt)
	var sip := smoothstep(0.,.43,minf(swig,2.35-swig))
	if bottle:
		bottle.visible=swig>0.
		bottle.position = Vector3(0,-.078,.27)+Vector3(.45,-.27,0)*(1.-sip)
		bottle.rotation.x = .97-1.52*sip
	head.rotation.x = sin(age*2.75)*.037-.41*sip
	head.rotation.z = sin(age*1.34)*.052
	for eye in eyes:
		eye.scale.y = 1.-.91*smoothstep(.0,.084,.084-absf(fposmod(age,3.69)-.102))
	for i in belly.size():
		belly[i].position.y=.114+.034*speed*(1.+sin(age*8.-i*1.66))
	mantle.position.y = .19+.013*sin(age*3.)+.08*flex
	for i in shoulders.size():
		var s := float(2*i-1)
		var reach := 1. if flying else flex
		shoulders[i].rotation.z = s*lerpf(-1.09,.26,reach)
		shoulders[i].rotation.y = -s*(.36+.19*sin(age*5.+i*PI)*speed+.97*sip)
		elbows[i].rotation.z = s*lerpf(-.72,.26,flex)
		elbows[i].rotation.x = 1.18*(1.-reach)+.34*sip
