extends Node3D
## What there is behind one of Wonderland's five doors (docs/wonderland.md): each is a place of its own, and really is behind its door, in the rock.
## wonder_doors.gd makes them, shows them only while there's somebody to see them, and asks them about their air. A room says what's in it and what it does when nobody's looking.
## In metres from the middle of the hollow, like everything down here.

const THINGS := preload("res://scripts/world/wonder_things.gd")
const LIFE := preload("res://scripts/world/wonder_life.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
## The rooms' own light (Wonderland's two suns don't get in).
const LAYER := 1 << 3

var place: Node3D                        # wonderland.gd
var door := ""
var box := AABB()                        # you're in there if you're in this
var spot := Vector3.ZERO                 # where whoever it's all for will be, once there's somebody (Dot's, the quests)
var air := {"mist": Color(0.08, 0.05, 0.05), "gloom": 0.35, "light": Color(0.9, 0.7, 0.55), "near": 8.0, "far": 70.0, "curve": 0.9}
var body: StaticBody3D
signal solved(by: Node3D)                # the hard work's done (Dot's: this is when there's somebody to meet)
var done := false
var _r := RandomNumberGenerator.new()


## The subclass: what's in it.
func build(w: Node3D) -> Node3D: place = w; body = StaticBody3D.new(); body.name = "Floors"; body.add_to_group("land"); add_child(body); _make(); lit(self); return self
func _make() -> void: pass

func solve(by: Node3D) -> void:
	if done: return
	done = true; solved.emit(by)

## What a camera in here breathes (Wonderland's own is wonderland.gd's air()).
var _sky: Environment
func breath() -> Environment:
	if _sky == null:
		var e := Environment.new(); _sky = e; e.background_mode = Environment.BG_COLOR; e.background_color = air.mist; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = air.light; e.ambient_light_energy = air.gloom; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_ACES
		e.fog_enabled = true; e.fog_mode = Environment.FOG_MODE_DEPTH; e.fog_light_color = air.mist; e.fog_light_energy = 1.0; e.fog_depth_begin = air.near; e.fog_depth_end = air.far; e.fog_depth_curve = air.curve; e.fog_density = 0.95; e.fog_sky_affect = 1.0
	return _sky

static func lit(n: Node) -> void:
	for v in [n] + n.find_children("*", "VisualInstance3D", true, false):
		if v is Light3D: v.light_cull_mask = LAYER
		elif v is VisualInstance3D: v.layers = LAYER

func inside(at: Vector3) -> bool: return box.has_point(at - place.global_position)
## Who's in here with it.
func who() -> Array: return LIFE.pets(self).filter(func(p): return inside(p.global_position + Vector3.UP * 0.3))
func nearest(at: Vector3, reach := 99.0) -> Node3D:
	var best: Node3D = null
	for p in who(): var d: float = p.global_position.distance_to(to_global(at)); if d < reach: reach = d; best = p
	return best
## Is anybody looking at that?
func seen(at: Vector3, big := 1.0) -> bool: return place.dread.seen(to_global(at), big) if place and place.dread else false


# ------------------------------------------------------------------------------------------------------- to build with

func solid(size: Vector3, mid: Vector3, turn := Basis.IDENTITY) -> void: var c := CollisionShape3D.new(); c.shape = BoxShape3D.new(); c.shape.size = size; c.transform = Transform3D(turn, mid); body.add_child(c, true)

func lamp(at: Vector3, tint: Color, much: float, reach: float, shadows := false) -> OmniLight3D: var l := OmniLight3D.new(); l.name = "Lamp"; l.position = at; l.light_color = tint; l.light_energy = much; l.omni_range = reach; l.omni_attenuation = 1.2; l.shadow_enabled = shadows and not FINE.lite; add_child(l, true); return l

## A wall, or anything else that's rows of points: [rows] of Vector3, [uvs] the same of Vector2, and how dirty it is there (or nothing). You can bump into it.
func skin(called: String, rows: Array, uvs: Array, paint: Material, dirt := [], hard := true) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var faces := PackedVector3Array()
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			for q in [[i, k], [i, k + 1], [i + 1, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				st.set_color(Color(1, 1, 1, dirt[q[0]][q[1]] if not dirt.is_empty() else 0.3)); st.set_uv(uvs[q[0]][q[1]]); st.add_vertex(rows[q[0]][q[1]]); faces.append(rows[q[0]][q[1]])
	st.generate_normals(); st.generate_tangents(); var m := MeshInstance3D.new(); m.name = called; m.mesh = st.commit(); m.material_override = paint; add_child(m, true)
	if hard: var c := CollisionShape3D.new(); c.name = "Solid" + called; var f := ConcavePolygonShape3D.new(); f.backface_collision = true; f.set_faces(faces); c.shape = f; body.add_child(c, true)
	return m

static var _dust: Texture2D
static func dust() -> Texture2D:
	if _dust == null: var n := FastNoiseLite.new(); n.seed = 9; n.frequency = 0.012; n.fractal_octaves = 4; var t := NoiseTexture2D.new(); t.width = 512; t.height = 512; t.seamless = true; t.generate_mipmaps = true; t.noise = n; _dust = t
	return _dust

## A flame, its foot at [at]: how big.
static var _wax: QuadMesh; static var _fire: ShaderMaterial
static func flame(on: Node3D, at: Vector3, big: float) -> MeshInstance3D:
	if _wax == null: _wax = QuadMesh.new(); _wax.size = Vector2(2, 2); _fire = ShaderMaterial.new(); _fire.shader = load("res://shaders/wonder_candle.gdshader")
	var m := MeshInstance3D.new(); m.name = "Flame"; m.mesh = _wax; m.material_override = _fire; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.position = at + Vector3(0, big * 0.36, 0); m.scale = Vector3.ONE * big; m.visibility_range_end = 90.0; on.add_child(m, true); return m
