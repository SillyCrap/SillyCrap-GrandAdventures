extends Node3D
## The Cat Burglar landmark is a foot spur, never a ferry stop.
## At the quiet east bend between Summit Camp and Lantern Pass. Part II is not installed.
const SKY_INTEREST=preload("res://scripts/world/sky_point_interest.gd")
const SKY_REVEAL=preload("res://scripts/world/sky_cloud_reveal.gd")
const FLIGHT_POSE=preload("res://scripts/props/dolphin_flight_pose.gd")
const ANCHOR := Vector3(176.,43.70,-336.)
const RAMP := Vector2(172.5,-336.)
const WIDTH := 2.65
const SHIP := preload("res://scripts/pirate_reserved_ship.gd")
const CAPTAIN := "res://assets/models/folk/cat_frantic.glb"
const SPEECH := preload("res://scripts/speech.gd")
const REPLY := "Another time Meowtee"
const QUAY_JADE := Color("#324f48")
const CAPTAIN_FEET := Vector3(10.42,.02,11.55)
const MOORED_HULL := Vector3(10.5,.76,21.2)
const FINISHES := preload("res://scripts/pirate_dock_finishes.gd")
# Sightline opens after this shallow dogleg; the route never cuts the main track.
const SWITCHBACK := [Vector3(147.7,43.24,-336.),Vector3(152.,45.59,-337.),
	Vector3(156.,47.21,-337.),Vector3(160.,47.19,-334.5),Vector3(164.,45.02,-335.1),
	Vector3(168.8,42.64,-336.),Vector3(172.5,42.85,-336.)]
const DECK := Rect2(0.,-4.8,14.,9.6)
const CARGO_SHED := preload("res://scripts/visual/cargo_shed_interior.gd")
const FILL := "res://assets/models/kit/cliff_house.glb"
const CAT := "res://assets/models/folk/cat_honey.glb"
const DOLPHIN := "res://assets/models/sky/dolphin_seraphic.glb"
const WOOD := [Color("#705039"),Color("#836048"),Color("#916d4f"),Color("#604431")]
const FRAME := Color("#493526")
const IRON := Color("#303334")
const ROPE := Color("#a28b62")
var terrain: Node
var _parts: Dictionary[Color,Array] = {}
var _nav := PackedVector3Array()
var _fly: Node3D
var _freight_anim: AnimationPlayer
var _launch_time := 0.0
var _check_time := 0.0
var _watching := false
const WATCH_RADIUS := 58.
const MOBILE_WATCH_RADIUS := 32.
const AT_CRATE := Vector3(8.55,.02,2.64)
const AT_SIGNAL := Vector3(11.6,.02,2.03)
var _captain: Node3D
var _captain_speech: Node3D
var _captain_idle: AnimationPlayer
var _captain_inside := false
var _moored_ship: Node3D
var _mooring_pulse := 0.0
var _crew: Node3D
var _crew_anim: AnimationPlayer
var _crew_rig: Skeleton3D
var _signal: MeshInstance3D
var _crew_action := &""

static func install(level: Node3D, high: Node) -> Node3D:
	if level.has_node("PirateCatDocks"): return level.get_node("PirateCatDocks") as Node3D
	var r := load("res://scripts/pirate_cat_docks.gd").new() as Node3D
	r.name = "PirateCatDocks"
	r.position = ANCHOR
	level.add_child(r)
	r.terrain = high
	r._make()
	return r

func _make() -> void:
	var start: float = SWITCHBACK[-1].y - ANCHOR.y
	_nav = PackedVector3Array([Vector3(RAMP.x-ANCHOR.x,start,0),Vector3(0,0,0),Vector3(7.7,0,0),Vector3(12.5,0,0)])
	_foot_spur()
	_deck(_nav[_nav.size()-4],Vector3.ZERO,WIDTH, "ApproachDeck")
	_deck(Vector3(0,0,0),Vector3(14,0,0),DECK.size.y,"MainFreightDeck")
	_guard(Vector3(.06,0,-4.65),Vector3(13.85,0,-4.65))
	_guard(Vector3(13.85,0,-4.65),Vector3(13.85,0,4.65))
	_guard(Vector3(13.85,0,4.65),Vector3(7.62,0,4.65))
	_guard(Vector3(4.38,0,4.65),Vector3(.06,0,4.65))
	for side in [-1.,1.]:
		_guard(Vector3(.06,0,side*4.65),Vector3(.06,0,side*1.36))
		_guard(_nav[_nav.size()-4]+Vector3(.4,0,side*1.28),Vector3(0,0,side*1.28))
	_piers()
	_ship_quay()
	_warehouse()
	_hoist()
	_flag(Vector3(10.8,0,-3.6),4.6)
	_flag(Vector3(3.1,0,4.1),3.45)
	_sign("CAT BURGLAR DOCKS",Vector3(2.4,1.55,-2.79),-PI*.5,.0095)
	_beam(Vector3(2.49,.0,-2.79),Vector3(2.49,1.62,-2.79),.16,FRAME)
	_sign("FREIGHT ONLY  ·  NO PASSENGERS",Vector3(12.95,1.27,2.6),-PI*.5,.006)
	_fly = Node3D.new()
	_fly.name = "OutboundFreightDolphin"
	_fly.scale = Vector3.ONE*2.7
	_fly.add_to_group("dolphin"); _fly.set_meta("wingspan", 12.0)
	preload("res://scripts/buildings/downdraft.gd").on(self, Transform3D(Basis.IDENTITY, Vector3(7.0, 0.0, -4.6)), Vector2(13.6, 9.2), 0.7)
	add_child(_fly)
	_move_dolphin(0.)
	_flush()

func _ship_quay() -> void:
	# Only the quay is walkable. The two rope lines are moorings, never a gangway.
	_deck(Vector3(6,0,4.52),Vector3(6,0,8.48),3.24,"ShipQuayGangway")
	_deck(Vector3(3.22,0,10.85),Vector3(13.05,0,10.85),4.84,"ReservedBerthApron")
	for x in [4.38,7.62]:
		_guard(Vector3(x,0,4.65),Vector3(x,0,8.43))
	_guard(Vector3(3.24,0,8.45),Vector3(4.38,0,8.45))
	_guard(Vector3(7.62,0,8.45),Vector3(13.02,0,8.45))
	_guard(Vector3(3.24,0,8.45),Vector3(3.24,0,13.20))
	_guard(Vector3(13.02,0,8.45),Vector3(13.02,0,13.20))
	_guard(Vector3(3.24,0,13.20),Vector3(13.02,0,13.20))
	for x: float in [3.75,6.55,9.35,12.64]:
		var post_depths: Array[float] = []
		for z: float in [8.75,12.74]:
			var p := Vector3(x,-.14,z)
			var y := minf(-.73,terrain.land_face_y(ANCHOR.x+x,ANCHOR.z+z)-ANCHOR.y-.46)
			_beam(p,Vector3(x,y,z),.48,FRAME)
			post_depths.append(y)
			var inboard := z-3.8
			var y2 := minf(-.66,terrain.land_face_y(ANCHOR.x+x,ANCHOR.z+inboard)-ANCHOR.y-.39)
			_beam(p,Vector3(x,y2,inboard),.20,FRAME)
		var shared_foot := maxf(post_depths[0],post_depths[1])
		var bracing := clampi(ceili(-shared_foot/4.2),1,7)
		for bay in bracing:
			var top := lerpf(-.65,shared_foot+.4,bay/float(bracing))
			var bottom := lerpf(-.65,shared_foot+.4,(bay+1.)/bracing)
			_beam(Vector3(x,top,8.75),Vector3(x,top,12.74),.23,FRAME)
			_beam(Vector3(x,top,8.75),Vector3(x,bottom,12.74),.19,WOOD[1])
			_beam(Vector3(x,top,12.74),Vector3(x,bottom,8.75),.19,WOOD[1])
		_beam(Vector3(x,-.32,8.52),Vector3(x,-.32,13.05),.28,FRAME)
	# Warm markers and a tiny wind shelter with a swept tiled roof.
	for x in [3.65,12.65]:
		Kit.place(self,"lantern_post",Vector3(x,0.,12.65),0.,1.6)
	for x: float in [3.72,5.45]:
		for z: float in [8.76,10.22]:
			_beam(Vector3(x,0.,z),Vector3(x,2.10,z),.14,FRAME)
	for row in 13:
		var x := 3.48+row*.183
		for side: float in [-1.,1.]:
			for j in 6:
				var u := j/6.
				var v := (j+1)/6.
				var edge := .12*pow(absf((x-4.57)/1.14),4.)
				var a := Vector3(x,2.51-.36*sin(u*1.9)+edge*u,9.49+side*u*1.04)
				var b := Vector3(x,2.51-.36*sin(v*1.9)+edge*v,9.49+side*v*1.04)
				var roof_basis := Basis(Vector3.RIGHT,-atan2(b.y-a.y,b.z-a.z))
				_piece((a+b)*.5,Vector3(.184,.056,a.distance_to(b)+.017),QUAY_JADE,roof_basis)
				if j==0 or (j==1 and row%4==1):
					_piece((a+b)*.5+Vector3.UP*.037,Vector3(.186,.036,a.distance_to(b)+.012),Color("#dae3ee"),roof_basis)
	_beam(Vector3(3.42,2.56,9.49),Vector3(5.78,2.56,9.49),.12,WOOD[0])
	_sign("RESERVED BERTH",Vector3(6.06,1.49,13.09),PI,.0075)
	for x in [5.09,7.03]:
		_beam(Vector3(x,0.,13.08),Vector3(x,1.67,13.08),.11,FRAME)
	for x: float in [4.1,12.5]:
		var cleat := Vector3(x,.37,12.94)
		_beam(cleat-Vector3.UP*.32,cleat+Vector3.UP*.11,.21,FRAME)
		var end := MOORED_HULL+Vector3(x-10.5,1.5,-2.24)
		var middle := cleat.lerp(end,.53)-Vector3.UP*.57
		_beam(cleat,middle,.056,ROPE)
		_beam(middle,end,.056,ROPE)
	_moored_ship=SHIP.new().build(MOORED_HULL)
	add_child(_moored_ship)
	_captain=Node3D.new()
	_captain.name="ReservedBerthCaptain"
	_captain.position=CAPTAIN_FEET
	_captain.rotation.y=PI
	_captain.scale=Vector3.ONE*.90
	add_child(_captain)
	_captain.hide()
	_captain_speech=SPEECH.new().setup(1.05,Folk.voice("cat"),1.15)
	_captain_speech.species_bank="cat"
	_captain_speech.name="CaptainDialogue"
	_captain_speech.position+=CAPTAIN_FEET
	add_child(_captain_speech)

func _check_reserved_captain(game: Node) -> void:
	var nearby := false
	if game and game.get("players") is Array:
		for seat in game.players:
			if seat.remote or seat.leaving or not is_instance_valid(seat.pet):continue
			var p: Vector3 = to_local(seat.pet.global_position)
			if p.z < 8.45 or p.z > 13.28 or absf(p.y) > 1.75:continue
			if p.distance_squared_to(CAPTAIN_FEET)<8.0:
				nearby=true
				break
	if nearby and not _captain_inside:
		# Ambient presentation uses private nearby camera layers and depth.
		_captain_speech.say(REPLY,true)
	_captain_inside=nearby

func _deck(a: Vector3,b: Vector3,width: float,label: String) -> void:
	var length := a.distance_to(b)
	var x := (b-a).normalized()
	var z := Vector3(-x.z,0,x.x).normalized()
	var basis := Basis(x,z.cross(x),z).orthonormalized()
	var middle := (a+b)*.5
	var strips := ceili(length/.31)
	for i in strips:
		_piece(middle + basis*Vector3(length*((i+.5)/strips-.5),-.082,0),Vector3(length/strips-.014,.164,width),WOOD[i%WOOD.size()],basis)
	_collider(middle + basis*Vector3(0,-.095,0),Vector3(length+.035,.19,width),basis,label)

func _foot_spur() -> void:
	var track := PackedVector3Array()
	for p: Vector3 in SWITCHBACK: track.append(p-ANCHOR)
	_nav = track + _nav.slice(1)
	var rims: Array[PackedVector3Array] = []
	for i in track.size():
		var prior := track[i]-track[maxi(i-1,0)]
		var after := track[mini(i+1,track.size()-1)]-track[i]
		var p := Vector3(-prior.z,0,prior.x).normalized()
		var q := Vector3(-after.z,0,after.x).normalized()
		if i==0: p=q
		if i==track.size()-1: q=p
		var line := (p+q).normalized()
		var n := line*(1.09/maxf(.78,line.dot(p)))
		rims.append(PackedVector3Array([track[i]-n,track[i]+n]))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in track.size()-1:
		var r := rims[i]
		var q := rims[i+1]
		for vertex in [r[0],q[1],r[1],r[0],q[0],q[1]]: surface.add_vertex(vertex)
		_deck_detail(track[i],track[i+1],2.14)
		for side in 2:
			for ratio: float in [.14,.57,.92]:
				var p := r[side].lerp(q[side],ratio)+Vector3.DOWN*.12
				var w := p+ANCHOR
				var ground: float = terrain.land_face_y(w.x,w.z)-ANCHOR.y
				if p.y-ground>.16: _beam(p,Vector3(p.x,ground-.17,p.z),.15,FRAME)
			if i < 2 or i in [3,4]: _guard(r[side],q[side])
	var body := StaticBody3D.new()
	body.name = "PirateFootSpur"
	var solid := CollisionShape3D.new()
	solid.shape = surface.commit().create_trimesh_shape()
	body.add_child(solid)
	add_child(body)
	_flag(track[0]+Vector3(0.,0.,-1.60),2.35)
	_sign("CAT DOCKS  →",track[0]+Vector3(-.22,1.11,-1.70),-PI*.5,.0065)
	_beam(track[0]+Vector3(-.12,0,-1.70),track[0]+Vector3(-.12,1.21,-1.70),.11,FRAME)


func _deck_detail(a: Vector3,b: Vector3,width: float) -> void:
	var x := (b-a).normalized()
	var z := Vector3(-x.z,0,x.x).normalized()
	var basis := Basis(x,z.cross(x),z)
	var length := a.distance_to(b)
	var strips := ceili(length/.29)
	for i in strips:
		var p := a.lerp(b,(i+.5)/strips)+basis*Vector3(0,-.061,0)
		_piece(p,Vector3(length/strips+.008,.122,width),WOOD[i%4],basis)


func _guard(a: Vector3,b: Vector3) -> void:
	var count := maxi(1,ceili(a.distance_to(b)/2.15))
	for i in count+1:
		var p := a.lerp(b,float(i)/count)
		_piece(p+Vector3.UP*.54,Vector3(.155,1.14,.155),FRAME)
	for h in [.49,.97]:
		_beam(a+Vector3.UP*h,b+Vector3.UP*h,.094,ROPE if h<.8 else FRAME)
	# A single visible solid guard line, with the foot ramp left open.
	var line := Vector3(b.x-a.x,0,b.z-a.z).normalized()
	var basis := Basis(Vector3.UP.cross(line),Vector3.UP,line)
	_collider((a+b)*.5+Vector3.UP*.51,Vector3(.15,1.02,a.distance_to(b)),basis,"FreightGuard")

func _piers() -> void:
	for x in [1.0,5.15,9.25,13.25]:
		for z in [-4.24,4.24]:
			var a := Vector3(x,-.14,z)
			var wx: float = ANCHOR.x+x
			var wz: float = ANCHOR.z+z
			var buried: float = minf(-.76,terrain.land_face_y(wx,wz)-ANCHOR.y-.48)
			_beam(a,Vector3(x,buried,z),.34,FRAME)
			if x>4. and buried < -1.1:
				var back: float = maxf(0.,x-4.)
				var foot: float = minf(-.74,terrain.land_face_y(ANCHOR.x+back,wz)-ANCHOR.y-.34)
				_beam(a,Vector3(back,foot,z),.24,FRAME)
		_beam(Vector3(x,-.30,-4.65),Vector3(x,-.30,4.65),.30,FRAME)
	for z in [-3.96,3.96]:
		_beam(Vector3(-.1,-.22,z),Vector3(14,-.22,z),.27,FRAME)
	# A small lower cargo ledge is scenery: no gangway, no colliders, no NPC shortcut.
	for i in 16:
		_piece(Vector3(10.+(i+.5)*.36,-2.16,4.6),Vector3(.35,.15,2.35),WOOD[i%4])
	for x in [10.2,13.5,15.2]:
		var y: float = terrain.land_face_y(ANCHOR.x+x,ANCHOR.z+5.2)-ANCHOR.y-.4
		_beam(Vector3(x,-2.15,5.2),Vector3(x,minf(y,-2.8),5.2),.22,FRAME)
		if x>10.4: _beam(Vector3(x,-2.17,5.2),Vector3(x-3.,minf(y+1.4,-2.7),3.9),.19,FRAME)
	_beam(Vector3(10.,-2.28,5.1),Vector3(15.78,-2.28,5.1),.23,FRAME)

func _warehouse() -> void:
	var house := (load(FILL) as PackedScene).instantiate() as Node3D
	house.name = "CatCargoShed"
	house.position = Vector3(4.75,.04,-3.16)
	house.scale = Vector3.ONE*4.15
	house.rotation.y = -.08
	add_child(house)
	CARGO_SHED.install(house)
	_collider(Vector3(4.75,.92,-3.25),Vector3(4.28,1.85,2.15),Basis.IDENTITY,"FreightShedWall")
	for v: Vector3 in [Vector3(8.1,.35,-2.96),Vector3(8.89,.33,-3.23),Vector3(8.67,.31,-2.43),Vector3(9.55,.43,3.45),Vector3(11.81,.27,3.39)]:
		_piece(v,Vector3(.62,v.y*2.,.58),WOOD[1],Basis(Vector3.UP,v.x*.09))
		for w in [-.195,.195]: _piece(v + Vector3(w,.02,0),Vector3(.04,v.y*2.+.02,.61),IRON)

func _dockhand() -> void:
	# One anonymous crew member, not another named cat or the story companion.
	_crew = (load(CAT) as PackedScene).instantiate() as Node3D
	_crew.name = "FreightWatchCat"
	_crew.position = AT_CRATE
	_crew.rotation.y = 1.0
	_crew.scale = Vector3.ONE*.86
	add_child(_crew)
	for n in _crew.find_children("*","AnimationPlayer",true,false):
		_crew_anim = n
		_crew_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		break
	for n in _crew.find_children("*","Skeleton3D",true,false):
		_crew_rig = n
		break
	for n in _crew.find_children("*","GeometryInstance3D",true,false):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A little orange freight pennant, not a prompt or a passenger signal.
	var triangle := SurfaceTool.new()
	triangle.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(0.,.23,0.),Vector3(0.,.075,0.),Vector3(.214,.20,0.)]:
		triangle.add_vertex(p)
	triangle.generate_normals()
	var fabric := FINISHES.finish("cloth",Color("#e29a4b"))
	_signal = MeshInstance3D.new()
	_signal.name = "FreightSignalPennant"
	_signal.mesh = triangle.commit()
	_signal.material_override = fabric
	_signal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pole := MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.height = .26
	shaft.top_radius = .012
	shaft.bottom_radius = .012
	shaft.radial_segments = 6
	shaft.rings = 0
	pole.mesh = shaft
	pole.material_override = _mat(ROPE)
	pole.position.y = .11
	_signal.add_child(pole)
	_crew.add_child(_signal)
	_signal.hide()

func _watch_freight(t: float,dt: float) -> void:
	var phase := t
	var clip := &"idle"
	var target := AT_CRATE
	var look := Vector3(9.55,.02,3.45) - AT_CRATE
	var signaling := phase >= 5.65 and phase < 8.10
	if phase < 1.42:
		clip = &"crouch"
	elif phase >= 1.80 and phase < 5.35:
		target = AT_CRATE.lerp(AT_SIGNAL,smoothstep(1.8,5.35,phase))
		look = AT_SIGNAL-AT_CRATE
		clip = &"walk"
	elif phase >= 5.35 and phase < 10.70:
		target = AT_SIGNAL
		look = _fly.position-AT_SIGNAL
		if signaling: clip = &"special"
	elif phase >= 10.70 and phase < 14.25:
		target = AT_SIGNAL.lerp(AT_CRATE,smoothstep(10.70,14.25,phase))
		look = AT_CRATE-AT_SIGNAL
		clip = &"walk"
	_crew.position = target
	_crew.rotation.y = lerp_angle(_crew.rotation.y,atan2(look.x,look.z),1.-exp(-dt*8.))
	if _crew_anim == null: return
	if clip!=_crew_action and _crew_anim.has_animation(clip):
		_crew_action=clip
		_crew_anim.play(clip,.14)
	if signaling and _crew_action==&"special":
		# Sweep twice while the existing dolphin actually departs.
		var wave := .16+.56*(.5-.5*cos((phase-5.65)*TAU/1.12))
		_crew_anim.seek(wave,true)
	else:
		_crew_anim.advance(dt)
		if not _crew_anim.is_playing() and _crew_action in [&"idle",&"walk"]:
			_crew_anim.play(_crew_action)
	_signal.visible=signaling
	if signaling and _crew_rig:
		var wrist := _crew_rig.find_bone("forearm.R")
		if wrist>=0:
			var hand := _crew_rig.get_bone_global_pose(wrist).origin
			_signal.position = hand+Vector3(.018,.008,.046)
			_signal.rotation = Vector3(.12, .26, sin((phase-5.65)*TAU/1.12)*.43)


func _hoist() -> void:
	var a := Vector3(11.25,0,3.42)
	_beam(a,a+Vector3.UP*3.87,.235,FRAME)
	_beam(a+Vector3.UP*3.65,a+Vector3(5.25,3.45,0),.18,WOOD[0])
	_beam(a+Vector3.UP*1.32,a+Vector3(3.32,3.52,0),.14,FRAME)
	var p := a+Vector3(4.91,1.23,0)
	_beam(p,p+Vector3.UP*2.23,.042,ROPE)
	var ball := MeshInstance3D.new()
	var parcel := SphereMesh.new()
	parcel.radius = .58; parcel.height = .95
	parcel.radial_segments = 9; parcel.rings = 4
	ball.mesh = parcel
	ball.material_override = FINISHES.finish("cloth",Color("#65543e"))
	ball.position = p-Vector3.UP*.3
	add_child(ball)
	for i in 7:
		var angle := TAU*i/7.
		var outward := Vector3(cos(angle),0.,sin(angle))*.51
		_beam(p+Vector3.UP*.12,p+outward-Vector3.UP*.25,.036,ROPE)
		_beam(p+outward-Vector3.UP*.25,p-Vector3.UP*.78,.036,ROPE)

func _flag(at: Vector3,h: float) -> void:
	_beam(at,at+Vector3.UP*h,.121,WOOD[1])
	var flag := MeshInstance3D.new()
	var flag_st := SurfaceTool.new()
	flag_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(0,0,0),Vector3(0,-.88,0),Vector3(.07,-.82,1.58),Vector3(0,0,0),Vector3(.07,-.82,1.58),Vector3(.13,-.07,1.81)]:
		flag_st.add_vertex(p)
	flag_st.generate_normals()
	flag.mesh = flag_st.commit()
	flag.material_override = FINISHES.finish("cloth",Color("#25272a"))
	flag.position = at+Vector3.UP*(h-.14)
	add_child(flag)
	# Two bright ears and a pale badge: legible cat silhouette, not a pirate skull.
	var spot := flag.position+Vector3(.08,-.44,.84)
	for sign_: float in [-1.,1.]:
		_piece(spot+Vector3(0,.182,sign_*.135),Vector3(.012,.17,.13),Color("#d9c59b"),Basis(Vector3.RIGHT,sign_*.38))
	_piece(spot,Vector3(.012,.265,.35),Color("#d9c59b"))

func _process(delta: float) -> void:
	# Freight is a scheduled scenery point, never a passenger or a local
	# art-dependent clock. Captain/crew still sleep offscreen.
	_launch_time=fposmod(_launch_time+delta,37.)
	_move_dolphin(_launch_time)
	_check_time -= delta
	if _check_time <= 0.:
		_check_time = .41
		var was_watching:=_watching
		_watching = false
		var game := get_tree().current_scene
		_check_reserved_captain(game)
		if game and game.get("players") is Array:
			var radius := (MOBILE_WATCH_RADIUS if game.call("_mobile_mode") else WATCH_RADIUS)+(12.0 if was_watching else 0.0)
			for seat in game.players:
				if not seat.leaving and is_instance_valid(seat.pet) and seat.pet.global_position.distance_squared_to(global_position) < radius*radius:
					_watching = true
					break
		if _watching:
			if _captain.get_child_count()==0:
				var captain_art:PackedScene=load(CAPTAIN)
				if captain_art:_captain.add_child(captain_art.instantiate());_captain_idle=_local_cycle(_captain,&"idle")
		else:
			_captain_idle=null
			for child:Node in _captain.get_children():child.free()
			if is_instance_valid(_crew):_crew.free();_crew=null;_crew_anim=null;_crew_rig=null;_signal=null;_crew_action=&""
		_captain.visible=_watching
		if _captain_idle: _captain_idle.active=_watching
		var views:Array[Camera3D]=[]
		if is_instance_valid(game) and game.get("players") is Array:views=SKY_INTEREST.cameras(game)
		var pin:=is_instance_valid(game) and game.get("players") is Array and SKY_INTEREST.any_near(game,_fly.global_position,30.)
		var wanted:bool=_launch_time<30. and (pin or SKY_INTEREST.any_view(views,_fly.global_position,10. if _freight_anim else 6.,400.))
		if wanted and _fly.get_child_count()==0:
			var freight_art:PackedScene=load(DOLPHIN)
			if freight_art:
				_fly.add_child(freight_art.instantiate());_freight_anim=_local_cycle(_fly,&"fly")
				if not pin:SKY_REVEAL.put(self,views,_fly.global_position,5.)
				_move_dolphin(_launch_time)
		elif not wanted and _fly.get_child_count()>0:
			_freight_anim=null
			for child:Node in _fly.get_children():child.free()
		if _watching and not is_instance_valid(_crew): _dockhand()
		if is_instance_valid(_crew):
			_crew.visible = _watching
			# Skinning and clip advance both stop once the last local seat leaves.
			if _crew_anim: _crew_anim.active = _watching
	if not _watching: return
	# The captain's idle and local dockhand visuals are local-only.
	if _captain_idle: _captain_idle.advance(delta)
	_mooring_pulse=fposmod(_mooring_pulse+delta*.63,TAU)
	_moored_ship.position.y=MOORED_HULL.y+sin(_mooring_pulse)*.095
	_watch_freight(_launch_time,delta)

## Duplicate just this local clip so another ferry/cat never acquires the
## dock's manual clock or loop settings through a shared imported resource.
func _local_cycle(actor:Node3D,key:StringName)->AnimationPlayer:
	for item:AnimationPlayer in actor.find_children("*","AnimationPlayer",true,false):
		if not item.has_animation(key):continue
		var own:=item.get_animation_library(&"").duplicate() as AnimationLibrary
		var clip:=own.get_animation(key).duplicate() as Animation
		clip.loop_mode=Animation.LOOP_LINEAR
		own.remove_animation(key)
		own.add_animation(key,clip)
		item.remove_animation_library(&"")
		item.add_animation_library(&"",own)
		item.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		item.play(key)
		item.advance(0.)
		return item
	return null

func _move_dolphin(t: float) -> void:
	# Private scenery flight: no Area3D, Game, Ferry, route or passenger slots.
	var progress := clampf((t-6.)/24.,0.,1.)
	_fly.visible = t < 30.
	if _freight_anim:
		# Exact path and takeoff time are unchanged. While waiting, a slower
		# suspended stroke; outbound, the original fly clip beats a little
		# faster including its weighted fin tips and fluke. No hidden advance.
		_freight_anim.active = _fly.visible
		if _freight_anim.active:
			var length:=_freight_anim.get_animation(&"fly").length
			var phase:=fposmod(t*.47+maxf(0.,t-6.)*.25,maxf(.01,length))
			_freight_anim.seek(phase,true)
	_fly.position = Vector3(17.+progress*65.,-.15+sin(t*1.4)*.15+progress*9.,-.8-progress*20.)
	var launched:=smoothstep(0.0,.14,progress)
	var path_y:=9.0/24.0+.21*cos(t*1.4)
	var grade:=clampf(atan2(path_y,Vector2(65.0,-20.0).length()/24.0),-.30,.30)
	var pitch:=(FLIGHT_POSE.TRIM-grade)*launched
	var heading:=lerp_angle(1.77,atan2(65.0,-20.0),launched)
	_fly.rotation=Vector3(pitch,heading,-progress*.05)
	if t>=25. and t<30.:
		var shrunk := lerpf(2.7,.02,clampf((t-25.)/5.,0.,1.))
		_fly.scale = Vector3.ONE*shrunk
	else:
		_fly.scale = Vector3.ONE*2.7

func _beam(a: Vector3,b: Vector3,thickness: float,color: Color) -> void:
	var d := b-a
	if d.length() < .012: return
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	if x.length_squared() < .02: x = y.cross(Vector3.RIGHT).normalized()
	_piece((a+b)*.5,Vector3(thickness,d.length(),thickness),color,Basis(x,y,x.cross(y)))

func _collider(at: Vector3,size: Vector3,basis: Basis,label: String) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.transform = Transform3D(basis,at)
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new(); box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

func _piece(at: Vector3,size: Vector3,color: Color,basis := Basis.IDENTITY) -> void:
	if not _parts.has(color): _parts[color] = []
	_parts[color].append(Transform3D(basis.scaled_local(size),at))

func _mat(color: Color) -> Material:
	var kind:="timber" if color in WOOD or color==FRAME or color==QUAY_JADE else ("rope" if color==ROPE else ("iron" if color==IRON else "mark"))
	return FINISHES.finish(kind,color)

func _flush() -> void:
	for shade in _parts:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh.material = _mat(shade)
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = _parts[shade].size()
		for i in batch.instance_count: batch.set_instance_transform(i,_parts[shade][i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		add_child(instance)
	_parts.clear()

func _sign(caption: String,at: Vector3,yaw: float,pixels: float) -> void:
	var sign_ := Label3D.new()
	sign_.text = caption
	sign_.font_size = 36; sign_.pixel_size = pixels
	sign_.modulate = Color("#e1c79a")
	sign_.outline_size = 7
	sign_.rotation.y = yaw
	sign_.position = at
	add_child(sign_)
	var basis := Basis(Vector3.UP,yaw)
	_piece(at-basis.z*.065,Vector3(caption.length()*.54*36.*pixels+.22,48.*pixels+.08,.10),FRAME,basis)
