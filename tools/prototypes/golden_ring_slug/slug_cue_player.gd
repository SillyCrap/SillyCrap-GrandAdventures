extends AudioStreamPlayer
## Call after the encounter advances. Bind the cue on the Music bus once.
## Pause/resume at the same sample region when the cave goes empty.
func sync_to_encounter(seconds: float, room_active: bool) -> void:
	if seconds < 0.0:
		if playing:
			stop()
		return
	if not room_active:
		if playing:
			stream_paused = true
		return
	if not playing:
		stream_paused = false
		play(maxf(0.0, seconds))
	elif stream_paused:
		stream_paused = false
		seek(maxf(0.0, seconds))
