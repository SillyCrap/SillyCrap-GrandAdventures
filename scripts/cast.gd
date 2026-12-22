extends Node
class_name Cast
## Second screen: a player's view goes to their own phone or Steam Deck (through SillyPad Bridge, on this PC),
## and the big screen re-arranges for everyone else. The game sends that player's picture to the bridge on
## 127.0.0.1:47802; the bridge shows it on the device that is that player and switches the device to it.
## Bring it back from the pause menu (or it comes back by itself if the bridge goes away).
##   message: [4-byte big-endian length][kind][player][body]   kind 1 cast on/off (body 1/0), 2 a JPEG frame

const PORT := 47802
const FPS := 30.0
const WIDTH := 960
const HEIGHT := 540
var main
var peer: StreamPeerTCP
var cast := {}                      # slot -> true while that player's view is on their device
var t := 0.0
var frames := 0
var test_sink = null                # (tests: frames go here instead of the network)


func setup(main_) -> Cast:
	main = main_
	name = "Cast"
	return self


## The bridge's number for [pl]: the controller they play with (SillyPad plugs player N in as controller N),
## or their seat if they're on the keyboard.
static func bridge_player(pl) -> int:
	if pl.device >= 0 and pl.device < 100:
		return pl.device + 1
	return pl.slot


func is_cast(slot: int) -> bool:
	return cast.has(slot)


## Connect to the bridge (waits up to ~0.6 s the first time). False if it isn't running.
func _connected() -> bool:
	if test_sink != null:
		return true
	if peer != null:
		peer.poll()
		if peer.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			return true
	peer = StreamPeerTCP.new()
	if peer.connect_to_host("127.0.0.1", PORT) != OK:
		return false
	var waited := 0
	while waited < 600:
		peer.poll()
		var st := peer.get_status()
		if st == StreamPeerTCP.STATUS_CONNECTED:
			return true
		if st == StreamPeerTCP.STATUS_ERROR or st == StreamPeerTCP.STATUS_NONE:
			return false
		OS.delay_msec(20); waited += 20
	return false


func _send(kind: int, slot: int, body: PackedByteArray) -> bool:
	var msg := PackedByteArray()
	var n := body.size() + 2
	msg.append_array([(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255, kind, slot])
	msg.append_array(body)
	if test_sink != null:
		test_sink.append(msg)
		return true
	if peer == null:
		return false
	return peer.put_data(msg) == OK


## Send [pl]'s view to their device. Returns false (and says why) if the bridge isn't there.
func start(pl) -> bool:
	if is_cast(pl.slot):
		return true
	if not _connected():
		main._flash("Run SillyPad Bridge on this PC to send a view to a phone or Steam Deck")
		return false
	var destination := bridge_player(pl)
	if is_instance_valid(main.sillypad_seats) and main.sillypad_seats.supported:
		var mapped:int=main.sillypad_seats.slot_for_device(pl.device)
		if mapped>0:
			destination=mapped
		elif main.sillypad_seats.slot_connected(pl.slot):
			destination=pl.slot
		else:
			main._flash("No connected SillyPad device for Player %d"%pl.slot)
			return false
	cast[pl.slot] = destination
	_send(1, cast[pl.slot], PackedByteArray([1]))
	pl.view.visible = false                                 # off the big screen...
	pl.view.set_cast_size(Vector2i(WIDTH, HEIGHT))                    # ...still rendering, at a size made for a handheld
	pl.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main._layout(false)
	main._flash("P%d's view is on their device" % pl.slot)
	return true


## Bring [pl]'s view back to the big screen.
func stop(pl, quiet := false) -> void:
	if not is_cast(pl.slot):
		return
	var who: int = cast[pl.slot]
	cast.erase(pl.slot)
	_send(1, who, PackedByteArray([0]))
	if is_instance_valid(pl.view):
		pl.view.visible = true
		pl.view.set_cast_size(Vector2i.ZERO)
		pl.vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		main._layout(false)
	if not quiet:
		main._flash("P%d's view is back on the big screen" % pl.slot)


func toggle(pl) -> void:
	if is_cast(pl.slot):
		stop(pl)
	else:
		start(pl)


# ------------------------------------------------------------------ frames, cheaply
# Grabbing and encoding a frame used to stall the game: reading the picture back from the GPU, then a
# JPEG encode of ~5-10 ms, every frame. Now:
#  - the picture's read back asynchronously where the renderer allows (Forward+); OpenGL reads it directly;
#  - the JPEG encode happens on a worker thread, one frame in flight per player (busy? that frame's skipped);
#  - a frame that hasn't changed (paused, nothing moving) isn't sent, bar one a second to keep things alive;
#  - if encoding runs slow, the picture drops to 75% size until it catches up.

var busy := {}                      # slot -> a frame's being read back or encoded
var done_frames: Array = []             # [slot, jpeg bytes] waiting to go (filled by the workers)
var lock := Mutex.new()
var last_sig := {}                  # slot -> a fingerprint of the last frame sent
var last_sent := {}                 # slot -> when
var scale := {}                     # slot -> 1.0 or 0.75
var enc_ms := {}                    # slot -> recent encode time (ms)
var skipped := 0                    # unchanged frames not sent (tests)
var clock := 0.0


func _process(dt: float) -> void:
	clock += dt
	_flush()
	if cast.is_empty():
		return
	t += dt
	if t < 1.0 / FPS:
		return
	t = 0.0
	if test_sink == null and (peer == null or peer.get_status() != StreamPeerTCP.STATUS_CONNECTED):
		for pl in main.players.duplicate():                 # the bridge went away: everyone comes home
			if is_cast(pl.slot):
				stop(pl)
		return
	for pl in main.players:
		if is_cast(pl.slot) and not busy.get(pl.slot, false):
			_grab(pl)


## Read [pl]'s picture back (asynchronously if we can), then hand it to a worker to encode.
func _grab(pl) -> void:
	var slot: int = pl.slot
	if DisplayServer.get_name() == "headless":
		if test_sink == null:
			return
		var img := Image.create(64, 36, false, Image.FORMAT_RGB8)          # (tests have no renderer: a made-up frame)
		img.fill_rect(Rect2i((frames * 8) % 64, 0, 8, 36), Color(1, 1, 1))
		frames += 1
		_encode(slot, img)
		return
	var rd := RenderingServer.get_rendering_device()
	var tex: RID = pl.vp.get_texture().get_rid()
	if rd != null:
		var rd_tex := RenderingServer.texture_get_rd_texture(tex)
		if rd_tex.is_valid():
			busy[slot] = true
			var size: Vector2i = pl.vp.size
			rd.texture_get_data_async(rd_tex, 0, func(data: PackedByteArray):
				var im := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, data)
				_encode(slot, im))
			return
	var img2: Image = pl.vp.get_texture().get_image()                      # (OpenGL: straight read-back)
	if img2 != null and not img2.is_empty():
		_encode(slot, img2)


func _encode(slot: int, img: Image) -> void:
	busy[slot] = true
	var s: float = scale.get(slot, 1.0)
	WorkerThreadPool.add_task(func():
		var t0 := Time.get_ticks_usec()
		var im := img
		if im.get_format() != Image.FORMAT_RGB8:
			im.convert(Image.FORMAT_RGB8)
		var w := int(WIDTH * s)
		if im.get_width() > w:
			im.resize(w, int(im.get_height() * float(w) / im.get_width()), Image.INTERPOLATE_BILINEAR)
		var thumb := im.duplicate() as Image                                 # a fingerprint, to spot unchanged frames
		thumb.resize(16, 9, Image.INTERPOLATE_BILINEAR)
		var sig := hash(thumb.get_data())
		var jpg := PackedByteArray()
		lock.lock()
		var same: bool = last_sig.get(slot, -1) == sig and clock - last_sent.get(slot, -10.0) < 1.0
		lock.unlock()
		if not same:
			jpg = im.save_jpg_to_buffer(0.72)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		lock.lock()
		if same:
			skipped += 1
		else:
			done_frames.append([slot, jpg, sig])
		enc_ms[slot] = lerpf(enc_ms.get(slot, ms), ms, 0.2)
		busy[slot] = false
		lock.unlock())


## Send what the workers have finished (on the main thread: the connection isn't shared).
func _flush() -> void:
	lock.lock()
	var out := done_frames.duplicate()
	done_frames.clear()
	var slow: Dictionary = enc_ms.duplicate()
	lock.unlock()
	for item in out:
		var slot: int = item[0]
		if not cast.has(slot):
			continue
		_send(2, cast[slot], item[1])
		lock.lock()
		last_sig[slot] = item[2]
		last_sent[slot] = clock
		lock.unlock()
	for slot in slow:                                                       # too slow? a smaller picture
		var ms: float = slow[slot]
		if ms > 18.0:
			scale[slot] = 0.75
		elif ms < 8.0:
			scale[slot] = 1.0

