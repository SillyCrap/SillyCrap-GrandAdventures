extends SceneTree
## Local Preview 23 geometry regression, not the complete game. Extracts the
## Summit Camp terrain equations and the nearby route walls, runs the exact
## ferry arrival routine on test bodies, and compares the old and split guard.
## Run: godot --headless --fixed-fps 60 --path . --script tools/prototypes/summit_camp_guard_audit.gd
## Geographic crop only. Art, NPCs, live Pet input, handheld, and camera are not in this fixture.
class High:
	extends RefCounted
	var terrain
	static var _noise:FastNoiseLite
	const X0 := -260.0
	const X1 := 260.0
	const Z0 := -1000.0
	const Z1 := -240.0                   # (where the town's terrain ends: the seam)
	const STEP := 4.0
	const TRAIL_W := 3.4                 # half the trail's width
	## the trail: (x, z, height) - from the camp's north edge up to the peak
	const TRAIL := [Vector3(0, -191, 13), Vector3(14, -232, 18), Vector3(70, -262, 27), Vector3(130, -290, 35),
		Vector3(150, -335, 43), Vector3(95, -372, 52), Vector3(20, -392, 60), Vector3(-55, -405, 67),
		Vector3(-90, -418, 69), Vector3(-140, -452, 76), Vector3(-158, -508, 86), Vector3(-120, -552, 95),
		Vector3(-50, -570, 102), Vector3(-8, -576, 104),
		Vector3(118, -612, 106), Vector3(150, -650, 114), Vector3(132, -705, 125), Vector3(70, -735, 135),
		Vector3(-10, -748, 143), Vector3(-62, -758, 147),
		Vector3(-110, -770, 152), Vector3(-160, -805, 160), Vector3(-140, -855, 171), Vector3(-75, -880, 181),
		Vector3(-20, -896, 189), Vector3(0, -908, 192)]

	const PADS := {
		"lantern_pass": [-82.0, -418.0, 69.0, 24.0],
		"spire_a": [-8.0, -576.0, 104.0, 9.0],
		"spire_b": [55.0, -594.0, 105.0, 8.0],
		"spire_c": [118.0, -612.0, 106.0, 9.0],
		"monastery": [-75.0, -762.0, 148.0, 22.0],
		"bear_peak": [0.0, -925.0, 192.0, 26.0],
		"mine_gate": [-178.0, -800.0, 160.0, 9.0],                       # the jadeite mine's mouth, by the rockfall
		"gloom": [-205.0, -905.0, 172.0, 28.0],                          # Mount Gloom, where the mine comes out
	}
	## the gorges between the spires (the trail jumps them by rope bridge): [from pad, to pad]
	const GORGES := [["spire_a", "spire_b"], ["spire_b", "spire_c"]]
	const PEAK := Vector3(0.0, 192.0, -925.0)   # the Bear's Peak: the top of everything


	static func noise() -> FastNoiseLite:
		if _noise == null:
			_noise = FastNoiseLite.new(); _noise.seed = 71; _noise.frequency = 0.012; _noise.fractal_octaves = 4
		return _noise


	func height_at(x: float, z: float) -> float:
		var t := clampf((-z - 240.0) / 690.0, 0.0, 1.0)
		var h := 18.0 + t * 175.0 + noise().get_noise_2d(x, z) * 34.0 + absf(noise().get_noise_2d(x * 0.4 + 300.0, z * 0.4)) * 30.0
		h -= smoothstep(170.0, 255.0, absf(x)) * 150.0                            # the mountain falls away at its sides
		h += _eastern_summits(x, z)
		h -= smoothstep(-940.0, -995.0, z) * 160.0                               # and beyond the peak
		if z > -300.0 and terrain:                                                # the seam: into the town's terrain
			var k := smoothstep(-300.0, -244.0, z)
			h = lerpf(h, terrain.ground_y(x, -240.0), k)
		return shape(x,z,h)


	static func _eastern_summits(x: float, z: float) -> float:
		if x < 123.0 or x > 255.0:
			return 0.0
		var p := Vector2(x, z)
		var relief := 0.0
		for i in 2:
			var c := Vector2(198.0, -482.0) if i == 0 else Vector2(198.0, -772.0)
			var d := p - c
			var u := (d.x + d.y * (0.26 if i == 0 else -0.24)) / 58.0
			var v := d.y / (66.0 if d.y < 0.0 else 72.0)
			var radial := sqrt(u * u + v * v)
			if radial >= 1.0:
				continue
			var wedges := 0.95 + 0.10 * sin(atan2(v, u) * 5.0 + float(i) * 0.75)
			var knife := pow(maxf(0.0, 1.0 - radial * wedges), 0.84)
			var falloff := 1.0 - smoothstep(0.72, 1.0, radial)
			var rock := noise().get_noise_2d(x * 2.1 + 74.0, z * 2.2)
			relief += (knife * (118.0 if i == 0 else 150.0) + rock * 17.0 * radial) * falloff
		return relief * smoothstep(123.0, 144.0, x) * (1.0 - smoothstep(238.0, 255.0, x))


	static func shape(x: float, z: float, h: float) -> float:
		if z > -186.0:
			return h
		var p := Vector2(x, z)
		for key in PADS:                                                          # flat ground for the places
			var pd: Array = PADS[key]
			var dd := p.distance_to(Vector2(pd[0], pd[1]))
			if dd < pd[3] * 1.7:
				var k := 1.0 - smoothstep(pd[3], pd[3] * 1.7, dd)
				if dd < pd[3]:
					return pd[2]
				h = lerpf(h, pd[2], k)
		for g in GORGES:                                                          # the gorges: deep, between the spires
			var a: Array = PADS[g[0]]; var b: Array = PADS[g[1]]
			var pa := Vector2(a[0], a[1]); var pb := Vector2(b[0], b[1])
			var tt := clampf((p - pa).dot(pb - pa) / (pb - pa).length_squared(), 0.0, 1.0)
			var dg := p.distance_to(pa.lerp(pb, tt))
			var inside: bool = p.distance_to(pa) > a[3] + 1.0 and p.distance_to(pb) > b[3] + 1.0
			if inside and dg < 16.0:
				h = minf(h, lerpf(a[2], b[2], tt) - 48.0 * (1.0 - smoothstep(6.0, 16.0, dg)))
		var best := INF; var ty := 0.0
		for i in TRAIL.size() - 1:
			if _bridged(i):
				continue
			var a2 := Vector2(TRAIL[i].x, TRAIL[i].y); var b2 := Vector2(TRAIL[i + 1].x, TRAIL[i + 1].y)
			var t2 := clampf((p - a2).dot(b2 - a2) / (b2 - a2).length_squared(), 0.0, 1.0)
			var dd2 := p.distance_to(a2.lerp(b2, t2))
			if dd2 < best:
				best = dd2; ty = lerpf(TRAIL[i].z, TRAIL[i + 1].z, t2)
		if best < TRAIL_W * 3.2:
			h = lerpf(h, ty, 1.0 - smoothstep(TRAIL_W, TRAIL_W * 3.2, best))
		return h


	static func _bridged(i: int) -> bool:
		return TRAIL[i].y == -576 and TRAIL[i + 1].y == -612

class Low:
	extends RefCounted
	var floors:Array=[]
	var noise:=FastNoiseLite.new()
	const CHASM_Z0:float=-112.
	const CHASM_Z1:float=-125.
	func _init()->void:
		noise.seed = 9
		noise.frequency = .018
		noise.fractal_octaves = 4
	func height_at(x:float,z:float)->float:
		var nf:=_nearest(x,z)
		var h:=_raw_height_near(x,z,nf)
		if nf[0] <= 0.0:
			# Summit Camp floor has a square north edge. Bring the hidden
			# terrain up to just below that floor in the open trail mouth.
			if is_equal_approx(nf[1],13.0) and z >= -190.0 and z < -184.75 and x > -6.0 and x < 8.5:
				var across := smoothstep(-6.0,-2.5,x) * (1.0-smoothstep(5.0,8.5,x))
				var seam := 1.0-smoothstep(-190.0,-184.75,z)
				h=lerpf(h,12.94,across*seam)
			return h
		return High.shape(x,z,h)
	func ground_y(x:float,z:float)->float:
		var fx:=floorf((x+220.)/2.5)
		var x0:float=fx*2.5-220.
		return lerpf(height_at(x0,-240.),height_at(x0+2.5,-240.),(x-x0)/2.5)
	const STEP := 2.5                    # metres between grid points (the collision's)
	const SUB := 2                      # the mesh you see is finer: this many per step
	const X0 := -220.0                  # (out west past Jade Valley: the honey bog)
	const X1 := 160.0
	const Z0 := -240.0
	const Z1 := 110.0
	const TOWN_Z := -26.0               # south of this: town hills; north: the climb's cliffs
	const LOOKOUT_Z := 62.0             # south of this the land drops to the valley
	const VALLEY_Y := -21.0



	func _nearest(x: float, z: float) -> Array:
		var best_sq := INF; var y := 0.0
		for f in floors:
			var dx := maxf(maxf(f[0] - x, x - f[2]), 0.0)
			var dz := maxf(maxf(f[1] - z, z - f[3]), 0.0)
			var d_sq := dx * dx + dz * dz
			if d_sq == 0.0: # the first overlapping floor won ties before too
				return [0.0, f[4]]
			if d_sq < best_sq:
				best_sq = d_sq; y = f[4]
		return [sqrt(best_sq), y]


	func _raw_height_near(x: float, z: float, nf: Array) -> float:
		var dist: float = nf[0]
		var floor_y: float = nf[1]
		if dist <= 0.0:
			return floor_y - 1.2                                                  # (tucked under the floor)
		if absf(x) < 12.5 and z < CHASM_Z0 and z > CHASM_Z1:
			return -40.0                                                          # the chasm: a long way down
		var n := noise.get_noise_2d(x, z)                                        # -1..1
		var h: float
		if z > TOWN_Z:
			# hills round the town: a soft rise, lumpy, then steep mountainsides from ~45 m out
			var edge := 40.0 + n * 14.0                                          # (where the hills turn to mountain wanders)
			var soft := 12.0 * pow(smoothstep(0.0, 40.0, dist), 1.2)
			var steep := 48.0 * smoothstep(edge, edge + 55.0, dist)
			var ridges := absf(noise.get_noise_2d(x * 2.3, z * 2.3)) * 10.0 * smoothstep(20.0, 60.0, dist)
			h = floor_y + soft + steep + ridges + n * 4.0 * smoothstep(0.0, 8.0, dist) + 1.6 * smoothstep(0.0, 2.0, dist)
			if z > LOOKOUT_Z:                                                     # down to the valley beyond the lookout
				var fall := smoothstep(LOOKOUT_Z, LOOKOUT_Z + 30.0, z)
				h = lerpf(h, VALLEY_Y + n * 2.0 + 30.0 * smoothstep(60.0, 120.0, absf(x)), fall)
		else:
			# the climb: sheer cliffs from the path's edge up past the old wall tops, then the mountains
			var cliff := pow(smoothstep(1.0, 9.0, dist), 0.7)                 # (steep, but a face with some depth to it)
			if z > -44.0 and x < 0.0:
				cliff = pow(smoothstep(3.2, 10.0, dist), 0.7)                              # (room for the terrace's mountain path)
			h = floor_y + (34.0 - floor_y) * cliff + 45.0 * smoothstep(10.0, 90.0, dist) + n * 6.0 * smoothstep(2.0, 12.0, dist)
		return h

class Ferry:
	extends Node3D
	var stops:Array=[Vector3(58.,32.15,-79.),Vector3(2.,30.,-172.)]
	var lands:Array=[Vector3(58.,32.,-68.5),Vector3(4.,13.,-171.)]
	var at_stop:int=0
	var flying:float=1.0
	var _dock_age:float=0.
	var body:Node3D
	var cradle:Node3D
	var riders:Array=[]
	var cooldown:float
	func _face(stop: int) -> float:
		var d: Vector3 = stops[1 - stop] - stops[stop]
		return atan2(d.x, d.z)


	func _land() -> void:
		flying = -1.0
		at_stop = 1 - at_stop
		position = stops[at_stop]
		rotation = Vector3(0, _face(at_stop), 0)
		_dock_age = 0.0
		if body:
			body.rotation.y = PI   # smooth visual reversal after physics has docked
			cradle.rotation.y = body.rotation.y
		for i in riders.size():                                             # off, onto the ground beside it
			var p = riders[i][0]
			if is_instance_valid(p):
				p.frozen = false
				p.remove_meta("dolphin_ride")
				# Distinct landing marks on the existing platform; don't drop
				# both players into the same random half-square.
				var seat := (riders[i][1] as Vector3) if riders.size()>1 else Vector3.ZERO
				var foot := global_basis.x * (seat.x*.73) + global_basis.z * (seat.z*.76)
				p.global_position = lands[at_stop] + foot + Vector3.UP*.6
		riders.clear()
		cooldown = 4.0                                                        # (time to get off; then back it goes)

class Walker:
	extends CharacterBody3D
	var frozen:=true
	func build(width:float,height:float)->Walker:
		var solid:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=Vector3(width,height,width)
		solid.shape=box
		solid.position.y=height*.5
		add_child(solid)
		collision_layer=2
		collision_mask=1
		floor_snap_length=.60
		floor_max_angle=deg_to_rad(50.)
		return self

const LINE := [Vector2(4,-171),Vector2(1.0,-184),Vector2(.14,-190.4),Vector2(1.7,-196),Vector2(14,-232),Vector2(70,-262),Vector2(74,-264)]
var scene:=Node3D.new()
var old:StaticBody3D
var west:StaticBody3D
var east:StaticBody3D
var ticks:=0
func _initialize()->void:
	call_deferred("run")

func box(title:String,a:Vector3,b:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=title
	body.position=(a+b)*.5
	var cs:=CollisionShape3D.new()
	var m:=BoxShape3D.new()
	m.size=b-a
	cs.shape=m
	body.add_child(cs)
	scene.add_child(body)
	return body

func crop(name_:String,x0:float,z0:float,x1:float,z1:float,step:float,h:Callable)->void:
	var a:=HeightMapShape3D.new()
	a.map_width=roundi((x1-x0)/step)+1
	a.map_depth=roundi((z1-z0)/step)+1
	var points:=PackedFloat32Array()
	for j in a.map_depth:
		for i in a.map_width:
			points.append(h.call(x0+i*step,z0+j*step))
	a.map_data=points
	var body:=StaticBody3D.new()
	body.name=name_
	body.position=Vector3((x0+x1)*.5,0.,(z0+z1)*.5)
	var cs:=CollisionShape3D.new()
	cs.shape=a
	cs.scale=Vector3(step,1,step)
	body.add_child(cs)
	scene.add_child(body)

func walk(w:Walker,dst:Vector2,label_:String)->String:
	var dt:=1./60.
	var held:=0
	var away:=INF
	var recent:Dictionary={}
	for i in 2200:
		await physics_frame
		var d:=dst-Vector2(w.position.x,w.position.z)
		if d.length()<.095:
			return ""
		w.velocity.x=d.normalized().x*3.5
		w.velocity.z=d.normalized().y*3.5
		w.velocity.y-=30.*dt
		w.move_and_slide()
		ticks+=1
		if d.length()>=away-.004:
			held+=1
		else:
			held=0
			recent.clear()
		for idx in w.get_slide_collision_count():
			var c:=w.get_slide_collision(idx).get_collider() as Node
			if c: recent[c.name]=true
		away=d.length()
		if held>=25 or w.position.y<5.0:
			var hit:=",".join(recent.keys())
			print(label_," STOP at ",w.position," contacts=",hit)
			return hit if not hit.is_empty() else "no contact"
	return "timeout"

func run()->void:
	root.add_child(scene)
	var low:=Low.new()
	low.floors=[
		[-12.,-150.,12.,-125.,8.4],[-12.,-158.,12.,-150.,10.],[-12.,-166.,12.,-158.,11.5],[-12.,-190.,12.,-166.,13.]
	]
	var high:=High.new();high.terrain=low
	crop("TownHeightfield",-20.,-240.,85.,-160.,2.5,low.height_at)
	crop("UpperHeightfield",-24.,-280.,88.,-240.,4.,high.height_at)
	box("SummitCampFloor",Vector3(-12,-20,-190),Vector3(12,13,-166))
	box("CampWestSide",Vector3(-16,-20,-190),Vector3(-12,232,-150))
	box("CampEastSide",Vector3(12,-20,-190),Vector3(16,232,-150))
	box("CampBackWest",Vector3(-16,-20,-194),Vector3(-3,32,-190))
	box("CampBackEast",Vector3(5,-20,-194),Vector3(16,32,-190))
	old=box("OldContinuousWorldEdge",Vector3(-235,-60,-250),Vector3(170,300,-235))
	west=box("Preview23WestFlank",Vector3(-235,-60,-250),Vector3(10,300,-235))
	east=box("Preview23EastFlank",Vector3(57,-60,-250),Vector3(170,300,-235))
	west.collision_layer=0;east.collision_layer=0
	var boat:=Ferry.new();scene.add_child(boat)
	var large:=Walker.new().build(1.1,1.75);scene.add_child(large)
	var small:=Walker.new().build(.9,1.17);scene.add_child(small)
	for i in 3:await physics_frame
	boat.riders=[[large,Vector3.ZERO]]
	boat._land()
	assert(not large.frozen and large.position.is_equal_approx(Vector3(4,13.6,-171)))
	for p:Vector2 in LINE.slice(1,4):
		var hit:=await walk(large,p,"old guard")
		assert(hit.is_empty())
	var historical:=await walk(large,LINE[4],"old guard")
	if historical.is_empty():
		historical=await walk(large,LINE[5],"old guard")
	assert(historical.contains("OldContinuousWorldEdge"))
	old.collision_layer=0;west.collision_layer=1;east.collision_layer=1
	boat.at_stop=0
	boat.riders=[[large,Vector3(-1.42,.35,-.82)],[small,Vector3(1.42,.35,.82)]]
	boat._land()
	var starting:=[large.position,small.position]
	assert(large.position.distance_to(small.position)>1.8)
	for k in 2:
		var hero:Walker=[large,small][k]
		hero.position=starting[k]
		hero.velocity=Vector3.ZERO
		for direction in 2:
			var path:Array=[LINE.slice(1),LINE.duplicate()][direction].duplicate()
			if direction==1:path.reverse()
			for p:Vector2 in path:
				p.x+=(-.66 if k==0 else .66)
				var hit:=await walk(hero,p,"Preview23 %s route %s"%[k,direction])
				if not hit.is_empty():
					quit(3)
					return
		print("PASS both directions from rider offset ",starting[k])
	var space:=scene.get_world_3d().direct_space_state
	for p in [Vector3(7,65,-236),Vector3(62,65,-236)]:
		var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.BACK*2,p+Vector3.FORWARD*4)
		ray.collision_mask=1
		var h:=space.intersect_ray(ray)
		assert(not h.is_empty() and str(h.collider.name).begins_with("Preview23"))
	print("PASS: old wall reproduced, Preview 23 gap cleared in both directions, flank barriers still solid; ",ticks," physics ticks.")
	quit()
