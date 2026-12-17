extends Node
class_name Updater
## Updates from your own SillyPad Bridge (on your PC, over the home Wi-Fi; see SillyPad's bridge/sillypad_updates.py).
## Nothing public: the Bridge fetches new builds from the private repo with a sign-in that stays on your PC,
## and only hands them to devices you've allowed (the first time, the Bridge asks you, like a new controller).
##  - On start, quietly: find a Bridge (its discovery broadcast), ask "UPDATE 1 <this device> <app> <version>".
##  - If it has newer, the pause menu shows "Update to vX"; pressing it downloads (checked against its sha256),
##    puts the new game where this one is, and starts it. On Windows the running .exe is renamed aside first.
##  - Android updates go through the phone's own installer (not here), and running from the editor does nothing.

signal changed

const PORT := 47800
const DISCOVER := "SILLYPAD_DISCOVER 1"
var state := "idle"                    # idle, checking, none, available, downloading, ready, failed
var note := ""
var offer := {}                        # {host, port, version, size, sha256}
var _thread: Thread


func app() -> String:
	match OS.get_name():
		"Windows": return "game-win"
		"Linux": return "game-linux"
		"Android": return "game-android"
	return ""


func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## This device's id for the Bridge (made once, kept).
func device_id() -> String:
	var path := "user://device_id.txt"
	if FileAccess.file_exists(path):
		var t := FileAccess.get_file_as_string(path).strip_edges()
		if t != "":
			return t
	var id := "game" + str(randi()) + str(Time.get_ticks_usec())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(id)
	return id


## Can this copy be updated in place (an exported build on Windows or Linux)?
func can_update() -> bool:
	return not OS.has_feature("editor") and app() in ["game-win", "game-linux"]


func check() -> void:
	if not can_update() or (_thread and _thread.is_alive()):
		return
	_status("checking", "Looking for updates on your PC…")
	_thread = Thread.new()
	_thread.start(_check)


func update() -> void:
	if state != "available" or (_thread and _thread.is_alive()):
		return
	_status("downloading", "Downloading v%s from your PC…" % offer.version)
	_thread = Thread.new()
	_thread.start(_download)


func _status(s: String, n: String) -> void:
	state = s; note = n
	call_deferred("emit_signal", "changed")


# ---- on a worker thread

func _check() -> void:
	for b in _bridges():
		var r := _ask(b[0], b[1], false)
		if not r.is_empty():
			offer = r
			_status("available", "Update to v%s (you have %s)" % [r.version, version()])
			return
	_status("none", "Up to date (%s)" % version())


func _download() -> void:
	var r := _ask(offer.host, offer.port, true)
	if r.is_empty() or not r.has("data"):
		_status("failed", "The update didn't come through. Is your PC on?")
		return
	var exe := OS.get_executable_path()
	var err := _swap_in(exe, r.data)
	if err != "":
		_status("failed", "Couldn't put the update in place: " + err)
		return
	_status("ready", "Updated to v%s. Starting it…" % r.version)
	call_deferred("_restart", exe)


func _restart(exe: String) -> void:
	OS.create_process(exe, [])
	get_tree().quit()


## Put the new game where [exe] is (the running copy keeps running until we restart).
static func _swap_in(exe: String, data: PackedByteArray) -> String:
	var tmp := exe + ".new"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "can't write next to the game"
	f.store_buffer(data)
	f.close()
	if OS.get_name() == "Windows":
		var old := exe + ".old"
		if FileAccess.file_exists(old):
			DirAccess.remove_absolute(old)
		if DirAccess.rename_absolute(exe, old) != OK:              # (Windows renames a running .exe, won't overwrite it)
			return "the game file is locked"
	if DirAccess.rename_absolute(tmp, exe) != OK:
		return "couldn't move the new game into place"
	if OS.get_name() != "Windows":
		OS.execute("chmod", ["+x", exe])
	return ""


## Bridges answering on the network: [[host, port], ...].
func _bridges() -> Array:
	var out := []
	var u := PacketPeerUDP.new()
	u.set_broadcast_enabled(true)
	if u.bind(0) != OK:
		return out
	for target in ["255.255.255.255", "127.0.0.1"]:
		u.set_dest_address(target, PORT)
		u.put_packet(DISCOVER.to_utf8_buffer())
	var end := Time.get_ticks_msec() + 1200
	while Time.get_ticks_msec() < end:
		while u.get_available_packet_count() > 0:
			var parts := u.get_packet().get_string_from_utf8().split(" ", true, 4)
			var host := u.get_packet_ip()
			if parts.size() >= 3 and parts[0] == "SILLYPAD_BRIDGE" and parts[1] == "1":
				var b := [host, int(parts[2])]
				if not out.has(b):
					out.append(b)
		OS.delay_msec(30)
	u.close()
	return out


## Ask a Bridge: {host, port, version, size, sha256 (+ data if [get])}, or {} if it has nothing newer.
func _ask(host: String, port: int, get_it: bool) -> Dictionary:
	var t := StreamPeerTCP.new()
	if t.connect_to_host(host, port) != OK:
		return {}
	var end := Time.get_ticks_msec() + 4000
	while t.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() < end:
		t.poll(); OS.delay_msec(10)
	if t.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return {}
	t.put_data(("UPDATE 1 %s %s %s\n" % [device_id(), app(), version()]).to_utf8_buffer())
	var line := _line(t, 8000)
	if line == "WAIT":                                           # (a new device: the Bridge is asking whether to allow it)
		line = _line(t, 120000)
	if not line.begins_with("HAVE "):
		t.disconnect_from_host()
		return {}
	var p := line.split(" ")
	var r := {"host": host, "port": port, "version": p[1], "size": int(p[2]), "sha256": p[3]}
	if get_it:
		t.put_data("GET\n".to_utf8_buffer())
		var data := PackedByteArray()
		var stop := Time.get_ticks_msec() + 600000
		while data.size() < r.size and Time.get_ticks_msec() < stop:
			t.poll()
			var n := t.get_available_bytes()
			if n > 0:
				var got := t.get_partial_data(mini(n, r.size - data.size()))
				if got[0] == OK:
					data.append_array(got[1])
			elif t.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				break
			else:
				OS.delay_msec(5)
		var hc := HashingContext.new(); hc.start(HashingContext.HASH_SHA256); hc.update(data)
		if data.size() == r.size and hc.finish().hex_encode() == r.sha256:
			r["data"] = data
	t.disconnect_from_host()
	return r


func _line(t: StreamPeerTCP, ms: int) -> String:
	var buf := PackedByteArray()
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		t.poll()
		if t.get_available_bytes() > 0:
			var got := t.get_partial_data(1)
			if got[0] == OK:
				if got[1][0] == 10:
					return buf.get_string_from_utf8().strip_edges()
				buf.append_array(got[1])
		elif t.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		else:
			OS.delay_msec(5)
	return buf.get_string_from_utf8().strip_edges()


func _exit_tree() -> void:
	if _thread and _thread.is_alive():
		_thread.wait_to_finish()
