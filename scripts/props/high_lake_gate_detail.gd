extends Node3D
## Decorative, geometry-seated carpentry and stonework for the existing
## curved gate towers. All anchors use the bridge's actual local curve.
## Hang ornaments outside the portal and keep its freestanding collision.
const PAINT:=preload("res://scripts/visual/painted_mesh.gd")
const MAT:=preload("res://scripts/mats.gd")
const FOOT_NORMAL:=preload("res://assets/textures/cloud_dock_stone/footing_normal.webp")
const SNOW_SCAN:=preload("res://assets/shared/world_detail/snow_02_color.webp")
const STRETCH:=40.0/22.0
const LACQUER:=Color("#8f4437")
const DARK:=Color("#5f3f31")
const OLD_BRASS:=Color("#a6844b")
const IRON:=Color("#5c5552")
var _bridge:Node3D


func build(bridge:Node3D)->Node3D:
	name="HighLakeGateWoodStoneAndRoofDetail"
	_bridge=bridge
	var wood:=PAINT.new()
	var paint:=PAINT.new()
	var stone:=PAINT.new()
	var copper:=PAINT.new()
	var snow:=PAINT.new()
	var paper:=PAINT.new()
	for z:float in [-9.24,9.24]:
		_portal(z,stone,copper)
		_pavilion(z,5.89,6.11,2.95,1.34,.62,wood,paint,copper,snow,paper)
		if z<0:
			_pavilion(z,7.36,3.74,2.09,1.02,.46,wood,paint,copper,snow,paper,true)
	_parapets(stone,snow,copper)
	var relief:=MAT.town_footing().duplicate() as ShaderMaterial
	relief.set_shader_parameter("has_normal_map",true)
	relief.set_shader_parameter("detail_normal",FOOT_NORMAL)
	relief.set_shader_parameter("snow_tex",SNOW_SCAN)
	relief.set_shader_parameter("has_snow_tex",true)
	relief.set_shader_parameter("tint",Color("#b4a68c"))
	stone.install(self,"DressedStoneQuoinsAndCopings",relief,true)
	wood.install(self,"ExposedDouGongBracketTimber",MAT.dark_wood(),true)
	paint.install(self,"AgedRedJoineryAndLattice",null,true)
	copper.install(self,"ForgedEaveBellsAndTileEnds",null,true)
	snow.install(self,"ShelteredCapstoneSnow",MAT.world_powder_shell(),false)
	paper.install(self,"WarmRecessedTowerPaper",MAT.paper(.68),false)
	set_meta("gate_towers_detailed",2)
	set_meta("roof_tiers_detailed",3)
	set_meta("roof_eave_bells",12)
	set_meta("retained_deck_walkway",4.74)
	return self


func _at(x:float,y:float,z:float)->Vector3:
	return _bridge._warp(Vector3(x,y,z))


func _portal(z:float,stone,copper)->void:
	for side:float in [-1.,1.]:
		for face:float in [-1.,1.]:
			var lip:=z+face*1.748
			# Alternating headers/stretcher quoins around real pier blocks.
			for j in 5:
				var y:=.37+float(j)*.435
				var w:=.66 if j%2 else 1.01
				var x:=side*(3.71-w*.52)
				var at:=_at(x,y,lip)
				stone.box(at,Vector3(w,.29+.036*sin(j*1.8),.126),Color("#aea18b"))
			var collar:=_at(side*3.24,2.67,lip)
			stone.box(collar,Vector3(1.53,.154,.27),Color("#ab9d83"))
			for j in 2:
				var at:=_at(side*(3.03+j*.245),2.00,lip)+Vector3(0.,0.,face*.08)
				copper.box(at,Vector3(.052,.051,.044),IRON)


func _pavilion(z:float,h:float,width:float,depth:float,rise:float,over:float,
		wood,paint,copper,snow,paper,upper:=false)->void:
	# The roof is authored at 1.46 stretch in Z (not the deck's 40/22).
	var root:=_at(0.,h,z)
	var half_w:float=width*.5+over
	var half_d:float=(depth*.5+over)*1.46
	var supports:int=3 if upper else 5
	var open_width:float=1.38 if upper else 2.27
	var facade_z:float=(.84 if upper else 1.14)*STRETCH
	for face:float in [-1.,1.]:
		for j in supports:
			var t:=float(j)/(supports-1)
			var x:=lerpf(-open_width,open_width,t)
			var p:=root+Vector3(x,-.53,face*(facade_z+.015))
			_bracket(p,Vector3(0,0,face),wood,paint,.81 if upper else 1.0,j)
		for j in range(supports-1):
			var x:=lerpf(-open_width,open_width,(j+.5)/(supports-1))
			var p:=root+Vector3(x,-.91,face*(facade_z+.061))
			var bay:float=.73 if upper else .84
			_lattice(p,Vector3(0,0,face),bay,.62 if upper else .73,paint,paper,j)
		for endpoint:float in [-1.,1.]:
			var p:=root+Vector3(endpoint*(half_w-.24),.30,face*(half_d-.25))
			_eave_bell(p,copper)
		_edge(root,Vector3(half_w,0,face*half_d),Vector3(-half_w,0,face*half_d),copper,snow,17 if upper else 24)
	for side:float in [-1.,1.]:
		_edge(root,Vector3(side*half_w,0,-half_d),Vector3(side*half_w,0,half_d),copper,snow,13 if upper else 19)
		# Hip roof side bracket, not a flat western gable silhouette.
		for j:float in [-.63,.0,.63]:
			var x:float=(1.52 if upper else 2.72)*side
			var p:=root+Vector3(x,-.62,j*facade_z)
			_bracket(p,Vector3(side,0,0),wood,paint,.81 if upper else .96,1)
	var ridge_half:=maxf((half_w*2.-half_d*2./1.46)*.5,half_w*.25)
	for s:float in [-1.,1.]:
		var tip:=root+Vector3(s*(ridge_half+.18),rise+.24,0.)
		copper.beam(tip,tip+Vector3(s*.24,.09,0),.15,.16,IRON)
		copper.beam(tip+Vector3(s*.24,.09,0),tip+Vector3(s*.40,.29,0),.12,.13,IRON)
		copper.beam(tip+Vector3(s*.40,.29,0),tip+Vector3(s*.42,.48,0),.09,.10,OLD_BRASS)


func _bracket(p:Vector3,forward:Vector3,wood,paint,scale_:float,slot:int)->void:
	var basis:=Basis.looking_at(-forward,Vector3.UP)
	var side:=basis.x
	# Three interlocking tiers. Longer arms catch the outer eave loads,
	# cross-stacks are visible underneath rather than painted onto the wall.
	paint.box(p-Vector3.UP*.04,Vector3(.34,.19,.31)*scale_,LACQUER,basis)
	for j in 3:
		var level:=p+Vector3.UP*(j*.157*scale_)
		var reach:float=(.28+j*.19)*scale_
		wood.box(level+forward*reach*.44,Vector3(.145,.126,reach+.15)*scale_,DARK,basis)
		var joint:=level+forward*(reach*.75)
		var cross_width:float=(.30+j*.13)*scale_
		paint.beam(joint-side*cross_width*.5,joint+side*cross_width*.5,.103*scale_,.11*scale_,LACQUER.lightened(.035*float(slot%2)))
		for tip:float in [-1.,1.]:
			wood.box(joint+side*cross_width*.48*tip+Vector3.UP*.045,Vector3(.119,.105,.13)*scale_,DARK,basis)


func _lattice(p:Vector3,front:Vector3,w:float,h:float,paint,paper,slot:int)->void:
	var b:=Basis.looking_at(-front,Vector3.UP)
	var x:=b.x
	paper.box(p+front*.016,Vector3(w,h,.045),Color("#ecd2a0"),b)
	# Rails/runs remain behind existing gate structure and slightly proud
	# of the opaque plaster so they stay legible at walking distance.
	var face:=p+front*.058
	for s:float in [-1.,1.]:
		paint.beam(face+x*w*.5*s-Vector3.UP*h*.52,face+x*w*.5*s+Vector3.UP*h*.52,.08,.08,DARK)
		paint.beam(face-x*w*.51+Vector3.UP*h*.5*s,face+x*w*.51+Vector3.UP*h*.5*s,.08,.077,LACQUER)
	for i in 3:
		var off:float=(i-1)*w*.238
		paint.beam(face+x*off-Vector3.UP*h*.48,face+x*off+Vector3.UP*h*.48,.028,.029,DARK)
	for q:float in [-.32,0.,.32]:
		paint.beam(face-x*w*.5+Vector3.UP*h*q,face+x*w*.5+Vector3.UP*h*q,.029,.029,DARK)
	if slot%2==0:
		for s:float in [-1.,1.]:
			paint.beam(face-x*w*.34+Vector3.UP*h*.26*s,face+x*w*.34-Vector3.UP*h*.26*s,.021,.024,LACQUER)


func _edge(root:Vector3,a:Vector3,b:Vector3,copper,snow,count:int)->void:
	var edge:=b-a
	var along:=edge.normalized()
	var inward:=Vector3(-along.z,0.,along.x)
	if inward.dot((a+b)*.5)>0.:inward=-inward
	for j in count:
		var t:=float(j+.5)/count
		var p:=root+a.lerp(b,t)
		var rise:=.43*pow(absf(t*2.-1.),5.)
		p.y+=rise-.016
		var direction:Vector3=inward*.165
		# Rounded cylindrical caps and lowered end disks read as the tiled
		# roof, not a repeated rectangular beam painted across the facade.
		_round(copper,p-direction*.34,p+direction,.071,.061,IRON.lightened(.06*sin(j*1.72)),6,false)
		if (j+count)%7<=2:
			var pile:=p+inward*.12+Vector3.UP*(.06+.032*sin(j*.63))
			snow.box(pile,Vector3(.15+.03*cos(j*2.17),.083,.21),Color.WHITE,Basis.looking_at(-inward))


func _eave_bell(at:Vector3,copper)->void:
	var bell:=at-Vector3.UP*.284
	copper.beam(at,at-Vector3.UP*.19,.034,.039,IRON)
	_round(copper,bell-Vector3.UP*.09,bell+Vector3.UP*.09,.096,.061,OLD_BRASS,10)
	_round(copper,bell-Vector3.UP*.11,bell-Vector3.UP*.083,.106,.103,OLD_BRASS.darkened(.17),10)
	copper.beam(bell,bell-Vector3.UP*.19,.026,.034,IRON)


func _round(batch,a:Vector3,b:Vector3,r0:float,r1:float,tint:Color,sides:int,cap_back:=true)->void:
	var axis:=(b-a).normalized()
	var across:=axis.cross(Vector3.UP).normalized() if absf(axis.y)<.94 else Vector3.RIGHT
	var top:=axis.cross(across).normalized()
	for j in sides:
		var t0:=TAU*float(j)/sides
		var t1:=TAU*float(j+1)/sides
		var d0:=across*cos(t0)+top*sin(t0)
		var d1:=across*cos(t1)+top*sin(t1)
		batch.quad(a+d0*r0,a+d1*r0,b+d1*r1,b+d0*r1,tint)
		batch.tri(a,a+d1*r0,a+d0*r0,tint)
		if cap_back:batch.tri(b,b+d0*r1,b+d1*r1,tint)


func _parapets(stone,snow,copper)->void:
	for side:float in [-1.,1.]:
		for i in range(-7,8):
			var z:=float(i)*.99
			var at:=_at(side*3.578,.61,z)
			# A drip edge protects the masonry courses. Every third block
			# has a distinct snowy cap with an inset outer forged pin.
			stone.box(at,Vector3(.315,.164,1.21),Color("#b6a68e"))
			if i%3==0:
				var crown:=_at(side*3.35,1.205,z)
				snow.box(crown,Vector3(.62,.036,.91),Color.WHITE)
				var pin:=_at(side*3.728,.86,z)
				copper.box(pin,Vector3(.078,.119,.088),IRON)
