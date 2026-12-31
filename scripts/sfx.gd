extends Node
## Sound (an autoload, "Sfx"). Every effect plays in 3D from where it happens (so surround setups put it in
## the right speaker), and anything with weight also sends a deep rumble to the Sub bus: a low-passed,
## boosted boom that gives pops, landings and impacts their bass. Ambience follows the weather: wind that
## rises and falls with the gusts, storm howl in the big ones.
##   Sfx.play("pop", at, -4.0, 1.1, 0.5)   name, where, volume (dB), pitch, bass (0 none .. 1 a big thump)
## Names with variants ("snow_step" -> snow_step_1, _2 ...) pick one at random.

const DIR := "res://assets/sfx/"
var streams := {}               # name -> [AudioStream, ...]
var contact_streams := {}       # explicit recorded tactile variants, loaded once
var pool: Array[AudioStreamPlayer3D] = []
var next := 0
var sub: AudioStreamPlayer
var wind: AudioStreamPlayer
var storm: AudioStreamPlayer
var wind_shelter := 0.0
var sheltered := false          # everyone's somewhere the wind can't get (a cave)
var played := []                # (tests) the last few names played


func _ready() -> void:
	_buses()
	_load()
	for i in 32:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 6.0
		p.max_distance = 70.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP
		add_child(p)
		pool.append(p)
	sub = AudioStreamPlayer.new(); sub.bus = "Sub"; add_child(sub)
	wind = _loop("wind_loop", "Ambience", -18.0)
	storm = _loop("storm_loop", "Ambience", -40.0)


## SFX, Ambience, Voice and Music into Master (a gentle compressor holds it together); Sub: low-passed and boosted.
func _buses() -> void:
	if AudioServer.get_bus_index("SFX") >= 0:
		return
	for b in ["SFX", "Ambience", "Voice", "Sub", "Music"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, b)
		AudioServer.set_bus_send(i, "Master")
	var sub_i := AudioServer.get_bus_index("Sub")
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 120.0; lp.resonance = 0.7
	AudioServer.add_bus_effect(sub_i, lp)
	var amp := AudioEffectAmplify.new(); amp.volume_db = 6.0
	AudioServer.add_bus_effect(sub_i, amp)
	var comp := AudioEffectCompressor.new(); comp.threshold = -10.0; comp.ratio = 3.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), comp)
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), lim)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Ambience"), -2.0)


func _load() -> void:
	var dir := DirAccess.open(DIR)
	if dir == null:
		return
	for f in dir.get_files():
		var file := f.trim_suffix(".import").trim_suffix(".remap")
		if not file.ends_with(".ogg"):
			continue
		var base := file.trim_suffix(".ogg")
		var key := base
		var parts := base.rsplit("_", true, 1)
		if parts.size() == 2 and parts[1].is_valid_int():
			key = parts[0]                                            # snow_step_2 -> snow_step
		var s = load(DIR + file)
		if s == null:
			continue
		if not streams.has(key):
			streams[key] = []
		if not streams[key].has(s):
			streams[key].append(s)


func _loop(name_: String, bus: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = db
	var s = _pick(name_)
	if s is AudioStreamOggVorbis:
		s = s.duplicate(); s.loop = true
	p.stream = s
	add_child(p)
	if s:
		p.play()
	return p


func _pick(name_: String) -> AudioStream:
	var v: Array = streams.get(name_, [])
	return v[randi() % v.size()] if not v.is_empty() else null


## A looping sound fixed in the world (a campfire): returns the player so it can be moved or stopped.
func loop_at(name_: String, parent: Node3D, db := -6.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Ambience"
	p.unit_size = 4.0
	p.max_distance = 40.0
	p.volume_db = db
	var s = _pick(name_)
	if s is AudioStreamOggVorbis:
		s = s.duplicate(); s.loop = true
	p.stream = s
	parent.add_child(p)
	if s:
		if p.is_inside_tree():
			p.play()
		else:
			p.autoplay = true                                          # (starts once it's in the world)
	return p


## The checkpoint kettle is a very small local simmer, never a fire crackle.
## Configure before playback so a nearby or moving camera cannot hear a
## transient loud frame. A missing optional recording stays silent.
func kettle_at(parent: Node3D) -> AudioStreamPlayer3D:
	if not is_instance_valid(parent):
		return null
	var existing := parent.get_node_or_null("KettleSimmer") as AudioStreamPlayer3D
	if existing:
		return existing
	var clip := _pick("kettle_simmer_loop")
	if not clip is AudioStreamOggVorbis:
		return null
	var p := AudioStreamPlayer3D.new()
	p.name = "KettleSimmer"
	p.bus = "Ambience"
	p.position = Vector3(0.0,0.72,0.0)
	p.unit_size = 1.25
	p.max_distance = 8.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.volume_db = -18.0
	p.max_db = -18.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	var loop := clip.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	p.stream = loop
	parent.add_child(p)
	if p.is_inside_tree():
		p.play()
	else:
		p.autoplay = true
	return p


## Quiet recorded material contact; borrow the same bounded 3D voice pool.
## Returns false for missing assets so native contact can keep its old cue.
func play_contact(name_: String, at: Vector3, db := -12.0, pitch := 1.0) -> bool:
	if not at.is_finite():
		return false
	if not contact_streams.has(name_):
		var variants: Array[AudioStream] = []
		for i in range(1,3):
			var path := DIR+"ambient/contact_%s_%02d.ogg" % [name_,i]
			if ResourceLoader.exists(path):
				var clip := load(path) as AudioStream
				if clip: variants.append(clip)
		contact_streams[name_] = variants
	var choices: Array = contact_streams[name_]
	if choices.is_empty(): return false
	played.append("contact_"+name_)
	if played.size()>40: played.pop_front()
	play_stream(choices.pick_random(),at,db,pitch,"SFX",16.0,1.5)
	return true


## Play [name_] at [at]. [bass] 0..1 adds a rumble on the Sub bus too.
func play(name_: String, at: Vector3, db := 0.0, pitch := 1.0, bass := 0.0) -> void:
	var s := _pick(name_)
	played.append(name_)
	if played.size() > 40:
		played.pop_front()
	if s:
		play_stream(s, at, db, pitch, "SFX")
	if bass > 0.01:
		rumble(bass)


## Small ambient actions should be heard only where they happen, without
## using the global bass player. Range and unit are reset when a pool voice is reused.
func play_near(name_: String, at: Vector3, reach: float, db: float, pitch: float) -> void:
	var clip := _pick(name_)
	if not clip or reach <= 0.0:
		return
	played.append(name_)
	if played.size() > 40:
		played.pop_front()
	play_stream(clip, at, db, pitch, "SFX", reach, 1.5)


func play_stream(s: AudioStream, at: Vector3, db := 0.0, pitch := 1.0, bus := "SFX",
		reach := 70.0, unit := 6.0) -> void:
	if s == null:
		return
	var p := pool[next]
	next = (next + 1) % pool.size()
	p.stream = s
	p.bus = bus
	p.max_distance = reach
	p.unit_size = unit
	p.volume_db = db
	p.pitch_scale = maxf(.05, pitch) if is_finite(pitch) else 1.0
	p.global_position = at
	p.play()


## A deep thump on the Sub bus: [amount] 0..1.
func rumble(amount: float) -> void:
	var s := _pick("sub_boom")
	if s == null:
		return
	if sub.playing and sub.volume_db > linear_to_db(clampf(amount, 0.05, 1.0)):
		return                                                        # a bigger one's still going
	sub.stream = s
	sub.volume_db = linear_to_db(clampf(amount, 0.05, 1.0))
	sub.pitch_scale = randf_range(0.9, 1.1)
	sub.play()


## Impact bass has a source and reach. Do not play the unattenuated Sub bus
## just because someone in a different split-screen seat was near the impact.
func rumble_at(at: Vector3, amount: float, reach: float) -> void:
	var clip := _pick("sub_boom")
	if not clip or reach <= 0.0 or amount <= 0.0:
		return
	var sound := AudioStreamPlayer3D.new()
	sound.name = "LocalBassThump"
	sound.stream = clip
	sound.bus = "Sub"
	sound.unit_size = maxf(1.0, reach*.29)
	sound.max_distance = reach
	sound.volume_db = linear_to_db(clampf(amount,.015,1.0))
	add_child(sound)
	sound.global_position = at
	sound.finished.connect(sound.queue_free,CONNECT_ONE_SHOT)
	get_tree().create_timer(clip.get_length()+.5,false).timeout.connect(sound.queue_free)
	sound.play()


func _process(_dt: float) -> void:
	var w = get_node_or_null("/root/Wind")
	if w == null or wind == null:
		return
	var strength: float = w.strength()
	var inside: float = 1.0 if sheltered else wind_shelter
	var outdoors := lerpf(-24.0, -8.0, clampf(strength / 11.0, 0.0, 1.0))
	wind.volume_db = lerpf(wind.volume_db, lerpf(outdoors, -60.0, inside), 0.05)
	wind.pitch_scale = lerpf(wind.pitch_scale, 0.85 + clampf(strength / 11.0, 0.0, 1.0) * 0.35, 0.05)
	storm.volume_db = lerpf(storm.volume_db, lerpf(lerpf(-40.0, -10.0, w.gust), -60.0, inside), 0.04)
