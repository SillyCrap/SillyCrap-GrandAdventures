extends Node
class_name Updater
## Private Releases via the user's existing GitHub CLI sign-in. Never stores a
## token or accepts an executable from a LAN discovery packet.
signal changed

const REPO := "SillyCrap/SillyCrap-GrandAdventures"
const API_URL := "https://api.github.com/repos/" + REPO + "/releases/latest"
const PLAY_URL := "https://play.google.com/store/apps/details?id=io.github.sillycrap.grandadventures"
const RELEASES_URL := "https://github.com/" + REPO + "/releases"
const MAX_BYTES := 4 * 1024 * 1024 * 1024
const META_LIMIT := 1024 * 1024
const POLL_SECONDS := 0.15

var state := "idle"
var note := ""
var progress := 0.0
var offer: Dictionary = {}
var _command: Dictionary = {}
var _stdout := PackedByteArray()
var _deadline := 0
var _poll_clock := 0.0
var _stage_dir := ""
var _payload := ""
var _http: HTTPRequest
var _public_source := false
var _hash: Thread
var _hash_path := ""
var _hash_expected := ""
var _hash_size := 0
var _restart_pending := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)

func platform() -> String:
	return OS.get_name()

func _exe() -> String:
	return OS.get_executable_path()

func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))

func can_update() -> bool:
	return not OS.has_feature("editor") and not asset_name(platform()).is_empty()

static func asset_name(os_name: String) -> String:
	match os_name:
		"Linux": return "GrandAdventures.x86_64"
		"Windows": return "GrandAdventures.exe"
		"Android": return "GrandAdventures.apk"
	return ""

func uses_play_store() -> bool:
	return platform() == "Android" and OS.has_feature("play_store")

func open_releases() -> void:
	if uses_play_store():
		if OS.shell_open("market://details?id=io.github.sillycrap.grandadventures") != OK:
			OS.shell_open(PLAY_URL)
		return
	if OS.shell_open(RELEASES_URL + ("/tag/" + offer.tag if not offer.is_empty() else "/latest")) != OK:
		_status("manual", "Open the GrandAdventures GitHub Releases page in a browser and sign in.")

func _gh_path() -> String:
	# Steam Gaming Mode can have a different PATH from Desktop Mode.
	if platform() == "Linux":
		var home := OS.get_environment("HOME")
		if home != "" and FileAccess.file_exists(home.path_join(".local/bin/gh")):
			return home.path_join(".local/bin/gh")
	return "gh"

func _status(next: String, detail: String, fraction := 0.0) -> void:
	state = next
	note = detail
	progress = fraction
	changed.emit()

func check() -> void:
	if state in ["checking", "downloading", "verifying", "ready", "restarting"]:
		return
	if uses_play_store():
		_status("store", "Open Google Play to check for beta updates. Play verifies and installs them.")
		return
	if not can_update():
		_status("unsupported", "Install an exported desktop build to check for updates here.")
		return
	offer.clear()
	_public_source = false
	_status("checking", "Checking GitHub for the latest stable release…")
	if platform() == "Android":
		_public_check()
	else:
		_start(["api", "--hostname", "github.com", "repos/%s/releases/latest" % REPO], 25)

func update() -> void:
	# A failed attempt may retry the same validated release and checksum.
	if state not in ["available", "failed"] or offer.is_empty() or platform() == "Android" or not can_update():
		return
	var exe := _exe()
	var parent := DirAccess.open(exe.get_base_dir())
	if parent == null or parent.is_link(exe.get_file()):
		_status("failed", "Choose a writable install folder with the real game executable, not a symlink.")
		return
	var dir_name := ".grandadventures-update-%d-%s" % [OS.get_process_id(), Crypto.new().generate_random_bytes(12).hex_encode()]
	if parent.make_dir(dir_name) != OK:
		_status("failed", "Can't write next to the game. Move it to a writable folder in your home directory.")
		return
	_stage_dir = exe.get_base_dir().path_join(dir_name)
	if platform() == "Linux" and FileAccess.set_unix_permissions(_stage_dir, 448) != OK: # 0700, owner only
		_cleanup()
		_status("failed", "Couldn't secure the staging folder. Your install was not changed.")
		return
	_payload = _stage_dir.path_join(offer.asset)
	_status("downloading", "Downloading v%s from GitHub…" % offer.version)
	if _public_source:
		var h := _new_http()
		h.download_file = _payload
		h.body_size_limit = int(offer.size)
		h.timeout = 900.0
		var url: String = RELEASES_URL + "/download/" + offer.tag + "/" + offer.asset
		if h.request(url) != OK:
			_dispose_http()
			_cleanup()
			_status("failed", "The browser download endpoint wasn't reachable. Your install was not changed.")
		else:
			set_process(true)
	else:
		_start(["release", "download", offer.tag, "--repo", "github.com/" + REPO,
			"--pattern", offer.asset, "--output", _payload], 900)

func _start(args: PackedStringArray, timeout_s: int) -> void:
	_stdout.clear()
	_command = OS.execute_with_pipe(_gh_path(), args, false)
	if _command.is_empty():
		if state == "checking":
			_public_check()
		else:
			_cleanup()
			_status("failed", "GitHub CLI isn't available. The installed game was not changed.")
		return
	_deadline = Time.get_ticks_msec() + timeout_s * 1000
	_poll_clock = 0.0
	set_process(true)

func _process(delta: float) -> void:
	_poll_clock += delta
	if _poll_clock < POLL_SECONDS:
		return
	_poll_clock = 0.0
	if _hash != null:
		if _hash.is_alive():
			return
		var verified: bool = _hash.wait_to_finish()
		_hash = null
		set_process(false)
		var apply_now := _restart_pending
		_restart_pending = false
		if verified and apply_now:
			_install_verified()
		elif verified:
			_status("ready", "v%s verified. Restart when you're ready." % offer.version, 1.0)
		else:
			_cleanup()
			_status("failed", "The download didn't match GitHub's checksum or expected game file. Your install was not changed.")
		return
	if _http != null:
		if state == "downloading":
			_report_bytes(_http.get_downloaded_bytes())
		return
	if _command.is_empty():
		set_process(false)
		return
	var command_state := state
	_read_pipes(command_state == "checking")
	var pid: int = _command["pid"]
	if command_state == "downloading" and FileAccess.file_exists(_payload):
		var downloaded := _file_size(_payload)
		if downloaded > int(offer.size):
			_abort("The download was larger than GitHub advertised. Your install was not changed.")
			return
		_report_bytes(downloaded)
	if _stdout.size() > META_LIMIT or Time.get_ticks_msec() > _deadline:
		_abort("GitHub didn't respond in time or returned unexpected data. Try again.")
		return
	if OS.is_process_running(pid):
		return
	_read_pipes(command_state == "checking")
	var code := OS.get_process_exit_code(pid)
	_command.clear()
	set_process(false)
	if code != 0:
		_cleanup()
		if command_state == "checking":
			_public_check()
		else:
			_status("failed", "GitHub couldn't deliver this download. Check your connection and account access, then try again.")
		return
	if command_state == "checking":
		_accept_release(JSON.parse_string(_stdout.get_string_from_utf8()))
	else:
		_begin_verify()
	_stdout.clear()

func _report_bytes(downloaded: int) -> void:
	var fraction := clampf(float(downloaded) / float(offer.size), 0, .99)
	_status("downloading", "Downloading v%s — %d%%" % [offer.version, floori(fraction * 100.0)], fraction)

func _begin_verify() -> void:
	_status("verifying", "Verifying v%s against GitHub's SHA-256…" % offer.version, 1.0)
	_hash_path = _payload
	_hash_expected = offer.sha
	_hash_size = offer.size
	_hash = Thread.new()
	if _hash.start(_verify_file.bind(_hash_path, _hash_expected, _hash_size, platform())) != OK:
		_hash = null
		_restart_pending = false
		_cleanup()
		_status("failed", "Could not start verification. Your install was not changed.")
		return
	set_process(true)

func _accept_release(value: Variant) -> void:
	var result := inspect_release(value, version(), platform())
	offer = result.get("offer", {})
	if result.state == "available" and platform() == "Android":
		_status("manual", "v%s for Android is available. Open GitHub, download the APK, then let Android install it." % offer.version)
	else:
		_status(result.state, result.note)

func _new_http() -> HTTPRequest:
	var h := HTTPRequest.new()
	h.use_threads = true
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(h)
	h.request_completed.connect(_public_response)
	_http = h
	return h

func _dispose_http() -> void:
	if _http != null:
		_http.queue_free()
		_http = null

func _public_check() -> void:
	_public_source = true
	var h := _new_http()
	h.timeout = 25.0
	h.body_size_limit = META_LIMIT
	# Never send a token to the anonymous fallback.
	if h.request(API_URL, ["Accept: application/vnd.github+json"]) != OK:
		_dispose_http()
		_public_unavailable()

func _public_unavailable() -> void:
	if platform() == "Android":
		_status("manual", "Private release? Sign in to GitHub in your browser, download the latest APK, then install it with Android.")
	else:
		_status("manual", "Can't read GitHub Releases without access. Sign in with gh auth login, or open Releases in your browser.")

func _public_response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_dispose_http()
	set_process(false)
	if state == "checking":
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_accept_release(JSON.parse_string(body.get_string_from_utf8()))
		else:
			_public_unavailable()
	elif state == "downloading":
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_begin_verify()
		else:
			_cleanup()
			_status("failed", "GitHub's download didn't finish. Your install was not changed.")


func _read_pipes(keep_stdout: bool) -> void:
	# Non-blocking reads. Discard stderr instead of risking leaking CLI/signed URL details.
	for stream in ["stdio", "stderr"]:
		var pipe: FileAccess = _command.get(stream)
		if pipe == null:
			continue
		for _i in 16:
			var chunk := pipe.get_buffer(8192)
			if chunk.is_empty():
				break
			if stream == "stdio" and keep_stdout:
				_stdout.append_array(chunk)

static func _version_parts(tag: String) -> PackedInt32Array:
	var full := tag.trim_prefix("v")
	var fields := full.split(".")
	if fields.size() != 3 or full.length() > 20:
		return PackedInt32Array()
	var result := PackedInt32Array()
	for part in fields:
		if not part.is_valid_int() or part.begins_with("+") or part.begins_with("-") or part.length() > 6 or (part.length() > 1 and part.begins_with("0")):
			return PackedInt32Array()
		result.append(int(part))
	return result

static func inspect_release(data: Variant, installed: String, os_name: String) -> Dictionary:
	if not data is Dictionary or data.get("draft", true) or data.get("prerelease", true):
		return {"state": "failed", "note": "GitHub didn't return a published stable release."}
	var tag := str(data.get("tag_name", ""))
	var target := _version_parts(tag)
	# Local preview versions use the numeric base for comparison only.
	var current := _version_parts(installed.get_slice("-", 0).get_slice("+", 0))
	if target.size() != 3 or current.size() != 3 or not tag.begins_with("v"):
		return {"state": "failed", "note": "Couldn't compare this build with GitHub's stable release."}
	var newer := false
	for i in 3:
		if target[i] != current[i]:
			newer = target[i] > current[i]
			break
	if not newer:
		return {"state": "none", "note": "No newer stable release (installed v%s; GitHub %s)." % [installed, tag]}
	var wanted := asset_name(os_name)
	var os_label := "Linux/Steam Deck" if os_name == "Linux" else os_name
	var assets: Variant = data.get("assets", [])
	if assets is Array:
		for asset in assets:
			if not asset is Dictionary or str(asset.get("name", "")) != wanted or wanted.is_empty() or asset.get("state", "") != "uploaded":
				continue
			if os_name == "Android":
				# Android's installer verifies the APK's actual package/signature.
				return {"state": "available", "note": "%s is available for Android." % tag,
					"offer": {"tag": tag, "version": tag.trim_prefix("v"), "asset": wanted}}
			var digest := str(asset.get("digest", ""))
			var sha := digest.trim_prefix("sha256:").to_lower()
			var size_value: Variant = asset.get("size", 0)
			if not size_value is int and not size_value is float:
				break
			var size := int(size_value)
			var hex := RegEx.create_from_string("^[a-f0-9]{64}$")
			if not digest.begins_with("sha256:") or hex.search(sha) == null or size < 64 or size > MAX_BYTES:
				return {"state": "failed", "note": "%s has a %s download, but GitHub didn't provide a usable size and checksum." % [tag, os_label]}
			return {"state": "available", "note": "%s is available for %s (%.0f MiB)." % [tag, os_label, float(size) / 1048576.0],
				"offer": {"tag": tag, "version": tag.trim_prefix("v"), "asset": wanted, "size": size, "sha": sha}}
	return {"state": "none", "note": "%s is published, but has no %s download. Your installed version was kept." % [tag, os_label]}

static func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else 0

static func _verify_file(path: String, sha: String, size: int, os_name: String) -> bool:
	return _file_size(path) == size and _has_expected_header(path, os_name) and _has_embedded_pack(path) and FileAccess.get_sha256(path) == sha

static func _has_embedded_pack(path: String) -> bool:
	# CI's unsigned self-contained exports end with uint64 PCK size + GDPC.
	# We do not load an unverified PCK or accept loose packs or archive paths.
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 128:
		return false
	f.seek_end(-12)
	var size := f.get_64()
	if f.get_32() != 0x43504447 or size < 64 or size > f.get_length() - 76:
		return false
	f.seek(f.get_length() - 12 - size)
	return f.get_32() == 0x43504447

static func _has_expected_header(path: String, os_name: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 64:
		return false
	if os_name == "Linux":
		if f.get_32() != 0x464c457f or f.get_8() != 2 or f.get_8() != 1:
			return false
		f.seek(18)
		return f.get_16() == 62 # ELF x86-64, little-endian
	if os_name == "Windows":
		if f.get_16() != 0x5a4d:
			return false
		f.seek(0x3c)
		var pe_offset := f.get_32()
		if pe_offset < 0x40 or pe_offset + 6 > f.get_length():
			return false
		f.seek(pe_offset)
		return f.get_32() == 0x00004550 and f.get_16() == 0x8664
	return false

func install_and_restart(save: Callable) -> void:
	if state != "ready" or not FileAccess.file_exists(_payload):
		return
	if not save.is_valid() or not bool(save.call()):
		_status("ready", "Couldn't save progress. The verified update is still ready; your install was not changed.", 1.0)
		return
	# The staged file may have sat on disk during play. Verify it again after
	# saving and immediately before the update applies.
	_restart_pending = true
	_begin_verify()

func _install_verified() -> void:
	_status("restarting", "Applying the verified update and restarting…", 1.0)
	var exe := _exe()
	var backup := exe + ".previous"
	var folder := DirAccess.open(exe.get_base_dir())
	var staged := DirAccess.open(_stage_dir)
	if folder == null or staged == null or folder.is_link(exe.get_file()) or folder.is_link(backup.get_file()) or staged.is_link(_payload.get_file()):
		_status("ready", "Couldn't safely access the game files. Your install was not changed.", 1.0)
		return
	# Check exact size/header again; staged file is in its own random directory.
	if _file_size(_payload) != int(offer.size) or not _has_expected_header(_payload, platform()):
		_cleanup()
		_status("failed", "The verified download is no longer intact. Your install was not changed.")
		return
	if platform() == "Linux":
		var mode := FileAccess.get_unix_permissions(exe)
		if FileAccess.set_unix_permissions(_payload, mode) != OK:
			_status("ready", "Couldn't make the staged game executable. Your install was not changed.", 1.0)
			return
	# Keep a recoverable previous executable beside the unchanged shortcut path.
	if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup) != OK:
		_status("ready", "Couldn't replace the existing .previous backup. Your install was not changed.", 1.0)
		return
	if platform() == "Linux":
		# A same-directory hard link preserves the currently running inode.
		# POSIX rename then replaces the executable in one atomic step.
		var ln := "/usr/bin/ln" if FileAccess.file_exists("/usr/bin/ln") else "/bin/ln"
		if OS.execute(ln, ["--", exe, backup]) != 0:
			_cleanup()
			_status("manual", "This install folder doesn't support a safe backup. Keep your current game and download the update manually from GitHub Releases.")
			return
	elif DirAccess.rename_absolute(exe, backup) != OK:
		# Some Windows installs lock the running image against renames.
		_cleanup()
		_status("manual", "Windows locked the running game. Close it, then replace the executable with the matching download from GitHub Releases.")
		return
	if DirAccess.rename_absolute(_payload, exe) != OK:
		_rollback(backup, exe, "Couldn't put the new game in place.")
		return
	if not _launch(exe):
		if platform() == "Windows":
			DirAccess.rename_absolute(exe, _payload)
		_rollback(backup, exe, "The updated game couldn't launch.")
		return
	_cleanup()
	_finish_restart()

func _launch(exe: String) -> bool:
	var args := OS.get_cmdline_args()
	var user_args := OS.get_cmdline_user_args()
	if not user_args.is_empty():
		args.append("--")
		args.append_array(user_args)
	return OS.create_process(exe, args) > 0

func _finish_restart() -> void:
	get_tree().quit()

func _rollback(backup: String, exe: String, reason: String) -> void:
	var restored := DirAccess.rename_absolute(backup, exe) == OK
	_cleanup()
	if restored:
		_status("failed", reason + " The previous game was restored.")
	else:
		_status("failed", reason + " Restore the .previous file manually before closing the game.")

func _abort(reason: String) -> void:
	if not _command.is_empty():
		OS.kill(_command["pid"])
		_command.clear()
	_stdout.clear()
	set_process(false)
	_cleanup()
	_status("failed", reason)

func _cleanup() -> void:
	if not _payload.is_empty() and FileAccess.file_exists(_payload):
		DirAccess.remove_absolute(_payload)
	if not _stage_dir.is_empty():
		DirAccess.remove_absolute(_stage_dir)
	_payload = ""
	_stage_dir = ""

func _exit_tree() -> void:
	if _http != null:
		_http.cancel_request()
	if not _command.is_empty():
		OS.kill(_command["pid"])
		_command.clear()
	if _hash != null:
		_hash.wait_to_finish()
		_hash = null
	_cleanup()
