extends SceneTree
const BADGE := preload("res://scripts/online_presence.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(720,400)
	var panel := BADGE.new()
	root.add_child(panel)
	assert(not panel.visible)
	panel.update_party([[1,"Stiffles"]],1)
	assert(not panel.visible,"The host's solo session is not an online party.")
	panel.update_party([[1,"Stiffles"],[2,"Larry"]],2)
	await process_frame
	assert(panel.visible and panel.seat_text.contains("P2 Larry (you)"))
	assert(panel.get_global_rect().end.x <= root.size.x)
	assert(panel._chips.get_child(0).get_theme_color("font_color")!=panel._chips.get_child(1).get_theme_color("font_color"))
	panel.update_party([[1,"Stiffles"],[2,"Larry"],[3,"Cheeks"],[4,"Walter"],[5,"Chef Whiskers"]],5)
	await process_frame
	assert(panel._title.text.contains("5") and panel._chips.get_child(2).text=="+3")
	assert(panel.seat_text.contains("P5 Chef Whiskers (you)"))
	var out:=OS.get_environment("ONLINE_PRESENCE_SHOT")
	if not out.is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(out)==OK)
	panel.update_party([],0)
	assert(not panel.visible and panel.seat_text.is_empty())
	print("ONLINE BADGE PASS: hidden solo, seat colors, guest label, five-seat cap, clears on disconnect")
	quit()
