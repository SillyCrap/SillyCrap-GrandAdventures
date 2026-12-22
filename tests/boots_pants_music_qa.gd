extends SceneTree

class Hero extends Node3D:
	var controlled := true
	var puppet := false
	var roster_dormant := false

var failed := false

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func _test() -> void:
	if AudioServer.get_bus_index(&"Music") == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,&"Music")
	var hall := Node3D.new()
	root.add_child(hall)
	hall.position = Vector3(103,54.65,-382)
	var player = preload("res://scripts/boots_pants_music.gd").new()
	hall.add_child(player)
	player.set_process(false)
	var hero := Hero.new()
	var friend := Hero.new()
	root.add_child(hero)
	root.add_child(friend)
	hero.global_position = hall.to_global(Vector3(5,4.8,13))
	friend.global_position = hall.to_global(Vector3(5,0,16))
	var local := {"pet":hero,"remote":false,"leaving":false}
	var second := {"pet":friend,"remote":false,"leaving":false}
	player._update_audio(1.0, [])
	_check(player.stream == null and not player.playing, "Silence before entry")
	local.remote = true
	second.leaving = true
	player._update_audio(1.0, [local,second])
	_check(player.stream == null and not player.playing, "Remote and leaving seats shouldn't activate")
	second.leaving = false
	player._update_audio(1.0, [local,second])
	_check(player.playing and AudioServer.get_bus_send(AudioServer.get_bus_index(player.bus)) == &"Music" and is_equal_approx(player.volume_db,-19.0), "P2 triggers the music independently")
	if player.stream:
		_check(player.stream.loop and absf(player.stream.get_length()-68.571429)<.01, "Original 32-bar loop imports")
	local.remote = false
	player._update_audio(1.0, [local,second])
	_check(is_equal_approx(player.volume_db,-19.0) and is_equal_approx(player._filter.cutoff_hz,105.0), "Outdoor seats hear only the bass mix and do not stack")
	_check(player.room_openness(Vector3(18,9.1,0))>.99 and player.room_openness(Vector3(28,9.1,0))==0.0,"Sky lounge is indoors but gorge lookout is outside")
	var start_position: float=player.get_playback_position()
	hero.global_position=hall.to_global(Vector3(5,.15,9.5))
	player._update_audio(.04,[local,second])
	_check(player._filter.cutoff_hz>105.0 and player._filter.cutoff_hz<19000.0, "Doorway transition is smoothed")
	player._update_audio(1.0,[local,second])
	_check(is_equal_approx(player._filter.cutoff_hz,19000.0) and is_equal_approx(player.volume_db,-15.0), "Indoor seat gets the full mix without adding a second stream")
	_check(player.get_playback_position()>=start_position, "Entering does not restart the beat")
	_check(player.room_openness(Vector3(5,4.75,-2))>.99 and player.room_openness(Vector3(5,4.75,13))==0.0, "Upstairs room is inside but its balcony is not")
	hero.global_position=hall.to_global(Vector3(5,0,31.0))
	player._update_audio(1.0,[local])
	var far_gain: float=player.volume_db
	hero.global_position=hall.to_global(Vector3(5,0,27.0))
	player._update_audio(1.0,[local])
	_check(player.volume_db>far_gain+5.0 and player.volume_db<-19.0, "The bass fades in as the player approaches")
	hero.global_position += Vector3(0,-25,0)
	friend.global_position += Vector3(0,0,60)
	player._update_audio(1.0, [local,second])
	_check(not player.playing and player.stream == null, "Music stops after all local seats leave")
	hero.global_position = hall.to_global(Vector3(7,0,-2))
	hero.puppet = true
	hero.controlled = false
	player._update_audio(1.0,[local],true)
	_check(player.playing,"A guest's own rendered player can activate the music")
	if not failed:
		print("Boots & Pants local music playback checks passed")
	player.stop()
	player.stream = null
	var club_bus: StringName=player.bus
	hall.free()
	_check(AudioServer.get_bus_index(club_bus)==-1, "Hall frees its isolated effect bus")
	hero.free()
	friend.free()
	await create_timer(0.15).timeout
	quit(int(failed))
