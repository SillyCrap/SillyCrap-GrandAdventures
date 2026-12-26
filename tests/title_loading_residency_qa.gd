extends SceneTree
var ok:=0
var bad:=0
func check(b:bool,label:String):ok+=int(b);bad+=int(not b);print("PASS " if b else "FAIL ",label)
func _initialize():run.call_deferred()
func run():
	var title:Control=load("res://scripts/cliffside_title.gd").new();root.add_child(title)
	await process_frame
	title.skip_intro()
	var view:SubViewport=title._stage
	check(is_instance_valid(view) and view.own_world_3d and is_instance_valid(title._camera),"original title theater is live")
	var old:WeakRef=weakref(view)
	title.release_loading_theater()
	check(title._stage==null and not title.is_processing() and title._loading_caption.visible,"chosen adventure stops rendering immediately")
	await process_frame
	await process_frame
	check(not is_instance_valid(old.get_ref()) and not title.has_node("PeakTheater"),"actual title render target and scene tree freed")
	title.release_loading_theater()
	title.set_menu_active(true)
	check(title.play_button.is_visible_in_tree() and not title._loading_caption.visible,"failed request can return to usable original menu controls")
	var main_source:Script=load("res://scripts/main.gd")
	check(main_source.can_instantiate(),"actual Main startup integration parses")
	title.queue_free();await process_frame
	print("TITLE RELEASE ",ok,"/",ok+bad);quit(int(bad>0))
