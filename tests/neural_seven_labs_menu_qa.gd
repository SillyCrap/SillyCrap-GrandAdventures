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
func stick_right()->void:
	for value:float in [0.0,.9,0.0]:
		var e:=InputEventJoypadMotion.new()
		e.device=0;e.axis=JOY_AXIS_LEFT_X;e.axis_value=value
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
	expect(pane.find_child("NeuralExperimentSelector",true,false).get_child_count()==7,"all six prior selectors plus one implicit jar lab")
	device_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	var device_lab:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(volume_ref.get_ref()==null and device_lab.ready_lab,"switch from volume releases all model viewports")
	var bridge:Node=device_lab.bridge
	expect(bridge.install_ok and bridge.device_rows.is_empty() and not bridge.busy(),"exact optional installed files verify; no sidecar before explicit probe")
	var torch_capture_text:=OS.get_environment("NEURAL_DEVICE_QA_TORCH_ROW")
	if not torch_capture_text.is_empty():
		var torch_capture:Variant=JSON.parse_string(torch_capture_text)
		expect(torch_capture is Dictionary and torch_capture.get("backend")=="torch-cuda" and bridge._valid_rows([torch_capture]),"actual captured Torch device registry row accepted by native reply validator")
		expect(bridge.device_rows.is_empty() and not bridge.busy(),"captured schema validation does not register any fake local hardware or start work")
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
	var card_btn:Button=pane.find_child("NeuralCardboard",true,false)
	expect(card_btn!=null and card_btn.is_visible_in_tree() and card_btn.focus_mode==Control.FOCUS_ALL,"visible sixth cardboard selector")
	card_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	expect(device_ref.get_ref()==null,"switch releases entire device test and bridge")
	expect(not DirAccess.dir_exists_absolute(pending_dir),"switch cancels selected sidecar process and its local files")
	var cardboard:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(cardboard.ready_lab and cardboard.mode==0 and card_btn.text.begins_with("✓"),"cardboard opens in original raw photo-card mode")
	expect(cardboard.tensors.is_empty() and cardboard.learned_view==null and cardboard.raw_view.size==Vector2i(192,120),"default raw no learned allocation")
	var card_script:Script=load("res://scripts/visual/cardboard_neural_lab.gd")
	for key:String in card_script.SHAPES:
		var im:Image=card_script.load_image(key)
		expect(im!=null and card_script.digest(im.get_data())==card_script.HASHES[key],"exact cardboard data "+key)
	var card_raw_ref:WeakRef=weakref(cardboard.raw_view)
	cardboard.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(cardboard.mode==1 and cardboard.tensors.size()==7 and cardboard.learned_view!=null,"real controller chooses trained single-photo reconstruction")
	expect(card_raw_ref.get_ref()==null,"learned mode retires raw viewport")
	for key:String in card_script.LAYERS:
		expect(cardboard.learned_mat.get_shader_parameter(key)==cardboard.tensors[key],"actual learned layer "+key)
	expect(cardboard.learned_mat.get_shader_parameter("images")==cardboard.cards and cardboard.learned_mat.get_shader_parameter("descriptor_tex")==cardboard.descriptor,"actual single-photo and appearance inputs")
	tap(JOY_BUTTON_A);await frames()
	expect(cardboard.mode==2 and cardboard.learned_mat.get_shader_parameter("mode")==2 and cardboard.tensors.size()==7,"neutralized picture diagnostic keeps same trained weights")
	tap(JOY_BUTTON_A);await frames()
	expect(cardboard.mode==3 and cardboard.raw_view!=null and cardboard.learned_view!=null and cardboard.raw_panel.visible and cardboard.learned_panel.visible,"compare actual raw and learned panels")
	var card_before:Vector3=cardboard.camera_position()
	var card_rotate:Button=cardboard.find_child("CardboardRotateRight",true,false)
	card_rotate.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(cardboard.camera_position().distance_to(card_before)>.3 and cardboard.learned_mat.get_shader_parameter("camera").distance_to(cardboard.camera_position())<.00001,"real controller rotates actual camera rays")
	var card_cam_index:int=cardboard.camera_index
	var card_next:Button=cardboard.find_child("CardboardNextView",true,false)
	card_next.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(cardboard.camera_index!=card_cam_index and is_equal_approx(cardboard.angle,0),"held-out camera preset changes")
	var card_light_index:int=cardboard.light_index
	var card_light:Button=cardboard.find_child("CardboardNextLight",true,false)
	card_light.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(cardboard.light_index!=card_light_index and cardboard.learned_mat.get_shader_parameter("light").distance_to(card_script.LIGHTS[cardboard.light_index])<.00001,"real trained light input changes")
	var narrow_seat:=Seat.new();narrow_seat.slot=2;game.players.append(narrow_seat)
	seat.view=Control.new();root.add_child(seat.view);seat.view.size=Vector2(640,360)
	game.split=true;menu._fit_to_player();await frames()
	expect(menu.fit_rect.size==Vector2(640,360) and menu.root_box.scale.x>0.0 and menu.root_box.scale.x<1.0 and cardboard.raw_view.size==Vector2i(192,120) and cardboard.learned_view.size==Vector2i(192,120),"cardboard fits 640×360 split seat without numerical grid resizing")
	game.players.erase(narrow_seat);seat.view.queue_free();seat.view=null
	game.split=false;menu._fit_to_player();await frames()
	var card_learned_ref:WeakRef=weakref(cardboard.learned_view)
	cardboard.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(cardboard.mode==0 and cardboard.tensors.is_empty() and card_learned_ref.get_ref()==null,"return to original releases trained tensors and viewport")
	tap(JOY_BUTTON_A);await frames()
	expect(cardboard.mode==1 and cardboard.tensors.size()==7,"learned resources can be restored")
	var card_ref:WeakRef=weakref(cardboard)
	var card_view_ref:WeakRef=weakref(cardboard.learned_view)
	var jar_btn:Button=pane.find_child("NeuralImplicitJar",true,false)
	expect(jar_btn!=null and jar_btn.is_visible_in_tree() and jar_btn.focus_mode==Control.FOCUS_ALL,"visible seventh Implicit Honey Jar selector")
	jar_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	expect(card_ref.get_ref()==null and card_view_ref.get_ref()==null,"switch to implicit jar frees entire active cardboard lab")
	var jar:Control=pane.find_child("NeuralExperimentContent",true,false)
	expect(jar.ready_for_field and jar.mode==0 and jar_btn.text.begins_with("✓") and jar.active_photo!=null,"implicit jar opens original single reference photo")
	expect(jar.active_base==null and jar.active_residual==null and jar.active_fallback==null,"raw reference allocates no implicit field")
	expect(jar.selector.item_count==4 and jar.mode_button.focus_mode==Control.FOCUS_ALL,"four genuine views and controller safe mode control")
	expect(jar.size.x>=530 and jar.size.y>=560 and jar.size.y<800 and jar.render_rect.size.y>=180 and jar.get_global_rect().encloses(jar.close_button.get_global_rect()) and jar.get_global_rect().encloses(jar.status.get_global_rect()),"implicit preview/control layout in actual menu")
	var jar_script:Script=load("res://scripts/visual/implicit_jar_lab.gd")
	for key:String in ["base","residual","photo","fallback"]:
		var bytes:PackedByteArray=jar_script._load_bytes(key)
		expect(bytes.size()==int(jar_script.DATA.TENSORS[key]["bytes"]),"exact implicit tensor "+key)
	jar.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(jar.mode==1 and jar.render_material.get_shader_parameter("display_mode")==1,"controller chooses actual clay field")
	expect(jar.active_base is ImageTexture3D and jar.active_base.get_width()==28 and jar.active_base.get_depth()==28,"implicit native coarse 28 cubed volume")
	expect(jar.active_residual is ImageTexture3D and jar.active_residual.get_width()==112 and jar.active_residual.get_depth()==112,"implicit native residual 112 cubed volume")
	expect(jar.render_material.get_shader_parameter("base_field")==jar.active_base and jar.render_material.get_shader_parameter("residual_field")==jar.active_residual and jar.render_material.get_shader_parameter("fallback_rows")==jar.active_fallback,"actual field shader native texture bindings")
	tap(JOY_BUTTON_A);await frames()
	expect(jar.mode==2 and jar.render_material.get_shader_parameter("display_mode")==2,"controller selects learned geometric depth")
	tap(JOY_BUTTON_A);await frames()
	expect(jar.mode==3 and jar.render_material.get_shader_parameter("display_mode")==3 and jar.render_material.get_shader_parameter("reference_photo")==jar.active_photo,"controller selects actual single-photo learned field")
	var jar_az_before:float=jar.azimuth
	jar.az_slider.grab_focus();await frames();stick_right();await frames()
	expect(jar.azimuth>jar_az_before and is_equal_approx(float(jar.render_material.get_shader_parameter("azimuth")),jar.azimuth),"controller azimuth slider moves actual field rays")
	var jar_el_before:float=jar.elevation
	jar.el_slider.grab_focus();await frames();stick_right();await frames()
	expect(jar.elevation>jar_el_before and is_equal_approx(float(jar.render_material.get_shader_parameter("elevation")),jar.elevation),"controller elevation slider moves actual field rays")
	var jar_light_before:float=jar.light_angle
	jar.light_slider.grab_focus();await frames();stick_right();await frames()
	var jd:=deg_to_rad(jar.light_angle)
	expect(jar.light_angle>jar_light_before and jar.render_material.get_shader_parameter("field_light").distance_to(Vector3(cos(jd),sin(jd),1.35))<.0001,"controller lighting slider drives actual field shading")
	jar.rotate_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	var jar_spin_before:float=jar.azimuth;jar._process(.25)
	expect(jar.auto_rotate and jar.azimuth>jar_spin_before,"controller live rotation changes actual field camera")
	tap(JOY_BUTTON_A);await frames()
	expect(not jar.auto_rotate,"controller stops implicit rotation")
	var jar_seat:=Seat.new();jar_seat.slot=2;game.players.append(jar_seat)
	seat.view=Control.new();root.add_child(seat.view);seat.view.size=Vector2(640,360)
	game.split=true;menu._fit_to_player();await frames()
	print("Implicit split fit ",menu.fit_rect," scale ",menu.root_box.scale," lab ",jar.size," preview ",jar.render_rect.size)
	expect(menu.fit_rect.size==Vector2(640,360) and menu.root_box.scale.x>=.30 and menu.root_box.scale.x<1.0 and jar.render_rect.size.y>=180 and jar.render_rect.size.y<450 and jar.size.y<800 and jar.get_global_rect().encloses(jar.close_button.get_global_rect()) and jar.get_global_rect().encloses(jar.status.get_global_rect()) and jar.mode==3,"implicit jar fits readable narrow 640×360 split seat")
	var jar_split_before:float=jar.azimuth
	menu.remembered_focus=jar.az_slider;stick_right();await frames()
	expect(jar.azimuth>jar_split_before,"actual split-seat joystick adjusts implicit slider without stealing focus")
	game.players.erase(jar_seat);seat.view.queue_free();seat.view=null
	game.split=false;menu._fit_to_player();await frames()
	jar.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(jar.mode==0 and jar.active_base==null and jar.active_residual==null and jar.active_fallback==null and jar.render_material.get_shader_parameter("base_field")==null,"controller returns raw photo and releases all field textures")
	tap(JOY_BUTTON_A);await frames()
	expect(jar.mode==1 and jar.active_base!=null and jar.active_residual!=null,"implicit field can be restored")
	expect(jar.find_children("*","MeshInstance3D",true,false).is_empty(),"implicit lab contains no source render mesh")
	var jar_ref:WeakRef=weakref(jar)
	var scene_btn:Button=pane.find_child("NeuralScenery",true,false)
	scene_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames(8)
	expect(jar_ref.get_ref()==null,"switch to scenery frees entire active implicit jar lab")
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
	b.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	var card_page:Control=menu.pages.graphics_neural
	var card_reopen:Button=card_page.find_child("NeuralCardboard",true,false)
	card_reopen.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	var card_reentered:Control=card_page.find_child("NeuralExperimentContent",true,false)
	expect(card_reentered.mode==0 and card_reentered.ready_lab and card_reentered.tensors.is_empty(),"cardboard reopens default raw with no retained learned state")
	var card_close_ref:WeakRef=weakref(card_reentered)
	var card_close:Button=card_reentered.find_child("CardboardClose",true,false)
	card_close.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(menu.page=="graphics" and not menu.pages.has("graphics_neural") and card_close_ref.get_ref()==null,"controller Close frees cardboard and returns Graphics")
	expect(saves.settings==saved,"six prior experiments leave saved graphics and settings unchanged")
	b.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	var jar_page:Control=menu.pages.graphics_neural
	var jar_reopen_btn:Button=jar_page.find_child("NeuralImplicitJar",true,false)
	jar_reopen_btn.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	var jar_reentered:Control=jar_page.find_child("NeuralExperimentContent",true,false)
	expect(jar_reentered.ready_for_field and jar_reentered.mode==0 and jar_reentered.active_residual==null,"implicit jar reopens raw without retained field state")
	jar_reentered.mode_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(jar_reentered.active_residual!=null,"reopened field actual allocation")
	var jar_close_ref:WeakRef=weakref(jar_reentered)
	jar_reentered.close_button.grab_focus();await frames();tap(JOY_BUTTON_A);await frames()
	expect(menu.page=="graphics" and not menu.pages.has("graphics_neural") and jar_close_ref.get_ref()==null,"controller Close frees active implicit field and returns Graphics")
	expect(saves.settings==saved,"all seven experiments leave saved graphics and settings unchanged")
	lab=null; larry=null; photo=null; photo_btn=null; larry_btn=null; scene_btn=null; pane=null; b=null
	menu.queue_free();game.queue_free();menu=null;game=null;await frames(8)
	print("NEURAL_SEVEN_LABS_MENU_RESULT ",passes,"/",passes+failures)
	quit(1 if failures else 0)
