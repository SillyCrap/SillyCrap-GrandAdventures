extends Node3D
## Stiffles and Larry's place, all of it, put into the game: the wood (stump_wood.gd), the house, the outhouse and the sign
## (stump_house.gd), the yard, and the vines over the way in. level.gd calls install() once the old land and the bog are there.
##
## Keep it a secret. Nothing here goes on the map, nothing out in the bog may give it away, and whatever's added to the yard has
## to stay below the cliffs. tests/stump_wood_qa.gd stands where people stand and looks.

const WOOD := preload("res://scripts/world/stump_wood.gd")
const STUMP := preload("res://scripts/world/stump_house.gd")
const MAKER := preload("res://scripts/buildings/building_maker.gd")
const MOUTH := Vector3(-203.0, WOOD.GATE_Y, -36.1)     # where the ivy hangs
const LID := -13.0                                      # over the crack there's rock you can't see, so nobody flies in

var land: Node3D
var house: Node3D
var privy: Node3D
var sign_: Node3D


static func install(level: Node3D) -> Node3D:
	WOOD._old = func(x: float, z: float) -> float: var new = level.terrain.set_in(x, z); return new.ground_y(x, z) if new != null else level.terrain.height_at(x, z)
	var me = new(); me.name = "StumpHome"; level.add_child(me); me._build(level); return me


## The unseen edges: the ones round the wood, and the old edge of the world with a gap in it where the crack is.
static func edges() -> Array:
	var b := WOOD.BOX; var w := b.position.x; var n := b.position.y; var s := b.end.y
	return [[Vector3(-235, -60, -250), Vector3(-218, 300, -64)], [Vector3(-235, -60, -30), Vector3(-218, 300, 120)], [Vector3(-235, LID, -64), Vector3(-218, 300, -30)],
		[Vector3(w, -60, n), Vector3(w + 5, 300, s)], [Vector3(w, -60, n), Vector3(-218, 300, n + 5)], [Vector3(w, -60, s - 5), Vector3(-218, 300, s)]]


## Something in the yard: [x] and [z] as you'd see it standing at the front door looking out (x to your left, z away from the house).
static func out_front(x: float, z: float) -> Vector3:
	var p := WOOD.HOUSE + Vector3(z, 0, -x); p.y = WOOD.ground_y(p.x, p.z); return p


## The fire in the yard, between the front door and the path: a site in upper_route_checkpoints.gd, like all the others.
const FIRE := Vector3(-275.5, WOOD.FLOOR, -11.5)

static func fire(level):
	for c in level.campfires: if c.get_meta("checkpoint_site", "") == "stump_home": return c
	return null


## Where people sleep: Stiffles in the hay, Larry in his bed, and room for five more on the floor, clear of one another and of the way
## to the door. (As the house has it: +Z is out of the front door.) -1 is the middle of the room.
const BUNKS := [Vector3(-0.65, 0.35, -3.05), Vector3(2.05, 0.65, -2.30), Vector3(-2.35, 0.12, -0.20), Vector3(2.35, 0.12, 0.45), Vector3(-1.85, 0.12, 2.10), Vector3(1.85, 0.12, 2.45), Vector3(-0.9, 0.12, -1.1)]

func bunk(i: int) -> Vector3: return house.to_global(Vector3(0, 0.12, 0.2) if i < 0 else BUNKS[i % BUNKS.size()])


## Which way they're facing there: in, and a bit towards the door.
func bunk_way(i: int) -> Vector3: var to := Vector3(0, 0, 0.9) - (BUNKS[i % BUNKS.size()] as Vector3) * Vector3(1, 0, 1); return (house.global_basis * to).normalized()


func doorway() -> Vector3: return house.to_global(Vector3(0, 0.12, 5.2))


func indoors(at: Vector3) -> bool: var p := house.to_local(at); return Vector2(p.x, p.z).length() < STUMP.WALL and p.y > -0.5 and p.y < 5.0


## A place on the floor with nobody on it, for somebody who turns up while the others are in.
func free_bunk(pets: Array) -> Vector3:
	for i in [2, 3, 4, 5, 6]: if pets.all(func(p): return p.roster_dormant or p.global_position.distance_to(bunk(i)) > 1.35): return bunk(i)
	return doorway() + house.global_basis.z * 3.0


func _build(level: Node3D) -> void:
	land = WOOD.land().build(); land.name = "Wood"; add_child(land); HoneyBog.no_shade(land, -256.0)
	house = STUMP.house(); add_child(house); house.position = WOOD.HOUSE + Vector3(0, 0.05, 0); house.rotation.y = PI * 0.5
	privy = STUMP.privy(); add_child(privy); privy.position = Vector3(WOOD.PRIVY.x, WOOD.ground_y(WOOD.PRIVY.x, WOOD.PRIVY.z), WOOD.PRIVY.z); privy.rotation.y = PI * 0.5 - 0.95
	sign_ = STUMP.sign_(); add_child(sign_); sign_.position = out_front(-8.5, 12.0); sign_.rotation.y = PI * 0.5 + 0.35; sign_.smacked.connect(func(got): if not got.is_empty(): Narrator.tell(self, "home_sign", got[0]))
	var y := yard(); add_child(y); y.position = WOOD.HOUSE; y.rotation.y = PI * 0.5
	_ivy(level)
	var pot = load("res://scripts/props/honey.gd"); if pot: var at: Vector3 = y.to_global(y.get_meta("sockets").pot) if y.is_inside_tree() else y.transform * (y.get_meta("sockets").pot as Vector3); level.add_child(pot.new().build(at, "pot:stump_home"))


# ------------------------------------------------------------------------------------------------- the yard

## The fence they never finished, a table, two signs they haven't thought of anything to put on, and moss and icicles strung from the
## roof to whatever was near. (+Z is away from the front door.)
static func yard() -> Node3D:
	var root := MAKER.own("stump yard", STUMP.ORDER, _draw_yard, 90.0); root.name = "Yard"; return root


static func _draw_yard(s, r: RandomNumberGenerator, _look: Dictionary, _p: Dictionary) -> void:
	var up := func(x: float, z: float) -> float: return WOOD.ground_y(WOOD.HOUSE.x + z, WOOD.HOUSE.z - x) - WOOD.HOUSE.y
	# the fence: all right to begin with
	var line := [Vector2(-13.5, 6.0), Vector2(-13.2, 8.4), Vector2(-12.7, 10.8), Vector2(-11.6, 13.0), Vector2(-9.9, 14.8), Vector2(-7.8, 16.0), Vector2(-5.6, 16.7)]
	for i in line.size():
		var q: Vector2 = line[i]; var y: float = up.call(q.x, q.y); var lean := Vector3(r.randf_range(-0.05, 0.05), 0, r.randf_range(-0.05, 0.05)) * (1.0 + i * 0.6)
		s.beam(Vector3(q.x, y - 0.2, q.y), Vector3(q.x, y + 1.12, q.y) + lean, 0.13, 0.13, "bark"); s.solid(Vector3(0.2, 1.3, 0.2), Vector3(q.x, y + 0.5, q.y))
		if not s.low: s.cushion(Vector2(0.18, 0.18), Vector3(q.x, y + 1.12, q.y) + lean, 0.10)
		if i == line.size() - 1: continue
		var to: Vector2 = line[i + 1]; var ty: float = up.call(to.x, to.y)
		for k in 2:
			var high := 0.42 + 0.46 * k
			if i == 3 and k == 1 or i >= 5: continue                          # (that's when they stopped for lunch)
			var slip := -0.62 if i == 4 and k == 1 else 0.0                   # one end's come down
			s.beam(Vector3(q.x, y + high, q.y), Vector3(to.x, ty + high + slip, to.y), 0.05, 0.13, "wood")
		var mid := (q + to) * 0.5
		if i < 5: s.solid(Vector3(0.14, 1.0, q.distance_to(to)), Vector3(mid.x, (y + ty) * 0.5 + 0.5, mid.y), 0) if absf(q.x - to.x) < 0.7 else null
	var py: float = up.call(-5.0, 15.0)
	for k in 5: s.box(Vector3(2.3, 0.045, 0.14), Vector3(-4.2 + r.randf_range(-0.12, 0.12), py + 0.03 + 0.05 * int(k / 2.0), 14.9 + 0.17 * (k % 2) + r.randf_range(-0.03, 0.03)), "wood", Basis(Vector3.UP, r.randf_range(-0.08, 0.08)))
	s.stand(Vector3(0.36, 0.22, 0.24), Vector3(-3.1, py, 14.2), "wood"); s.beam(Vector3(-3.4, py + 0.24, 14.2), Vector3(-2.86, py + 0.27, 14.2), 0.035, 0.035, "door"); s.box(Vector3(0.09, 0.08, 0.17), Vector3(-2.86, py + 0.27, 14.2), "dark")      # nails, and what they hit them with

	# the table
	s.at = Transform3D(Basis(Vector3.UP, 0.30), Vector3(4.6, up.call(4.6, 11.2), 11.2))
	for x in [-0.62, 0.62]: s.beam(Vector3(x, -0.1, -0.42), Vector3(x, 0.72, 0.18), 0.09, 0.09, "bark"); s.beam(Vector3(x, -0.1, 0.42), Vector3(x, 0.72, -0.18), 0.09, 0.09, "bark")
	for k in 4: s.box(Vector3(1.9 + 0.08 * (k % 2), 0.05, 0.215), Vector3(0.02 * k, 0.75, -0.33 + 0.22 * k), "wood", Basis(Vector3.UP, r.randf_range(-0.012, 0.012)))
	s.solid(Vector3(1.9, 0.78, 0.9), Vector3(0, 0.39, 0)); s.socket("pot", Vector3(0.18, 0.79, 0.02)); s.cushion(Vector2(0.62, 0.62), Vector3(-0.60, 0.77, -0.04), 0.09)
	for q in [[-1.3, 0.3], [1.35, -0.2]]:                                      # and something to sit on
		s.turned(PackedVector2Array([Vector2(0.27, 0), Vector2(0.24, 0.10), Vector2(0.235, 0.42), Vector2(0, 0.43)]), Vector3(q[0], 0, q[1]), "bark", 12); s.cushion(Vector2(0.42, 0.42), Vector3(q[0], 0.43, q[1]), 0.10); s.solid(Vector3(0.44, 0.43, 0.44), Vector3(q[0], 0.21, q[1]))
	s.at = Transform3D.IDENTITY

	# the signs
	for q in [[7.6, 12.6, 1.35, -0.20, 0.72], [9.8, 11.7, 1.0, 0.28, 0.52]]:
		var y: float = up.call(q[0], q[1]); s.at = Transform3D(Basis(Vector3.UP, q[3]) * Basis(Vector3.BACK, 0.07 * signf(q[3])), Vector3(q[0], y, q[1]))
		s.beam(Vector3(0, -0.2, 0), Vector3(0, q[2] + 0.12, 0), 0.09, 0.09, "bark"); s.box(Vector3(q[4] * 1.5, 0.21, 0.05), Vector3(0, q[2] - 0.12, 0.06), "door"); s.box(Vector3(q[4] * 1.42, 0.19, 0.05), Vector3(0.02, q[2] - 0.33, 0.06), "door")
		s.cushion(Vector2(q[4] * 1.5, 0.16), Vector3(0, q[2] - 0.02, 0.05), 0.12); s.solid(Vector3(0.2, 1.2, 0.2), Vector3(0, 0.6, 0)); s.at = Transform3D.IDENTITY

	# a dead tree to tie the other end to
	var sy: float = up.call(-14.5, 3.0); var snag := PackedVector3Array(); for k in 9: snag.append(Vector3(-14.5 + 0.16 * sin(k * 0.8), sy - 0.4 + 0.98 * k, 3.0 + 0.12 * sin(k * 1.3 + 1.0)))
	STUMP._root(s, snag, PackedFloat32Array([0.58, 0.42, 0.36, 0.34, 0.32, 0.30, 0.27, 0.24, 0.10]), 1.5); s.solid(Vector3(0.7, 7.0, 0.7), Vector3(-14.5, sy + 3.4, 3.0))
	STUMP._root(s, PackedVector3Array([Vector3(-14.4, sy + 4.4, 3.0), Vector3(-13.7, sy + 5.0, 3.5), Vector3(-13.2, sy + 5.9, 3.8)]), PackedFloat32Array([0.17, 0.12, 0.05]), 1.0); s.cushion(Vector2(0.5, 0.5), Vector3(-14.4, sy + 7.45, 3.1), 0.2)

	# moss, and ice, on a rope
	_garland(s, r, Vector3(-5.0, 3.6, 1.6), Vector3(-14.3, sy + 5.2, 3.2), 1.5); _garland(s, r, Vector3(4.8, 3.7, 1.8), Vector3(17.2, up.call(18.5, 11.5) + 3.3, 10.6), 1.7); _garland(s, r, Vector3(-14.4, sy + 6.2, 3.0), Vector3(-2.0, 6.6, -1.0), 1.6)
	if s.low: return
	for k in 60:                                                               # last year's grass, where it's poking through
		var a: float = r.randf() * TAU; var far: float = r.randf_range(7.4, 13.0); var q := Vector2(sin(a), cos(a)) * far
		if absf(q.x) < 2.6 and q.y > 0.0: continue
		var foot := Vector3(q.x, up.call(q.x, q.y) - 0.02, q.y)
		for i in 5: s.leaf(foot + Vector3(r.randf_range(-0.06, 0.06), 0, r.randf_range(-0.06, 0.06)), foot + Vector3(r.randf_range(-0.22, 0.22), r.randf_range(0.18, 0.46), r.randf_range(-0.22, 0.22)), 0.016, "straw")


static func _garland(s, r, a: Vector3, b: Vector3, sag: float) -> void:
	var n := 6 if s.low else 28; var pts := PackedVector3Array(); for i in n + 1: var t := float(i) / n; pts.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	s.tube(pts, 0.022, "rope", 4)
	if s.low: return
	var many := int(a.distance_to(b) * 11.0)
	for k in many:
		var t: float = (k + r.randf()) / many; var at := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t) + 0.01, 0); var long: float = r.randf_range(0.07, 0.30) * (0.6 + 0.4 * sin(t * 40.0))
		s.hang(at.y, 0.03, 0.5)
		if k % 6 == 0: s.turned(PackedVector2Array([Vector2(0.0, -long * 0.9), Vector2(0.016, -long * 0.35), Vector2(0.020, 0)]), at, "ice", 5)
		else:
			for i in 2: s.leaf(at + Vector3(0, 0, 0), at + Vector3(r.randf_range(-0.05, 0.05), -long, r.randf_range(-0.05, 0.05)), 0.026, "moss" if k % 3 else "straw")
		s.unhang()


# ------------------------------------------------------------------------------------------------- the way in

const IVY := preload("res://scripts/props/ivy.gd")

## Nothing to see here: ivy down the cliffs behind the bog, in four places. One of them has nothing behind it.
func _ivy(level: Node3D) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5
	var rock := func(p: Vector3) -> Vector3:                                  # how far out the cliff comes, at that height
		var x := -196.0
		while x > -216.0:
			if maxf(WOOD.ground_y(x, p.z) if x < -198.5 else -99.0, level.terrain.height_at(x, p.z)) > p.y: return Vector3(x, p.y, p.z)
			x -= 0.2
		return Vector3(-216.0, p.y, p.z)
	var foot := func(p: Vector3) -> float: return maxf(level.terrain.height_at(p.x + 1.0, p.z), -32.4)
	for q in [[MOUTH.z, 7.6, -23.6, true], [-57.5, 4.4, -24.5, false], [-68.0, 2.6, -26.5, false], [-79.5, 3.8, -23.5, false]]:
		var tops := PackedVector3Array(); var many := int(q[1] * (11.0 if q[3] else 7.0))
		for k in many:
			var u: float = (k + r.randf()) / many * 2.0 - 1.0; var z: float = q[0] + u * q[1]; var y: float = q[2] - 2.6 * u * u + r.randf_range(-0.9, 0.7); var top: Vector3 = rock.call(Vector3(0, y, z)) + Vector3(0.12, 0, 0)
			if q[3] and top.x < -204.2: top = Vector3(-203.4 + 0.55 * (k % 3) - 0.12 * absf(z - MOUTH.z), minf(y, -24.4 + r.randf_range(-0.5, 0.5)), z)      # (off the stone that's stuck in it)
			tops.append(top)
		add_child(IVY.hang("bog %d" % roundi(q[0]), tops, rock, {"foot": foot, "gap": Vector2(0.0, 0.45) if q[3] else Vector2(0.2, 3.0), "leaf": 0.30, "far": 75.0}))


# ------------------------------------------------------------------------------------------------- what the narrator makes of it

var _tick := 0.0
var _where := {}                                    # each player's pet: "in" the house, in the "privy", in the "yard" (or the wood), "out"

func _ready() -> void:
	var w = get_node_or_null("/root/Wind"); if w: w.rooms.append(self)


func _exit_tree() -> void:
	var w = get_node_or_null("/root/Wind"); if w: w.rooms.erase(self)


func _process(dt: float) -> void:
	_tick -= dt
	if _tick > 0.0: return
	_tick = 0.25
	for p in get_tree().get_nodes_in_group("pet"):
		if not p.controlled or p.dozing: continue
		var at: Vector3 = p.global_position; var now := "in" if indoors(at) else "privy" if at.distance_to(privy.global_position + Vector3(0, 0.6, 0)) < 1.15 else "yard" if at.x < MOUTH.x - 1.5 and WOOD.has(at.x, at.z) else "out"
		var was: String = _where.get(p, ""); _where[p] = now
		if was == "" or was == now: continue
		if now == "privy": Narrator.tell(self, "home_privy", p)
		elif was == "in": Narrator.tell(self, "home_out", p)
		elif now == "out" and was == "yard" and at.distance_to(MOUTH) < 14.0: Narrator.tell(self, "home_ivy", p)
		elif now == "yard" and was == "out" and at.distance_to(MOUTH) < 14.0: Narrator.tell(self, "home_again", p)
