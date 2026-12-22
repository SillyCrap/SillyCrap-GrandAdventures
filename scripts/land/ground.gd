extends RefCounted
## The land as numbers: a grid of heights, and beside it how much of each thing lies there (0..1): "road", "wet", "snow", "green",
## "scree", "mud", "ash", "flow" (where water gathers).

var from := Vector2.ZERO                  # the corner with the smallest x and z
var step := 2.0
var w := 0
var d := 0
var h := PackedFloat32Array()
var lies := {}
var holes := PackedByteArray()            # 1 where the ground's open (a cave's mouth)


func _init(from_ := Vector2.ZERO, size := Vector2(100, 100), step_ := 2.0) -> void:
	from = from_; step = step_; w = int(size.x / step) + 1; d = int(size.y / step) + 1; h.resize(w * d); holes.resize(w * d)


func box() -> Rect2: return Rect2(from, Vector2(w - 1, d - 1) * step)
func spot(i: int) -> Vector2: return from + Vector2(i % w, i / w) * step


func layer(name: String) -> PackedFloat32Array:
	if not lies.has(name): var a := PackedFloat32Array(); a.resize(w * d); lies[name] = a
	return lies[name]


func read(a: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x - from.x) / step, 0.0, w - 1.001); var fz := clampf((z - from.y) / step, 0.0, d - 1.001); var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j; var k := j * w + i
	return lerpf(lerpf(a[k], a[k + 1], u), lerpf(a[k + w], a[k + w + 1], u), v)


## How high it is, exactly as it's drawn (each square's two triangles).
func height(x: float, z: float) -> float:
	var fx := clampf((x - from.x) / step, 0.0, w - 1.001); var fz := clampf((z - from.y) / step, 0.0, d - 1.001); var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j; var k := j * w + i
	if u + v <= 1.0: return h[k] + (h[k + 1] - h[k]) * u + (h[k + w] - h[k]) * v
	return h[k + w + 1] + (h[k + w] - h[k + w + 1]) * (1.0 - u) + (h[k + 1] - h[k + w + 1]) * (1.0 - v)


func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - step, z) - height(x + step, z), step * 2.0, height(x, z - step) - height(x, z + step)).normalized()


## How steep: a rise over a run (1 is 45 degrees).
func steep(x: float, z: float) -> float:
	return Vector2(height(x + step, z) - height(x - step, z), height(x, z + step) - height(x, z - step)).length() / (step * 2.0)


## The same land, on a grid [k] times coarser or finer.
func again(step_: float) -> RefCounted:
	var it = load("res://scripts/land/ground.gd").new(from, Vector2(w - 1, d - 1) * step, step_)
	for i in it.h.size(): var p: Vector2 = it.spot(i); it.h[i] = read(h, p.x, p.y)
	for q in lies:
		var a: PackedFloat32Array = it.layer(q)
		for i in a.size(): var p: Vector2 = it.spot(i); a[i] = read(lies[q], p.x, p.y)
		it.lies[q] = a
	return it
