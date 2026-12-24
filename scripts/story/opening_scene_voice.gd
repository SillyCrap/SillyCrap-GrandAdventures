extends Node
## One scoped dialogue lane, using only the owner-requested recorded voice bank.
## Original narrator/ordinary world narration is leased for this scene; stop
## audio and release it on skip, abort, normal end and tree teardown.
const SOURCE := preload("res://scripts/story/opening_voice_lines.gd")
const ROOT := "res://assets/voices/opening/"
var player: AudioStreamPlayer
var narrator: Node
var owns_lane := false
var last_key := ""
var cues := 0

func setup(world: Node) -> void:
	narrator = world.get_node_or_null("Narrator")
	if is_instance_valid(narrator) and narrator.has_method("claim_opening_voice"):
		owns_lane = narrator.claim_opening_voice(self)
	player = AudioStreamPlayer.new()
	player.name = "OpeningDialoguePlayer"
	player.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
	add_child(player)

func cue(speaker: String, line: String) -> float:
	player.stop()
	player.stream = null
	last_key = SOURCE.key_for(speaker,line)
	if last_key.is_empty():
		return 0.0
	var path := ROOT + last_key + ".ogg"
	if not ResourceLoader.exists(path):
		return 0.0
	var rec := load(path) as AudioStream
	if rec == null:
		return 0.0
	player.stream = rec
	cues += 1
	# The existing narrator preference remains the voice master mute.
	var allowed: bool = not is_instance_valid(narrator) or (owns_lane and narrator.speak)
	if allowed:
		player.play()
	return rec.get_length()

func stop_and_release() -> void:
	if is_instance_valid(player):
		player.stop()
		player.stream = null
	if owns_lane and is_instance_valid(narrator) and narrator.has_method("release_opening_voice"):
		narrator.release_opening_voice(self)
	owns_lane = false

func _exit_tree() -> void:
	stop_and_release()
