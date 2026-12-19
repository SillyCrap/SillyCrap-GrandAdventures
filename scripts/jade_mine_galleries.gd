extends RefCounted
## Timbered mine structure fitted to existing scaffolds and mine lanes.
## The small signed loading lookout is playable; overhead links are scenery.
const FINISH := preload("res://scripts/jade_worksite_finishes.gd")

var wood: SurfaceTool
var iron: SurfaceTool
var amber: SurfaceTool

func build_hall(owner: Node3D, center: Vector3, towers: Array[Vector3], rock: Material) -> void:
	var setpiece := Node3D.new()
	setpiece.name = "TimberedExchangeGalleries"
	owner.add_child(setpiece)
	_start()
	_raised_lode(setpiece,center+Vector3(-4,0,-3),rock)
	var y := Vector3.UP * 8.74
	_bridge(towers[0]+y+Vector3(1.45,0,0), towers[1]+y-Vector3(1.45,0,0), 1.02)
	_bridge(towers[1]+y+Vector3(0,0,1.47), towers[2]+y-Vector3(0,0,1.47), 1.04)
	# Shorter lower loading gallery occupies the same rear-wall band.
	_bridge(towers[0]+Vector3(1.46,6.1,-0.38), towers[1]+Vector3(-1.46,6.72,-0.38), 0.87)
	for t in towers:
		_frame(t)
	for d: float in [-1.0,1.0]:
		var at := center + Vector3(d*14.0, 0.035, -16.1)
		_crate(at, 0.81)
		_crate(at+Vector3(d*0.56,0,0.91), 0.63)
		_crate(at+Vector3(0,0.62,0.12),0.51)
		_post_lamp(setpiece,at+Vector3(-d*0.47,2.48,-1.00),1.55,8.1)
	# An amber-gold channel for collecting honey from the worked center
	# seam. It occupies the same boulder-and-pool footprint as before.
	_collection(setpiece,center+Vector3(-4,0,-3),3.4,1.0)
	_collection(setpiece,center+Vector3(6,0,4),2.6,0.91)
	# Poles and ledgers used by the scales crew beside the existing vats.
	var station := center+Vector3(13.4,0,-11.75)
	_bar(wood,station+Vector3(-2.4,0,0),station+Vector3(-2.4,3.55,0),0.23,0.26,Color(0.73,0.52,0.29))
	_bar(wood,station+Vector3(2.4,0,0),station+Vector3(2.4,3.55,0),0.23,0.26,Color(0.73,0.52,0.29))
	_bar(wood,station+Vector3(-2.75,3.44,0),station+Vector3(2.75,3.44,0),0.28,0.31,Color(0.90,0.68,0.42))
	for s: float in [-1,1]:
		_bar(wood,station+Vector3(s*2.4,2.40,0),station+Vector3(s*1.28,3.44,0),0.14,0.17,Color(0.79,0.61,0.40))
	_post_lamp(setpiece,station+Vector3(0,2.87,0.16),1.35,7.4)
	# High cool light draws the eye to the workings while the ground still
	# reads through warmer local mining lanterns. Nothing moves globally.
	_lode_worklight(setpiece,center+Vector3(-4.0,0.0,-3.0))
	_lighting(setpiece,center+Vector3(8.8,7.1,-15.9),Color(1.0,0.72,0.38),3.0,18.5)
	_lighting(setpiece,center+Vector3(-3.4,3.80,11.9),Color(0.89,0.69,0.45),2.7,17.5)
	_lighting(setpiece,center+Vector3(-8.8,7.1,-14.3),Color(0.74,0.91,0.83),2.9,14.7)
	_loading_lookout(setpiece, towers[0])
	_flush(setpiece)

# The lookout sits southwest of the Ash line, entirely beyond the
# Honeyvein switch. Continuous walk collision under slightly uneven boards.
func _loading_lookout(owner: Node3D, tower: Vector3) -> void:
	var building := StaticBody3D.new()
	building.name = "LoadingLookoutCollision"
	owner.add_child(building)
	var run := tower + Vector3(12.0, 0.085, 4.48)
	var top := tower + Vector3(3.32, 3.08, 4.48)
	var end := tower + Vector3(-0.86, 3.08, 4.48)
	var half := 1.66
	var up := Vector3.UP
	var edge := Vector3.BACK
	for pair: Array in [[run, top], [top, end]]:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var level := (b-a).normalized()
		var steps := ceili(a.distance_to(b)/0.38)
		for n in steps:
			var at := a.lerp(b,(n+0.5)/steps)
			var shade := 0.78+0.10*sin(n*1.74)
			_bar(wood,at-edge*(half+0.04*sin(n*2.0))-up*0.07,
				at+edge*(half+0.03*cos(n*2.8))-up*0.07,0.40,0.14,Color(shade,shade*0.77,shade*0.57))
		var section_up := edge.cross(level).normalized()
		if section_up.y < 0:
			section_up = -section_up
		_lookout_box(building,(a+b)*0.5-section_up*0.13,Vector3(a.distance_to(b)+0.05,0.26,half*2),Basis(level,section_up,level.cross(section_up)))
		for s: float in [-1,1]:
			var p := a+edge*half*s
			var q := b+edge*half*s
			_bar(wood,p-up*0.18,q-up*0.18,0.22,0.30,Color(0.66,0.46,0.31))
			_lookout_rail(building,p,q)
	_lookout_rail(building,end-edge*half,end+edge*half)
	for t: float in [0.36, 0.72, 1.0, 1.45, 2.0]:
		var at := run.lerp(top,t) if t<=1.0 else top.lerp(end,t-1.0)
		for side: float in [-1,1]:
			var p := at+edge*(half-0.15)*side
			var foot := Vector3(p.x,run.y-0.14,p.z)
			_bar(wood,foot,p,0.21,0.27,Color(0.72,0.51,0.32))
			if p.y-foot.y>1.4:
				_bar(wood,foot,p-edge*side*2.9-up*0.36,0.15,0.18,Color(0.67,0.47,0.29))
	var sign_point := run + edge*half + up*1.72
	var sign_label := Label3D.new()
	sign_label.text = "ORE LOOKOUT"
	sign_label.font_size = 36
	sign_label.pixel_size = 0.0068
	sign_label.outline_size = 8
	sign_label.modulate = Color(0.98,0.80,0.52)
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.position = sign_point
	owner.add_child(sign_label)
	_post_lamp(owner,sign_point+up*0.91,1.12,6.3)
	_post_lamp(owner,end-edge*half+up*1.50,1.20,6.6)
	# Spotter's ore sample shelf off to one side; through route stays clear.
	_crate(end+Vector3(0.30,0,1.06),0.56)
	_crate(end+Vector3(0.92,0,1.04),0.44)

func _lookout_rail(collision: StaticBody3D, p: Vector3, q: Vector3) -> void:
	var step := ceili(p.distance_to(q)/1.62)
	var up := Vector3.UP
	for n in range(step+1):
		var at := p.lerp(q,float(n)/step)
		_bar(wood,at-up*0.11,at+up*1.22,0.16,0.19,Color(0.80,0.59,0.37))
	_bar(wood,p+up*1.13,q+up*1.13,0.17,0.19,Color(0.77,0.56,0.35))
	_bar(wood,p+up*0.55,q+up*0.55,0.11,0.13,Color(0.66,0.46,0.28))
	var along := (q-p).normalized()
	var side := along.cross(up).normalized()
	_lookout_box(collision,(p+q)*0.5+up*0.57,Vector3(p.distance_to(q)+0.09,1.17,0.18),Basis(along,side.cross(along),side))

func _lookout_box(owner: StaticBody3D, center: Vector3, size: Vector3, basis: Basis) -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.transform = Transform3D(basis,center)
	owner.add_child(cs)

## A single slanted fault, attached to the original boulder below and
## the vault above. Keep every stone and honey strand inside the existing
## working seam, not in the nearby freight spur or pedestal walk.
func _raised_lode(owner: Node3D, base: Vector3, rock: Material) -> void:
	var host := _surface()
	var facets := _surface()
	var rings: Array[PackedVector3Array] = []
	const PROFILE := [
		Vector3(0.15,2.10,0.07),Vector3(0.27,3.18,0.24),Vector3(0.15,4.09,0.47),
		Vector3(-0.23,5.08,0.18),Vector3(-0.67,6.23,-0.18),
		Vector3(-0.92,7.51,-0.42),Vector3(-0.63,8.94,-0.45),
		Vector3(-0.11,10.20,-0.10),Vector3(0.32,11.51,-0.31),
		Vector3(0.48,12.76,-0.17),Vector3(0.06,14.24,-0.28),
	]
	const RADII := [1.79,1.90,1.83,1.70,1.42,1.40,1.51,1.67,2.00,2.51,3.21]
	const N := 14
	for j in PROFILE.size():
		var ring := PackedVector3Array()
		var at := base+Vector3(PROFILE[j])
		for i in N:
			var theta := TAU*float(i)/N+.055*sin(j*1.72)
			var r: float = RADII[j]*(0.88+.17*sin(i*2.21+j*.78)+.068*cos(i*4.36-j*1.80))
			ring.append(at+Vector3(cos(theta)*r,.19*sin(i*2.09+j*2.70),sin(theta)*r*.92))
		rings.append(ring)
	for j in rings.size()-1:
		for i in N:
			var k := (i+1)%N
			var a := rings[j][i]
			var b := rings[j+1][i]
			var c := rings[j+1][k]
			var d := rings[j][k]
			var tint := Color(.45,.49,.395).lightened(.07*(.5+.5*sin(i*1.24+j*1.71)))
			_face(host,a,b,c,d,tint,1.0,0.8)
			# Exposed connected lobes follow one diagonal fault. Small
			# secondary chips sit on its reverse, not equidistant spikes.
			var along_fault := absf(float(i)-(2.35+.45*float(j))) < 1.32 and j in [0,1,2,3,4,5,6,7,8]
			var remnant := i in [9,10,11] and j in [2,3,7,9] and (i+j)%4 < 2
			if along_fault or remnant:
				var outward := ((a+b+c+d)*.25-base).slide(Vector3.UP).normalized()
				var seed := float(i*9+j*7)
				var size := 1.0 if along_fault else .62
				_lode_lens(facets,a,b,c,d,outward,size,seed)
	# This seep hugs the actual near face, then exits the bottom of the
	# ore seam over the small gutter already built at radius .86*3.4.
	var seep := PackedVector3Array()
	for j in [5,4,3,2,1,0]:
		var side:float=.42+.23*sin(j*1.36)
		var at:Vector3=rings[j][2].lerp(rings[j][3],side)
		var out:Vector3=(at-base).slide(Vector3.UP).normalized()
		seep.append(at+out*(.16 if j>1 else .52)+Vector3.UP*.025)
	var chute := base+Vector3(.60,0,.80)*(3.4*.86)+Vector3.UP*1.725
	seep.append(chute)
	for i in seep.size()-1:
		var a:=seep[i]
		var b:=seep[i+1]
		var u:=Vector3(-.80,0,.60)
		var wa:=.035+.053*float(i)/seep.size()
		var wb:=.036+.067*float(i+1)/seep.size()
		_face(amber,a-u*wa,a+u*wa,b+u*wb,b-u*wb,Color(.95,.795,.50),1.0,.1)
		_face(amber,a+u*wa,a-u*wa,b-u*wb,b+u*wb,Color(.95,.795,.50),1.0,.1)
	var crystal := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = JADE_LENS
	crystal.shader = shader
	_mesh(owner,host,rock,"RaisedSeamRoofPillar")
	_mesh(owner,facets,crystal,"EmbeddedJadeFaces")


## An irregular beveled lens bonded into a real patch of host rock.
func _lode_lens(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,out:Vector3,size:float,seed:float)->void:
	var mid := a.lerp(d,.5).lerp(b.lerp(c,.5),.48)
	var rim := PackedVector3Array()
	var bead := PackedVector3Array()
	var uv_polygon := PackedVector2Array([Vector2(.12,.24),Vector2(.37,.11),
		Vector2(.82,.18),Vector2(.92,.47),Vector2(.77,.84),Vector2(.45,.94),Vector2(.13,.68)])
	for i in uv_polygon.size():
		var q := uv_polygon[i]
		var w := Vector2(.5,.5)+(q-Vector2(.5,.5))*size
		w += Vector2(.058*sin(seed+i*2.73),.065*cos(seed*.67+i*1.88))
		var edge := a.lerp(d,w.x).lerp(b.lerp(c,w.x),w.y)
		rim.append(edge+out*.046)
		bead.append(edge.lerp(mid,.21)+out*(.15+.075*sin(seed*.87+i*2.76)))
	var high := mid.lerp(c,.12)+out*(.24+.085*cos(seed*1.16))
	var paint := Color(.61,.79,.59).lightened(.12*(.5+.5*sin(seed*1.3)))
	for i in rim.size():
		var k := (i+1)%rim.size()
		_face(st,rim[i],rim[k],bead[k],bead[i],paint.darkened(.28+.11*sin(i+seed)),.3,.19)
		var bright := paint.lightened(.18*(.5+.5*sin(float(i)*2.13+seed)))
		_tri(st,high,bead[i],bead[k],bright,Vector2(.50,.50),uv_polygon[i],uv_polygon[k])


## A real hood and bracket under the upper ledge, throwing a single
## neutral-warm pool across the fault and foreground work, not green fill.
func _lode_worklight(owner:Node3D,base:Vector3)->void:
	var wall := base+Vector3(0.12,10.95,1.65)
	var mounted := base+Vector3(1.18,10.87,4.05)
	_bar(wood,wall,mounted,.145,.176,Color(.70,.52,.34))
	_bar(iron,wall-Vector3.UP*.58,mounted-Vector3(.14,.12,.41),.056,.066,Color(.62,.55,.45))
	_bar(iron,mounted,mounted-Vector3.UP*.38,.068,.070,Color(.61,.51,.37))
	var hood := mounted-Vector3.UP*.49
	var source := hood-Vector3.UP*.27
	var aim := base+Vector3(.43,4.78,1.38)
	var sight := (aim-source).normalized()
	var across := sight.cross(Vector3.UP).normalized()
	_bar(iron,hood-sight*.11,hood+sight*.18,.48,.40,Color(.76,.63,.43),across)
	_bar(iron,hood+across*.175,source+across*.175,.07,.09,Color(.63,.53,.40))
	_bar(iron,hood-across*.175,source-across*.175,.07,.09,Color(.63,.53,.40))
	_bar(amber,source-sight*.035,source+sight*.035,.24,.194,Color(1.,.91,.60),across)
	var lamp := SpotLight3D.new()
	lamp.name="FaultInspectionLamp"
	lamp.position=source+sight*.09
	lamp.basis=Basis.looking_at(sight)
	lamp.light_color=Color(.87,.93,.83)
	lamp.light_energy=6.5
	lamp.spot_range=17.6
	lamp.spot_angle=36.0
	lamp.spot_attenuation=1.2
	lamp.shadow_enabled=false
	owner.add_child(lamp)


const JADE_LENS := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 mineral;
void vertex(){
	mineral=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec3 p=mineral;
	float weave=sin(dot(p,vec3(2.72,-1.92,3.88))+.85*sin(dot(p,vec3(5.7,2.3,-4.2))));
	float bands=smoothstep(-.71,.69,weave)*.72+.14*sin(p.y*9.4+p.z*11.9);
	float cut=smoothstep(.27,.90,COLOR.g);
	vec3 body=mix(vec3(.062,.255,.159),vec3(.274,.692,.432),bands*.58+cut*.32);
	ALBEDO=body*(.79+COLOR.g*.28);
	EMISSION=body*(.135+.068*bands);
	ROUGHNESS=mix(.49,.32,cut);
	SPECULAR=.41;
	METALLIC=.07;
	RIM=.15;
	RIM_TINT=.35;
}
"""


func build_shaft(owner: Node3D, entrance: Vector3) -> void:
	var setpiece := Node3D.new()
	setpiece.name = "JadeShaftRepairAndOreShelves"
	owner.add_child(setpiece)
	_start()
	for k in 8:
		var z := -1.0 - k*5.2
		for s: float in [-1,1]:
			var post := entrance + Vector3(s*3.9,5.94,z)
			_bar(wood,post-Vector3.UP*1.47,post+Vector3(-s*1.24,0.12,0),0.27,0.28,Color(0.78,0.54,0.29))
			for h: float in [1.03,4.64,5.80]:
				var plate := entrance+Vector3(s*3.9,h,z+0.222)
				_bar(iron,plate-Vector3.UP*0.10,plate+Vector3.UP*0.10,0.36,0.044,Color(0.45,0.40,0.30))
		if k<7:
			for s: float in [-1,1]:
				_bar(wood,entrance+Vector3(s*3.71,5.77,z),entrance+Vector3(s*3.71,5.77,z-5.20),0.23,0.25,Color(0.56,0.37,0.23))
		if k%2==0:
			var side := 1.0 if k%4==0 else -1.0
			_post_lamp(setpiece,entrance+Vector3(side*3.45,2.90,z-0.31),1.92,7.2)
	for k in 4:
		var side: float = -1.0 if k % 2 == 0 else 1.0
		var at := entrance + Vector3(side*3.57,0.018,-6.9-float(k)*8.0)
		_crate(at,0.65)
		_crate(at+Vector3(0,0.51,0.17),0.50)
	_flush(setpiece)

func build_mouth(gate: Node3D, high: HighMountain) -> void:
	var shelter := Node3D.new()
	shelter.name="MineMouthSortingShelter"
	gate.add_child(shelter)
	_start()
	const EAVES := 4.91
	const RIDGE := 6.19
	for x: float in [-2.20,-6.63]:
		for side: float in [-1,1]:
			var p := Vector3(x,0,side*3.16)
			var foot := _foot(gate,high,p)
			_bar(wood,foot-Vector3.UP*0.13,p+Vector3.UP*EAVES,0.36,0.39,Color(0.70,0.51,0.31))
			_bar(wood,p+Vector3.UP*3.32,p+Vector3(0,EAVES,-side*1.48),0.25,0.29,Color(0.80,0.56,0.36))
			_bar(iron,foot+Vector3.UP*0.21,foot+Vector3.UP*0.38,0.43,0.45,Color(0.60,0.48,0.34))
			var way := 1.0 if x < -5.0 else -1.0
			_bar(wood,p+Vector3(0,3.61,0),p+Vector3(way*1.3,4.84,0),0.21,0.25,Color(0.76,0.54,0.34))
		_bar(wood,Vector3(x,EAVES,-3.40),Vector3(x,EAVES,3.40),0.35,0.32,Color(0.77,0.57,0.39))
		_bar(wood,Vector3(x,EAVES-0.1,-3.21),Vector3(x,RIDGE,0),0.23,0.26,Color(0.78,0.56,0.33))
		_bar(wood,Vector3(x,EAVES-0.1,3.21),Vector3(x,RIDGE,0),0.23,0.26,Color(0.78,0.56,0.33))
		_bar(wood,Vector3(x,EAVES,0),Vector3(x,RIDGE,0),0.16,0.21,Color(0.67,0.46,0.29))
	for side: float in [-1,1]:
		var z := side*3.17
		_bar(wood,Vector3(-1.65,EAVES,z),Vector3(-7.10,EAVES,z),0.34,0.32,Color(0.74,0.55,0.34))
		# Staggered split planks, long grain runs down the roof pitch.
		for k in 18:
			var x := lerpf(-7.21,-1.65,float(k)/17)
			var p := Vector3(x,RIDGE+0.048*sin(k*1.7),0)
			var q := Vector3(x,EAVES+0.045*cos(k*2.32),side*(3.46+0.15*sin(k*2.02)))
			_bar(wood,p,q,0.37,0.115,Color(0.67,0.59,0.48).lightened(absf(sin(k*1.61))*0.10))
	_post_lamp(shelter,Vector3(-6.84,2.88,3.08),1.16,6.5)
	_post_lamp(shelter,Vector3(-6.84,2.88,-3.08),1.16,6.5)
	for mark: Vector3 in [Vector3(-7.47,0,-3.35),Vector3(-8.16,0,-3.44),Vector3(-6.04,0,3.61)]:
		_crate(_foot(gate,high,mark),0.82 if mark.x>-8.0 else 0.71)
	_flush(shelter)

func _foot(gate: Node3D, high: HighMountain, at: Vector3) -> Vector3:
	# gate is not in the bed at assembly time. Its already-authored local
	# transform is sufficient to reproduce the high-mountain ground sample.
	var world := gate.transform*at
	return Vector3(at.x,high.ground_y(world.x,world.z)-gate.position.y+0.018,at.z)


func build_lower(owner: Node3D) -> void:
	var rig := Node3D.new()
	rig.name = "HoneyveinAssayGantry"
	owner.add_child(rig)
	_start()
	# The working loft is on the far, non-boarding bank of the amber
	# channel. A cross beam brings the hoist out over the syrup rather than
	# filling the dry pedestrian lane or the loading deck.
	var y := 4.88
	var x := -33.5
	for dx: float in [-3.2,3.2]:
		for z: float in [-11.45,-8.96]:
			var p := Vector3(x+dx,0.12,z)
			_bar(wood,p,p+Vector3.UP*(y-0.08),0.27,0.30,Color(0.82,0.57,0.35))
			for h: float in [0.28,2.39,4.68]:
				_bar(iron,p+Vector3.UP*h,p+Vector3.UP*(h+0.14),0.33,0.34,Color(0.60,0.50,0.41))
		for s: float in [-1.0,1.0]:
			_bar(wood,Vector3(x+dx,0.55,-10.205+s*1.21),
				Vector3(x+dx,4.72,-10.205-s*1.21),0.21,0.18,Color(0.78,0.51,0.31))
	for z: float in [-11.46,-8.90]:
		for s: float in [-1.0,1.0]:
			_bar(wood,Vector3(x+s*3.17,0.47,z),Vector3(x-s*3.17,4.64,z),
				0.18,0.23,Color(0.72,0.47,0.27))
	_bridge(Vector3(x-3.42,y,-10.19),Vector3(x+3.41,y,-10.19),1.43)
	var crane_anchor := Vector3(x+1.18,y-0.01,-9.34)
	var tip := Vector3(x+1.18,y+0.47,-4.36)
	_bar(wood,crane_anchor-Vector3.FORWARD*0.42,tip,0.36,0.41,Color(0.81,0.56,0.35))
	_bar(wood,crane_anchor-Vector3.UP*1.64,tip-Vector3.BACK*0.56,0.19,0.23,Color(0.80,0.53,0.31))
	_ore_hoist(tip,Vector3(tip.x,2.21,tip.z),0.87)
	_lighting(rig,Vector3(x,6.0,-8.35),Color(0.61,0.76,0.59),2.05,9.2)
	_post_lamp(rig,Vector3(x+2.48,2.6,-8.70),2.0,9.0)
	_post_lamp(rig,Vector3(x-2.48,2.6,-8.70),1.65,8.3)
	_crate(Vector3(x+1.7,0.055,-10.06),0.84)
	_crate(Vector3(x-1.75,0.1,-10.32),0.73)
	_flush(rig)


func build_ash(owner: Node3D) -> void:
	var repair := Node3D.new()
	repair.name = "AshAditMaintenanceGalleries"
	owner.add_child(repair)
	_start()
	# An old firebreak refuge with stout replacement joinery. All work
	# stays on the east shoulder; the left walk and rail are unchanged.
	var at := Vector3(4.55,2.73,-22.2)
	for dz: float in [-3.65,3.56]:
		for side: float in [-1.0,1.0]:
			var fx := at.x + side*0.95
			var end := Vector3(fx,at.y+3.86,at.z+dz)
			_bar(wood,end-Vector3.UP*(4.51 if dz>0 else 3.55),end,0.28,0.30,Color(0.53,0.37,0.27))
			_bar(iron,end-Vector3.UP*0.31,end-Vector3.UP*0.16,0.34,0.35,Color(0.66,0.48,0.34))
		_bar(wood,Vector3(at.x-0.94,at.y+0.56,at.z+dz),Vector3(at.x+0.96,at.y+3.79,at.z+dz),
			0.19,0.24,Color(0.57,0.41,0.28))
	_bridge(at+Vector3(0,3.85,-3.79),at+Vector3(0,3.85,3.79),1.03)
	for s: float in [-1.0,1.0]:
		_bar(wood,at+Vector3(-1.04,1.18,s*3.46),
			at+Vector3(-1.04,3.82,-s*3.46),0.22,0.19,Color(0.54,0.37,0.26))
	var rung := at+Vector3(-1.14,0.15,3.57)
	for w: float in [-0.31,0.31]:
		_bar(wood,rung+Vector3(0,0,w),rung+Vector3(0.28,3.73,w),0.084,0.099,Color(0.77,0.53,0.32))
	for i in 11:
		var p := rung+Vector3(0.028*i,0.36*i,0)
		_bar(wood,p-Vector3.BACK*0.29,p+Vector3.BACK*0.29,0.072,0.087,Color(0.81,0.57,0.34))
	_post_lamp(repair,at+Vector3(-1.16,2.98,1.8),2.1,8.0)
	_crate(at+Vector3(0.39,0.19,-1.15),0.65)
	_crate(at+Vector3(0.16,0.31,-2.07),0.74)
	_flush(repair)


func build_cliff(owner: Node3D, rail: Vector3, outward: Vector3, width: float) -> void:
	var headframe := Node3D.new()
	headframe.name = "CliffworksLoadingHeadframe"
	owner.add_child(headframe)
	_start()
	var lengthwise := Vector3(-outward.z,0,outward.x)
	var face := rail + outward*(width-0.52)
	var rear := rail - outward*2.83
	var span := (face-rear).length()
	var left := lengthwise * 3.95
	var right := -left
	for edge: Vector3 in [left,right]:
		var outer_leg := face+edge
		var inner_leg := rear+edge
		# Feet are outside the switchyard turn, with the sides overbraced
		# against the deck itself rather than floating above the cliff.
		for at: Vector3 in [outer_leg,inner_leg]:
			_bar(wood,at-Vector3.UP*0.16,at+Vector3.UP*5.35,0.33,0.36,Color(0.67,0.45,0.27))
			for elevation: float in [0.16,2.66,5.11]:
				_bar(iron,at+Vector3.UP*elevation,at+Vector3.UP*(elevation+0.23),0.38,0.40,Color(0.63,0.53,0.38))
		# Only high knee braces cross the opening: the rails and both
		# pedestrian views remain visibly clear under the edge header.
		_bar(wood,outer_leg+Vector3.UP*3.80,outer_leg-outward*1.56+Vector3.UP*5.18,0.23,0.22,Color(0.78,0.53,0.32))
		_bar(wood,inner_leg+Vector3.UP*3.74,inner_leg+outward*1.51+Vector3.UP*5.10,0.23,0.22,Color(0.77,0.52,0.31))
		_bar(wood,inner_leg+Vector3.UP*5.16,outer_leg+Vector3.UP*5.28,0.30,0.28,Color(0.80,0.57,0.39))
		var socket := outer_leg-outward*3.22
		var rock_floor: float = owner._visible_ground(socket.x,socket.z)
		if rock_floor<socket.y-12.0:
			socket -= outward*1.48
			rock_floor=owner._visible_ground(socket.x,socket.z)
		socket.y=minf(rock_floor-0.32,outer_leg.y-1.66)
		_bar(wood,outer_leg-Vector3.UP*0.31,socket,0.30,0.35,Color(0.67,0.47,0.30))
	var top := face+Vector3.UP*5.19
	_bar(wood,top+left*1.04,top+right*1.04,0.38,0.42,Color(0.78,0.56,0.37))
	_bar(wood,top+left*1.04-outward*span,top+right*1.04-outward*span,0.37,0.39,Color(0.70,0.50,0.32))
	var tip := top+outward*2.87+Vector3.UP*0.16
	_bar(wood,top-outward*2.49,tip,0.36,0.41,Color(0.77,0.54,0.31))
	_bar(wood,top-Vector3.UP*1.45-outward*0.91,tip-outward*0.27,0.27,0.28,Color(0.70,0.49,0.28))
	_ore_hoist(tip,tip-Vector3.UP*2.73,0.79)
	# A steep workers' shelter roof; no roof boards above the exposed hoist.
	var ridge := top-outward*(span*0.5)+Vector3.UP*1.25
	for j in 24:
		var p := top+lengthwise*lerpf(-4.43,4.43,float(j)/23)
		var r := ridge+lengthwise*lerpf(-4.43,4.43,float(j)/23)
		_bar(wood,r,p+outward*0.19,0.45,0.14,Color(0.47,0.47,0.43))
		_bar(wood,r,p-outward*(span+0.26),0.45,0.14,Color(0.57,0.56,0.47))
	for along: float in [-3.62,3.62]:
		var p := face+lengthwise*along-outward*0.47
		_crate(p+Vector3.UP*0.02,0.62)
	_flush(headframe,false)


func _ore_hoist(tip: Vector3, load_: Vector3, size: float) -> void:
	var hook := load_+Vector3.UP*0.56
	_bar(iron,tip,hook,0.041,0.041,Color(0.81,0.68,0.49))
	for x: float in [-0.38,0.38]:
		for z: float in [-0.39,0.39]:
			var edge := load_+Vector3(x,0.32,z)*size
			_bar(iron,hook,edge,0.026,0.026,Color(0.75,0.63,0.46))
	_crate(load_-Vector3.UP*0.35,size)


func join_lantern_catenary(owner: Node3D, towers: Array[Vector3]) -> void:
	var rope := _surface()
	for i in towers.size():
		var a := towers[i]+Vector3.UP*8.2
		var b := towers[(i+1)%towers.size()]+Vector3.UP*8.2
		var prev := a
		for j in range(1,26):
			var t := float(j)/25.0
			var p := a.lerp(b,t)+Vector3.DOWN*(1.2*4.0*t*(1.0-t))
			_bar(rope,prev,p,0.039,0.038,Color(0.78,0.63,0.43))
			prev = p
	_mesh(owner,rope,_material(Color(0.37,0.28,0.15),0.93),"PinnedLanternCatenaries")

func _start() -> void:
	wood=_surface()
	iron=_surface()
	amber=_surface()

func _surface() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

func _material(albedo: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color=albedo
	mat.roughness=roughness
	mat.vertex_color_use_as_albedo=true
	return mat

func _flush(owner: Node3D, has_honey := true) -> void:
	var timber := _material(Color(0.84,0.71,0.57),0.86)
	timber.albedo_texture=Mats.wood_texture()
	FINISH.wood(timber,0.65)
	var finish := _material(Color(0.31,0.25,0.18),0.78)
	finish.metallic=0.42
	var syrup := _material(Color(0.95,0.42,0.08),0.29)
	syrup.emission_enabled=true
	syrup.emission=Color(0.95,0.45,0.085)
	syrup.emission_energy_multiplier=0.31
	_mesh(owner,wood,timber,"WeatheredTimberedGalleries")
	_mesh(owner,iron,finish,"ForgedHardware")
	if has_honey:
		_mesh(owner,amber,syrup,"CollectedSeamHoney")

func _mesh(owner: Node3D, s: SurfaceTool, mat: Material, label: String) -> void:
	s.generate_normals()
	s.generate_tangents()
	var instance := MeshInstance3D.new()
	instance.name=label
	instance.mesh=s.commit()
	instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(instance)

func _bridge(a: Vector3, b: Vector3, half: float) -> void:
	var along := (b-a).normalized()
	var cross := along.cross(Vector3.UP).normalized()
	var steps := maxi(2,ceili(a.distance_to(b)/0.40))
	for k in steps:
		var t := (float(k)+0.5)/steps
		var at := a.lerp(b,t)
		var shade := 0.77+0.15*sin(k*1.96)+0.055*cos(k*7.6)
		var span := half+0.05*sin(k*2.12)
		_bar(wood,at-cross*span,at+cross*(span+0.03*cos(k*2.9)),0.415,0.14,Color(shade,shade*0.84,shade*0.64))
	for side: float in [-1.0,1.0]:
		var side_offset := cross*(side*(half-0.13))
		_bar(wood,a+side_offset-Vector3.UP*0.24,b+side_offset-Vector3.UP*0.24,0.26,0.28,Color(0.70,0.52,0.35))
		var bents := maxi(2,ceili(a.distance_to(b)/2.35))
		for j in bents:
			var p := a.lerp(b,float(j)/bents)+side_offset
			var q := a.lerp(b,float(j+1)/bents)+side_offset
			_bar(wood,p-Vector3.UP*0.13,p+Vector3.UP*1.13,0.13,0.14,Color(0.82,0.62,0.41))
			var rise := 1.07+0.04*sin(j*2.6)
			_bar(wood,p+Vector3.UP*rise,q+Vector3.UP*(1.07+0.04*sin((j+1)*2.6)),0.13,0.14,Color(0.71,0.51,0.31))
			_bar(wood,p+Vector3.UP*0.54,q+Vector3.UP*0.51,0.091,0.095,Color(0.65,0.49,0.34))
			if j%2==0:
				_bar(wood,p-Vector3.UP*0.41,q-Vector3.UP*1.36,0.15,0.18,Color(0.66,0.49,0.31))
				_bar(wood,p-Vector3.UP*1.36,q-Vector3.UP*0.41,0.15,0.18,Color(0.66,0.49,0.31))
				_bar(wood,p-Vector3.UP*1.34,q-Vector3.UP*1.34,0.17,0.18,Color(0.73,0.52,0.28))
		_bar(wood,b+side_offset-Vector3.UP*0.16,b+side_offset+Vector3.UP*1.14,0.14,0.16,Color(0.83,0.66,0.43))

func _frame(at: Vector3) -> void:
	for elevation: float in [0.3,3.12,6.10,8.72]:
		for axis: Vector3 in [Vector3.RIGHT,Vector3.FORWARD]:
			var side := axis.cross(Vector3.UP)
			for sign_: float in [-1,1]:
				var p := at+axis*1.66*sign_+Vector3.UP*elevation
				_bar(wood,p-side*1.70,p+side*1.70,0.22,0.24,Color(0.72,0.53,0.34))
				if elevation<7.0:
					_bar(wood,p-side*1.44,p+side*1.44+Vector3.UP*2.51,0.17,0.20,Color(0.66,0.48,0.30))
					_bar(wood,p+side*1.44,p-side*1.44+Vector3.UP*2.51,0.17,0.20,Color(0.69,0.48,0.30))
	for x: float in [-1.6,1.6]:
		for z: float in [-1.6,1.6]:
			var p := at+Vector3(x,0,z)
			for h: float in [0.10,2.94,5.96,8.49]:
				_bar(iron,p+Vector3.UP*h,p+Vector3.UP*(h+0.18),0.34,0.35,Color(0.54,0.43,0.35))

func _crate(at: Vector3,size: float) -> void:
	_bar(wood,at,at+Vector3.UP*size*0.72,size,size*0.86,Color(0.71,0.49,0.28))
	for h: float in [0.09,size*0.64]:
		for s: float in [-1,1]:
			_bar(wood,at+Vector3(-size*0.50,h,s*size*0.45),at+Vector3(size*0.50,h,s*size*0.45),0.09,0.065,Color(0.90,0.71,0.45))
	for s: float in [-1,1]:
		_bar(wood,at+Vector3(-size*0.42,0.065,s*size*0.44),at+Vector3(size*0.42,size*0.66,s*size*0.44),0.102,0.072,Color(0.83,0.65,0.40))

func _collection(owner: Node3D, at: Vector3, radius: float, scale_: float) -> void:
	var out := Vector3(0.60,0,0.80)
	var sides := out.cross(Vector3.UP)
	var a := at+out*radius*0.86+Vector3.UP*1.65*scale_
	var b := at+out*radius*1.43+Vector3.UP*0.68*scale_
	_bar(wood,a-Vector3.UP*0.078,b-Vector3.UP*0.087,0.68*scale_,0.19,Color(0.86,0.62,0.35))
	for s: float in [-1,1]:
		_bar(wood,a+sides*(0.32*scale_)*s,b+sides*(0.32*scale_)*s,0.13,0.15,Color(0.74,0.47,0.25))
	_bar(amber,a+Vector3.UP*0.075,b+Vector3.UP*0.062,0.31*scale_,0.031,Color(0.83,0.73,0.53))
	var lip := b+out*0.12+Vector3.UP*0.06
	var rim := b+out*0.35-Vector3.UP*0.21
	_bar(amber,lip,rim,0.126,0.13,Color(0.92,0.75,0.56))
	var trough := rim+out*0.07-Vector3.UP*0.44*scale_
	for j in 10:
		var phi := float(j)*TAU/10.0
		var far := float(j+1)*TAU/10.0
		var p := trough+Vector3(cos(phi),0,sin(phi))*0.61*scale_
		var q := trough+Vector3(cos(far),0,sin(far))*0.61*scale_
		var po := p+Vector3(0,0.49*scale_,0)
		var qo := q+Vector3(0,0.49*scale_,0)
		_bar(wood,(p+q)*0.5,(po+qo)*0.5,0.40*scale_,0.19,Color(0.88,0.65,0.39),q-p)
		_bar(iron,p+Vector3.UP*0.41*scale_,q+Vector3.UP*0.41*scale_,0.043,0.051,Color(0.80,0.67,0.52))
		_tri(amber,po-Vector3.UP*0.07,qo-Vector3.UP*0.07,trough+Vector3.UP*0.42*scale_,Color(0.90,0.79,0.58),Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN)

func _lighting(owner: Node3D, at: Vector3, tint: Color, energy: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position=at
	lamp.light_color=tint
	lamp.light_energy=energy
	lamp.omni_range=reach
	lamp.omni_attenuation=1.29
	lamp.shadow_enabled=false
	owner.add_child(lamp)

func _post_lamp(owner:Node3D,at:Vector3,e:float,reach:float)->void:
	_lighting(owner,at+Vector3(0,-0.20,0.18),Color(1.0,0.75,0.38),e,reach)
	_bar(amber,at-Vector3.UP*0.14,at+Vector3.UP*0.14,0.24,0.24,Color(1.0,0.87,0.38))
	for y: float in [-0.17,0.17]:
		var p := at+Vector3.UP*y
		_bar(iron,p-Vector3.UP*0.04,p+Vector3.UP*0.04,0.34,0.34,Color(0.67,0.53,0.44))
	for x: float in [-0.135,0.135]:
		for z: float in [-0.135,0.135]:
			var pin := at+Vector3(x,0,z)
			_bar(iron,pin-Vector3.UP*0.18,pin+Vector3.UP*0.18,0.025,0.025,Color(0.64,0.51,0.39))

func _bar(s: SurfaceTool,a: Vector3,b: Vector3,w: float,d: float,col: Color, cross_ref := Vector3.ZERO) -> void:
	var delta := b-a
	if delta.length_squared()<0.000001:
		return
	var v := delta.normalized()
	var normal := Vector3.UP if absf(v.y)<0.90 else Vector3.RIGHT
	var u := v.cross(normal).normalized() if cross_ref==Vector3.ZERO else cross_ref.normalized()
	var q := v.cross(u).normalized()
	u*=w*0.5
	q*=d*0.5
	var start: Array[Vector3]=[a-u-q,a-u+q,a+u+q,a+u-q]
	var end: Array[Vector3]=[b-u-q,b-u+q,b+u+q,b+u-q]
	for i in 4:
		var j := (i+1)%4
		_face(s,start[i],end[i],end[j],start[j],col,delta.length()/3.2,w+d)
	_face(s,start[3],start[2],start[1],start[0],col,w,d)
	_face(s,end[0],end[1],end[2],end[3],col,w,d)

func _face(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,len_: float,wide: float) -> void:
	_tri(s,a,c,b,col,Vector2.ZERO,Vector2(len_,wide),Vector2(len_,0))
	_tri(s,a,d,c,col,Vector2.ZERO,Vector2(0,wide),Vector2(len_,wide))

func _tri(s: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,col: Color,ua: Vector2,ub: Vector2,uc: Vector2)->void:
	var verts: Array[Vector3]=[a,b,c]
	var uv: Array[Vector2]=[ua,ub,uc]
	for i in 3:
		s.set_uv(uv[i])
		s.set_color(col)
		s.add_vertex(verts[i])
