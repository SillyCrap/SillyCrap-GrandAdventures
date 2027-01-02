extends Node3D
## Big screen in the Boots and Pants club. Loops the original illustrated
## opening, with quiet positional audio, and only decodes while a local
## player is in or near the club.

const FILM := "res://assets/video/intro.ogv"
const AUDIO := "res://assets/video/intro_screen.ogg"
const SCREEN := Vector2(3.6, 2.025)
const WAKE := 28.0
const SLEEP := 36.0
const REGION_MIN := Vector3(0.0, -1.0, -20.0)
const REGION_MAX := Vector3(52.0, 12.6, 22.0)

var force_active := false
var playing := false
var _viewport: SubViewport
var _player: VideoStreamPlayer
var _audio: AudioStreamPlayer3D
var _picture: MeshInstance3D
var _scan := 0.0
var _glow: OmniLight3D
var _film_available := false
var _failed := false
var _stalled := 0.0
var _last_position := -1.0


func build() -> void:
	name = "ClubBigScreen"
	# Hung in the atrium gap between the boot and the center pants, in front
	# of the lantern string, so the dance floor sees the whole picture.
	position = Vector3(14.85, 7.35, -4.55)
	_frame()
	_picture = MeshInstance3D.new()
	_picture.name = "ClubScreenPicture"
	var quad := QuadMesh.new()
	quad.size = SCREEN
	_picture.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.04, 0.04, 0.05)
	mat.emission_enabled = true
	mat.emission = Color(0.08, 0.07, 0.06)
	mat.emission_energy_multiplier = 0.35
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_picture.material_override = mat
	add_child(_picture)
	_audio = AudioStreamPlayer3D.new()
	_audio.name = "ClubScreenAudio"
	_audio.unit_size = 6.0
	_audio.max_distance = 22.0
	_audio.volume_db = -23.0
	_audio.attenuation_filter_cutoff_hz = 4000.0
	_audio.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	add_child(_audio)
	_glow = OmniLight3D.new()
	_glow.name = "ClubScreenGlow"
	_glow.position = Vector3(0.0, 0.0, 0.8)
	_glow.light_color = Color("#ffd7a0")
	_glow.light_energy = 0.55
	_glow.omni_range = 7.5
	_glow.shadow_enabled = false
	add_child(_glow)
	_glow.hide()
	_film_available = ResourceLoader.exists(FILM, "VideoStream")
	set_process(true)
	_set_active(false)


func _make_viewport() -> void:
	if is_instance_valid(_viewport):return
	_viewport = SubViewport.new()
	_viewport.name = "ClubScreenView"
	_viewport.size = Vector2i(1280, 720)
	_viewport.disable_3d = true
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.handle_input_locally = false
	add_child(_viewport)
	_player = VideoStreamPlayer.new()
	_player.name = "ClubScreenFilm"
	_player.expand = true
	_player.loop = true
	_player.volume_db = -80.0
	_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.finished.connect(_restart_film)
	_viewport.add_child(_player)


func _frame() -> void:
	var wood := _mat(Color("#4c2f24"))
	var gilt := _mat(Color("#bd8b42"))
	_box(Vector3(0.0, 0.0, -0.08), Vector3(SCREEN.x + 0.38, SCREEN.y + 0.38, 0.12), wood)
	_box(Vector3(0.0, SCREEN.y * 0.5 + 0.12, 0.02), Vector3(SCREEN.x + 0.46, 0.10, 0.08), gilt)
	_box(Vector3(0.0, -SCREEN.y * 0.5 - 0.12, 0.02), Vector3(SCREEN.x + 0.46, 0.10, 0.08), gilt)
	_box(Vector3(-SCREEN.x * 0.5 - 0.12, 0.0, 0.02), Vector3(0.10, SCREEN.y + 0.28, 0.08), gilt)
	_box(Vector3(SCREEN.x * 0.5 + 0.12, 0.0, 0.02), Vector3(0.10, SCREEN.y + 0.28, 0.08), gilt)
	var iron := _mat(Color("#373739"))
	_box(Vector3(-1.15, SCREEN.y * 0.5 + 0.42, -0.04), Vector3(0.04, 0.72, 0.04), iron)
	_box(Vector3(1.15, SCREEN.y * 0.5 + 0.42, -0.04), Vector3(0.04, 0.72, 0.04), iron)


func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.62
	return mat


func _box(at: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = mat
	add_child(mesh)


func _process(dt: float) -> void:
	_scan -= dt
	if _scan > 0.0:
		return
	_scan = 0.25
	_set_active(force_active or _someone_near())
	if playing and is_instance_valid(_player) and not _failed:
		_sync_playback()


func _someone_near() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	var game = tree.get_first_node_in_group(&"stiffles_graphics_host")
	var seats: Array = game.players if game and game.is_playing() else []
	var guest_here: bool = game != null and game.guest and game.net != null and game.net.is_guest()
	if guest_here and not seats.is_empty():
		seats = [seats[0]]
	var limit := SLEEP if playing else WAKE
	for seat in seats:
		var pet: Node3D = seat.pet if seat else null
		if not is_instance_valid(pet) or seat.remote or seat.leaving:
			continue
		if (not guest_here and (not pet.controlled or pet.puppet)) or pet.roster_dormant or not pet.is_visible_in_tree():
			continue
		var club := (get_parent() as Node3D).to_local(pet.global_position) if get_parent() is Node3D else pet.global_position
		var margin := 4.0 if playing else 2.0
		if club.distance_squared_to(club.clamp(REGION_MIN, REGION_MAX)) > margin * margin:
			continue
		if to_local(pet.global_position).length() <= limit:
			return true
	return false


func _set_active(active: bool) -> void:
	active = active and _film_available
	if active == playing:return
	playing = active
	_failed = false
	_stalled = 0.
	_last_position = -1.
	if active and DisplayServer.get_name() != "headless":
		_start_film()
	else:
		_stop_film()

func _start_film() -> void:
	var film := load(FILM) as VideoStream
	if film == null:
		_failed=true
		return
	_make_viewport()
	_player.stream = film
	var tex := _viewport.get_texture()
	var mat := _picture.material_override as StandardMaterial3D
	mat.albedo_texture = tex
	mat.albedo_color = Color.WHITE
	mat.emission_texture = tex
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.85
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_glow.show()
	_player.play()

func _sync_playback() -> void:
	var pos := _player.stream_position
	if not _player.is_playing() or is_equal_approx(pos,_last_position):
		_stalled += .25
		if _stalled >= 3.0:
			_failed = true # no repeated decoding or audible soundtrack on a broken screen
			_stop_film()
		return
	_stalled = 0.
	var wrapped := pos < _last_position
	_last_position = pos
	if pos < .05:return
	# Audio is the same bundled film soundtrack, played once through the local
	# spatial listeners and the user's existing music-volume bus.
	if _audio.stream == null and ResourceLoader.exists(AUDIO,"AudioStream"):
		var source := load(AUDIO) as AudioStreamOggVorbis
		if source:
			var track := source.duplicate() as AudioStreamOggVorbis
			track.loop = false
			_audio.stream = track
	if _audio.stream == null:return
	if not _audio.playing:
		_audio.play(pos)
	elif wrapped or absf(_audio.get_playback_position()-pos)>.30:
		_audio.seek(pos)

func _restart_film() -> void:
	if not playing or _failed or not is_instance_valid(_player):return
	_player.play()
	_last_position = -1.
	_audio.stop() # the sync gate restarts sound only after the video advances

func _stop_film() -> void:
	if is_instance_valid(_player):
		_player.stop()
		_player.stream = null
	if is_instance_valid(_audio):
		_audio.stop()
		_audio.stream = null
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(_glow):_glow.hide()
	if _picture and _picture.material_override is StandardMaterial3D:
		var mat := _picture.material_override as StandardMaterial3D
		mat.albedo_texture = null
		mat.emission_texture = null
		mat.albedo_color = Color(0.04, 0.04, 0.05)
		mat.emission = Color(0.08, 0.07, 0.06)
		mat.emission_energy_multiplier = 0.35
	# Free the dormant video target when the last eligible seat leaves.
	if is_instance_valid(_viewport):
		_viewport.queue_free()
		_viewport = null
		_player = null
