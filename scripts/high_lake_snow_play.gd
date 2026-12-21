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
	var man:=Snowman.new().build(_ground(pt)-Vector3.UP*.045)
	man.name="LakeshoreSnowman%02d"%i
	man.work(1.0)
	man.remove_child(man.body)
	man.body.free()
	man.body=null
	man.scale=Vector3(size*(.92+.07*sin(i)),size,size)
	var d:=Vector2(95.,-777.)-pt
	man.rotation.y=atan2(d.x,d.y)+.48*sin(i*7.13)
	for m:MeshInstance3D in man.balls:
		m.material_override=snow
		var ball:=m.mesh as SphereMesh
		ball.radial_segments=14
		ball.rings=7
	if i%3!=1:
		var scarf:=MeshInstance3D.new();var ring:=TorusMesh.new()
		ring.inner_radius=.133;ring.outer_radius=.215;ring.rings=12;ring.ring_segments=6
		scarf.mesh=ring;scarf.material_override=scarves[i%3];scarf.position.y=1.213
		man.add_child(scarf)
	if i%4==0:
		Architecture._box(man,Vector3(.39,.067,.36),Vector3(0.,1.54,.02),twig)
		Architecture._box(man,Vector3(.27,.17,.24),Vector3(.01,1.63,-.01),scarves[(i+1)%3])
	for side:float in [-1.,1.]:
		var arm:=Architecture._box(man,Vector3(.39,.037,.040),Vector3(side*.345,.885+.04*sin(float(i)),.04),twig)
		arm.rotation.z=side*(.28+.24*cos(i*1.53))
	add_child(man)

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
		var cap:=Architecture._box(child,Vector3(.26,.074,.25),Vector3(0.,.79,.036),scarves[i])
		cap.rotation.z=.10 if i==0 else -.11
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
