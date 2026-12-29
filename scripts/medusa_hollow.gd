extends Node3D
class_name MedusaHollow
## Medusa's hollow: her own little place, cut into the mountainside above the pass down to Jade Valley. A faint
## path slips off the trail between the pines and climbs to a nook in the rock: her hut, a bubbling green
## cauldron, odd lanterns, and a few stone statues of folk who looked her in the eye. Nobody signposts it: you
## find it by wandering. She sells the weather here.

const CENTER := Vector3(-50.0, -12.0, -33.0)   # the nook's floor (x, height, z)
const R := 7.0                                 # its flat floor's radius
const PATH := [Vector3(-58.6, -17.5, -18.7), Vector3(-56.6, -16.1, -22.2), Vector3(-54.0, -14.2, -26.0)]   # off the trail, up
const PATH_W := 1.4

var home := Vector3.ZERO             # where Medusa keeps shop
var statues: Array = []


## The land: the nook flattened into the slope, the path up to it.
static func shape(x: float, z: float, h: float) -> float:
	var p := Vector2(x, z)
	var d := p.distance_to(Vector2(CENTER.x, CENTER.z))
	if d < R * 1.8:
		h = lerpf(CENTER.y, h, smoothstep(R, R * 1.8, d))
	var best := INF; var ty := 0.0
	var pts: Array = PATH + [Vector3(CENTER.x, CENTER.y, CENTER.z + R * 0.6)]
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z); var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		var dd := p.distance_to(a.lerp(b, t))
		if dd < best:
			best = dd; ty = lerpf(pts[i].y, pts[i + 1].y, t)
	if best < PATH_W * 2.6:
		h = lerpf(h, ty, 1.0 - smoothstep(PATH_W, PATH_W * 2.6, best))
	return h


## No trees on the floor or the path (the pines either side of it stay: that's what hides it).
static func clear(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if p.distance_to(Vector2(CENTER.x, CENTER.z)) < R + 1.0:
		return true
	var pts: Array = PATH + [Vector3(CENTER.x, CENTER.y, CENTER.z + R * 0.6)]
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z); var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
		if p.distance_to(a.lerp(b, t)) < PATH_W * 1.5:
			return true
	return false


func build(terrain) -> MedusaHollow:
	name = "MedusaHollow"
	var c := CENTER
	var hut := Architecture.house(4.6, 4.0, 1, "green", true, true)
	hut.name = "MedusaHut"
	hut.position = c + Vector3(0, -0.1, -4.2)                          # at the back, facing the way in
	_hut_mark(hut)
	add_child(hut)
	home = c + Vector3(0.8, 0.3, -0.6)
	# The original pot is a campfire kit (its tallest vertices are the
	# hanging sticks, not the vessel rim). Fit the brew to the actual
	# measured inner lip (.525m above ground, ~.24m radius).
	var pot_root:=Kit.place(self, "cook_pot", c + Vector3(-2.6, 0, 0.6), 0.4, 1.4)
	var brew_center:=c+Vector3(-2.6,.775,.6)
	var brew_radius:=.42
	if pot_root != null:
		brew_center=pot_root.transform*Vector3(.04,.505,.018)
		brew_radius=.235
	else:
		var pot := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.6; pm.bottom_radius = 0.45; pm.height = 0.8
		var iron := StandardMaterial3D.new(); iron.albedo_color = Color(0.19, 0.20, 0.18)
		iron.metallic = 0.52; iron.roughness = 0.69
		pm.material = iron; pot.mesh = pm; pot.position = c + Vector3(-2.6, 0.4, 0.6)
		add_child(pot)
	var brew := MeshInstance3D.new();brew.name="FittedCauldronBrew"
	var bm := CylinderMesh.new();bm.top_radius=brew_radius;bm.bottom_radius=brew_radius;bm.height=.016
	var gm := StandardMaterial3D.new();gm.albedo_color=Color(.18,.34,.12);gm.emission_enabled=true
	gm.emission=Color(.12,.30,.09);gm.emission_energy_multiplier=.24;gm.roughness=.21
	bm.material=gm;brew.mesh=bm;brew.position=brew_center
	brew.set_meta("rim_height",.525 if pot_root!=null else .80);add_child(brew)
	var bubbles:=_bubbles(brew_center+Vector3.UP*.031)
	bubbles.emission_sphere_radius=brew_radius*.72;add_child(bubbles)
	var glow := OmniLight3D.new(); glow.light_color = Color(0.43, 0.86, 0.57); glow.light_energy = 0.84; glow.omni_range = 4.1
	glow.position = c + Vector3(-2.6, 1.4, 0.6)
	add_child(glow)
	# Existing red lanterns warm the approach; the emerald cast stays near the cauldron.
	for k in [Vector3(3.6, 0, -1.6), Vector3(-3.8, 0, -2.4)]:
		var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.14, 2.6, 0.14); pm.material = Mats.dark_wood()
		post.mesh = pm; post.position = c + k + Vector3(0, 1.3, 0)
		add_child(post)
		add_child(HangingLantern.new().build(c + k + Vector3(0, 2.5, 0.3), 0.35, false))
	# folk who looked her in the eye
	# A honey thief caught reaching, a frantic cat mid-swat, and a ram
	# interrupted during a dramatic gesture. These are decorative stone
	# versions of existing villagers, not player characters or quest NPCs.
	for st in [[Vector3(3.2, 0, 2.6), 0.9, 0.6,"cat_frantic","act",.4], [Vector3(-3.9, 0, 2.2), 1.2, -0.4,"ram","fidget",.65], [Vector3(4.6, 0, -2.6), 0.7, 2.0,"rat","crouch",.55]]:
		var at:Vector3=c+st[0]
		var support_depth:=.025
		if terrain!=null:
			var ground:PackedVector3Array=terrain.visual_surface_vertices() if terrain is Terrain else PackedVector3Array()
			at.y=terrain.visual_surface_y(at.x,at.z,ground) if terrain is Terrain else terrain.ground_y(at.x,at.z)
			for i in 12:
				var u:=Vector2.from_angle(float(i)*TAU/12.)*float(st[1])*.52
				var g:float=terrain.visual_surface_y(at.x+u.x,at.z+u.y,ground) if terrain is Terrain else terrain.ground_y(at.x+u.x,at.z+u.y)
				support_depth=maxf(support_depth,at.y-g+.025)
		statues.append(_stone_guest(at,st[1],st[2],st[3],st[4],st[5],support_depth))
	_guest_offerings(c)
	# rocks round the rim, and pines either side of the way in (they hide it from the trail)
	for k in 5:                                                         # (round the back only: the front's open)
		var a := PI * 1.12 + k * PI * 0.19
		Kit.place(self, "rocks_c" if k % 2 else "rocks_a", c + Vector3(cos(a) * (R + 1.2), -0.3, sin(a) * (R + 1.2)), k * 1.3, 2.6, "box")
	var surface := PackedVector3Array()
	if terrain is Terrain:
		surface = terrain.visual_surface_vertices()
	for side in [-1.0, 1.0]:
		for k in 3:
			var p: Vector3 = PATH[0].lerp(PATH[1], k * 0.4)
			var at := Vector3(p.x + side * (PATH_W + 1.4 + k * 0.4), 0, p.z)
			at.y = terrain.ground_y(at.x, at.z) if terrain else p.y
			# The two trails meet here. A molded snow shelf is wider than its
			# *root*, so leave the clumps deeper in the approach and put the
			# same trimmed pines on the downhill side of the main corridor.
			var near_jade := terrain is Terrain and Terrain._near_jade_pass(at, 7.5)
			var pine := Kit.place(self, "pines" if near_jade else "pine_clump", at, k * 2.1 + side, 4.0 + k)
			if near_jade and pine != null:
				pine.transform = terrain._seat_jade_verge(pine.transform, Kit._bounds(pine), surface)
	return self


## A small unlabeled serpent plaque, not a signpost. It stays inside the existing facade.
func _hut_mark(hut: Node3D) -> void:
	var plaque := MeshInstance3D.new()
	var board := BoxMesh.new(); board.size = Vector3(0.56, 0.43, 0.07)
	board.material = Mats.dark_wood()
	plaque.mesh = board
	plaque.position = Vector3(0.0, 2.72, 2.01)
	hut.add_child(plaque)
	var bronze := StandardMaterial3D.new()
	bronze.albedo_color = Color(0.41, 0.55, 0.40)
	bronze.metallic = 0.33
	bronze.roughness = 0.61
	var curve := [Vector2(-0.13, -0.115), Vector2(-0.06, -0.10), Vector2(0.105, -0.066),
		Vector2(0.13, -0.012), Vector2(0.075, 0.027), Vector2(-0.07, 0.045),
		Vector2(-0.105, 0.093), Vector2(-0.045, 0.13), Vector2(0.042, 0.127)]
	for i in range(1, curve.size()):
		var p: Vector2 = curve[i - 1]
		var q: Vector2 = curve[i]
		var segment := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.019; rod.bottom_radius = 0.019; rod.height = p.distance_to(q) + 0.012
		rod.radial_segments = 6; rod.rings = 1; rod.material = bronze
		segment.mesh = rod
		var center := p.lerp(q, 0.5)
		segment.position = Vector3(center.x, center.y, 0.046)
		segment.rotation.z = Vector2.UP.angle_to(q - p) + PI
		plaque.add_child(segment)


## Sculpted animal guests: baked native poses and textured stone on solid
## real stone plinths. Original capsule collider sizes are unchanged.
func _stone_guest(at:Vector3,size:float,turn:float,kind:String,clip:String,phase:float,support_depth:float)->Node3D:
	var body:=StaticBody3D.new()
	body.name="Petrified_"+kind;body.position=at;body.rotation.y=turn
	var stone:=StandardMaterial3D.new()
	stone.albedo_texture=preload("res://assets/textures/painted/rock.png")
	stone.normal_enabled=true;stone.normal_texture=preload("res://assets/textures/painted/rock_n.png")
	stone.normal_scale=.34;stone.albedo_color=Color(1.14,1.17,1.13) if kind=="rat" else (Color(1.16,1.13,1.08) if kind=="ram" else Color(1.20,1.16,1.12))
	stone.roughness=.94;stone.uv1_triplanar=true;stone.uv1_scale=Vector3.ONE*2.6
	var foot:=MeshInstance3D.new();var base:=CylinderMesh.new()
	base.top_radius=.46*size;base.bottom_radius=.52*size;base.height=.19+support_depth;base.radial_segments=12
	foot.mesh=base;foot.material_override=Mats.town_footing();foot.position.y=(.19-support_depth)*.5
	body.set_meta("support_depth",support_depth)
	body.add_child(foot)
	var rim:=MeshInstance3D.new();var cap:=CylinderMesh.new()
	cap.top_radius=.43*size;cap.bottom_radius=.46*size;cap.height=.055;cap.radial_segments=12
	rim.mesh=cap;rim.material_override=stone;rim.position.y=.1825;body.add_child(rim)
	var col:=CollisionShape3D.new();var shape:=CapsuleShape3D.new()
	shape.radius=.35*size;shape.height=1.5*size;col.shape=shape;col.position.y=.75*size
	body.add_child(col)
	body.ready.connect(func():
		var ok:bool=load("res://scripts/petrified_guest.gd").build(body,kind,clip,phase,1.38*size,.78*size,stone)
		body.set_meta("petrified_ready",ok)
		if not ok:push_warning("Medusa statue could not bake: "+kind)
	)
	add_child(body)
	return body


## Set aside offerings to the diviner: these are ordinary scenic jars, not
## collectible Honey Pots, card inventory, or an implemented Tarot quest.
func _guest_offerings(c:Vector3)->void:
	var at:=c+Vector3(-3.8,0,-.7)
	var base:=StaticBody3D.new();base.name="DivinerOfferingBench";base.position=at;add_child(base)
	for x:float in [-.54,.54]:
		for z:float in [-.25,.25]:
			var leg:=MeshInstance3D.new();var lm:=BoxMesh.new()
			lm.size=Vector3(.11,.64,.11);lm.material=Mats.dark_wood();leg.mesh=lm;leg.position=Vector3(x,.32,z);base.add_child(leg)
	var slab:=MeshInstance3D.new();var sm:=BoxMesh.new()
	sm.size=Vector3(1.34,.14,.74);sm.material=Mats.dark_wood();slab.mesh=sm;slab.position.y=.71;base.add_child(slab)
	var hit:=CollisionShape3D.new();var shape:=BoxShape3D.new()
	shape.size=Vector3(1.34,.78,.74);hit.shape=shape;hit.position.y=.39;base.add_child(hit)
	var notice:=MeshInstance3D.new();var board:=BoxMesh.new()
	board.size=Vector3(.85,.30,.055);board.material=Mats.dark_wood();notice.mesh=board
	notice.position=Vector3(0,.53,.375);base.add_child(notice)
	var label:=Label3D.new();label.name="NoRefunds";label.text="NO REFUNDS\nON STONING"
	label.font_size=36;label.pixel_size=.003;label.outline_size=5;label.modulate=Color("#ead3a1")
	label.position=Vector3(0,.53,.411);label.billboard=BaseMaterial3D.BILLBOARD_DISABLED;base.add_child(label)
	var linen:=MeshInstance3D.new();var cloth:=BoxMesh.new()
	cloth.size=Vector3(.52,.018,.67);var dye:=StandardMaterial3D.new();dye.albedo_color=Color("#574762");dye.roughness=.96;cloth.material=dye
	linen.mesh=cloth;linen.position=Vector3(0,.79,0);base.add_child(linen)
	for row in [[-.42,.15,.38],[.41,-.10,.31]]:
		var jar:Node3D=preload("res://assets/models/props/honey_jar.glb").instantiate()
		var bounds:=Kit._bounds(jar);var scale_:float=row[2]/maxf(.02,bounds.size.y)
		jar.scale=Vector3.ONE*scale_;jar.position=Vector3(row[0],.79-bounds.position.y*scale_,row[1]);base.add_child(jar)
	# Plain cloth-backed divining tokens hint at the future quest role
	# without displaying an invented owner card, name, power or unlock.
	for i in 3:
		var token:=MeshInstance3D.new();var card:=BoxMesh.new()
		card.size=Vector3(.14,.012,.22);var ink:=StandardMaterial3D.new();ink.albedo_color=Color("#b8a061");ink.roughness=.94;card.material=ink
		token.mesh=card;token.position=Vector3(-.12+float(i)*.12,.81,.035*float(i%2));token.rotation.y=-.32+float(i)*.28;base.add_child(token)


func _bubbles(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at; p.amount = 14; p.lifetime = 1.6
	var q := SphereMesh.new(); q.radius = 0.035; q.height = 0.07
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.46, 0.85, 0.39, 0.62); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true; m.emission = Color(0.29, 0.73, 0.40); m.emission_energy_multiplier = 0.31
	q.material = m; p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.3
	p.direction = Vector3.UP; p.spread = 15.0; p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.1; p.initial_velocity_max = 0.4
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.4
	return p
