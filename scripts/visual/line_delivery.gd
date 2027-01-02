extends RefCounted
## Animal calls carry translated text. Use the recording's duration and
## individual call accents, with rests and stresses suggested by the line.
## Pulse frequency, mouth range, nod and sideways tilt in radians.
const STYLE := {
	"stiffles": Vector4(4.2, .85, .047, .052),
	"larry": Vector4(7.2, .98, .056, .082),
	"carl": Vector4(4.1, .74, .033, .066),
	"belton": Vector4(3.6, .87, .052, .017),
	"alf": Vector4(3.4, .68, .023, .049),
	"casey": Vector4(4.0, .88, .035, .101),
	"cheeks": Vector4(6.8, 1., .078, .024),
	"walter": Vector4(5.7, .97, .051, .061),
	"ram": Vector4(4.4, .77, .048, .025),
	"ralph": Vector4(6.4, .94, .052, .074),
	"gomez": Vector4(3.9, .82, .041, .049),
	"cat_frantic": Vector4(6.9, .92, .065, .042),
	"super_slug": Vector4(3.1, .77, .031, .069),
	"rat": Vector4(5.6, .79, .047, .043),
	"ratkid": Vector4(7.4, .95, .071, .083),
	"chick": Vector4(7.1, .89, .062, .077),
	"badger": Vector4(4.1, .81, .044, .022),
	"badger_patrol": Vector4(4.6, .85, .051, .019),
	"yak": Vector4(3., .78, .035, .022),
	"medusa": Vector4(3.65, .74, .027, .072),
	"jui_herder": Vector4(3.75, .64, .025, .025),
	"mayor_chuanshan": Vector4(3.55, .81, .048, .019),
	"cat_honey": Vector4(5.9, .77, .046, .063),
	"bear": Vector4(3.3, .93, .055, .018),
	"queenbee": Vector4(6.2, .83, .038, .064),
	"professor_chan_temporal_molter_face_fidget": Vector4(4.8, .68, .035, .023),
	"marty_mcfly_temporal_drifter_face_fidget": Vector4(6.1, .73, .041, .061),
}
var style: Vector4
var tone := .15
var _ends := PackedFloat32Array()
var _shapes := PackedFloat32Array()
var _duration := 0.


func prepare(key: String, text: String) -> void:
	style = STYLE.get(key, Vector4(4.6, .78, .035, .04))
	var line := text.strip_edges().to_lower()
	tone = -.9 if line.ends_with("?") else (1. if line.ends_with("!") else .15)
	_ends.clear()
	_shapes.clear()
	_duration = 0.
	for i in mini(256, line.length()):
		var letter := line[i]
		var width := 1.
		var shape := .47
		if letter in ".,!?…:;—\n":
			shape = 0.
			width = 2.7 if letter in ",:;—" else 3.8
			if i == line.length() - 1: width = .65
		elif letter in " \t":
			shape = 0.
			width = .72
		elif letter in "mbp":
			shape = 0.
			width = 1.18
		elif letter in "aeiouy":
			shape = 1. if letter in "ao" else .82
			width = 1.44
		_duration += width
		_ends.append(_duration)
		_shapes.append(shape)


## Smooth boundaries between letters. A comma has a silent interior.
## Sampling is independent of frame count and can seek backward when a
## late voice receipt changes the duration.
func articulation(u: float) -> float:
	if _ends.is_empty(): return 0.
	var at := clampf(u, 0., 1.) * _duration
	var i := mini(_ends.bsearch(at), _ends.size() - 1)
	var start := _ends[i - 1] if i else 0.
	var finish := _ends[i]
	var v := _shapes[i]
	if at - start < .34:
		return lerpf(_shapes[i - 1] if i else 0., v, smoothstep(-.34, .34, at - start))
	if finish - at < .34:
		return lerpf(v, _shapes[i + 1] if i + 1 < _shapes.size() else 0., smoothstep(-.34, .34, at - finish))
	return v


## Mouth, pitch, yaw, roll. The existing modifier owns the blend envelope.
func sample(t: float, length: float, phase: float, audible: float) -> Vector4:
	var u := clampf(t / maxf(.075, length), 0., 1.)
	var shape := articulation(u)
	var wave := TAU * t * style.x
	var pulse := .5 + .5 * sin(wave + .39 * sin(wave * .47 + phase))
	var mouth := style.y * shape * (.43 + .56 * pulse) * (.78 + .22 * audible)
	var lead := sin(PI * clampf(t / minf(.35, length * .6), 0., 1.))
	var finish := smoothstep(.39, .79, u) * (1. - smoothstep(.79, 1., u))
	var side := -1. if sin(phase) < 0. else 1.
	var nod := style.z * (.67 * lead + .31 * shape + .24 * sin(t * style.x * 1.53) + tone * finish)
	var turn := .028 * cos(phase) * (1. - 1.36 * finish)
	var lean := style.w * side * (.54 * lead + (.86 if tone < 0. else -.37) * finish)
	return Vector4(mouth, nod, turn, lean)
