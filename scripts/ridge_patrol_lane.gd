extends Node3D
## Compact, unnamed high-ridge Honey Patrol crew; not a new station. The real
## snow yard now has a supported cart circuit and milk stop on a separate
## court connected to Crooked Main Street. The named hub patrol is unchanged.
const WAGON_WHEELS := preload("res://scripts/visual/honey_wagon_wheels.gd")
const ART := preload("res://scripts/dock_harbor_art.gd")
const CX := -150.5
const CZ := -525.0
const STRAIGHT_HALF := 2.0
const TURN := 1.8
const SHOULDER := 1.0
const GRADE := .32
const PACE := 1.12
const LENGTH := 2.24
const LEAD := 1.85
const DWELL := 8.0
# Park/refuel on the north straight, opposite the snowman crossing.
const PARK := PI*TURN+STRAIGHT_HALF
const COUNT := 96
var high: Node3D
var yard: Node3D
var street: Node3D
var deck_y := 0.
var _art := ART.new()
var _deck: StaticBody3D
var _guards: StaticBody3D
var wagon_root: Node3D
var _wheel_motion: Node3D
var draft: Node3D
var driver: Node3D
var _yak_anim: AnimationPlayer
var _driver_anim: AnimationPlayer
var _clip: StringName
var _rope: Array[MeshInstance3D]=[]
var milk: Node3D
var cone: Node3D
var _park_pail := Vector3.ZERO
var _sign_label: Label3D
var s:=0.
var wait:=DWELL
var running:=false
var loops:=0
var crushes:=0
var refills:=0
var active:=false
var approach: PackedVector3Array
var _last_scan:=0.
var _notified:=false
var _crushed_lap:=false
var _net_valid:=false
var _net_s:=0.0

static func install(post: Node3D, mountain: Node3D) -> Node3D:
	var lane := new()
	lane.name="RidgeSnowPatrolLoop"
	lane.add_to_group(&"lan_police_state")
	lane.transform=post.transform.affine_inverse()
	lane.high=mountain
	lane.yard=post.get_node("RidgeSnowYard")
	lane.street=post.get_node("CrookedMainStreet")
	post.add_child(lane)
	lane._build()
	lane.yard.patrol_lane=lane
	return lane

func total() -> float:
	return TAU*TURN + 4.*STRAIGHT_HALF

# Capsule perimeter, equal arc length rather than an ellipse's sharp tips.
func flat_at(distance: float, r:=TURN) -> Vector3:
	var arc:=PI*r;var straight:=2.*STRAIGHT_HALF
	# The outer contour has a different circumference; use normalized call for it.
	var f:=fposmod(distance,TAU*r+2.*straight)
	if f<arc:
		var t:=f/r-PI*.5
		return Vector3(CX+STRAIGHT_HALF+cos(t)*r,0,CZ+sin(t)*r)
	if f<arc+straight:
		return Vector3(CX+STRAIGHT_HALF-(f-arc),0,CZ+r)
	if f<arc*2.+straight:
		var t:=(f-arc-straight)/r+PI*.5
		return Vector3(CX-STRAIGHT_HALF+cos(t)*r,0,CZ+sin(t)*r)
	return Vector3(CX-STRAIGHT_HALF+f-arc*2.-straight,0,CZ-r)

func _in_court(p: Vector3, r:=TURN+SHOULDER) -> bool:
	var spine:=clampf(p.x,CX-STRAIGHT_HALF,CX+STRAIGHT_HALF)
	return Vector2(p.x-spine,p.z-CZ).length()<=r

func floor_at(p: Vector3) -> float:
	if not _in_court(p):return -INF
	return deck_y+GRADE*(CX-p.x)

func _on_court(p: Vector3) -> Vector3:
	p.y=deck_y+GRADE*(CX-p.x)
	return p

func at(distance: float) -> Vector3:
	return _on_court(flat_at(distance+PARK))

func _build() -> void:
	# Measure the actual heightfield across every corner. A single shallow
	# plane keeps both wagon wheels grounded through the turns; the deck is
	# carried by the original hillside, not suspended or dug into the main trail.
	deck_y=-INF
	for i in 42:
		for j in 30:
			var p:=Vector3(CX-5.0+i*.245,0,CZ-3.4+j*.235)
			if _in_court(p):deck_y=maxf(deck_y,high.land_face_y(p.x,p.z)-GRADE*(CX-p.x)+.08)
	_art.set_process(false)
	add_child(_art)
	_deck=StaticBody3D.new();_deck.name="WalkablePatrolCourt";add_child(_deck)
	_guards=StaticBody3D.new();_guards.name="PatrolCourtRim";add_child(_guards)
	_floor()
	_access()
	_details()
	_art.flush("SeatedPatrolCourtTimber")
	# Actor resources are deferred until somebody visits the area.

func _floor() -> void:
	var outer:=TURN+SHOULDER
	var n:=TAU*outer+4.*STRAIGHT_HALF
	var faces:=PackedVector3Array()
	var rim:=PackedVector3Array()
	var center:=_on_court(Vector3(CX,0,CZ))
	for i in COUNT:rim.append(_on_court(flat_at(float(i)*n/COUNT,outer)))
	for i in COUNT:
		var a:=rim[i];var b:=rim[(i+1)%COUNT]
		faces.append_array(PackedVector3Array([center,a,b]))
		_art.strut(a-Vector3.UP*.15,b-Vector3.UP*.15,Vector2(.17,.25),Mats.dark_wood())
		if i%7==0:
			var y:float=high.land_face_y(a.x,a.z)-.22
			if a.y-y>.23:
				_art.box(Vector3(a.x,(a.y+y)*.5-.06,a.z),Vector3(.31,a.y-y,.32),Mats.stone())
		# Guard exposed drops, except the wide street entrance. This is real
		# collision and sits outside the swept wagon body, never across the lane.
		if not _is_access_gap(a) and not _is_access_gap(b):
			var drop:float=a.y-high.land_face_y(a.x,a.z)
			if drop>.58:
				_art.strut(a+Vector3.UP*.76,b+Vector3.UP*.76,Vector2(.11,.12),Mats.dark_wood())
				if i%4==0:_art.box(a+Vector3.UP*.42,Vector3(.14,.83,.14),Mats.dark_wood())
				var col:=CollisionShape3D.new();var box:=BoxShape3D.new()
				box.size=Vector3(.095,.77,a.distance_to(b)+.025);col.shape=box
				col.transform=Transform3D(Basis.looking_at(b-a),(a+b)*.5+Vector3.UP*.38)
				_guards.add_child(col)
			elif i%3==0:_art.box(a+Vector3.UP*.055,Vector3(.13,.12,.13),Mats.wood())
	_floor_mesh(faces,"PackedSnowCourt")

func _is_access_gap(p:Vector3)->bool:
	return (p.x>-148.45 and p.z<-526.) or p.x>-146.35

func _floor_mesh(faces:PackedVector3Array,label:String)->void:
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,faces.size(),3):
		var a:=faces[i];var b:=faces[i+1];var c:=faces[i+2]
		if (b-a).cross(c-a).y<0.:
			var temp=b;b=c;c=temp
		for p in [a,b,c]:
			surface.set_uv(Vector2(p.x,p.z)*.53)
			surface.add_vertex(p)
	surface.generate_normals();surface.generate_tangents()
	var mi:=MeshInstance3D.new();mi.name=label;mi.mesh=surface.commit()
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/shared/world_detail/snow_01_color.webp")
	mat.normal_enabled=true;mat.normal_texture=load("res://assets/shared/world_detail/snow_01_normal.webp");mat.normal_scale=.48
	mat.albedo_color=Color("ecf4fb");mat.roughness=.88;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mi.material_override=mat;_deck.add_child(mi)
	var col:=CollisionShape3D.new();var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces);shape.backface_collision=true;col.shape=shape;_deck.add_child(col)

func _access() -> void:
	# The north edge of this original segment is unguarded. Match its exact
	# longitudinal slope at an overlapping tongue; only descend after the
	# street edge, so neither direction meets a vertical mesh lip.
	var a:Vector3=street.road[1].lerp(street.road[2],.55)
	var along:Vector3=street.road[2]-street.road[1]
	var flat:=Vector3(along.x,0,along.z).normalized()
	var north:=flat.cross(Vector3.UP)*-1.
	var ramp_start:=a+north*.60+Vector3.UP*.18
	var join:=a+north*1.34+Vector3.UP*.25
	var b:=_on_court(a+north*2.56)
	var c:=_on_court(a+north*3.78)
	var across:=flat*.79
	across.y=along.y/Vector2(along.x,along.z).length()*.79
	var tip_across:=Vector3(across.x,-GRADE*across.x,across.z)
	var faces:=PackedVector3Array([a-across,a+across,ramp_start-across,ramp_start-across,a+across,ramp_start+across,
		ramp_start-across,ramp_start+across,join-across,join-across,ramp_start+across,join+across,
		join-across,join+across,b-tip_across,b-tip_across,join+across,b+tip_across,
		b-tip_across,b+tip_across,c-tip_across,c-tip_across,b+tip_across,c+tip_across])
	_floor_mesh(faces,"PatrolCourtAccess")
	for side in [-1.,1.]:
		var edge:=across*float(side)
		_art.strut(a+edge-Vector3.UP*.16,join+edge-Vector3.UP*.16,Vector2(.14,.27),Mats.dark_wood())
		_art.strut(join+edge-Vector3.UP*.16,b+tip_across*float(side)-Vector3.UP*.16,Vector2(.14,.27),Mats.dark_wood())
		var p:=join.lerp(b,.55)+edge
		var y:float=high.land_face_y(p.x,p.z)-.20
		if p.y-y>.23:_art.box(Vector3(p.x,(p.y+y)*.5-.04,p.z),Vector3(.36,p.y-y,.36),Mats.stone())
	approach=PackedVector3Array([a,ramp_start,join,b,c,_on_court(Vector3(-148.7,0,-525.6))])

func _details() -> void:
	var p:=_on_court(Vector3(-151.6,0,-524.65))
	# The inner lane stop is warm and signed. Small fittings stay away
	# from both the cart lane and the access threshold.
	_art.box(p+Vector3.UP*.39,Vector3(.20,.78,.20),Mats.dark_wood())
	_art.box(p+Vector3.UP*.86,Vector3(.8,.20,.29),Mats.wood())
	var l:=Label3D.new();l.text="RIDGE PATROL\nHONEY MILK";l.font_size=36;l.pixel_size=.0037;l.outline_size=5
	l.modulate=Color("ffe6aa");l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.position=p+Vector3.UP*1.22
	add_child(l)
	var lamp:=OmniLight3D.new();lamp.position=p+Vector3.UP*.89;lamp.light_color=Color("ffbf76");lamp.light_energy=.52;lamp.omni_range=4.
	add_child(lamp)
	_sign_label=Label3D.new();_sign_label.text="PATROL COURT • Snow yard";_sign_label.font_size=34;_sign_label.pixel_size=.0048
	_sign_label.outline_size=6;_sign_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	_sign_label.position=approach[2]+Vector3.UP*1.65;_sign_label.modulate=Color("ffe8bd");add_child(_sign_label)

func _actor(model:String,size:float)->Node3D:
	var scene:=load("res://assets/models/folk/%s.glb"%model) as PackedScene
	if scene==null:return null
	var actor:=scene.instantiate() as Node3D;actor.scale=Vector3.ONE*size
	for m:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(actor)
	return actor

func _animation(actor:Node3D)->AnimationPlayer:
	var a:=actor.find_children("*","AnimationPlayer",true,false)
	return a[0] as AnimationPlayer if not a.is_empty() else null

func _wake() -> void:
	if is_instance_valid(wagon_root):return
	wagon_root=Node3D.new();wagon_root.name="RidgePatrolWagon";add_child(wagon_root)
	var kit := Kit.place(wagon_root,"honey_wagon",Vector3.ZERO,0.,LENGTH)
	_wheel_motion = WAGON_WHEELS.configure(kit)
	draft=_actor("yak",.86);driver=_actor("badger",.72)
	if draft:draft.name="RidgePatrolMule";_yak_anim=_animation(draft)
	if driver:
		driver.name="RidgePatrolConstable";driver.reparent(wagon_root,false)
		driver.position=Vector3(-LENGTH*.18 if is_instance_valid(_wheel_motion) else -.83,LENGTH*.24,0);driver.rotation.y=-PI*.5
		_driver_anim=_animation(driver)
		if _driver_anim:
			var pose:=&"sit" if _driver_anim.has_animation(&"sit") else &"crouch"
			if _driver_anim.has_animation(pose):
				_driver_anim.play(pose);_driver_anim.seek(_driver_anim.get_animation(pose).length*.52,true);_driver_anim.pause()
		cone=_cone();driver.add_child(cone);cone.position=Vector3(.16,.43,.30)
	milk=Node3D.new();milk.name="HoneyMilkRefill";add_child(milk)
	var jar:=CylinderMesh.new();jar.height=.26;jar.top_radius=.145;jar.bottom_radius=.12;jar.material=Mats.wood()
	var cup:=MeshInstance3D.new();cup.mesh=jar;cup.position.y=.13;milk.add_child(cup)
	var fill:=CylinderMesh.new();fill.height=.026;fill.top_radius=.137;fill.bottom_radius=.137;fill.material=Mats.paper(.96)
	var top:=MeshInstance3D.new();top.mesh=fill;top.position.y=.258;milk.add_child(top)
	for i in 2:
		var line:=MeshInstance3D.new();var m:=CylinderMesh.new();m.top_radius=.028;m.bottom_radius=.028;m.height=1.;m.material=Mats.dark_wood();line.mesh=m
		add_child(line);_rope.append(line)
	s=0.;wait=DWELL;running=false;_crushed_lap=false;_notified=false;active=true
	_place()

func _cone()->Node3D:
	var holder:=Node3D.new();holder.name="SnowIceCreamCone"
	var c:=CylinderMesh.new();c.height=.15;c.top_radius=.056;c.bottom_radius=.012;c.material=Mats.wood()
	var base:=MeshInstance3D.new();base.mesh=c;holder.add_child(base)
	var scoop:=SphereMesh.new();scoop.radius=.06;scoop.height=.12;scoop.material=Mats.paper(.99)
	var top:=MeshInstance3D.new();top.mesh=scoop;top.position.y=.10;holder.add_child(top)
	return holder

func _sleep() -> void:
	active=false;running=false
	for actor in [wagon_root,draft,milk]+_rope:
		if is_instance_valid(actor):remove_child(actor);actor.queue_free()
	wagon_root=null;_wheel_motion=null;draft=null;driver=null;cone=null;milk=null;_rope.clear();_yak_anim=null;_driver_anim=null
	yard.cart_active=false

func _physics_process(dt:float)->void:
	var main=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main!=null and main.guest:
		if _net_valid and active:
			var d:=wrapf(_net_s-s,-total()*.5,total()*.5)
			s=fposmod(s+d*minf(1.,dt*12.),total())
			if not running:wait=maxf(0.,wait-dt)
			_place()
		return
	_last_scan-=dt
	if _last_scan<=0.:
		_last_scan=.28
		var close:bool=main!=null and main.is_playing() and yard._near(main,32. if active else 27.)
		if close and not active:_wake()
		elif not close and active:_sleep()
	if not active:return
	step(dt)

func step(dt:float)->void:
	if not active:return
	yard.cart_active=running
	if running:
		s+=dt*PACE
		if not _crushed_lap and is_instance_valid(yard.snowman):
			var p:Vector3=at(s)
			if Vector2(p.x-yard.snowman.global_position.x,p.z-yard.snowman.global_position.z).length()<.79:
				if yard.crush_from_patrol():crushes+=1;_crushed_lap=true
		if s>=total():
			s=0.;running=false;wait=DWELL;loops+=1;_crushed_lap=false;_notified=false
	else:
		wait-=dt
		if not _notified:
			refills+=1;_notified=true
		if wait<=0.:running=true
	_place()

func rebuild_safe(at_:Vector3)->bool:
	# Kids never stand in front of the wagon or draft animal during an
	# approaching pass. Their refuge is inside the loop; clear both ends.
	if not active:return true
	for actor in [wagon_root,draft]:
		if is_instance_valid(actor) and Vector2(actor.global_position.x-at_.x,actor.global_position.z-at_.z).length()<3.35:
			return false
	return true


func _place()->void:
	if not is_instance_valid(wagon_root):return
	var p:=at(s)
	var forward:Vector3=(at(s+.08)-at(s-.08)).normalized()
	var up:=Vector3(GRADE,1,0).normalized()
	var across:=(-forward).cross(up).normalized()
	wagon_root.global_transform=Transform3D(Basis(-forward,up,across),p)
	if is_instance_valid(_wheel_motion):_wheel_motion.update_roll()
	if is_instance_valid(draft):
		var t:=s+LEAD;var pos:=at(t);var d:Vector3=(at(t+.10)-at(t-.10)).normalized()
		var side:=up.cross(d).normalized()
		draft.global_transform=Transform3D(Basis(side,up,d).scaled(Vector3.ONE*.86),pos)
		if _yak_anim:
			var want: StringName=&"walk" if running and _yak_anim.has_animation(&"walk") else &"idle"
			if _yak_anim.has_animation(want) and (_clip!=want or not _yak_anim.is_playing()):
				_clip=want;_yak_anim.play(want,.15)
		for i in _rope.size():
			var off:float=(i-.5)*.66
			var a:=wagon_root.to_global(Vector3(-LENGTH*.44,.31,off))
			var b:=draft.to_global(Vector3(off*.45,.32,-.35))
			var m:=_rope[i];m.global_position=(a+b)*.5
			var direction:Vector3=(b-a).normalized()
			var cross:Vector3=direction.cross(Vector3.UP).normalized()
			m.global_basis=Basis(cross,direction*a.distance_to(b),cross.cross(direction).normalized())
		if is_instance_valid(milk):
			milk.global_position=draft.to_global(Vector3(0,.54,.55)) if not running else _on_court(Vector3(-151.6,0,-524.15))
			milk.rotation.z=.18*sin(wait*3.) if not running else 0.
	if is_instance_valid(cone):
		cone.position.y=.43+(.11*sin(wait*2.) if not running else 0.)

func police_network_key()->String:
	return "ridge_patrol"

func police_network_anchor()->Vector3:
	var p:=flat_at(0.)
	p.y=floor_at(p)
	return p

func police_network_state()->Array:
	return [active,fposmod(s,total()),running,clampf(wait,0.,DWELL)]

func apply_police_network_state(row:Array)->void:
	var main=get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if main==null or not main.guest or row.size()!=4 or not row[0] is bool or not row[2] is bool:return
	for i in [1,3]:
		if not (row[i] is float or row[i] is int) or not is_finite(float(row[i])):return
	if not row[0]:clear_police_network_state();return
	if not active:_wake()
	if not active:return
	var target:=fposmod(float(row[1]),total())
	if not _net_valid or not row[2] or absf(wrapf(target-s,-total()*.5,total()*.5))>4.:
		s=target
		if is_instance_valid(_wheel_motion):_wheel_motion.reset_motion()
	_net_s=target;running=row[2];wait=clampf(float(row[3]),0.,DWELL);_net_valid=true
	yard.cart_active=running
	_place()

func clear_police_network_state()->void:
	_net_valid=false
	if active:_sleep()
