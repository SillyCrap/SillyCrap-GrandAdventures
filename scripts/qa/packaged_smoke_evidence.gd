extends RefCounted
## Durable evidence exclusively for the explicit headless packaged smoke.
## This is a dedicated diagnostic log, never a gameplay or save file.
const PATH:="user://packaged_cache_smoke_evidence.log"
var file:FileAccess
func open()->bool:
	if DisplayServer.get_name()!="headless" or "--cache-release-smoke" not in OS.get_cmdline_user_args():return false
	file=FileAccess.open(PATH,FileAccess.WRITE)
	return file!=null
func record(message:String):
	print(message)
	if file!=null:
		file.store_line(message)
		file.flush()
func finish():
	if file!=null:
		file.flush()
		file.close()
		file=null
