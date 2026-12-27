extends SceneTree
const LAB=preload("res://scripts/visual/cardboard_neural_lab.gd")
var passed:=0
var failed:=0
func check(ok:bool,desc:String)->void:
    if ok:
        passed+=1
        print("PASS ",desc)
    else:
        failed+=1
        push_error("FAIL "+desc)
func frames(n:int=4)->void:
    for i in n:
        await process_frame
func tap()->void:
    for press in [true,false]:
        var e:=InputEventJoypadButton.new()
        e.device=0;e.button_index=JOY_BUTTON_A;e.pressed=press;e.pressure=float(press)
        root.push_input(e,true)
func _initialize()->void:
    call_deferred("run")
func run()->void:
    var action:=InputEventJoypadButton.new()
    action.button_index=JOY_BUTTON_A
    action.device=-1
    if not InputMap.action_has_event("ui_accept",action):
        InputMap.action_add_event("ui_accept",action)
    var parent:=Control.new()
    root.add_child(parent)
    parent.size=Vector2(760,540)
    var lab:Control=LAB.new()
    parent.add_child(lab)
    lab.size=parent.size
    await frames()
    check(lab.ready_lab and lab.mode==0,"actual lab starts Original raw card mode")
    for key:String in LAB.SHAPES:
        var img:Image=LAB.load_image(key)
        check(img!=null and LAB.digest(img.get_data())==LAB.HASHES[key],"exact learned/photo resource "+key)
    check(lab.cards.get_size()==Vector2(192,576) and lab.descriptor.get_size()==Vector2(4,12),"actual three photo atlas and appearance descriptor")
    check(lab.tensors.is_empty() and lab.learned_view==null and lab.raw_view.size==LAB.RAW_SIZE,"raw allocates no trained tensors or learned viewport")
    check(lab.raw_mat.get_shader_parameter("mode")==0 and lab.raw_mat.get_shader_parameter("images")==lab.cards,"raw shader uses actual one-picture card texture")
    var raw_ref:WeakRef=weakref(lab.raw_view)
    lab.mode_button.grab_focus()
    await frames()
    print("Focus owner ",root.gui_get_focus_owner()," expected ",lab.mode_button)
    tap()
    await frames()
    # UI controller action is the standard focus/accept path used by PauseMenu.
    check(lab.mode==1 and lab.tensors.size()==7 and lab.learned_view!=null,"controller selects true learned mode")
    check(raw_ref.get_ref()==null and lab.raw_view==null,"learned mode releases retired raw viewport")
    if lab.learned_mat==null:
        quit(1)
        return
    for key:String in LAB.LAYERS:
        check(lab.learned_mat.get_shader_parameter(key)==lab.tensors[key],"genuine layer shader binding "+key)
    check(lab.learned_mat.get_shader_parameter("descriptor_tex")==lab.descriptor and lab.learned_mat.get_shader_parameter("images")==lab.cards,"real photo and descriptor shader bindings")
    check(lab.learned_mat.get_shader_parameter("camera").distance_to(LAB.CAMERAS[0])<.000001,"held-out camera input")
    tap()
    await frames()
    check(lab.mode==2 and lab.learned_mat.get_shader_parameter("mode")==2 and lab.tensors.size()==7,"neutral picture diagnostic same exact model")
    tap()
    await frames()
    check(lab.mode==3 and lab.raw_view!=null and lab.learned_view!=null and lab.raw_panel.visible and lab.learned_panel.visible,"compare actual raw plus learned live views")
    var before:Vector3=lab.camera_position()
    (lab.find_child("CardboardRotateRight",true,false) as Button).grab_focus()
    await frames();tap();await frames()
    check(before.distance_to(lab.camera_position())>.3 and lab.learned_mat.get_shader_parameter("camera").distance_to(lab.camera_position())<.000001,"controller actual camera rotation")
    var previous:int=lab.camera_index
    (lab.find_child("CardboardNextView",true,false) as Button).grab_focus()
    await frames();tap();await frames()
    check(lab.camera_index!=previous and is_equal_approx(lab.angle,0),"controller held-out next view")
    var light_before:int=lab.light_index
    (lab.find_child("CardboardNextLight",true,false) as Button).grab_focus()
    await frames();tap();await frames()
    check(lab.light_index!=light_before and lab.learned_mat.get_shader_parameter("light").distance_to(LAB.LIGHTS[lab.light_index])<.000001,"controller real scene light changes MLP extra inputs")
    parent.size=Vector2(640,360);lab.size=parent.size
    await frames()
    check(lab.learned_view.size==LAB.RAW_SIZE and lab.raw_view.size==LAB.RAW_SIZE,"resize preserves numerical render grids")
    lab.hide()
    check(lab.raw_view.render_target_update_mode==SubViewport.UPDATE_DISABLED and lab.learned_view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"hidden lab disables both viewports")
    lab.show()
    check(lab.raw_view.render_target_update_mode==SubViewport.UPDATE_ONCE and lab.learned_view.render_target_update_mode==SubViewport.UPDATE_ONCE,"visible lab renders only one fresh view")
    var learned_ref:WeakRef=weakref(lab.learned_view)
    lab.mode_button.grab_focus()
    await frames();tap();await frames()
    check(lab.mode==0 and lab.tensors.is_empty() and learned_ref.get_ref()==null,"controller back to original frees all learned resources")
    var ref:WeakRef=weakref(lab)
    lab.close_requested.connect(func():lab.queue_free())
    (lab.find_child("CardboardClose",true,false) as Button).grab_focus()
    await frames();tap();await frames()
    check(ref.get_ref()==null,"controller close releases lab")
    parent.queue_free()
    await frames()
    print("CARDBOARD_NATIVE_RESULT ",passed,"/",passed+failed)
    quit(1 if failed else 0)
