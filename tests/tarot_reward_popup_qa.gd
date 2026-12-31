extends SceneTree
const POPUP := preload("res://scripts/tarot_reward_popup.gd")
const PANEL := preload("res://scripts/player_view_panel.gd")
var checks := 0
var failures := 0
func expect(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	# Actual Main.Player records and actual PlayerViewPanel class; no world
	# loading needed to verify the exact local canvas ownership/layout.
	var MAIN = load("res://scripts/main.gd")
	var main = MAIN.new()
	var screens := Control.new()
	root.add_child(screens)
	screens.size=Vector2(1280,720)
	for slot in [1,2,5]:
		var p=MAIN.Player.new()
		p.slot=slot
		p.view=PANEL.new()
		p.vp=SubViewport.new()
		p.view.setup(p.vp,false)
		screens.add_child(p.view)
		main.players.append(p)
	for p in main.players:
		var rect: Rect2=MAIN.layout_rects([1,2,5],screens.size)[p.slot]
		p.view.position=rect.position
		p.view.size=rect.size
	await process_frame
	expect(POPUP.show_for(main,2,2),"actual Main Player 2 receives card 2")
	var a: Control=main.player(2).view.get_node("TarotRewardPopup")
	expect(a.card_id==2 and a.card_title=="Venom Coil Medusa","exact deck ID and title")
	expect(a.face.resource_path=="res://assets/ui/tarot/face_02.webp" and a.back.resource_path=="res://assets/ui/tarot/back.jpg","authentic authored face and back textures")
	expect(a.face.get_width()>1000 and a.face.get_height()>1000,"full source art resolution")
	expect(a.get_parent()==main.player(2).view and main.player(1).view.get_node_or_null("TarotRewardPopup")==null and main.player(5).view.get_node_or_null("TarotRewardPopup")==null,"no sibling or global overlay leakage")
	expect(a.mouse_filter==Control.MOUSE_FILTER_IGNORE and a.focus_mode==Control.FOCUS_NONE and a.get_child_count()==0,"no input capture or focus children")
	expect(a.clip_contents and a.size.is_equal_approx(main.player(2).view.size),"seat rectangle clipped and full")
	expect(not POPUP.show_for(main,2,2),"duplicate concurrent notification rejected")
	expect(not POPUP.show_for(main,4,2) and not POPUP.show_for(main,1,999),"missing seat and invalid card rejected")
	main.player(1).remote=true
	expect(not POPUP.show_for(main,1,2),"remote view never displayed on host")
	main.player(1).remote=false
	main.player(1).leaving=true
	expect(not POPUP.show_for(main,1,2),"departing seat rejected")
	main.player(1).leaving=false
	var viewport:SubViewport=main.player(5).vp
	var camera:=Camera3D.new()
	viewport.add_child(camera)
	camera.current=true
	var crown:=Node3D.new()
	viewport.add_child(crown)
	await process_frame
	var source:=Vector2(.31,.16)
	crown.global_position=camera.project_position(source*Vector2(viewport.size),6.)
	expect(POPUP.show_for(main,5,2,crown),"fifth seat blob has independent local overlay")
	var b: Control=main.player(5).view.get_node("TarotRewardPopup")
	expect(b.get_parent()==main.player(5).view and b.size.is_equal_approx(main.player(5).view.size),"blob overlay follows its own rect")
	b._project_opening()
	expect(b.opening_uv.distance_to(source)<.001 and a.opening_uv==Vector2.INF,"only the winning view projects its own world halo")
	crown.global_position=Vector3.BACK
	b._project_opening()
	expect(b.opening_uv.distance_to(source)<.001,"turning past the halo does not mirror it")
	crown.free()
	main.player(5).view.size=Vector2(240,410)
	main.player(2).view.size=Vector2(340,280)
	await process_frame
	expect(a.size.is_equal_approx(Vector2(340,280)),"dynamic resize follows split seat")
	expect(b._card_center(0.).distance_to(source*b.size)<.01 and b._card_center(1.95).distance_to(Vector2(120.,194.92))<.01,"resize after boss cleanup preserves the opening and final hover")
	var quad = a._card_polygon(Vector2(170,140),Vector2(100,150),0.0,0.0)
	var edge = a._card_polygon(Vector2(170,140),Vector2(100,150),PI*.5,0.0)
	expect(quad[1].x-quad[0].x>99.0 and edge[1].x-edge[0].x<3.0,"front-to-edge 3D-style spin geometry")
	var clipped = a._clip_band(PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),0.75,true)
	expect(clipped.size()>=3 and Array(clipped).all(func(v):return v.x+v.y*.5>=.749),"shine clipped inside authentic card polygon")
	# Exercise actual draw throughout normal lifetime; real clock rather than a
	# mock setter, and remove an independently live view mid-presentation.
	var top:Vector2=a._card_center(0.)
	var mid:Vector2=a._card_center(.96)
	var rest:Vector2=a._card_center(1.95)
	expect(top.y<0. and top.y<mid.y and mid.y<rest.y and rest.distance_to(Vector2(170,128.24))<.02,"card descends from above the resized seat into a centered hover")
	await create_timer(1.5).timeout
	expect(is_instance_valid(a) and a.elapsed<POPUP.DROP,"seat reserved while the boss rises")
	await create_timer(POPUP.DROP).timeout
	expect(is_instance_valid(a) and a.elapsed>POPUP.DROP+1.3 and a.elapsed<POPUP.DROP+2.0,"card lives through descent and spin")
	main.player(5).view.queue_free()
	await process_frame
	await process_frame
	expect(not is_instance_valid(b),"seat teardown disposes its reward")
	await create_timer(POPUP.LIFE-a.elapsed+.25).timeout
	expect(not is_instance_valid(a),"reward disappears automatically")
	expect(main.player(1).view.get_node_or_null("TarotRewardPopup")==null,"other seat remains untouched after expiry")
	print("TOTAL ",checks-failures,"/",checks)
	main.free()
	screens.queue_free()
	await process_frame
	quit(1 if failures else 0)
