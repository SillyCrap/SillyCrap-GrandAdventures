extends SceneTree
const PAD:=0
func _initialize()->void:run.call_deferred()
func pad(button:JoyButton)->void:
 for down in [true,false]:
  var event:=InputEventJoypadButton.new()
  event.device=PAD;event.button_index=button;event.pressed=down;event.pressure=float(down)
  root.push_input(event,true)
func report(label:String)->void:
 print("NEWGAME ",label," memory static=",OS.get_static_memory_usage()," objects=",Performance.get_monitor(Performance.OBJECT_COUNT)," nodes=",Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
func run()->void:
 if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://save.json"):
  push_error("Use a clean disposable profile");quit(1);return
 change_scene_to_file("res://scenes/main.tscn")
 var g:Node
 while true:
  await process_frame
  if is_instance_valid(current_scene) and is_instance_valid(current_scene.pause) and current_scene.is_processing():g=current_scene;break
 var original_id:=g.get_instance_id()
 report("title booted")
 pad(JOY_BUTTON_A);await process_frame
 if not g._title_picker.visible:
  pad(JOY_BUTTON_A);await process_frame
 if not g._title_picker.visible:push_error("New Game picker didn't open");quit(2);return
 report("name picker opened")
 await process_frame
 pad(JOY_BUTTON_A)
 report("accepted default name by controller")
 for i in 6000:
  await process_frame
  if is_instance_valid(current_scene) and current_scene.is_playing() and current_scene.players.size()==1:
   g=current_scene;break
 if not is_instance_valid(g) or not g.is_playing():push_error("New Game did not start");quit(3);return
 if g.get_instance_id()!=original_id:push_error("Title unnecessarily rebuilt Main");quit(6);return
 report("play started")
 for i in 120:await physics_frame
 if not is_instance_valid(g.player(1).pet) or not g.player(1).pet.is_on_floor():push_error("No grounded player");quit(4);return
 if not load("res://scripts/save_game.gd").exists():push_error("first save missing");quit(5);return
 report("controller starts a new game, player grounded and save written")
 g.queue_free();await process_frame;quit(0)
