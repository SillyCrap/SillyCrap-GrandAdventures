extends RefCounted
## Bear's close-up summit relief, based on the private gym and summit prop sheets.
## The giant silhouette in BearCrag is a separate landmark; none of this moves
## the ring, the Bear or the summit trigger.

static var _slate: ShaderMaterial
static var _ice: ShaderMaterial
static var _canvas: StandardMaterial3D
static var _metal: StandardMaterial3D
static var _lantern_core: StandardMaterial3D
static var _pine: StandardMaterial3D
static var _snow: StandardMaterial3D

static var _upholstery: Shader
static var _ring_finish: ShaderMaterial
static var _belt_finish: ShaderMaterial
static var _gate_oak: ShaderMaterial


## Keep the exported UV art and normal, mesh, rope geometry and Kit transforms.
## These two unique assets have one material each and need no extra draw pass.
static func weather_kit(kit: Node3D, belt: bool) -> void:
	if kit == null:
		return
	for found in kit.find_children("*","MeshInstance3D",true,false):
		var model := found as MeshInstance3D
		for i in model.mesh.get_surface_count():
			var original := model.get_active_material(i) as StandardMaterial3D
			if original == null or original.albedo_texture == null:
				continue
			var finish := _belt_finish if belt else _ring_finish
			if finish == null:
				if _upholstery == null:
					_upholstery = Shader.new()
					_upholstery.code = ARENA_PATINA
				finish = ShaderMaterial.new()
				finish.shader = _upholstery
				finish.set_shader_parameter("albedo_tex",original.albedo_texture)
				finish.set_shader_parameter("is_belt",belt)
				if belt:
					_belt_finish = finish
				else:
					_ring_finish = finish
			model.set_surface_override_material(i,finish)


static func _look() -> void:
	if _slate != null:
		return
	_slate = BearCrag._shader(STONE)
	var rock := Mats.painted("rock")
	var normal := Mats.painted("rock_n")
	var snow_tex := Mats.painted("snow")
	_slate.set_shader_parameter("rock_tex",rock if rock else Mats.stone_texture())
	_slate.set_shader_parameter("snow_tex",snow_tex if snow_tex else Mats.stone_texture())
	if normal:
		_slate.set_shader_parameter("rock_normal",normal)
		_slate.set_shader_parameter("bump_enabled",true)
	_ice = BearCrag._shader(ICE_LAMINAE)
	_canvas = BearCrag._finish(Color(0.53,0.35,0.215),0.94)
	_metal = BearCrag._finish(Color(0.075,0.096,0.111),0.64)
	_metal.metallic = 0.48
	_lantern_core = BearCrag._finish(Color(0.98,0.66,0.22),0.68)
	_lantern_core.emission_enabled = true
	_lantern_core.emission = Color(1.0,0.56,0.13)
	_lantern_core.emission_energy_multiplier = 0.56
	_pine = BearCrag._finish(Color(0.08,0.20,0.15),0.91)
	_snow = BearCrag._finish(Color(0.84,0.90,0.94),0.92)


static func cave(parent: Node3D) -> Node3D:
	_look()
	var shell := Node3D.new()
	shell.name = "BearPrivateGym"
	parent.add_child(shell)
	_rear_crag(shell)
	_vault(shell)
	# Keep the centre aisle free; stock sits behind or to the sides of the door.
	_lantern(shell,Vector3(-1.66,3.07,-2.63),1.0)
	_lantern(shell,Vector3(1.72,2.58,-4.13),0.86)
	Kit.place(shell,"treasure_pile",Vector3(2.20,0.07,-5.26),-0.14,3.6)
	Kit.place(shell,"firewood",Vector3(-2.74,0.02,-4.61),0.31,1.55)
	_barbell(shell,Vector3(-1.53,0.83,-4.6),1.9,0.32)
	for x in [-2.17,-0.94]:
		_box(shell,Vector3(0.17,0.75,0.43),Vector3(x,0.375,-4.63),Mats.dark_wood())
	_box(shell,Vector3(0.71,0.19,1.89),Vector3(-1.44,0.45,-3.97),Mats.wood())
	for z in [-3.37,-4.44]:
		_box(shell,Vector3(0.49,0.38,0.13),Vector3(-1.44,0.191,z),Mats.dark_wood())
	_pine_and_bag(shell)
	# Back/cheek crags make the narrow vault part of one shoulder rather
	# than a freestanding arch in the middle of the arena.
	for boulder in [
		["rocks_b",Vector3(-5.23,-0.27,-3.62),0.87,3.45],
		["rocks_d",Vector3(-6.84,-0.46,-2.67),1.90,3.84],
		["rocks_b",Vector3(-7.24,-0.71,-4.95),0.77,4.98],
		["rocks_a",Vector3(-8.66,-0.58,-6.83),-0.18,4.42],
		["rocks_d",Vector3(5.39,-0.27,-1.67),0.65,2.86],
		["rocks_b",Vector3(7.03,-0.56,-3.94),-0.88,4.10],
		["rocks_d",Vector3(8.42,-0.57,-5.73),1.04,5.05],
		["rocks_a",Vector3(6.84,-0.82,-7.21),0.73,4.48],
	]:
		Kit.place(shell,boulder[0],boulder[1],boulder[2],boulder[3])
	_batch_basic(shell)
	return shell


## Outskirts of the original boxing ring and cave: nothing listed here is a
## new collider. The staff, steps and stash leave the flag route and the
## path from the western ferry to the arena clear.
static func summit(parent: Node3D, bear: Vector3) -> void:
	_look()
	var root := Node3D.new()
	root.name = "BearSummitDressing"
	root.position = bear + Vector3(0,0,-2.50)
	parent.add_child(root)
	_sign(root,Vector3(6.13,0,4.71))
	_ring_approach(root)
	_crown_court(root)
	_champions_corner(root)
	preload("res://scripts/bear_watch_clouds.gd").attach(root)
	preload("res://scripts/bear_summit_sky.gd").attach(root)
	_weight_rack(root,Vector3(-5.62,0,0.18))
	_supply_crate(root,Vector3(5.38,0,0.25),0.64)
	_supply_crate(root,Vector3(5.22,0.67,0.29),0.46)
	_supply_crate(root,Vector3(-4.88,0,-1.42),0.49)
	# Bright coins scattered at the gym threshold, not invisible pickup actors.
	var coins := SurfaceTool.new()
	coins.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rand := RandomNumberGenerator.new()
	rand.seed = 30514
	for row: Vector3 in [Vector3(-5.30,0.034,0.26),Vector3(4.84,0.034,0.70),Vector3(2.08,0.035,-2.68)]:
		for i in 27:
			var a := rand.randf() * TAU
			var r := rand.randf_range(0.12, 1.12)
			var p := row+Vector3(cos(a)*r,rand.randf_range(0.001,0.038),sin(a)*r*0.65)
			_token(coins,p,rand.randf_range(0.038,0.079),rand.randf_range(0.014,0.037),rand.randf()*TAU)
	_surface(root,coins,Mats.gold(),"LooseWinnings")
	# Crusts of snow land on the side platform, not on the fighting surface.
	for data in [Vector4(-5.88,1.28,0.76,0.31),Vector4(-4.71,2.11,0.43,0.26),Vector4(6.09,0.80,0.66,0.29),Vector4(5.04,1.62,0.40,0.28)]:
		_drift(root,Vector3(data.x,0.026,data.y),data.z,data.w)
	_batch_basic(root)


## The playable den is cut into a scale transition, not a prop in front of an
## overscale glacier polygon. These strata merge into the huge crag behind the
## platform; below roof height the front face stays behind the den’s rear wall.
## The west flank stays behind the approach from Bear Wharf.
static func _rear_crag(parent: Node3D) -> void:
	const RIMS := 41
	const ROWS := 23
	var front := PackedVector3Array()
	var flank_snow := PackedFloat32Array()
	for row in ROWS+1:
		var t := float(row)/ROWS
		for i in RIMS:
			var u := 2.0*float(i)/(RIMS-1)-1.0
			var side := absf(u)
			var ridge := 1.0-absf(sin(u*12.1+t*1.2+sin(u*4.7)*0.72))
			var split := pow(absf(sin(u*23.4-1.2*t)),1.78)
			var crown := (1.0-pow(side,1.39))*(15.8+3.21*sin(u*3.6+0.41)+2.1*ridge)+2.31
			var pinch := lerpf(15.8,12.7,t)
			var x := pinch*u+1.86+1.05*t+sin(t*7.1+u*9.34)*0.32*(1.0-side)
			# Center stays behind the play space at all heights. The
			# higher shoulder pitches toward the rock canopy and rolls back.
			var hinge := sin(t*PI)*smoothstep(0.30,0.70,t)
			var z := -11.19-side*3.92 + 5.6*hinge - 6.0*t*t
			z += (ridge*1.97-split*1.16)*smoothstep(0.09,0.59,t)
			z += cos(u*31.0+t*12.6)*0.20 + sin(u*19.1-t*11.75)*0.29
			z = minf(z,lerpf(-8.20,-5.95,smoothstep(0.38,0.83,t)))
			if u < -0.42:
				z -= smoothstep(0.42,0.91,-u)*2.4
			var h := -2.5 + (crown + 2.5) * t
			h += sin(u*18.0-t*7.7)*0.28*sin(t*PI)+split*1.36*t
			h += cos(u*11.36+t*13.4)*0.31*sin(t*PI)
			front.append(Vector3(x,h,z))
			flank_snow.append(0.72+ridge*0.19+split*0.07)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for row in ROWS:
		for i in RIMS-1:
			var a:=row*RIMS+i;var b:=a+1;var c:=a+RIMS;var d:=c+1
			if (i+row)%2==0:
				_coated_tri(st,front[a],front[b],front[c],flank_snow[a],flank_snow[b],flank_snow[c])
				_coated_tri(st,front[b],front[d],front[c],flank_snow[b],flank_snow[d],flank_snow[c])
			else:
				_coated_tri(st,front[a],front[b],front[d],flank_snow[a],flank_snow[b],flank_snow[d])
				_coated_tri(st,front[a],front[d],front[c],flank_snow[a],flank_snow[d],flank_snow[c])
	for i in RIMS-1:
		var a:=front[ROWS*RIMS+i];var b:=front[ROWS*RIMS+i+1]
		var c:=a+Vector3(0,-1.32,-9.6);var d:=b+Vector3(0,-1.32,-9.6)
		_coated_tri(st,a,b,c,1,1,1);_coated_tri(st,b,d,c,1,1,1)
	var ice := SurfaceTool.new()
	ice.begin(Mesh.PRIMITIVE_TRIANGLES)
	ice.set_smooth_group(-1)
	for lane: Vector3i in [Vector3i(2,8,18),Vector3i(10,10,22),Vector3i(30,11,21),Vector3i(35,4,15)]:
		for j in range(lane.y,lane.z):
			var a := j*RIMS+lane.x
			var b := a+1
			var c := a+RIMS
			var d := b+RIMS
			var pad := Vector3.BACK*0.084
			var e := front[a].lerp(front[b],0.19+0.12*sin(j*1.7))+pad
			var f := front[b].lerp(front[a],0.11+0.15*cos(j*2.1))+pad
			var g := front[c].lerp(front[d],0.19+0.12*sin((j+1)*1.7))+pad
			var h := front[d].lerp(front[c],0.11+0.15*cos((j+1)*2.1))+pad
			tri(ice,e,f,g);tri(ice,f,h,g)
	_surface(parent,st,_slate,"LayeredGlacialShoulder")
	_surface(parent,ice,_ice,"BrokenIceInShoulderGullies")


static func _vault(parent: Node3D) -> void:
	# Perimeter rings: a cliff canopy, sharp lip, then a true five-metre
	# recessed gym with a blunt irregular rear wall rather than a pointed cone.
	const PROFILE := [
		Vector4(7.40,8.05,-5.42,0.18),Vector4(6.21,6.27,-1.05,0.08),
		Vector4(4.89,4.92,0.08,0.05),Vector4(3.74,4.13,0.49,0.00),
		Vector4(3.53,3.92,-1.80,0.02),Vector4(3.45,3.23,-4.03,0.10),
		Vector4(3.01,3.06,-5.82,0.03),Vector4(2.89,2.92,-7.95,-0.15),
	]
	const FROST := [0.98,1.0,0.81,0.04,0.0,0.0,0.0,0.0]
	const COUNT := 36
	var points: Array[PackedVector3Array] = []
	var coats := PackedFloat32Array()
	var lip := PackedVector3Array()
	var tally := 0
	for r in PROFILE.size()-1:
		var samples := maxi(2,ceili(absf(PROFILE[r].z-PROFILE[r+1].z)/0.63))
		for j in range(samples + (1 if r==PROFILE.size()-2 else 0)):
			var t := float(j) / samples
			var ring := PackedVector3Array()
			var ridge := float(r)+t
			for i in COUNT+1:
				var p: Vector4 = PROFILE[r].lerp(PROFILE[r+1],t)
				var a := PI*float(i)/COUNT
				var step := 1.0 + sin(a*9.0+_ridge_phase(ridge))*0.057 + sin(a*17.8-ridge*0.51)*0.036
				var pz := p.z + cos(a*4.0+ridge*0.60)*0.18 + sin(a*8.0-ridge*0.51)*0.12
				var px := cos(a)*p.x*step+p.w-0.23*sin(a)
				var py := -0.17 + pow(maxf(sin(a),0.0),0.69)*p.y*step
				# Irregular short-scale chips are continuous across all edges.
				var s := sin(px*7.9+py*4.1+pz*6.2)*cos(px*3.3-py*6.83-pz*3.59)
				ring.append(Vector3(px+s*0.045,py+s*0.076,pz+s*0.056))
			if r==2 and j==0:
				lip = ring
			points.append(ring)
			coats.append(lerpf(FROST[r],FROST[r+1],t))
			tally += 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for r in tally-1:
		# The cliff's outer skin blends at small seams, but the lip,
		# groove and lee recess stay separate smooth islands of stone.
		st.set_smooth_group(1 if coats[r] > 0.48 else (2 if coats[r] > 0.015 else 3))
		for i in COUNT:
			var a := points[r][i]; var b := points[r][i+1]; var c := points[r+1][i]; var d := points[r+1][i+1]
			var ca := coats[r]; var cb := coats[r+1]
			if (r+i)%2 == 0:
				_coated_tri(st,a,b,c,ca,ca,cb);_coated_tri(st,b,d,c,ca,cb,cb)
			else:
				_coated_tri(st,a,b,d,ca,ca,cb);_coated_tri(st,a,d,c,ca,cb,cb)
	# The rear spans the full vault. Deliberately overlap the tunnel
	# wall/floor by a few cm so a faraway snowy backdrop cannot leak through.
	st.set_smooth_group(4)
	for y in 7:
		for x in 15:
			var a := _rear(x,y);var b := _rear(x+1,y);var c := _rear(x,y+1);var d := _rear(x+1,y+1)
			_coated_tri(st,a,b,c,0,0,0);_coated_tri(st,b,d,c,0,0,0)
	var shape := st.commit().create_trimesh_shape()
	st.set_smooth_group(5)
	var edge := [Vector2(4.25,0.50),Vector2(4.05,-1.82),Vector2(3.56,-4.9),Vector2(3.38,-7.99)]
	for j in edge.size()-1:
		for i in 10:
			var a: Vector2=edge[j];var b: Vector2=edge[j+1]
			var u := float(i)/5.0-1.0; var v := float(i+1)/5.0-1.0
			_coated_tri(st,_ground(a,u),_ground(b,u),_ground(a,v),0,0,0)
			_coated_tri(st,_ground(a,v),_ground(b,u),_ground(b,v),0,0,0)
	st.generate_normals()
	var vault := st.commit()
	var shell := MeshInstance3D.new()
	shell.name = "ContinuousFracturedVault"
	shell.mesh = vault
	shell.material_override = _slate
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(shell)
	# Use the rendered sides and back for the playable vault, rather than
	# approximating an arch with boxes that block the centre aisle.
	shape.backface_collision = true
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var boundary := StaticBody3D.new()
	boundary.name = "VaultRockCollision"
	boundary.add_child(collision)
	parent.add_child(boundary)
	var ice := SurfaceTool.new()
	ice.begin(Mesh.PRIMITIVE_TRIANGLES)
	ice.set_smooth_group(-1)
	for i in range(7,30,2):
		var p := lip[i] + Vector3(0,0.15,-0.088)
		var l := 0.34 + 0.61 * pow(absf(sin(i*1.61)),2.8)
		if i in [11,15,23,27]:
			l += 0.43
		_spike(ice,p,p+Vector3(0.07*sin(i*7.1),-l,0.09),0.048+l*0.068)
	_surface(parent,ice,_ice,"EntranceIcicles")


## Weathered slatted oak gate, tucked back under the icicles. Fit the visible
## parts to the arch; one separate, thin obstacle blocks the passage itself.
static func gate(parent: Node3D) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "BearGymGate"
	b.position.z = -1.65
	parent.add_child(b)
	var shape := BoxShape3D.new()
	shape.size = Vector3(7.6,4.1,0.26)
	var collider := CollisionShape3D.new()
	collider.name = "ClosedPassage"
	collider.shape = shape
	collider.position.y = 1.90
	b.add_child(collider)
	var panels := Node3D.new()
	panels.name = "OakGate"
	b.add_child(panels)
	for side: float in [-1.0,1.0]:
		for i in 8:
			var x := (0.23+0.44*i)*side
			var h := pow(maxf(1.0-pow(absf(x)/3.57,2.0),0.026),0.345)*3.77-0.04
			_box(panels,Vector3(0.425,h,0.17),Vector3(x,0.5*h,0),Mats.dark_wood() if i%3==2 else Mats.wood())
		for brace: Vector2 in [Vector2(1.76,0.49),Vector2(1.58,1.63)]:
			_box(panels,Vector3(brace.x*2.0,0.18,0.08),Vector3(side*brace.x,brace.y,0.108),_metal)
		for k in 5:
			for level in [0.49,1.63]:
				_box(panels,Vector3(0.063,0.067,0.037),Vector3(side*(0.32+0.57*k),level,0.158),Mats.gold())
	_box(panels,Vector3(0.42,0.42,0.12),Vector3(0,1.51,0.18),Mats.gold()).rotation.z = PI/4.0
	_box(panels,Vector3(0.10,0.20,0.05),Vector3(0,1.48,0.247),_metal)
	_batch_basic(panels)
	if _gate_oak == null:
		_gate_oak = BearCrag._shader(GATE_OAK)
		_gate_oak.set_shader_parameter("grain_tex",Mats.wood_texture())
	for child: MeshInstance3D in panels.get_children():
		var original := child.get_active_material(0)
		if original == Mats.wood() or original == Mats.dark_wood():
			child.material_override = _gate_oak
	return b


static func _ridge_phase(e: float) -> float:
	return e*0.54+sin(e*1.76)*0.14


static func _coated_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, f: float, g: float, k: float) -> void:
	st.set_color(Color(f,0,0,1));st.add_vertex(a)
	st.set_color(Color(g,0,0,1));st.add_vertex(b)
	st.set_color(Color(k,0,0,1));st.add_vertex(c)


static func _rear(x: int,y: int) -> Vector3:
	var p := Vector2(-3.70+float(x)*0.49,-0.12+float(y)*0.49)
	return Vector3(p.x,p.y,-7.83+0.13*sin(p.x*8.0+p.y*3.6)+0.19*sin(p.x*2.7-p.y*5.1))


static func _ground(span: Vector2,u: float) -> Vector3:
	return Vector3(span.x*u,0.028+sin(u*15.5+span.y*4.5)*0.012,span.y)


static func _lantern(parent: Node3D, at: Vector3, m: float) -> void:
	_box(parent,Vector3(0.025,0.86,0.025)*m,at+Vector3.UP*0.62*m,Mats.dark_wood())
	_box(parent,Vector3(0.25,0.37,0.24)*m,at,_lantern_core)
	for x in [-0.122,0.122]:
		_box(parent,Vector3(0.038,0.40,0.267)*m,at+Vector3(x*m,0,0),Mats.dark_wood())
	for y in [-0.21,0.21]:
		_box(parent,Vector3(0.33,0.08,0.33)*m,at+Vector3(0,y*m,0),Mats.dark_wood())
	var light := OmniLight3D.new()
	light.position = at + Vector3(0,-0.28,0.37)
	light.light_color = Color(1.0,0.64,0.30)
	light.light_energy = 2.12*m
	light.omni_range = 5.65*m
	light.omni_attenuation = 1.24
	light.shadow_enabled = false
	parent.add_child(light)


static func _pine_and_bag(parent: Node3D) -> void:
	var trunk := [Vector3(-5.38,1.26,-0.31),Vector3(-5.31,2.54,-0.22),
		Vector3(-5.03,3.42,-0.17),Vector3(-4.39,4.16,-0.11),Vector3(-3.61,4.71,-0.13),
		Vector3(-2.76,4.92,-0.16),Vector3(-2.04,5.03,-0.15)]
	for i in range(trunk.size()-1):
		_bough(parent,trunk[i],trunk[i+1],lerpf(0.31,0.057,float(i)/5.0))
	for data in [[2,Vector3(-6.57,4.52,-0.24)],[3,Vector3(-5.96,4.71,0.71)],
			[3,Vector3(-4.71,5.12,-0.68)],[4,Vector3(-3.17,5.45,-0.84)],
			[4,Vector3(-2.16,4.66,0.72)],[5,Vector3(-1.54,5.31,0.08)]]:
		var a: Vector3 = trunk[data[0]]
		var b: Vector3 = data[1]
		var elbow := a.lerp(b,0.46)+Vector3(0,-0.12,0.16)
		_bough(parent,a,elbow,0.12)
		_bough(parent,elbow,b,0.075)
		for i in 3:
			var q := b+Vector3((i-1)*0.24,float(i%2)*0.12,-i*0.11)
			var crown := _oval(parent,q,Vector3(0.62,0.155,0.33),_pine,7)
			crown.rotation.y = 0.21*i
			_oval(parent,q+Vector3(0,0.13,-0.04),Vector3(0.46,0.097,0.262),_snow,8)
	var hold_at: Vector3 = trunk[5]+Vector3(0.07,-0.035,0.06)
	_bough(parent,hold_at,hold_at+Vector3(0,-0.62,0),0.029)
	var bag_at := hold_at + Vector3(0,-1.33,0)
	var shape := CapsuleMesh.new()
	shape.radius = 0.29
	shape.height = 1.31
	shape.radial_segments = 11
	shape.rings = 3
	shape.material = _canvas
	var bag := MeshInstance3D.new()
	bag.name = "HangingCanvasPunchbag"
	bag.mesh = shape
	bag.position = bag_at
	parent.add_child(bag)
	for side: float in [-1.0,1.0]:
		_bough(parent,hold_at+Vector3(0,-0.59,0),bag_at+Vector3(0.22*side,0.50,0.0),0.027)


## The map's little tiered crown: a cold, fortified shrine/watch instead of a
## copy of a town house. All masonry is scenery east of the arena/flag routes.
static func _crown_court(parent: Node3D) -> void:
	var court := Node3D.new()
	court.name = "EastCrownCourtyard"
	court.position = Vector3(13.2,0,-0.15)
	parent.add_child(court)
	var stone := Mats.stone()
	var cap := BearCrag._finish(Color(0.35,0.38,0.40),0.9)
	var lime := BearCrag._finish(Color(0.57,0.47,0.33),0.88)
	var red := BearCrag._finish(Color(0.33,0.105,0.073),0.88)
	var gold := BearCrag._finish(Color(0.59,0.38,0.10),0.66)
	var roof_tile := Mats.roof("green")
	# Three asymmetrical stepped terraces rise away from the combat apron.
	_box(court,Vector3(10.3,1.57,7.3),Vector3(3.02,0.21,-2.15),stone)
	_box(court,Vector3(10.56,0.23,7.61),Vector3(3.02,1.02,-2.15),cap)
	_box(court,Vector3(7.65,1.26,6.25),Vector3(4.18,1.60,-2.83),stone)
	_box(court,Vector3(7.93,0.22,6.44),Vector3(4.18,2.25,-2.83),cap)
	_box(court,Vector3(4.98,0.94,4.85),Vector3(5.44,2.76,-3.41),stone)
	_box(court,Vector3(5.15,0.18,5.03),Vector3(5.44,3.27,-3.41),cap)
	for n in 7:
		var x := -1.35 + float(n)*1.37
		_box(court,Vector3(0.36,1.32,0.50),Vector3(x,0.34,1.54),stone)
		_box(court,Vector3(0.71,0.22,0.57),Vector3(x,1.07,1.63),_snow)
	for t in [Vector2(1.15,-1.78),Vector2(2.15,-2.61)]:
		for n in 5:
			var x := float(n)*1.34+1.05
			_box(court,Vector3(0.25,0.52,0.27),Vector3(x,t.x+0.21,t.y+1.94),cap)
			if n<4:
				_box(court,Vector3(1.37,0.14,0.20),Vector3(x+0.66,t.x+0.42,t.y+1.94),red)
	# A closed lower prayer hall and raised beacon with no visible fake door.
	var hall := Vector3(1.05,1.14,-2.83)
	_box(court,Vector3(3.37,1.84,3.29),hall+Vector3(0,0.94,0),lime)
	for z in [-1.69,1.69]:
		for x in [-1.65,-0.54,0.54,1.65]:
			_box(court,Vector3(0.16,1.92,0.16),hall+Vector3(x,0.98,z),red)
		_box(court,Vector3(3.53,0.22,0.24),hall+Vector3(0,1.91,z),red)
	for x in [-1.06,0,1.06]:
		_crown_lattice(court,hall+Vector3(x,1.04,1.71),0.70,0.92,red)
	_crown_roof(court,hall+Vector3(0,2.03,0),4.31,4.05,0.82,roof_tile,gold)
	var tower := Vector3(5.39,3.36,-3.43)
	var widths := [3.22,2.63,1.80]
	var elev := 0.0
	for n in widths.size():
		var w: float = widths[n]
		var h: float = [2.30,1.88,1.37][n]
		var pos := tower+Vector3(0,elev,0)
		_box(court,Vector3(w*0.82,h,w*0.82),pos+Vector3(0,h*0.50,0),lime)
		for side in [-1.0,1.0]:
			for x in [-1.0,1.0]:
				_box(court,Vector3(0.165,h,0.16),pos+Vector3(x*w*0.425,h*0.50,side*w*0.425),red)
			_box(court,Vector3(w*0.94,0.19,0.16),pos+Vector3(0,h,side*w*0.43),red)
		_crown_lattice(court,pos+Vector3(0,h*0.55,w*0.435),w*0.48,h*0.63,red)
		if n==0 or n==1:
			# Hanging amber fixtures are sheltered under the first two eaves.
			for x in [-1.0,1.0]:
				var l := pos+Vector3(x*w*0.49,h-0.43,w*0.53)
				_box(court,Vector3(0.018,0.35,0.020),l+Vector3(0,0.27,0),_metal)
				_cyl(court,l,0.112,0.104,0.26,_lantern_core,8)
				_cyl(court,l+Vector3(0,0.145,0),0.09,0.14,0.09,red,8)
		_crown_roof(court,pos+Vector3(0,h+0.06,0),w+0.92,w+0.80,0.63 if n<2 else 0.81,roof_tile,gold)
		elev += h+0.45
	var finial := tower+Vector3(0,elev+0.42,0)
	_cyl(court,finial,0.016,0.115,0.63,gold,8)
	_oval(court,finial+Vector3(0,0.29,0),Vector3(0.125,0.13,0.125),gold,10)
	_batch_basic(court)


static func _crown_lattice(court: Node3D, p: Vector3, w: float, h: float, timber: Material) -> void:
	_box(court,Vector3(w,h,0.056),p,_lantern_core)
	for n in [-1.0,-0.33,0.33,1.0]:
		_box(court,Vector3(0.045,h+0.06,0.085),p+Vector3(n*w*0.5,0,0.031),timber)
	for n in [-1.0,0.0,1.0]:
		_box(court,Vector3(w+0.055,0.048,0.085),p+Vector3(0,n*h*0.5,0.031),timber)


static func _crown_roof(court: Node3D,p: Vector3,w: float,d: float,h: float,tile: Material,coping: Material) -> void:
	# Light four-sided roof. Discrete fine rim and a little metallic edge
	# catch light from the dock; layers still read without global shadow maps.
	var sheet := SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hem := SurfaceTool.new()
	hem.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Vector2(w,d)*0.5
	var corners := [Vector3(-half.x,0,half.y),Vector3(half.x,0,half.y),
		Vector3(half.x,0,-half.y),Vector3(-half.x,0,-half.y)]
	for side in 4:
		var a: Vector3=corners[side]
		var b: Vector3=corners[(side+1)%4]
		for i in 8:
			var t:=float(i)/8.0
			var tt:=float(i+1)/8.0
			var at0:=a.lerp(b,t)
			var bt0:=a.lerp(b,tt)
			for row in 3:
				var f0:=float(row)/3.0
				var f1:=float(row+1)/3.0
				var aa:=_crown_slope(at0,t,f0,h)+p
				var bb:=_crown_slope(bt0,tt,f0,h)+p
				var cc:=_crown_slope(at0,t,f1,h)+p
				var dd:=_crown_slope(bt0,tt,f1,h)+p
				tri(sheet,aa,cc,bb)
				tri(sheet,bb,cc,dd)
				if row==0:
					tri(hem,aa,bb,aa-Vector3.UP*0.098)
					tri(hem,bb,bb-Vector3.UP*0.098,aa-Vector3.UP*0.098)
	_surface(court,sheet,tile,"SweptNivaleTiles")
	_surface(court,hem,coping,"CopperEaveCoping")


static func _crown_slope(p: Vector3,t: float,f: float,h: float) -> Vector3:
	return p*(1.0-0.91*f)+Vector3.UP*(h*pow(f,1.70)+pow(absf(t*2-1),4)*0.27*(1.0-f)*(1.0-f))


## The summit sheet shows a tattered striped flag to the left of the ring,
## with the belt and winnings displayed together rather than loose set dressing.
static func _champions_corner(root: Node3D) -> void:
	var corner := Node3D.new()
	corner.name = "ChampionsCorner"
	root.add_child(corner)
	var bronze := BearCrag._finish(Color(0.64,0.43,0.19),0.57)
	bronze.metallic = 0.63
	var red := BearCrag._finish(Color(0.27,0.071,0.058),0.89)
	var timber := Mats.dark_wood()
	var mast := Vector3(-7.22,0,2.85)
	_box(corner,Vector3(0.63,0.43,0.67),mast+Vector3.UP*0.21,Mats.stone())
	_box(corner,Vector3(0.15,3.57,0.16),mast+Vector3.UP*1.78,timber)
	_cyl(corner,mast+Vector3(0,3.57,0),0.048,0.11,0.25,bronze,8)
	var wool := ShaderMaterial.new()
	wool.shader = Shader.new()
	wool.shader.code = CHAMPION_WOOL
	var flag := SurfaceTool.new()
	flag.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		for j in 5:
			var u := float(i)/14
			var v := float(j)/5
			var du := 1.0/14.0
			var dv := 1.0/5.0
			for uv: Vector2 in [Vector2(u,v),Vector2(u+du,v+dv),Vector2(u+du,v),Vector2(u,v),Vector2(u,v+dv),Vector2(u+du,v+dv)]:
				flag.set_uv(uv)
				var h := 1.13*(1.0-uv.x*0.32)
				var notch := smoothstep(0.79,1.0,uv.x)*0.14*(1.0-absf(uv.y*2.0-1.0))
				flag.add_vertex(mast+Vector3(0.10+uv.x*2.31-notch,3.44-uv.y*h-0.23*uv.x,-0.08+uv.x*0.36))
	_surface(corner,flag,wool,"StripedChallengeFlag")
	var cloth := corner.get_node("StripedChallengeFlag") as MeshInstance3D
	cloth.extra_cull_margin = 0.42
	for y in [2.34,3.39]:
		_box(corner,Vector3(0.25,0.055,0.19),Vector3(mast.x+0.018,y,mast.z-0.075),bronze)
	# Small timekeeper's bell and honor board beside the original trophy stand.
	# Feet are off the east side of the flagstone runway.
	var bell := Vector3(7.76,1.78,2.11)
	_box(corner,Vector3(0.60,0.34,0.65),bell+Vector3(0,-1.61,-0.16),Mats.stone())
	_box(corner,Vector3(0.13,1.84,0.17),bell+Vector3(0,-0.72,-0.19),timber)
	_box(corner,Vector3(0.48,0.13,0.45),bell+Vector3(0,0.24,0),timber)
	_cyl(corner,bell,0.113,0.205,0.31,bronze,12)
	_cyl(corner,bell+Vector3(0,-0.16,0),0.205,0.226,0.063,bronze,12)
	_oval(corner,bell+Vector3(0,-0.235,0),Vector3(0.050,0.068,0.050),bronze,9)
	var board := bell + Vector3(-0.09,-0.68,0.035)
	_box(corner,Vector3(0.90,0.38,0.075),board,red)
	_box(corner,Vector3(0.95,0.033,0.083),board+Vector3(0,0.19,0),bronze)
	_box(corner,Vector3(0.95,0.033,0.083),board+Vector3(0,-0.19,0),bronze)
	var crest := Label3D.new()
	crest.name = "TitlePlaque"
	crest.text = "SUMMIT\nCHAMPION"
	crest.pixel_size = 0.0031
	crest.font_size = 40
	crest.outline_size = 0
	crest.modulate = Color("#dbb678")
	crest.position = board+Vector3(0,0,0.046)
	corner.add_child(crest)
	# Honey purse from the summit prop sheet. The roots stay outside
	# the approach, and these pots are dressing, never duplicate pickups.
	var glaze := BearCrag._finish(Color(0.43,0.201,0.088),0.72)
	var amber := BearCrag._finish(Color(0.68,0.32,0.039),0.39)
	for jar: Vector4 in [Vector4(6.43,0.27,0.08,0.34),Vector4(7.16,0.26,0.34,0.32),Vector4(6.85,0.20,0.69,0.26)]:
		var center := Vector3(jar.x,jar.y,jar.z)
		var size := jar.w
		_oval(corner,center,Vector3(size,jar.y*0.94,size),glaze,12)
		_cyl(corner,center+Vector3.UP*jar.y*0.81,size*0.62,size*0.54,0.105,glaze,12)
		_cyl(corner,center+Vector3.UP*(jar.y*0.81+0.048),size*0.57,size*0.51,0.028,amber,12)
		_oval(corner,center+Vector3(-size*0.19,jar.y*0.49,size*0.88),Vector3(0.038,0.119,0.028),amber,8)
	_batch_basic(corner)


const CHAMPION_WOOL := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
void vertex() {
	float u = UV.x;
	float travel = TIME * 3.6 - u * 6.4;
	VERTEX.z += u * (0.19 * sin(travel) + 0.065 * cos(travel*1.78 + UV.y*2.3));
	VERTEX.y += u * 0.055 * sin(travel*0.79);
}
void fragment() {
	float fold = 0.5 + 0.5 * cos(TIME*3.6 - UV.x*6.4 + UV.y*0.35);
	float stripe = step(0.50,fract(UV.y*2.5 + 0.035*sin(UV.x*11.1)));
	float warp = sin(UV.x*463.0)*cos(UV.y*251.0);
	float fibre = warp * (1.0-smoothstep(0.5,2.2,max(fwidth(UV.x*463.0),fwidth(UV.y*251.0))));
	float scuff = 0.93 + 0.07*cos(UV.x*23.5 + UV.y*11.4) + 0.055*fibre;
	ALBEDO = mix(vec3(0.36,0.106,0.080),vec3(0.71,0.62,0.47),stripe) * (0.83+0.18*fold)*scuff;
	ROUGHNESS = 0.94;
	SPECULAR = 0.20;
}
"""


static func _ring_approach(root: Node3D) -> void:
	# The original ring kit includes stairs; place individual snow-crusted
	# tread stones in the apron, low enough not to lift a hoof.
	for j in 3:
		var at := Vector3(-0.10,0.016,11.10+float(j)*0.73)
		for i in 3:
			var p := at+Vector3((i-1)*0.63,0,sin(i*2.1+j)*0.077)
			var stone := _box(root,Vector3(0.58+0.06*cos(j+i),0.082,0.39),p,Mats.stone())
			stone.rotation.y = sin(i*1.65+j)*0.15


static func _sign(root: Node3D, at: Vector3) -> void:
	var pole := Node3D.new()
	pole.name = "PrivateGymSign"
	pole.position = at
	pole.rotation.y = -0.13
	root.add_child(pole)
	for x in [-0.66,0.66]:
		_box(pole,Vector3(0.12,1.37,0.15),Vector3(x,0.68,0),Mats.dark_wood())
	for j in 3:
		var board := _box(pole,Vector3(1.73-0.055*j,0.31,0.12),Vector3(0,0.72+j*0.305,0.088),Mats.wood())
		board.rotation.z = (j-1)*0.024
	var text := Label3D.new()
	text.text = "BEAR’S CAVE\n– KEEP OUT –\nPRIVATE GYM"
	text.font_size = 41
	text.pixel_size = 0.0048
	text.outline_size = 1
	text.modulate = Color(0.12,0.070,0.033)
	text.position = Vector3(0,1.023,0.154)
	pole.add_child(text)


static func _supply_crate(root: Node3D, p: Vector3, size: float) -> void:
	var center := p+Vector3.UP*size*0.48
	_box(root,Vector3(size,size*0.96,size*0.86),center,Mats.wood())
	for x in [-0.45,0.45]:
		_box(root,Vector3(0.082,size,0.084),center+Vector3(x*size,0,size*0.44),Mats.dark_wood())
	var bar := _box(root,Vector3(size*0.085,size*1.12,0.062),center+Vector3(0,0,size*0.45),Mats.dark_wood())
	bar.rotation.z = 0.85


static func _weight_rack(root: Node3D, p: Vector3) -> void:
	for x in [-0.87,0.87]:
		_box(root,Vector3(0.21,0.96,0.50),p+Vector3(x,0.45,0),Mats.dark_wood())
	for y in [0.34,0.83]:
		_box(root,Vector3(1.89,0.13,0.51),p+Vector3(0,y,-0.02),Mats.wood())
		for i in 2:
			_barbell(root,p+Vector3((i-0.5)*0.88,y+0.16,0.01),0.72,0.126+i*0.018)


static func _barbell(root: Node3D, p: Vector3, length: float, disc: float) -> void:
	var bar := _cyl(root,p,0.035,0.035,length,_metal,8)
	bar.rotation.z = PI*0.50
	for s in [-1.0,1.0]:
		for n in 2:
			var plate := _cyl(root,p+Vector3((length*0.44-0.077*n)*s,0,0),disc*(1-0.07*n),disc*(1-0.07*n),0.066,_metal,10)
			plate.rotation.z = PI*0.50


static func _bough(root: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	var d := b-a
	var cylinder := _cyl(root,(a+b)*0.5,r*0.75,r,d.length()*1.06,Mats.dark_wood(),6)
	cylinder.basis=Basis(Quaternion(Vector3.UP,d.normalized()))


static func _drift(root: Node3D, p: Vector3, x: float, z: float) -> void:
	var cap := _oval(root,p,Vector3(x,0.041,z),_snow,9)
	cap.rotation.y = sin(p.x*0.89+p.z)*0.47


static func _oval(root: Node3D, p: Vector3, radius: Vector3, mat: Material, sides: int) -> MeshInstance3D:
	var geo := SphereMesh.new()
	geo.radius = 1.0
	geo.height = 2.0
	geo.radial_segments = sides
	geo.rings = 3
	geo.material = mat
	var model := MeshInstance3D.new()
	model.mesh = geo
	model.position = p
	model.scale = radius
	root.add_child(model)
	return model


static func _cyl(root: Node3D, p: Vector3, top: float, bottom: float, h: float, mat: Material, sides: int) -> MeshInstance3D:
	var geo := CylinderMesh.new()
	geo.top_radius = top
	geo.bottom_radius = bottom
	geo.height = h
	geo.radial_segments = sides
	geo.rings = 0
	geo.material = mat
	var intent := MeshInstance3D.new()
	intent.mesh = geo
	intent.position = p
	root.add_child(intent)
	return intent


static func _box(root: Node3D, dim: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	return Architecture._box(root,dim,at,mat)


static func _token(st: SurfaceTool, at: Vector3, r: float, t: float, w: float) -> void:
	for i in 8:
		var a:=TAU*i/8.0+w
		var b:=TAU*(i+1)/8.0+w
		var pa:=at+Vector3(cos(a)*r,0,sin(a)*r)
		var pb:=at+Vector3(cos(b)*r,0,sin(b)*r)
		var ap:=pa+Vector3.UP*t
		var bp:=pb+Vector3.UP*t
		tri(st,ap,bp,at+Vector3.UP*t)
		tri(st,pb,ap,pa)
		tri(st,pb,bp,ap)


static func _spike(st: SurfaceTool, p: Vector3, d: Vector3, radius: float) -> void:
	for i in 6:
		var a := TAU*i/6.0
		var b := TAU*(i+1)/6.0
		var pa := p+Vector3(cos(a)*radius,0,sin(a)*radius)
		var pb := p+Vector3(cos(b)*radius,0,sin(b)*radius)
		var ma := pa.lerp(d,0.45)
		var mb := pb.lerp(d,0.45)
		tri(st,pa,pb,ma);tri(st,pb,mb,ma);tri(st,ma,mb,d)


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)


# Primitive gym props are static. Keep roughly one draw per finish instead of
# one per plank, weight, or snow tuft. The cave and summit are separate bounds.
static func _batch_basic(root: Node3D) -> void:
	var by_material := {}
	for child in root.get_children():
		if not (child is MeshInstance3D and child.mesh is PrimitiveMesh) or child.name == "HangingCanvasPunchbag":
			continue
		var mat: Material = child.get_active_material(0)
		if not by_material.has(mat):
			by_material[mat] = []
		by_material[mat].append(child)
	for mat: Material in by_material:
		var parts: Array = by_material[mat]
		if parts.size() < 2:
			continue
		var surfaces := SurfaceTool.new()
		surfaces.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: MeshInstance3D in parts:
			surfaces.append_from(part.mesh,0,part.transform)
			root.remove_child(part)
			part.free()
		var merged := MeshInstance3D.new()
		merged.mesh = surfaces.commit()
		merged.material_override = mat
		merged.name = "BatchedSummitDressing"
		root.add_child(merged)


static func _surface(root: Node3D, st: SurfaceTool, mat: Material, label: String) -> void:
	st.generate_normals()
	var inst := MeshInstance3D.new()
	inst.name = label
	inst.mesh = st.commit()
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)


const GATE_OAK := """
shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p3;
void vertex(){p3=VERTEX;}
void fragment(){
	float strip=floor((p3.x+0.004)/0.44);
	float stain=fract(sin(strip*19.18+10.3)*918.1);
	float warp=sin(p3.y*7.4+p3.x*6.2+strip)*0.018;
	vec3 grain=texture(grain_tex,vec2(p3.y*0.32+stain, (p3.x+warp)*2.83+stain)).rgb;
	float endgrain=smoothstep(0.1,0.92,abs(sin(p3.y*4.1+p3.x*0.7+strip)));
	vec3 oak=mix(vec3(0.17,0.088,0.041),vec3(0.43,0.246,0.128),0.31+0.43*stain);
	ALBEDO=mix(oak,grain*vec3(0.87,0.79,0.66),0.55)*(0.88+0.14*endgrain);
	ROUGHNESS=0.92;
	SPECULAR=0.16;
}
"""


const STONE := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool bump_enabled = false;
varying highp vec3 local_pos;
varying vec3 up_normal;
float hash(vec3 p) {
	p=fract(p*0.31831+vec3(0.23,0.19,0.13))*17.0;
	return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}
float noise3(vec3 p) {
	vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
vec2 gradient(sampler2D tex,vec2 p) {
	vec2 xy=texture(tex,p).rg*2.0-1.0;
	return xy*vec2(1,-1)/sqrt(max(0.22,1.0-dot(xy,xy)));
}
vec3 relief_normal(vec3 s,vec3 base,float h) {
	vec3 dx=dFdx(s),dy=dFdy(s);
	vec3 rx=cross(dy,base),ry=cross(base,dx);
	float det=dot(dx,rx);
	vec3 bump=(rx*dFdx(h)+ry*dFdy(h))*(sign(det)/max(abs(det),0.00008));
	float strength=1.0/(1.0+0.85*length(bump));
	return normalize(base-bump*strength);
}
void vertex() { local_pos=VERTEX; up_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL); }
void fragment() {
	highp vec3 p=local_pos;
	float strata=noise3(p*vec3(1.85,3.35,1.49));
	float coarse=noise3(p*0.70);
	float shingle = noise3(p*vec3(2.7,0.47,2.45));
	float strike = p.x*0.52+p.z*0.41;
	float bed = p.y*2.0 + strike*1.08 + strata*1.14 + shingle*0.71;
	float joint_mask=smoothstep(0.26,0.78,coarse);
	float seam=(1.0-smoothstep(0.033,max(0.105,fwidth(bed)*1.22),abs(fract(bed)-0.51)))*joint_mask;
	float ledge=(1.0-smoothstep(0.071,0.26,abs(fract(bed)-0.66)))*joint_mask;
	float fault_lane=abs(fract(p.x*0.33+p.z*0.45-p.y*0.47+coarse*0.67)-0.55);
	float cleavage=(1.0-smoothstep(0.025,0.18,fault_lane))*smoothstep(0.49,0.77,shingle);
	float rind=smoothstep(0.4,0.78,shingle)*(0.43+coarse*0.57);
	float outer=clamp(COLOR.r*1.95,0.0,1.0);
	float normal_y=abs(up_normal.y);
	float exposed_shelf=smoothstep(0.21,0.73,COLOR.r+(coarse-0.48)*0.23);
	float wind_shadow=smoothstep(0.18,0.81,normal_y + (shingle-0.47)*0.38+(coarse-0.51)*0.31);
	float snow=wind_shadow*exposed_shelf*smoothstep(1.96,4.15,p.y)*smoothstep(0.21,0.78,coarse*0.64+strata*0.43);
	float melt=(1.0-snow)*exposed_shelf*(1.0-smoothstep(0.42,0.86,normal_y))*smoothstep(0.44,0.80,shingle);
	vec3 weights=pow(abs(up_normal),vec3(3.2));
	weights/=max(dot(weights,vec3(1)),0.001);
	vec3 sample_p=p*vec3(.57,.68,.63)+vec3(coarse*.50,shingle*.22,strata*.16+coarse*.29);
	vec3 grain=texture(rock_tex,sample_p.zy).rgb*weights.x+texture(rock_tex,sample_p.xz).rgb*weights.y
		+texture(rock_tex,sample_p.xy).rgb*weights.z;
	vec3 slate=mix(vec3(0.165,0.201,0.237),vec3(0.445,0.443,0.425),strata*0.52+coarse*0.38+rind*0.13);
	vec3 inner=mix(vec3(0.11,0.077,0.057),vec3(0.34,0.265,0.211),strata*0.72+coarse*0.22);
	vec3 patina=mix(vec3(0.97,1.03,1.10),vec3(1.10,1.02,0.88),rind);
	vec3 layered=mix(inner,slate*patina,outer)*(0.80+strata*0.23-seam*0.30-cleavage*0.20+ledge*0.13)
		*mix(vec3(0.69),grain*1.46,0.75)*(1.0-melt*0.16);
	vec3 snow_grain=texture(snow_tex,p.xz*0.80).rgb;
	vec3 frost=mix(vec3(0.62,0.72,0.78),vec3(0.84,0.88,0.90),wind_shadow);
	ALBEDO=mix(layered,mix(frost,snow_grain,0.26)*(0.93+0.11*coarse),snow);
	if(bump_enabled){
		vec2 x=gradient(rock_normal,sample_p.zy), y=gradient(rock_normal,sample_p.xz), z=gradient(rock_normal,sample_p.xy);
		vec3 signs=sign(up_normal);
		vec3 bend=vec3(0,x.y,x.x*signs.x)*weights.x + vec3(y.x,0,y.y*signs.y)*weights.y + vec3(z.x*signs.z,z.y,0)*weights.z;
		bend-=up_normal*dot(up_normal,bend);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(bend*(0.46+0.13*outer-snow*0.30),0)).xyz);
	}
	float chips=(strata*0.075+ledge*0.104-seam*0.13-cleavage*0.069)*(1.0-snow*0.90);
	NORMAL=relief_normal(VERTEX,normalize(NORMAL),chips);
	ROUGHNESS=clamp(0.90+snow*0.05-melt*0.26-cleavage*0.075+ledge*0.028,0.60,0.96);
	SPECULAR=0.17+melt*0.11;
}
"""

# Frozen vertical gutters should read like layers of trapped ice, not the
# same triplanar stone as the walls. Opaque PBR, no screen texture or refraction.
const ICE_LAMINAE := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
varying highp vec3 p3;
varying vec3 n3;
void vertex(){p3=VERTEX;n3=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	highp vec3 p=p3;
	float flow=sin(p.x*5.7+p.z*2.5+sin(p.y*1.83)*0.54);
	float strain=cos(p.x*12.5+p.z*7.19-p.y*0.28+flow*0.81);
	float white=smoothstep(0.12,0.95,flow*0.46+strain*0.17+0.46);
	float chalk=smoothstep(0.23,0.77,abs(n3.y))*smoothstep(-0.63,0.89,strain);
	float tiny=sin(p.x*44.0+p.z*43.0+p.y*21.0)*sin(p.y*41.0-p.z*48.0);
	float frosted=smoothstep(0.43,0.83,white*0.74+chalk*0.46+tiny*0.07);
	float facing=abs(dot(normalize(NORMAL),normalize(VIEW)));
	float thick=pow(1.0-clamp(facing,0.0,1.0),2.2);
	vec3 core=mix(vec3(0.16,0.315,0.40),vec3(0.31,0.47,0.52),white);
	ALBEDO=mix(core,vec3(0.66,0.76,0.78),frosted*0.71+thick*0.22);
	ROUGHNESS=mix(0.43,0.77,clamp(frosted+white*0.19,0.0,1.0));
	SPECULAR=0.39-frosted*0.22;
}
"""


const ARENA_PATINA := """
shader_type spatial;
render_mode cull_disabled,diffuse_burley;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool is_belt = false;
varying highp vec3 model_pos;

void vertex() { model_pos = VERTEX; }

void fragment() {
	highp vec3 p = model_pos;
	vec3 c = texture(albedo_tex, UV).rgb;
	float value = max(max(c.r,c.g),c.b);
	float amber = c.r-c.b;
	float stain = 0.52+0.25*sin(dot(p,vec3(25.9,14.5,-13.15)))+
		0.18*sin(dot(p,vec3(-47.1,32.3,19.4)));
	float fibre = 0.5+0.5*sin(p.x*410.0+p.z*87.0+0.56*sin(p.z*39.0));
	float wood_age = 0.78+0.15*stain+0.075*fibre;
	if (is_belt) {
		// The low support is oak; the bright warm embossing on the
		// existing atlas is brass. Preserve the sculpt and dark straps.
		float relief = smoothstep(0.39,0.56,p.y) * smoothstep(0.17,0.45,value)
			* smoothstep(0.065,0.195,amber) * (1.0-smoothstep(0.36,0.53,abs(p.x)));
		vec3 glaze = c*mix(vec3(0.75,0.70,0.62),vec3(0.97,0.84,0.64),stain);
		vec3 brass = max(c,vec3(0.11,0.062,0.019))*mix(vec3(0.71,0.54,0.42),vec3(1.0,0.87,0.67),stain);
		ALBEDO = mix(glaze,brass,relief);
		ROUGHNESS = mix(0.87,0.47+0.15*stain,relief);
		METALLIC = 0.56*relief;
	} else {
		// Leave the rope colour and silhouette intact. Worn wood gets
		// chalky grain, and shaded areas of canvas stay tan under frost.
		float pale = smoothstep(0.50,0.77,value);
		float cold = 1.0-smoothstep(0.039,0.185,amber);
		float powder = pale*cold;
		float rim = smoothstep(0.49,0.86,max(abs(p.x),abs(p.z)));
		vec3 scuffed = c*mix(vec3(wood_age*0.86,wood_age*0.77,wood_age*0.68),
			vec3(0.92,0.85,0.74),smoothstep(0.36,0.64,value));
		vec3 hoar = c*vec3(0.83,0.90,0.94);
		ALBEDO = mix(scuffed, hoar, powder*(0.65+rim*0.31));
		ROUGHNESS = 0.8+clamp(0.13*powder,0.0,0.1);
	}
}
"""
