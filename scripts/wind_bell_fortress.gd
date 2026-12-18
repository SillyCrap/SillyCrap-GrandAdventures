extends Node3D

const CENTER := Vector3(-72.0, 79.0, -486.0)
# x, z, y altitude. This is a turn off the existing climb, not a replacement.
const TRAIL := [Vector3(-108.0, -430.24, 71.52), Vector3(-98, -436, 72.4),
	Vector3(-93, -449, 74.9), Vector3(-85, -461, 77.7), Vector3(-76, -470, 79.0),
	Vector3(-72, -476, 79.0), Vector3(-72, -483, 79.0)]
const RESIDENTS := [
	["Bellkeeper Baozi", Vector3(-5.7, 0, 4.0), 1.70, Color("#c6a87a"), "We ring the big bell for fog. The little ones are just for gossip."],
	["Auntie Buttercup", Vector3(5.2, 0, 3.5), 1.55, Color("#e4c3a0"), "Wide ramps, warm hay, and no stairs before breakfast."],
	["Moss Hoof", Vector3(-1.2, 0, -4.8), 1.82, Color("#8e7863"), "I sent the first batch of cloud butter down to Lantern Town."]
]

var casts: Array[Npc] = []
var _wheel: Node3D
var _bell: Node3D
var _chimes: Array[Node3D] = []
var _clock := 0.0
var _wind_clock := 0.0
var _sound_clock := 8.0
var _resident_clock := 3.0
var _next_line := 0
var _mild_wind := 0.0
var _ring: AudioStreamWAV
var _stone: Material
var _wood: Material
var _red: Material
var _gold: Material
var _snow: Material
var _cloth: Material
var _hay: Material

static func route_sample(x: float, z: float) -> Vector2:
	var p := Vector2(x,z)
	var best := INF
	var y := 0.0
	for i in TRAIL.size()-1:
		var u: Vector3 = TRAIL[i]; var v: Vector3 = TRAIL[i+1]
		var a := Vector2(u.x,u.y); var b := Vector2(v.x,v.y)
		var t := clampf((p-a).dot(b-a) / (b-a).length_squared(),0.0,1.0)
		var d := p.distance_to(a.lerp(b,t))
		if d < best:
			best = d
			y = lerpf(u.z,v.z,t)
	return Vector2(best,y)

static func grade(x: float, z: float, h: float) -> float:
	if x < -124.0 or x > -43.0 or z < -513.0 or z > -421.0:
		return h
	var dx := (x-CENTER.x)/1.05
	var dz := (z-CENTER.z)/1.08
	var r := Vector2(dx,dz).length()
	h = lerpf(h,CENTER.y,1.0-smoothstep(17.0,24.0,r))
	var tr := route_sample(x,z)
	return lerpf(h,tr.y,1.0-smoothstep(3.7,9.5,tr.x))

static func clear(x: float,z: float) -> bool:
	if x < -119 or x > -50 or z > -424 or z < -507:
		return false
	return Vector2(x-CENTER.x,z-CENTER.z).length()<19 or route_sample(x,z).x<3.7

static func path_ink(x: float,z: float) -> float:
	if x < -117 or x > -53 or z > -425 or z < -503:
		return 0.0
	return maxf(0.70*(1.0-smoothstep(1.95,3.3,route_sample(x,z).x)),
		0.47*(1.0-smoothstep(8.0,13.0,Vector2(x-CENTER.x,z-CENTER.z).length())))

func build(high: Node3D) -> Node3D:
	name = "WindBellFortress"
	position = CENTER
	_stone = Mats.stone()
	_wood = Mats.dark_wood()
	_gold = Mats.gold()
	_red = Mats.lacquer()
	_snow = _finish(Color("#d4e2ec"),0.96)
	_cloth = _finish(Color("#ae9873"),0.94)
	_hay = _finish(Color("#94703d"),0.95)
	# Low masonry keeps the courtyard and wide gate usable by the herd.
	_wall(Vector3(-12,0,-10),Vector3(12,0,-10),3.2)
	_wall(Vector3(-12,0,-10),Vector3(-12,0,8.4),3.0)
	_wall(Vector3(12,0,-10),Vector3(12,0,8.4),3.0)
	_wall(Vector3(-12,0,8.4),Vector3(-3.4,0,8.4),2.9)
	_wall(Vector3(3.4,0,8.4),Vector3(12,0,8.4),2.9)
	for x in [-12.0,12.0]:
		for z in [-9.8,8.1]:
			_box(self,Vector3(x,1.95,z),Vector3(2.85,3.9,2.85),_stone,true)
			_box(self,Vector3(x,3.97,z),Vector3(3.27,0.26,3.27),_snow)
	var gate := Architecture.paifang(12.0,4.4)
	gate.name = "OpenHoofGate"; gate.position = Vector3(0,0.025,8.5); add_child(gate)
	_sign(Vector3(0,3.53,9.01),"WIND-BELL FORTRESS",4.5,0.63)
	_sign(Vector3(3.35,1.13,12.9),"CAUTION: LOUD BELLS",2.9,0.56)
	# A broad sheltered barn and loft behind the courtyard, with stock and milk churns outside.
	var home := Architecture.house(8.4,6.2,3,"grey",true,false,true)
	home.name = "GustwatchHall"; home.position = Vector3(5.0,0,-5.7); add_child(home)
	for i in 5:
		_bell_mesh(self,Vector3(1.85+1.55*i,2.65,-2.3),0.19)
	_tower(Vector3(-6.9,0,-3.7))
	for at: Vector3 in [Vector3(-8.8,0,4.1),Vector3(7.9,0,4.45)]:
		_box(self,at+Vector3(0,0.25,0),Vector3(2.7,0.49,1.13),_wood,true)
		_box(self,at+Vector3(0,0.54,0),Vector3(2.44,0.24,0.86),_hay)
		for i in 3:
			var jar := CylinderMesh.new(); jar.top_radius=0.20; jar.bottom_radius=0.25
			jar.height=0.56; jar.radial_segments=8; jar.material=_gold
			var item := MeshInstance3D.new(); item.mesh=jar; item.position=at+Vector3(i*0.50-0.50,0.28,0.92)
			add_child(item)
	# Same ground samples as the walking path; this never adds a second collider.
	_route_mark(high)
	if is_instance_valid(high):
		_populate.call_deferred()
	return self

func _route_mark(high: Node3D) -> void:
	var route := SurfaceTool.new(); route.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for j in TRAIL.size()-1:
		var a: Vector3=TRAIL[j]; var b: Vector3=TRAIL[j+1]
		var axis := Vector2(b.x-a.x,b.y-a.y).normalized()
		var side := Vector2(-axis.y,axis.x)
		var n := ceili(Vector2(b.x-a.x,b.y-a.y).length()/1.45)
		for step in range(0 if j==0 else 1,n+1):
			var p := a.lerp(b,float(step)/n)
			var width := 1.78-0.31*absf(sin(float(count)*0.9))
			for direction in [-1.0,1.0]:
				var q: Vector2 = Vector2(p.x,p.y)+side*width*float(direction)
				route.set_uv(q*0.35)
				route.add_vertex(Vector3(q.x,high.ground_y(q.x,q.y)+0.105,q.y)-CENTER)
			count+=1
	for j in count-1:
		var i:=j*2
		route.add_index(i); route.add_index(i+2); route.add_index(i+1)
		route.add_index(i+1); route.add_index(i+2); route.add_index(i+3)
	route.generate_normals()
	var lane := MeshInstance3D.new()
	lane.name = "HoofwayFlagstones"; lane.mesh=route.commit(); lane.material_override=_stone
	lane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lane)
	var first: Vector3=TRAIL[1]
	var p:=Vector3(first.x-2.4,high.ground_y(first.x-2.4,first.y),first.y)-CENTER
	_box(self,p+Vector3(0,0.8,0),Vector3(0.18,1.6,0.18),_wood)
	_sign(p+Vector3(0,1.64,0.11),"WIND-BELL FORTRESS →",3.2,0.51)

func _populate() -> void:
	# Run after Folk's existing cast is ready, leaving all original residents
	# (including Moo Shu at the mixed hub) and their spawn order unchanged.
	var main := get_tree().get_first_node_in_group(GameGraphics.HOST_GROUP)
	if not main or not is_instance_valid(main.folk):
		return
	for entry in RESIDENTS:
		var n: Npc = main.folk._add({"name":entry[0],"role":"local","model":"yak","height":entry[2],
			"at":CENTER+entry[1],"voice":"ram","pitch":0.56,"speed":0.68,"roam":1.65,
			"color":entry[3],"vary":false})
		n.next_line=INF
		casts.append(n)

func _wall(a:Vector3,b:Vector3,h:float) -> void:
	var run:=b-a
	var wall:=_box(self,(a+b)*0.5+Vector3.UP*h*0.5,Vector3(run.length()+0.1,h,0.76),_stone,true)
	wall.rotation.y=-atan2(run.z,run.x)
	var t:=run.normalized()
	for i in ceili(run.length()/1.24):
		var d:=0.65+1.24*i
		if d>run.length()-0.26: break
		var p:=a+t*d
		var b1:=_box(self,p+Vector3.UP*(h+0.28),Vector3(0.58,0.58,0.87),_stone)
		b1.rotation.y=wall.rotation.y
		var b2:=_box(self,p+Vector3.UP*(h+0.59),Vector3(0.66,0.12,0.95),_snow)
		b2.rotation.y=wall.rotation.y

func _tower(at:Vector3) -> void:
	_box(self,at+Vector3.UP*1.75,Vector3(5.0,3.5,4.35),_stone,true)
	_box(self,at+Vector3.UP*3.63,Vector3(5.9,0.26,5.15),_wood)
	for x in [-2.02,2.02]:
		for z in [-1.65,1.65]:
			_box(self,at+Vector3(x,5.72,z),Vector3(0.34,4.3,0.34),_wood)
	_box(self,at+Vector3(0,7.78,0.02),Vector3(4.90,0.45,4.22),_wood)
	_bell = Node3D.new(); _bell.name="GreatWindBell"; _bell.position=at+Vector3(0,7.34,0.08); add_child(_bell)
	_bell_mesh(_bell,Vector3(0,-1.02,0),1.25)
	for i in 4:
		var q := Node3D.new()
		q.position=at+Vector3(-1.93+i*1.29,3.57,2.13); add_child(q)
		_bell_mesh(q,Vector3(0,-0.32,0),0.23+i*0.026)
		_chimes.append(q)
	_wheel=Node3D.new(); _wheel.name="WindWheel"; _wheel.position=at+Vector3(-0.1,8.48,-1.92); add_child(_wheel)
	_box(_wheel,Vector3.ZERO,Vector3(0.60,0.60,0.73),_gold)
	for i in 6:
		var arm:=Node3D.new(); arm.rotation.z=float(i)*TAU/6.0; _wheel.add_child(arm)
		_box(arm,Vector3(0,1.49,0),Vector3(0.14,3.02,0.16),_wood)
		var sail:=_box(arm,Vector3(0.45,1.94,-0.024),Vector3(0.78,1.56,0.06),_cloth)
		sail.rotation.z=0.10
		for y in [1.24,2.64]:
			_box(arm,Vector3(0.46,y,0.03),Vector3(0.91,0.07,0.09),_wood)

func _bell_mesh(parent:Node3D,at:Vector3,scale_:float) -> void:
	# Three low-sided sections, a visible clapper, and a hanging timber peg.
	var pivot:=Node3D.new(); pivot.position=at; parent.add_child(pivot)
	for ring in [[0.28,0.57,0.70,0.0],[0.57,0.76,0.22,-0.43],[0.76,0.76,0.10,-0.58]]:
		var c:=CylinderMesh.new(); c.top_radius=ring[0]*scale_; c.bottom_radius=ring[1]*scale_
		c.height=ring[2]*scale_; c.radial_segments=16; c.material=_gold
		var mesh:=MeshInstance3D.new(); mesh.mesh=c; mesh.position.y=ring[3]*scale_; pivot.add_child(mesh)
	_box(pivot,Vector3(0,-0.74,0)*scale_,Vector3(0.10,0.38,0.10)*scale_,_wood)
	_box(pivot,Vector3(0,-0.92,0)*scale_,Vector3(0.22,0.20,0.22)*scale_,_gold)

func _process(dt:float) -> void:
	if not _wheel:
		return
	_clock += dt; _wind_clock += dt; _sound_clock -= dt
	_resident_clock-=dt
	if _resident_clock<0.0 and not casts.is_empty():
		_resident_clock=1.5
		var n:=casts[_next_line]
		for pet in get_tree().get_nodes_in_group("pet"):
			if n.is_inside_tree() and pet.global_position.distance_squared_to(n.global_position)<82.0:
				n.say(RESIDENTS[_next_line][4]); n.next_line=INF
				_next_line=(_next_line+1)%casts.size()
				_resident_clock=13.0
				break
	if _wind_clock>0.20:
		_mild_wind=clampf(Wind.at(CENTER+Vector3.UP*8.0).length()*0.08,0.08,0.85)
		_wind_clock=0.0
	_wheel.rotate_z(dt*(0.20+_mild_wind*1.38))
	_bell.rotation.z=sin(_clock*2.66)*_mild_wind*0.16
	for i in _chimes.size():
		_chimes[i].rotation.z=sin(_clock*(2.4+i*0.24)+i)*_mild_wind*0.28
	if _sound_clock<0.0:
		_sound_clock=4.0
		if _mild_wind<0.24:
			return
		for pet in get_tree().get_nodes_in_group("pet"):
			if pet.global_position.distance_squared_to(CENTER)<42.0*42.0:
				if _ring==null: _ring=_make_ring()
				Sfx.play_stream(_ring,CENTER+Vector3(-6.9,4.8,-3.7),-14.0,1.0)
				_sound_clock=14.0
				break

static func _make_ring() -> AudioStreamWAV:
	const RATE := 22050
	var data:=PackedByteArray(); data.resize(RATE*4)
	for i in RATE*2:
		var t:=float(i)/RATE
		var v:float=(sin(t*TAU*232)*0.55*exp(-t*2.4)+sin(t*TAU*467)*0.25*exp(-t*3.8)+sin(t*TAU*763)*0.20*exp(-t*6.4))*minf(1.0,t*800)
		data.encode_s16(i*2,roundi(v*24570))
	var w:=AudioStreamWAV.new(); w.format=AudioStreamWAV.FORMAT_16_BITS; w.mix_rate=RATE; w.data=data
	return w

func _sign(at:Vector3,text_:String,width:float,h:float) -> void:
	_box(self,at,Vector3(width,h,0.14),_wood)
	var l:=Label3D.new(); l.text=text_; l.font_size=47; l.pixel_size=0.008
	l.modulate=Color("#ffe2a0"); l.outline_size=3
	l.position=at+Vector3(0,0,0.079); add_child(l)

static func _finish(color:Color,rough:float) -> Material:
	var m:=StandardMaterial3D.new(); m.albedo_color=color; m.roughness=rough
	return m

static func _box(parent:Node3D,at:Vector3,size:Vector3,mat:Material,solid:=false) -> Node3D:
	var root:=Node3D.new(); parent.add_child(root); root.position=at
	var m:=MeshInstance3D.new(); var mesh:=BoxMesh.new(); mesh.size=size; mesh.material=mat; m.mesh=mesh
	root.add_child(m)
	if solid:
		var b:=StaticBody3D.new(); var c:=CollisionShape3D.new(); var q:=BoxShape3D.new()
		q.size=size; c.shape=q; b.add_child(c); root.add_child(b)
	return root
