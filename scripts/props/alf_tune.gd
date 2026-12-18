extends RefCounted

## A real little tune: a pentatonic folk melody, phrase by phrase, with a strummed chord to start each
## phrase. He loops the song, and the whole town can hear it.
const TUNE := [   # [scale step, beats]: four phrases
	[[4, 1], [5, 1], [7, 2], [5, 1], [4, 1], [2, 2], [4, 1], [2, 1], [0, 4]],
	[[2, 1], [4, 1], [5, 2], [7, 1], [9, 1], [7, 2], [5, 1], [4, 1], [5, 4]],
	[[7, 1], [9, 1], [10, 2], [9, 1], [7, 1], [5, 2], [4, 1], [5, 1], [7, 4]],
	[[5, 1], [4, 1], [2, 2], [4, 1], [2, 1], [0, 2], [2, 1], [-1, 1], [0, 4]],
]
const BEAT := 0.28

static func cue(at: Vector3, progress: Dictionary, clock: float) -> bool:
	if clock < progress.get("next_note", 0.0):
		return false
	var ph: int = progress.get("phrase", 0) % TUNE.size()
	var i: int = progress.get("note_i", 0)
	var phrase: Array = TUNE[ph]
	var root := 196.0
	var g := Folk.voice("guitar")
	if i == 0:                                                             # strum the chord
		for k in [0, 2, 4]:
			Sfx.play_stream(g, at + Vector3.UP, -12.0, Synth.note(root, [0, 3, 1, 3][ph] + k) / 196.0 * 0.5)
	var n: Array = phrase[i]
	Sfx.play_stream(g, at + Vector3.UP, -5.0, Synth.note(root, n[0]) / 196.0 * 0.8)
	progress["next_note"] = clock + BEAT * float(n[1])
	i += 1
	if i >= phrase.size():
		i = 0
		progress["phrase"] = ph + 1
	progress["note_i"] = i
	return true
