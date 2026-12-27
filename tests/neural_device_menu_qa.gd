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
func complete(b:Node)->bool:
	var start:=Time.get_ticks_msec()
	while b.busy() and Time.get_ticks_msec()-start<47000:
		await process_frame
	return not b.busy() and b.state=="ready"
func max_error(a:PackedFloat32Array,b:PackedFloat32Array)->float:
	if a.size()!=b.size():return INF
	var e:=0.
	for i in a.size():e=maxf(e,absf(a[i]-b[i]))
	return e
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
	var volume_btn:Button=pane.find_child("NeuralVolume",true,false)
	expect(volume_btn!=null and volume_btn.focus_mode==Control.FOCUS_ALL and volume_btn.is_visible_in_tree(),"Smoke / Honey Steam selector visible and controller-focusable")
	volume_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	var volume:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(photo_ref.get_ref()==null,"volume switch releases photographic lab")
	expect(volume!=null and volume.ready_lab and volume.mode==0,"actual volume lab opens default original/raw")
	var vl:Script=load("res://scripts/visual/neural_volume_lab.gd")
	expect(vl.digest(vl.noise_bytes())==vl.NOISE_SHA,"native lossless noise resource hash")
	expect(vl.digest(vl.weight_image().get_data())==vl.WEIGHT_SHA,"exact native trained weights hash")
	expect(volume.all_passes.size()==9 and volume.weights_tex==null and volume.coarse.is_empty() and volume.dense.is_empty(),"original raw does not allocate any learned or dense chain")
	expect(volume.sparse.optics.size==Vector2i(120,360),"actual sparse optical target")
	for vp:SubViewport in volume.all_passes:
		expect(vp.disable_3d and vp.world_2d!=null and vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"isolated active raw data viewport")
	volume.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(volume.mode==1 and volume.all_passes.size()==19 and volume.weights_tex is ImageTexture and volume.neural_passes.size()==3,"controller chooses genuine learned network and coarse support")
	expect(volume.neural_mat.get_shader_parameter("weights")==volume.weights_tex,"actual shader receives exact trained texture")
	expect(volume.neural_mat.get_shader_parameter("sparse_tex")==volume.sparse.optics.get_texture(),"actual shader receives live sparse optical input")
	expect(volume.neural_mat.get_shader_parameter("coarse_tex")==volume.coarse.optics.get_texture(),"actual shader receives live coarse optical input")
	var old_neural:WeakRef=weakref(volume.neural_passes[-1])
	tap(JOY_BUTTON_A);await frames()
	expect(volume.mode==2 and volume.all_passes.size()==9 and volume.sparse.is_empty() and volume.neural_passes.is_empty() and volume.weights_tex==null,"dense reference lazy allocation and all unused neural/sparse released")
	expect(old_neural.get_ref()==null,"retired learned viewport freed")
	tap(JOY_BUTTON_A);await frames()
	expect(volume.mode==3 and volume.all_passes.size()==28 and volume.outputs[0].visible and volume.outputs[1].visible and volume.outputs[2].visible,"controller compare enables three actual modes")
	var dense_ref:WeakRef=weakref(volume.dense.optics)
	var old_wind:float=volume.wind
	var wb:Button=volume.find_child("VolumeWindPlus",true,false)
	wb.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(volume.wind>old_wind and is_equal_approx(volume.neural_mat.get_shader_parameter("wind"),volume.wind),"controller wind changes actual field/model input")
	var rot:Button=volume.find_child("VolumeRotateRight",true,false)
	var old_angle:float=volume.camera_base
	rot.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(volume.camera_base>old_angle,"controller rotates density view")
	var lb:Button=volume.find_child("VolumeLight",true,false)
	var old_side:int=volume.light_side
	lb.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(volume.light_side==-old_side and volume.neural_mat.get_shader_parameter("light_side")==volume.light_side,"controller changes actual shadow direction")
	volume.tint_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(not volume.honey and volume.neural_mat.get_shader_parameter("honey")==false,"controller switches honey to cold")
	volume.freeze_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	var old_t:float=volume.t
	volume._process(.20)
	expect(volume.frozen and is_equal_approx(old_t,volume.t),"freeze stops coherent simulation")
	tap(JOY_BUTTON_A);await frames();volume._process(.20)
	expect(not volume.frozen and volume.t>old_t,"resume advances coherent simulation")
	# Real menu resizing; fixed numerical texture dimensions stay intact.
	# Use real Seat.view geometry since title render-size overrides can keep
	# the root logical viewport fixed even when its Window is resized.
	var extra_seat:=Seat.new();extra_seat.slot=2
	game.players.append(extra_seat)
	seat.view=Control.new();root.add_child(seat.view);seat.view.size=Vector2(640,360)
	game.split=true;menu._fit_to_player();await frames()
	print("Narrow fit ",menu.fit_rect," scale ",menu.root_box.scale," dense ",volume.dense.optics.size)
	expect(menu.fit_rect.size==Vector2(640,360) and menu.root_box.scale.x>0.0 and menu.root_box.scale.x<1.0 and volume.mode==3 and volume.dense.optics.size==Vector2i(120,360),"narrow split viewport scales menu while preserving active model and data texture dimensions")
	game.players.erase(extra_seat);seat.view.queue_free();seat.view=null
	game.split=false;menu._fit_to_player();await frames()
	volume.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(volume.mode==0 and volume.all_passes.size()==9 and volume.weights_tex==null and dense_ref.get_ref()==null,"return to original releases dense and learned resources")
	var volume_ref:WeakRef=weakref(volume)
	var device_btn:Button=pane.find_child("NeuralDeviceTest",true,false)
	expect(device_btn!=null and device_btn.is_visible_in_tree() and device_btn.focus_mode==Control.FOCUS_ALL,"visible fifth Inference Device Test selector")
	expect(pane.find_child("NeuralExperimentSelector",true,false).get_child_count()==5,"original four lab selectors plus one device test")
	device_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	var device_lab:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(volume_ref.get_ref()==null and device_lab.ready_lab,"switch from volume releases all model viewports")
	var bridge:Node=device_lab.bridge
	expect(bridge.install_ok and bridge.device_rows.is_empty() and not bridge.busy(),"exact optional installed files verify; no sidecar before explicit probe")
	expect(not bridge.supported() and device_lab.probe.disabled and device_lab.status.text.contains("Install Python"),"source without fixed optional interpreter shows clear unavailable status")
	# QA only explicitly supplies installed trusted Python, not a production
	# environment override. Production uses its fixed install interpreter.
	bridge.python_path=OS.get_environment("NEURAL_DEVICE_QA_PYTHON")
	device_lab._refresh()
	expect(bridge.supported() and not device_lab.probe.disabled,"explicit QA interpreter now ready")
	device_lab.probe.grab_focus();await frames();tap(JOY_BUTTON_A)
	expect(bridge.busy(),"controller Probe activates actual local async sidecar")
	expect(await complete(bridge),"real enumerated device result reaches native menu")
	expect(device_lab.device_buttons.size()==bridge.device_rows.size(),"actual per-device check controls built")
	var cpu_btn:CheckButton=null
	for btn in device_lab.device_buttons:
		if btn.get_meta("device_id")=="cpu:local":cpu_btn=btn
	expect(cpu_btn!=null and cpu_btn.focus_mode==Control.FOCUS_ALL,"actual CPU selection controller-focusable")
	cpu_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(cpu_btn.button_pressed,"controller chooses exact CPU device")
	device_lab.cpu_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(device_lab.cpu_count==2,"controller advances CPU worker lane count")
	device_lab.run_button.grab_focus();await frames();tap(JOY_BUTTON_A)
	expect(bridge.busy(),"actual selected worker inference launched")
	expect(await complete(bridge),"real selected inference completed in menu")
	var reference:=FileAccess.get_file_as_bytes("res://tests/neural_device_original_reference.bin").to_float32_array()
	expect(max_error(bridge.optical,reference)<.00002 and bridge.optical.size()==43200,"native menu optical parity against exact original model")
	expect(bridge.result.selected[0].id=="cpu:local" and bridge.result.audit.tiles_per_lane.size()==2 and device_lab.result_view.texture!=null,"actual selected CPU two lanes plus native result texture")
	var software:CheckButton=null
	for b0 in device_lab.device_buttons:
		if str(b0.get_meta("device_id")).begins_with("egl:software:"):software=b0
	if software!=null:
		cpu_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
		software.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
		expect(not cpu_btn.button_pressed and software.button_pressed,"controller selects actual explicit software-compute adapter only")
		device_lab.run_button.grab_focus();await frames();tap(JOY_BUTTON_A)
		expect(await complete(bridge),"selected native EGL sidecar executes actual compute")
		expect(max_error(bridge.optical,reference)<.0002 and bridge.result.selected[0].id==software.get_meta("device_id"),"software compute optical parity and explicit identity")
		expect(not bridge.start_infer([software.get_meta("device_id")],1) and not bridge.busy(),"software is never counted as physical GPU")
	# Preserve real menu save state; switching while job is in flight
	# cancels child and disposes local job, not a retained service.
	var device_ref:WeakRef=weakref(device_lab)
	expect(bridge.start_probe(),"actual second device job starts")
	var pending_dir:String=bridge.job_dir
	expect(bridge.pid>0,"sidecar PID belongs to active local request")
	var scene_btn:Button=pane.find_child("NeuralScenery",true,false)
	scene_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	expect(device_ref.get_ref()==null,"switch releases entire device test and bridge")
	expect(not DirAccess.dir_exists_absolute(pending_dir),"switch cancels selected sidecar process and its local files")
	lab=pane.find_child("NeuralExperimentContent",true,false)
	expect(lab.neural,"scenery experiment reopens independently")
	var old_ref:WeakRef=weakref(lab)
	lab.close_requested.emit()
	await frames()
	expect(menu.page=="graphics" and not menu.pages.has("graphics_neural") and old_ref.get_ref()==null,"close releases learned materials and viewport")
	expect(saves.settings==saved,"neural demo never changes gameplay settings or saves")
	b.pressed.emit();await frames()
	expect(menu.pages.has("graphics_neural"),"reopen")
	var reopen_pane:Control=menu.pages.graphics_neural
	var reopen_btn:Button=reopen_pane.find_child("NeuralVolume",true,false)
	reopen_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	var reopened:Control=reopen_pane.find_child("NeuralExperimentContent",true,false)
	var reopened_ref:WeakRef=weakref(reopened)
	expect(reopened.ready_lab and reopened.mode==0 and reopened.all_passes.size()==9,"volume reopens cleanly without retained state")
	menu._back();await frames()
	expect(reopened_ref.get_ref()==null,"Back closes volume and all lazy data passes")
	expect(menu.page=="graphics" and not menu.pages.has("graphics_neural"),"back releases scene")
	lab=null; larry=null; photo=null; photo_btn=null; larry_btn=null; scene_btn=null; pane=null; b=null
	menu.queue_free();game.queue_free();menu=null;game=null;await frames(8)
	print("NEURAL_DEVICE_MENU_RESULT ",passes,"/",passes+failures)
	quit(1 if failures else 0)
