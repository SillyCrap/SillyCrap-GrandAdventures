extends SceneTree
class Host extends Node:
	var players := [1,2]
	var state := 1
	var level: Node
func _initialize():
	call_deferred("run")
func run():
	var capture := root.get_node("WorldPerfCapture")
	var enabled := "--profile-world" in OS.get_cmdline_user_args()
	if capture.is_processing() != enabled:
		push_error("Opt-in processing state incorrect")
		quit(1)
		return
	if not enabled:
		print("PASS no opt-in: no file/processing")
		quit(0)
		return
	var host := Host.new()
	root.add_child(host)
	host.add_to_group("stiffles_graphics_host")
	await create_timer(1.1).timeout
	host.level = Node.new()
	host.add_child(host.level)
	await create_timer(1.15).timeout
	capture._file.flush()
	var data := FileAccess.get_file_as_string(capture._path).strip_edges().split("\n")
	var good := data.size() >= 3 and data[0].contains("frame_p95_ms") and data[1].contains("building,2") and data[2].contains("playing,2")
	print("PASS" if good else "FAIL", " opt-in samples=",data.size()-1)
	quit(0 if good else 1)
