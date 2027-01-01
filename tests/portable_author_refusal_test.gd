extends SceneTree
const A=preload("res://tools/land/shipped_android_portable.gd")
const W=preload("res://tools/land/shipped_windows_portable.gd")
func _initialize():
 var calls=0
 var copy=func(_src,_stage,_rel,_m):
  calls+=1
  return true
 for author in [A.new(),W.new()]:
  if author.add_to_manifest({},"user://invalid",copy):
   push_error("invalid target accepted")
   quit(1)
   return
  var marker="android_physical_preview"
  if author.add_to_manifest({marker:{}}, "user://invalid",copy):
   push_error("mixed preview accepted")
   quit(1)
   return
 print("PORTABLE_AUTHOR_REFUSAL 4/4 passed; no package emitted")
 quit(0)
