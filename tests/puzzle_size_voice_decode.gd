extends SceneTree
func _initialize():
	var clip:=AudioStreamOggVorbis.load_from_file("res://assets/narrator/hint_puzzle_size.ogg")
	var existing:=AudioStreamOggVorbis.load_from_file("res://assets/narrator/hint_sigh.ogg")
	var ok:=clip!=null and existing!=null and clip.get_length()>2. and clip.get_length()<4. and existing.get_length()>2.
	print("NARRATOR VOICE DECODE ",ok," new seconds ",clip.get_length() if clip else -1.," comparison seconds ",existing.get_length() if existing else -1.)
	quit(0 if ok else 1)
