extends Node3D
## A small snow-built play yard east of the shore trail. Snowmen and the
## children are scenery; only the fort walls are solid, with an open gate.
const LAND:=preload("res://scripts/high_lake_landform.gd")
const YARD:=Vector2(105.,-797.3)
const YARD_CHILDREN:=[Vector2(103.0,-792.1),Vector2(106.4,-792.7)]
const FIGURES:=[
	Vector3(102.2,-794.0,1.02),Vector3(107.8,-793.0,1.10),Vector3(109.5,-797.0,1.25),
	Vector3(101.1,-798.1,.82),Vector3(107.6,-801.0,.67),Vector3(103.8,-801.3,1.48),
	Vector3(108.9,-804.3,.94),Vector3(103.7,-805.0,.83),Vector3(105.6,-807.2,1.11),
	Vector3(104.5,-788.5,.82),Vector3(108.1,-787.9,1.05),Vector3(110.2,-792.6,.72),
	Vector3(100.8,-790.0,.77),Vector3(106.8,-785.6,.93)]
# Each child's creation has its own hand-shaped profile. Height is not
# just a scale roll: the number of lobes, offsets and pose also change.
const CREATIONS:=[
	["RoundMayor",[[0,0,.44,.38],[.0,0,.32,.25],[.03,0,.245,.22]],1.0,"mayor"],
	["TallBeanpole",[[0,0,.34,.44],[-.09,0,.24,.35],[.045,0,.19,.30],[.17,0,.16,.20]],1.0,"bell"],
	["WideTumbler",[[0,0,.60,.29],[.13,.05,.36,.25],[.35,.04,.24,.20]],.90,"lean"],
	["SnowHare",[[0,0,.34,.27],[-.04,.08,.25,.23]],1.18,"hare"],
	["TinyPebble",[[0,0,.25,.23],[.04,.04,.17,.16]],.86,"scale"],
	["GiantGuard",[[0,0,.55,.40],[.0,0,.42,.37],[-.05,0,.31,.31]],1.0,"guard"],
	["StarGazer",[[0,0,.36,.31],[.14,-.07,.255,.32],[-.06,-.18,.22,.25]],.96,"star"],
	["SnowGoat",[[0,0,.40,.29],[-.17,.08,.25,.30]],.91,"goat"],
	["TowerTwin",[[0,0,.36,.40],[.13,0,.25,.28],[.18,0,.19,.24]],1.13,"stack"],
	["SledPenguin",[[0,0,.28,.42],[.03,.05,.21,.21]],.98,"bird"],
	["SnowSlug",[[0,0,.61,.24],[-.36,.12,.25,.22]],1.04,"slug"],
	["SnowDancer",[[0,0,.29,.32],[-.15,.06,.21,.23],[-.28,.08,.18,.19]],1.20,"dance"],
	["MidRoll",[[0,0,.49,.36],[.22,.02,.23,.16]],.82,"roll"],
	["SleepyBear",[[0,0,.46,.32],[.02,.07,.27,.255]],1.0,"bear"],
]
const CHILD_SCENE:="res://assets/models/folk/walter.glb"
const TURN:=3.65
const TOSS_START:=.86
const TOSS_END:=1.72
var land
var snow:Material
var twig:Material
var scarves:Array[Material]=[]
var kids:Array[Node3D]=[]
var clips:Array[AnimationPlayer]=[]
var snowball:MeshInstance3D
var phase:=0.0
var thrower:=0
var catches:=0
var _caught:=false
var _polled:=0.
var _running:=true
var _game:Node

func build(terrain)->Node3D:
	name="LakeshoreSnowPlay"
	land=terrain
	snow=Mats.world_powder_shell()
	twig=Mats.dark_wood()
	for c:Color in [Color("#aa3d33"),Color("#2a6676"),Color("#b38c40")]:
		var m:=StandardMaterial3D.new();m.albedo_color=c;m.roughness=.92
		scarves.append(m)
	_fort()
	var count:=0
	for i in FIGURES.size():
		var f:Vector3=FIGURES[i];var p:=Vector2(f.x,f.y)
		if LAND.footway(p).x<2.25 or _ground(p).y<LAND.LAKE_Y+.38:continue
		_figure(p,f.z,i)
		count+=1
	set_meta("snowmen_count",count)
	set_process(false)
	return self

func _ground(p:Vector2)->Vector3:
	return Vector3(p.x,land.land_face_y(p.x,p.y),p.y)

func _fort()->void:
	var fort:=StaticBody3D.new()
	fort.name="SnowBlockFort"
	add_child(fort)
	var sections:Array[Vector4]=[
		Vector4(-2.45,0.,.58,3.75),Vector4(2.45,0.,.58,3.75),
		Vector4(0.,-1.98,5.46,.64),
		Vector4(-1.88,1.98,1.70,.68),Vector4(1.88,1.98,1.70,.68)]
	var bricks:=SurfaceTool.new();bricks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blocks:=0
	for index in sections.size():
		var w:=sections[index]
		var long_x:=w.z>=w.w
		var length:=maxf(w.z,w.w)
		var pieces:=ceili(length/.60)
		var step:float=length/pieces
		var start:=YARD+Vector2(w.x,w.y)
		for j in pieces:
			var shift:float=(float(j)+.5)*step-length*.5
			var p:=start+Vector2(shift,0.) if long_x else start+Vector2(0.,shift)
			var at:=_ground(p)
			var sz:=Vector3(step+.02,1.02,w.w) if long_x else Vector3(w.z,1.02,step+.02)
			var col:=CollisionShape3D.new()
			var bounds:=BoxShape3D.new();bounds.size=Vector3(sz.x,1.13,sz.z)
			col.shape=bounds
			col.position=at+Vector3.UP*.36
			fort.add_child(col)
			for row in 3:
				var variation:=.072*sin(j*4.7+index*1.37+row*.6)
				var block:=BoxMesh.new()
				block.size=Vector3(sz.x-.033,.333,sz.z-.018)
				var center:=at+Vector3(0.,row*.325+.045,0.)
				center.x+=variation*(1.0 if long_x else .36)
				center.z+=variation*(.36 if long_x else 1.0)
				bricks.append_from(block,0,Transform3D(Basis(Vector3.UP,variation*.45),center))
				blocks+=1
			if j%2==index%2:
				var cap:=SphereMesh.new();cap.radius=.30;cap.height=.41
				cap.radial_segments=10;cap.rings=5
				bricks.append_from(cap,0,Transform3D(Basis.IDENTITY.scaled(Vector3(1.,.47,.96)),at+Vector3.UP*.826))
	var stone:=MeshInstance3D.new();stone.name="HandPackedSnowBlocks"
	stone.mesh=bricks.commit();stone.material_override=snow
	fort.add_child(stone)
	var mast:=_ground(YARD+Vector2(-2.56,-1.65))
	Architecture._box(self,Vector3(.08,1.9,.08),mast+Vector3.UP*.91,twig)
	Architecture._box(self,Vector3(.56,.27,.045),mast+Vector3(.25,1.70,0.),scarves[0]).rotation.z=.12
	set_meta("fort_bricks",blocks)
	set_meta("gate_clearance",2.06)

func _figure(pt:Vector2,size:float,i:int)->void:
	var form:Array=CREATIONS[i]
	var man:=Node3D.new()
	man.name="LakeshoreSnowman%02d_%s"%[i,form[0]]
	man.set_meta("snow_form",form[3])
	man.scale=Vector3.ONE*(size*float(form[2]))
	man.position=_ground(pt)-Vector3.UP*.065
	var aim:=Vector2(95.,-777.)-pt
	man.rotation.y=atan2(aim.x,aim.y)+.42*sin(i*7.13)
	var last:=Vector3.ZERO
	var torso:=Vector3.ZERO
	var rlast:=Vector3.ZERO
	var rtorso:=Vector3.ZERO
	var ridge:=0.
	var lobes:Array=form[1]
	for j in lobes.size():
		var row:Array=lobes[j]
		var r:=Vector3(float(row[2]),float(row[3]),float(row[2])*(.88+.11*sin(i*1.42+j*1.7)))
		var at:=Vector3(float(row[0]),ridge+r.y*.91,float(row[1]))
		_ell(man,at,r,snow,.11*sin(i*.6+j*1.7))
		last=at;rlast=r
		if j==lobes.size()-2:
			torso=at;rtorso=r
		ridge+=r.y*1.62
	man.set_meta("snow_lobes",lobes.size())
	var coal:=scarves[1].duplicate() as StandardMaterial3D
	coal.albedo_color=Color("#253035")
	var carrot:=scarves[0].duplicate() as StandardMaterial3D
	carrot.albedo_color=Color("#db7728")
	var face:=String(form[3])
	for side:float in [-1.,1.]:
		var eye:=last+Vector3(side*rlast.x*.35,rlast.y*(.19+.08*side*sin(i)),rlast.z*.91)
		_ell(man,eye,Vector3(.026,.028,.019)*(1.21 if face=="bear" else 1.),coal)
	var nose:=MeshInstance3D.new();var cone:=CylinderMesh.new()
	cone.top_radius=0.;cone.bottom_radius=.031;cone.height=.14 if face!="slug" else .062
	cone.radial_segments=9
	nose.mesh=cone;nose.material_override=carrot
	nose.position=last+Vector3(.02,0.,rlast.z+cone.height*.24)
	nose.rotation=Vector3(PI*.5,.12*sin(i),.17*cos(i))
	man.add_child(nose)
	match face:
		"hare","goat":
			for side:float in [-1.,1.]:
				var ears:=Vector3(.067,.19 if face=="hare" else .13,.061)
				var crown:=last+Vector3(side*rlast.x*.56,rlast.y+ears.y*.49,0.)
				_ell(man,crown,ears,snow,side*(.20 if face=="hare" else -.46))
		"bear":
			for side:float in [-1.,1.]:
				_ell(man,last+Vector3(side*rlast.x*.74,rlast.y*.73,0.),Vector3(.087,.087,.067),snow)
			_ell(man,last+Vector3(0.,-.06,rlast.z*.79),Vector3(.103,.066,.061),snow)
		"slug":
			for side:float in [-1.,1.]:
				_ell(man,last+Vector3(side*.11,rlast.y*.94,0.),Vector3(.042,.112,.041),snow,side*.45)
		"bird":
			for side:float in [-1.,1.]:
				_ell(man,torso+Vector3(side*rtorso.x*.83,.025,.025),Vector3(.086,.208,.07),snow,side*.35)
				_ell(man,Vector3(side*.13,.06,.13),Vector3(.102,.085,.13),snow)
		"roll":
			_ell(man,Vector3(-.38,.12,.28),Vector3(.14,.12,.143),snow)
		"stack","star":
			_ell(man,last+Vector3(0.,rlast.y*1.12,0.),Vector3(.081,.093,.076),snow,.3)
		_:
			for side:float in [-1.,1.]:
				var arm:=Architecture._box(man,Vector3(.33+float(i%3)*.065,.032,.038),torso+Vector3(side*(rtorso.x+.118),.02+.045*side,.04),twig)
				arm.rotation.z=side*(.25+.22*cos(i*1.53)) if face!="dance" else side*1.03
	if face in ["mayor","guard","bell","star","bird"]:
		_hat(man,last+Vector3(0.,rlast.y*.83,0.),rlast.x,face,i)
	if face in ["mayor","lean","dance","scale"]:
		var scarf:=MeshInstance3D.new();var ring:=TorusMesh.new()
		ring.inner_radius=rlast.x*.73;ring.outer_radius=rlast.x*.98;ring.rings=13;ring.ring_segments=6
		scarf.mesh=ring;scarf.material_override=scarves[i%3];scarf.position=last-Vector3.UP*(rlast.y*.66)
		man.add_child(scarf)
		for drop:float in [.06,.14]:
			Architecture._box(man,Vector3(.069,.20+drop*.55,.039),scarf.position+Vector3(.09+drop*.39,-.062,rlast.z*.91),scarves[i%3]).rotation.z=drop*1.6
	add_child(man)

func _felt(tint:Color)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=tint
	m.albedo_texture=preload("res://assets/shared/world_detail/wool_016_color.webp")
	m.normal_enabled=true
	m.normal_texture=preload("res://assets/shared/world_detail/wool_016_normal.webp")
	m.normal_scale=.30
	m.roughness=.93
	return m

func _felt_ring(parent:Node3D,at:Vector3,bottom:float,top:float,height:float,mat:Material)->void:
	var visor:=MeshInstance3D.new()
	var mesh:=CylinderMesh.new()
	mesh.bottom_radius=bottom;mesh.top_radius=top;mesh.height=height
	mesh.radial_segments=22;mesh.rings=2
	visor.mesh=mesh;visor.position=at;visor.material_override=mat
	parent.add_child(visor)

func _hat(parent:Node3D,at:Vector3,r:float,style:String,i:int)->void:
	var root:=Node3D.new()
	root.name="HandmadeHat_"+style
	root.position=at
	root.rotation.z=.14*sin(i+1.)
	parent.add_child(root)
	var coal:=_felt(Color("#312e38"))
	var teal:=_felt(Color("#407a83"))
	var red:=_felt(Color("#a93431"))
	var trim:Material=scarves[(i+1)%3]
	if style=="mayor":
		_felt_ring(root,Vector3.ZERO,r*1.39,r*1.33,.047,coal)
		_felt_ring(root,Vector3.UP*r*.54,r*.91,r*.82,r*1.04,coal)
		_felt_ring(root,Vector3.UP*r*.145,r*.935,r*.926,r*.16,trim)
		Architecture._box(root,Vector3(r*.25,r*.17,.018),Vector3(0.,r*.14,r*.93),scarves[2])
		_ell(root,Vector3(-r*.19,r*1.05,-r*.14),Vector3(r*.45,.024,r*.48),snow)
	elif style=="guard":
		_ell(root,Vector3.UP*r*.24,Vector3(r*1.02,r*.57,r*.92),teal)
		_felt_ring(root,Vector3.UP*r*.055,r*1.05,r*1.02,r*.23,coal)
		for side:float in [-1.,1.]:
			_ell(root,Vector3(side*r*.81,-r*.13,.015),Vector3(r*.27,r*.38,r*.31),coal,side*.21)
		_ell(root,Vector3.UP*r*.73,Vector3.ONE*r*.24,trim)
	elif style=="bell":
		_felt_ring(root,Vector3.ZERO,r*1.25,r*1.17,.045,red)
		_ell(root,Vector3.UP*r*.21,Vector3(r*.88,r*.66,r*.88),red)
		_felt_ring(root,Vector3.UP*r*.10,r*.96,r*.92,r*.16,trim)
		_ell(root,Vector3(r*.23,r*.76,0),Vector3(r*.43,.024,r*.36),snow)
	else:
		var wool:=teal if i%2 else red
		_ell(root,Vector3.UP*r*.24,Vector3(r*.95,r*.63,r*.91),wool)
		_felt_ring(root,Vector3.UP*r*.03,r*1.01,r*.98,r*.21,trim)
		_ell(root,Vector3.UP*r*.82,Vector3.ONE*r*.24,trim)

func _ell(parent:Node3D,pos:Vector3,radii:Vector3,mat:Material,tilt:=0.)->void:
	var part:=MeshInstance3D.new()
	var dome:=SphereMesh.new()
	dome.radius=1.;dome.height=2.;dome.radial_segments=16;dome.rings=8
	part.mesh=dome;part.material_override=mat
	part.position=pos;part.scale=radii
	part.rotation.z=tilt
	parent.add_child(part)

func _ready()->void:
	_game=get_tree().root.get_node_or_null("Main")
	var scene:=load(CHILD_SCENE) as PackedScene
	if not scene:return
	for i in 2:
		var child:=scene.instantiate() as Node3D
		child.name=["Mittens","Pebble"][i]
		child.position=_ground(YARD_CHILDREN[i])+Vector3.UP*.018
		child.scale=Vector3.ONE*(.64 if i==0 else .53)
		add_child(child)
		kids.append(child)
		var clip:AnimationPlayer
		for ap:Node in child.find_children("*","AnimationPlayer",true,false):
			if (ap as AnimationPlayer).has_animation("idle"):
				clip=ap as AnimationPlayer
				clip.play("idle")
				break
		clips.append(clip)
		_hat(child,Vector3(0.,.75,.036),.125,"beanie",i)
	snowball=MeshInstance3D.new()
	snowball.name="PlaySnowball"
	var ball:=SphereMesh.new()
	ball.radius=.118;ball.height=.236;ball.radial_segments=12;ball.rings=6
	snowball.mesh=ball;snowball.material_override=snow
	add_child(snowball)
	set_meta("playing_children",kids.size())
	set_process(true)

func _process(dt:float)->void:
	_polled-=dt
	if _polled<=0.:
		_polled=.4
		var close:=not is_instance_valid(_game)
		if is_instance_valid(_game):
			for slot in _game.players:
				if is_instance_valid(slot.pet) and not slot.remote and not slot.leaving and slot.pet.global_position.distance_squared_to(_ground(YARD))<42.*42.:
					close=true
					break
		_running=close
		for i in kids.size():
			kids[i].visible=close
			if is_instance_valid(clips[i]):clips[i].active=close
		snowball.visible=close
	if _running:_play(dt)

func _play(dt:float)->void:
	var prev:=phase
	phase+=dt
	if phase>=TURN:
		phase=fposmod(phase,TURN)
		prev=0.
		thrower=1-thrower
		_caught=false
		for clip:AnimationPlayer in clips:
			if is_instance_valid(clip):clip.play("idle",.16)
	for i in kids.size():
		var home:Vector2=YARD_CHILDREN[i]
		var delta:=Vector2(.18*sin(phase*2.1+i),.37*sin(phase*1.8+i*2.6))
		var foot:=_ground(home+delta)
		kids[i].position=foot+Vector3.UP*(.029+.075*maxf(0.,sin(phase*3.2+i*.84)))
		var target:Vector2=YARD_CHILDREN[1-i]-home
		kids[i].rotation.y=atan2(target.x,target.y)+.14*sin(phase*1.5+i)
		kids[i].rotation.z=.075*sin(phase*2.4+i)
	var from:=kids[thrower].position
	var to:=kids[1-thrower].position
	var toward:=(to-from).slide(Vector3.UP).normalized()
	var a:=from+Vector3.UP*.38+toward*.26
	var b:=to+Vector3.UP*.34-toward*.23
	var t:=clampf((phase-TOSS_START)/(TOSS_END-TOSS_START),0.,1.)
	if prev<TOSS_START and phase>=TOSS_START and is_instance_valid(clips[thrower]) and clips[thrower].has_animation("flap"):
		clips[thrower].play("flap",.10,1.7)
	if phase>=TOSS_END and not _caught:
		_caught=true
		catches+=1
		var fx:=get_tree().get_first_node_in_group("snowfx")
		if is_instance_valid(fx):fx.puff(to+Vector3.UP*.28,.22)
	snowball.position=a.lerp(b,t)+Vector3.UP*(sin(PI*t)*.87)
