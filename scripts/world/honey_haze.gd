extends Node3D
## The honey smoke over the bog. It comes out of the bee cave (the owner: "the origin should be from the cave"), sinks, rolls out across
## the lake between the huts, and is gone by the time it's up the banks. Everybody down here's breathing it, which explains a lot.
##
## The cave has a cold (bog_sneeze.gd): breath(0..1) draws the haze back in, and sneeze() sends a thick wave of it down the lake.
## The puffs' ways are worked out once and put in a small picture; honey_haze.gdshader moves them along those, so it costs nothing to run.

const LAND := preload("res://scripts/world/bog_land.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const MOUTH := Vector3(-181.0, -28.4, -134.6)
const MID := Vector3(-181.0, LAND.HONEY, -96.0)      # the ways are kept as metres from here
## Where it goes, from the mouth on (x, z). The first ones are the thickest.
const WAYS := [
	[Vector2(-180.5, -124), Vector2(-177, -112), Vector2(-171.5, -100), Vector2(-168, -88), Vector2(-167.5, -76), Vector2(-170, -62)],
	[Vector2(-182, -124), Vector2(-187.5, -113), Vector2(-190.5, -100), Vector2(-189, -86), Vector2(-186, -74), Vector2(-181, -60)],
	[Vector2(-180, -125), Vector2(-172, -118), Vector2(-165, -110), Vector2(-162, -98), Vector2(-160, -86), Vector2(-154, -72)],
	[Vector2(-183, -125), Vector2(-192, -119.5), Vector2(-200, -108), Vector2(-202, -95), Vector2(-198, -82), Vector2(-196, -66)],
	[Vector2(-181, -122), Vector2(-181, -112), Vector2(-175, -106), Vector2(-171, -93), Vector2(-176, -80), Vector2(-186, -68)],
]
const ALONG := 48                    # points kept of each way
const SECS := 46.0                   # how long a puff takes from the mouth to the far bank

var paint: ShaderMaterial
var _since := 1000.0


static func build() -> Node3D:
	var me = new(); me.name = "HoneyHaze"; me._make(); return me


func _ready() -> void: set_process(_since < 60.0)


func _make() -> void:
	var lite: bool = FINE.lite; paint = ShaderMaterial.new(); paint.shader = _shader(not lite); paint.set_shader_parameter("billow", load("res://assets/textures/weather/smoke_billow.png")); paint.set_shader_parameter("ways", _ways()); paint.set_shader_parameter("mid", MID); paint.set_shader_parameter("secs", SECS)
	var r := RandomNumberGenerator.new(); r.seed = 420; var many := 46 if lite else 120; var quad := QuadMesh.new(); quad.size = Vector2.ONE
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = quad; mm.instance_count = many
	for i in many:
		mm.set_instance_transform(i, Transform3D(Basis(), MID)); mm.set_instance_custom_data(i, Color(r.randf(), (i + 0.5) / many, (i % WAYS.size() + 0.5) / WAYS.size(), r.randf_range(-1.0, 1.0)))
	var m := MultiMeshInstance3D.new(); m.name = "Puffs"; m.multimesh = mm; m.material_override = paint; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-215, -34, -138), Vector3(72, 16, 90)); add_child(m)


## The same shader twice: where there's power for it, the smoke's soft where it meets things.
static var _soft: Shader
static func _shader(soft: bool) -> Shader:
	var plain: Shader = load("res://shaders/honey_haze.gdshader")
	if not soft: return plain
	if _soft == null: _soft = Shader.new(); _soft.code = plain.code.replace("shader_type spatial;", "shader_type spatial;\n#define SOFT")
	return _soft


static var _picture: ImageTexture
static func _ways() -> ImageTexture:
	if _picture: return _picture
	var img := Image.create_empty(ALONG, WAYS.size(), false, Image.FORMAT_RGBAH)
	for w in WAYS.size():
		var line := PackedVector2Array([Vector2(MOUTH.x, MOUTH.z)]); line.append_array(PackedVector2Array(WAYS[w])); var c := Curve2D.new()
		for i in line.size(): var slope := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) / 6.0; c.add_point(line[i], -slope, slope)
		var long := c.get_baked_length()
		for i in ALONG:
			var t := float(i) / (ALONG - 1); var p := c.sample_baked(t * long); var over := maxf(LAND.ground_y(p.x, p.y), LAND.HONEY) - LAND.HONEY
			var up := lerpf(MOUTH.y - LAND.HONEY, 0.9, smoothstep(0.0, 0.16, t)) + minf(over, 2.5) * 0.7
			img.set_pixel(i, w, Color(p.x - MID.x, up, p.y - MID.z, long * t))
	_picture = ImageTexture.create_from_image(img); return _picture


## The cave breathing in, 0..1.
func breath(k: float) -> void: paint.set_shader_parameter("breath", k)


func sneeze() -> void: _since = 0.0; paint.set_shader_parameter("since", 0.0); set_process(true)


func _process(dt: float) -> void:
	_since += dt; paint.set_shader_parameter("since", _since)
	if _since > 60.0: set_process(false)
