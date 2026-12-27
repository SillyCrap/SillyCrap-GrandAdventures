extends SceneTree
# Native production PauseMenu test, no game-world startup, no live device GPU
# claim. Run with isolated user://. Verifies actual source assets and switches.
class Seat:
	var slot:=1
	var device:=0
	var remote:=false
	var leaving:=false
	var view:Control
	var cam
	var vp
class PreviewMain extends Node:
	var players:Array=[]
	var menus:Dictionary={}
	var pause
	var narrator
	var net
	var guest:=false
	var split:=false
	func player(slot:int):
		for p in players:
			if p.slot==slot:return p
		return null
	func local_split_menu_mode()->bool:return split
	func title_menu_accepts_pad(e:InputEvent)->bool:return e.device==0
	func _refresh_menu_pause():pass
	func menu_for(slot:int):return menus.get(slot)
	func free_slot()->int:return 0
	func consume_menu_back(_slot:int):pass
var failures:=0
var passes:=0
func _initialize()->void:run.call_deferred()
func expect(ok:bool,label:String)->void:
	if ok: passes+=1; print("PASS ",label)
	else: failures+=1; push_error("FAIL "+label)
func frames(n:=4)->void:
	for i in n:await process_frame
func tap(which:int)->void:
	for pressed:bool in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.device=0;e.button_index=which;e.pressed=pressed;e.pressure=float(pressed)
		root.push_input(e,true)
func run()->void:
	root.size=Vector2i(1280,720)
	root.disable_3d=true
	RenderingServer.render_loop_enabled=false
	var game:=PreviewMain.new();root.add_child(game)
	var seat:=Seat.new();seat.vp=root;game.players.append(seat)
	var menu=load("res://scripts/pause_menu.gd").new().setup(game)
	root.add_child(menu);game.pause=menu;game.menus[1]=menu
	menu.visible=true;menu.title_settings=true;menu._show("graphics")
	await frames()
	var b:Button=menu.pages.graphics.find_child("Graphics_neural_rendering",true,false)
	expect(b!=null and not b.disabled and b.is_visible_in_tree(),"live Graphics entry")
	expect(not menu.pages.has("graphics_neural"),"lab not loaded by ordinary graphics menu")
	var saves:Script=load("res://scripts/save_game.gd")
	var saved:Dictionary=saves.settings.duplicate(true)
	b.grab_focus();await frames()
	tap(JOY_BUTTON_A)
	await frames()
	expect(menu.page=="graphics_neural","real controller Graphics opens new lab page")
	var pane:Control=menu.pages.graphics_neural
	var lab:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(lab.viewport is SubViewport and lab.viewport.own_world_3d,"preview has isolated 3D world")
	expect(lab.neural and not lab.sun.visible,"neural on replaces conventional lights")
	expect(not lab.materials.is_empty(),"authentic meshes collected")
	var ids:Dictionary={}
	for entry:Dictionary in lab.materials:
		ids[entry.id]=true
		expect(entry.mesh.material_override==entry.neural and entry.mesh.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"neural material + shadow suppression for source mesh")
		expect(entry.neural.get_shader_parameter("weights") is Texture2D,"actual learned tensor bound")
	expect(ids.size()==4,"all 3 genuine asset classes plus snow")
	var before:Vector3=lab.camera.position
	lab._orbit(.35);expect(before.distance_to(lab.camera.position)>.5,"actual rotating camera")
	var light_before=lab.preset
	lab._next_light()
	expect(lab.preset!=light_before and lab.materials[0].neural.get_shader_parameter("proxy_depth")==lab.atlases[lab.preset],"next learned lighting preset and proxy")
	lab.switch.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(not lab.neural and lab.sun.visible,"normal renderer fallback with light")
	for entry:Dictionary in lab.materials:
		expect(entry.mesh.material_override==entry.original and entry.mesh.cast_shadow==entry.cast,"original material and shadow state restored")
	tap(JOY_BUTTON_A);await frames();expect(lab.neural,"repeatable real neural switch")
	# Switch experiments from the actual controller-selected selector. Only
	# one live viewport may survive, and no source asset or save is changed.
	var scene_ref:WeakRef=weakref(lab)
	var larry_btn:Button=pane.find_child("NeuralLarry",true,false)
	larry_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	var larry:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(scene_ref.get_ref()==null,"switch releases previous scenery viewport")
	expect(larry!=null and larry.ready_for_neural,"Larry selector loads actual neural runtime")
	expect(larry.mode==0 and larry.sun.visible,"Larry defaults to exact conventional mode")
	expect(larry.rig.get_bone_count()==32 and larry.cloth!=null,"real rig and native cloth present in menu")
	larry.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(larry.mode==1 and not larry.sun.visible,"controller enables true Full Larry neural shader")
	tap(JOY_BUTTON_A);await frames()
	expect(larry.mode==2,"controller cycles to actual Bare learned model")
	tap(JOY_BUTTON_A);await frames()
	expect(larry.mode==0 and larry.sun.visible,"controller restores original Larry renderer")
	var larry_ref:WeakRef=weakref(larry)
	var photo_btn:Button=pane.find_child("NeuralPhoto",true,false)
	photo_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	var photo:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(larry_ref.get_ref()==null,"photo switch frees animated Larry lab and cloth")
	expect(photo.ready_for_neural and photo.mode==0 and photo.sky_exact,"photo teacher runtime exact resources and shared sky, default Original")
	photo.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	expect(photo.mode==1 and photo.active_atlases.size()==4 and photo.active_proxy!=null,"real Full photo learned material plus lighting model")
	photo.albedo_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(photo.show_albedo,"actual learned albedo diagnostic")
	photo.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(photo.mode==2 and photo.active_atlases.is_empty() and photo.active_proxy==null,"separate No Atlas model removes both inputs")
	tap(JOY_BUTTON_A);await frames()
	expect(photo.mode==3 and photo.active_atlases.is_empty(),"separate Geometry model")
	tap(JOY_BUTTON_A);await frames()
	expect(photo.mode==0 and photo.sun.visible and photo.active_weight==null,"Original fallback releases learned tensors and restores light")
	var photo_ref:WeakRef=weakref(photo)
	var scene_btn:Button=pane.find_child("NeuralScenery",true,false)
	scene_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	expect(photo_ref.get_ref()==null,"switch releases photographic lab viewport and sky")
	lab=pane.find_child("NeuralExperimentContent",true,false)
	expect(lab.neural,"scenery experiment reopens independently")
	var old_ref:WeakRef=weakref(lab)
	lab.close_requested.emit()
	await frames()
	expect(menu.page=="graphics" and not menu.pages.has("graphics_neural") and old_ref.get_ref()==null,"close releases learned materials and viewport")
	expect(saves.settings==saved,"neural demo never changes gameplay settings or saves")
	b.pressed.emit();await frames()
	expect(menu.pages.has("graphics_neural"),"reopen")
	menu._back();await frames()
	expect(menu.page=="graphics" and not menu.pages.has("graphics_neural"),"back releases scene")
	lab=null; larry=null; photo=null; photo_btn=null; larry_btn=null; scene_btn=null; pane=null; b=null
	menu.queue_free();game.queue_free();menu=null;game=null;await frames(8)
	print("NEURAL_LAB_RESULT ",passes,"/",passes+failures)
	quit(1 if failures else 0)
