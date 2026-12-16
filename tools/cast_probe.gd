extends SceneTree
## Casting with a real renderer: frames are read back, encoded off the main thread and sent; counts them.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.start(1)
	var c = main.cast
	c.test_sink = []
	c.start(main.player(2))
	var t0 := Time.get_ticks_msec()
	var n := 0
	while n < 24:
		await process_frame
		n += 1
	print("CAST frames rendered: ", n, " in ", Time.get_ticks_msec() - t0, " ms")
	var jpegs := 0; var bytes := 0
	for m in c.test_sink:
		if m[4] == 2 and m[6] == 0xFF and m[7] == 0xD8:
			jpegs += 1; bytes += m.size()
	print("CAST jpegs=%d, avg %d KB, skipped=%d, encode %.1f ms" % [jpegs, bytes / maxi(jpegs, 1) / 1024, c.skipped, c.enc_ms.get(2, 0.0)])
	quit()
