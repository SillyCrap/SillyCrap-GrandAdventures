extends SceneTree
## Actual Main, titled quit action must close process with no save creation.
## Run in disposable XDG_DATA_HOME, verify marker before exit.
func _initialize()->void:run.call_deferred()
func pad(device:int,index:JoyButton)->void:
 for down in [true,false]:
  var e:=InputEventJoypadButton.new()
  e.device=device;e.button_index=index;e.pressed=down;e.pressure=float(down)
  root.push_input(e,true)
func run()->void:
 var g=load("res://scenes/main.tscn").instantiate()
 g.force_mobile_budget=true
 root.add_child(g);current_scene=g
 while not is_instance_valid(g.pause) or not g.is_processing():await process_frame
 var front=g._title_front
 pad(3,JOY_BUTTON_A)
 if not front._intro_done:quit(1);return
 front.quit_button.grab_focus()
 if root.gui_get_focus_owner()!=front.quit_button or g.is_playing():quit(2);return
 print("TITLE QUIT actual controller invokes app exit")
 pad(3,JOY_BUTTON_A)
 for i in 10:await process_frame
 push_error("Quit action did not stop process")
 quit(3)
