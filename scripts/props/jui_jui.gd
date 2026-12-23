extends Node3D
class_name JuiGrove
## Jui jui bushes, scattered over the land round town. They're Ja-Wu's: wander too close and
## he comes at you with his stick. Now and then a gust shakes a berry loose and the wind carries it off;
## where it lands, it lies (see PowerUp). Most jui jui are just berries. A bad jui jui does things to you.

const SPOTS := [Vector2(24.4, 38.0), Vector2(18.4, 32.0), Vector2(-26.0, 47.6), Vector2(20.0, 51.8), Vector2(-36.6, 50.0),
	Vector2(-6.6, -24.0), Vector2(-27.0, 60.8)]
const HEIGHT := 1.7                 # a bush, this tall
const GUARD := 4.5                  # come this close to one and the herder's after you

var bushes: Array = []              # Vector3s, where they stand (on the ground)
var nodes: Array = []
var wind := Vector3(1, 0, 0.3).normalized()     # which way the gusts blow (it turns, slowly)
var _t := 0.0


func build(terrain: Terrain) -> JuiGrove:
	name = "JuiGrove"
	var scene: PackedScene = load("res://assets/models/props/jui_bush.glb") if ResourceLoader.exists("res://assets/models/props/jui_bush.glb") else null
	for i in SPOTS.size():
		var sp: Vector2 = SPOTS[i]
		var at := Vector3(sp.x, terrain.ground_y(sp.x, sp.y) - 0.05, sp.y)
		bushes.append(at)
		var body := StaticBody3D.new()
		body.add_to_group("juibush")
		body.position = at
		var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new(); cyl.radius = 0.45; cyl.height = HEIGHT * 0.6
		cs.shape = cyl; cs.position.y = cyl.height * 0.5
		body.add_child(cs)
		if scene:
			var m: Node3D = scene.instantiate()
			m.scale = Vector3.ONE * HEIGHT
			m.rotation.y = i * 1.9
			Anime.toonify(m)
			body.add_child(m)
		add_child(body)
		nodes.append(body)
	return self


func _process(dt: float) -> void:
	_t += dt
	wind = Vector3(cos(_t * 0.013 + 0.3), 0, sin(_t * 0.013 + 0.3))   # the wind comes round, over minutes
	for i in nodes.size():                                           # the bushes rustle in it
		var b: Node3D = nodes[i]
		var since: float = _t - float(b.get_meta("gust", -99.0))
		var shake := sin(since * 18.0) * 0.12 * exp(-since * 2.5) if since < 2.0 else 0.0
		b.rotation.z = sin(_t * 1.3 + i) * 0.025 + shake
		b.rotation.x = sin(_t * 1.7 + i * 2.0) * 0.02


## The bush nearest [at] (and how far), or [null, INF].
func nearest(at: Vector3) -> Array:
	var best = null; var bd := INF
	for b in bushes:
		var d := Vector2(b.x - at.x, b.z - at.z).length()
		if d < bd:
			bd = d; best = b
	return [best, bd]


## Is [at] in among the jui jui (close enough to upset the herder)?
func guarded(at: Vector3) -> bool:
	return nearest(at)[1] < GUARD


## A gust shakes a bush: it shudders (the berry that comes off is the PowerUp's business).
func gust(bush: Vector3) -> void:
	for b in nodes:
		if b.position.distance_to(bush) < 0.5:
			b.set_meta("gust", _t)
	Sfx.play("whoosh", bush + Vector3.UP, -10.0, randf_range(0.8, 1.1))


## A jui jui, for carrying about (a cat's prize, a stray on the ground).
static func berry_model(size := 0.3) -> Node3D:
	var path := "res://assets/models/props/jui_berry.glb"
	if ResourceLoader.exists(path):
		var m: Node3D = (load(path) as PackedScene).instantiate()
		m.scale = Vector3.ONE * size
		Anime.toonify(m)
		return m
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = size * 0.4; sm.height = size * 0.8
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.75, 0.15, 0.12); sm.material = mat
	mi.mesh = sm
	return mi
