extends Node
func _ready() -> void:
 var version:Dictionary = Engine.get_version_info()
 var pass_:bool = OS.get_name()=="Windows" and OS.has_feature("windows") and OS.has_feature("template") and not OS.is_debug_build() and String(DisplayServer.get_name()).to_lower()=="headless" and String(version.hash).begins_with("6b1d992")
 var observed:Dictionary = {"os":OS.get_name(),"os_version":OS.get_version(),"engine":version.string,"hash":version.hash,"windows":OS.has_feature("windows"),"linux":OS.has_feature("linux"),"template":OS.has_feature("template"),"release":OS.has_feature("release"),"template_release":OS.has_feature("template_release"),"debug_build":OS.is_debug_build(),"display":DisplayServer.get_name(),"user_data":OS.get_user_data_dir(),"embedded_scene":ResourceLoader.exists("res://probe.tscn"),"pass":pass_}
 var record:=JSON.stringify(observed)
 print("GAD WINDOWS NATIVE TEMPLATE QA ",record)
 var f:=FileAccess.open("user://observed.json",FileAccess.WRITE)
 if f==null:
  printerr("Cannot write native QA receipt")
  get_tree().quit(2)
  return
 f.store_line(record)
 f.close()
 get_tree().quit(0 if pass_ else 1)
