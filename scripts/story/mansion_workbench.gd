extends Node3D
## Physical instruments on the two real guide stations. Reuse the estate's
## original timber/cobble materials; custom brass/glass work instruments.
const GUIDE_PLAN:=preload("res://scripts/rider_waite_guide_plan.gd")
const DOC_DISPLAY:=preload("res://scripts/story/doc_workshop_display.gd")
var bench_points:Dictionary={}
var moving:Array[Node3D]=[]
var doc_display:Node3D
var age:=0.
func build(manor:Node3D)->Node3D:
	name="DimensionalWorkbenches"
	var wood:Material=manor._mat(manor.WOOD)
	var stone:Material=manor._mat(manor.STONE)
	var brass:=StandardMaterial3D.new();brass.albedo_color=Color("#b28b4d");brass.metallic=.68;brass.roughness=.34
	var steel:=StandardMaterial3D.new();steel.albedo_color=Color("#28383b");steel.metallic=.65;steel.roughness=.45
	var jade:=StandardMaterial3D.new();jade.albedo_color=Color("#70d8b4");jade.emission_enabled=true;jade.emission=Color("#49aa8e");jade.emission_energy_multiplier=.55
	var violet:=StandardMaterial3D.new();violet.albedo_color=Color("#b48aea");violet.emission_enabled=true;violet.emission=Color("#8359c4");violet.emission_energy_multiplier=.5
	var glass:=StandardMaterial3D.new();glass.albedo_color=Color(.64,.87,.87,.24);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.roughness=.12;glass.metallic=.06
	for j in GUIDE_PLAN.SPECS.size():
		var spec:Dictionary=GUIDE_PLAN.SPECS[j]
		var station:=Node3D.new();station.name=String(spec.id)+"_Instruments";station.position=spec.local+Vector3(0,0,-1.30);add_child(station)
		bench_points[spec.id]=station.position
		var table:=StaticBody3D.new();table.name="WorkBench";station.add_child(table)
		var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=Vector3(2.40,.93,1.0);cs.shape=sh;cs.position.y=.465;table.add_child(cs)
		_box(table,Vector3(2.48,.12,1.08),Vector3(0,.87,0),wood)
		for x:float in [-1.,1.]:
			for z:float in [-.36,.36]:_box(table,Vector3(.15,.78,.15),Vector3(x,.39,z),wood)
		_box(table,Vector3(2.24,.09,.90),Vector3(0,.15,0),wood)
		_box(station,Vector3(2.25,.15,.76),Vector3(0,1.01,-.02),stone)
		if j==0:
			# Doc: brass resonator, transparent sample vessels, moving dial ring.
			for x:float in [-.83,.74]:
				_cylinder(station,.17,.08,Vector3(x,1.17,.03),brass)
				_cylinder(station,.15,.52,Vector3(x,1.46,.03),glass)
				_cylinder(station,.10,.23,Vector3(x,1.33,.03),jade if x<0 else violet)
				_cylinder(station,.17,.075,Vector3(x,1.74,.03),brass)
			_cylinder(station,.28,.14,Vector3(0,1.22,0),steel)
			_ring(station,.33,.40,Vector3(0,1.65,0),brass,Vector3(PI*.5,0,0))
			var live:=_ring(station,.24,.28,Vector3(0,1.65,0),jade,Vector3(PI*.5,0,0));moving.append(live)
			_cylinder(station,.085,.50,Vector3(0,1.47,0),brass)
		else:
			# Marty: signal instrument with three real inset dials, calibrated
			# needles and a glowing crystal receiver beneath a wire loop.
			_box(station,Vector3(1.65,.38,.57),Vector3(-.12,1.33,-.03),steel)
			for x:float in [-.66,-.13,.4]:
				var dial:=_cylinder(station,.17,.045,Vector3(x,1.5,.275),brass);dial.rotation.x=PI*.5
				var iris:=_cylinder(station,.13,.051,Vector3(x,1.5,.306),jade);iris.rotation.x=PI*.5
				var hand:=_box(station,Vector3(.018,.16,.022),Vector3(x,1.5,.345),steel);hand.rotation.z=.4+x;moving.append(hand)
			_cylinder(station,.20,.12,Vector3(.90,1.20,0),brass)
			_cylinder(station,.10,.56,Vector3(.90,1.52,0),violet)
			_ring(station,.17,.19,Vector3(.90,1.58,0),brass,Vector3(PI*.5,0,0))
	doc_display=DOC_DISPLAY.new().build(wood,stone,brass,steel);add_child(doc_display)
	set_process(false)
	return self
func _box(parent:Node3D,size:Vector3,at:Vector3,mat:Material)->MeshInstance3D:
	var m:=BoxMesh.new();m.size=size;return _mesh(parent,m,at,mat)
func _mesh(parent:Node3D,mesh:Mesh,at:Vector3,mat:Material)->MeshInstance3D:
	var m:=MeshInstance3D.new();m.mesh=mesh;m.position=at;m.material_override=mat;parent.add_child(m);return m
func _cylinder(parent:Node3D,r:float,h:float,at:Vector3,mat:Material)->MeshInstance3D:
	var m:=CylinderMesh.new();m.top_radius=r;m.bottom_radius=r;m.height=h;m.radial_segments=20;return _mesh(parent,m,at,mat)
func _ring(parent:Node3D,a:float,b:float,at:Vector3,mat:Material,rot:Vector3)->MeshInstance3D:
	var m:=TorusMesh.new();m.inner_radius=a;m.outer_radius=b;m.rings=20;m.ring_segments=10;var n:=_mesh(parent,m,at,mat);n.rotation=rot;return n
func animate_work(dt:float)->void:
	age+=dt
	for i in moving.size():
		if i==0:moving[i].rotation.y=age*.65
		else:moving[i].rotation.z=.40*sin(age*1.4+float(i))
