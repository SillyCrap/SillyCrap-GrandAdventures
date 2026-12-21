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
	hero.global_position = hall.to_global(Vector3(5,4,4))
	friend.global_position = hall.to_global(Vector3(5,0,6))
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
	_check(player.playing and player.bus == &"Music" and is_equal_approx(player.volume_db,-15.0), "P2 triggers the music independently")
	if player.stream:
		_check(player.stream.loop and absf(player.stream.get_length()-68.571429)<.01, "Original 32-bar loop imports")
	local.remote = false
	player._update_audio(1.0, [local,second])
	_check(is_equal_approx(player.volume_db,-15.0), "Two local seats don't stack the volume")
	hero.global_position += Vector3(0,-25,0)
	friend.global_position += Vector3(0,0,25)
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
	hall.free()
	hero.free()
	friend.free()
	await create_timer(0.15).timeout
	quit(int(failed))
