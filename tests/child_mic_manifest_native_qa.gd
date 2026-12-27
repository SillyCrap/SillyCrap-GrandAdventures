extends SceneTree
func _initialize():
 var dir:=OS.get_environment("CHILD_CHAT_QA")
 var mod=load("res://addons/child_mic_export/android_queries.gd")
 var fails:=0
 for kind in ["debug","release"]:
  var before:=FileAccess.get_file_as_bytes(dir.path_join("prebuilt-"+kind+".axml"))
  var after:PackedByteArray=mod.patch(before)
  var ok:bool=not before.is_empty() and not after.is_empty() and mod.has_query(after) and mod.patch(after).is_empty()
  print("MANIFEST ",kind," parse/query/idempotence ",ok," bytes ",before.size()," -> ",after.size())
  if not ok:fails+=1
  else:
   var file:=FileAccess.open(dir.path_join("patched-"+kind+".axml"),FileAccess.WRITE)
   file.store_buffer(after)
 quit(fails)
