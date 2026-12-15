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
	cast[pl.slot] = bridge_player(pl)
	_send(1, cast[pl.slot], PackedByteArray([1]))
	pl.view.visible = false                                 # off the big screen...
	pl.view.stretch = false
	pl.vp.size = Vector2i(WIDTH, HEIGHT)                    # ...still rendering, at a size made for a handheld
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
		pl.view.stretch = true
		pl.vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		main._layout(false)
	if not quiet:
		main._flash("P%d's view is back on the big screen" % pl.slot)


func toggle(pl) -> void:
	if is_cast(pl.slot):
		stop(pl)
	else:
		start(pl)


func _process(dt: float) -> void:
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
		if not is_cast(pl.slot):
			continue
		var img: Image = null
		if DisplayServer.get_name() != "headless":
			img = pl.vp.get_texture().get_image()
		elif test_sink != null:
			img = Image.create(64, 36, false, Image.FORMAT_RGB8)     # (tests have no renderer: a blank frame)
		if img == null or img.is_empty():
			continue
		if img.get_width() > WIDTH:
			img.resize(WIDTH, int(img.get_height() * float(WIDTH) / img.get_width()), Image.INTERPOLATE_BILINEAR)
		_send(2, cast[pl.slot], img.save_jpg_to_buffer(0.72))
		frames += 1
