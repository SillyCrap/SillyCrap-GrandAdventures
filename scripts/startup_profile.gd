extends RefCounted
## Low-overhead developer startup measurement. Enabled by --startup-profile.
## Per operation/worker, no global mutable timeline or scene-tree calls.
var active:=false
var operation:=""
var first:=0
var last:=0

static func begin(name_:String,enable_for_entry:=false):
	var p=load("res://scripts/startup_profile.gd").new()
	p.active=enable_for_entry or "--startup-profile" in OS.get_cmdline_user_args()
	p.operation=name_
	if p.active:
		p.first=Time.get_ticks_usec();p.last=p.first
		print("STARTUP PROFILE ",name_," begin")
	return p

func mark(stage:String)->void:
	if not active:return
	var now:=Time.get_ticks_usec()
	print("STARTUP PROFILE ",operation," / ",stage," delta_ms=",float(now-last)/1000.," total_ms=",float(now-first)/1000.," engine_static_bytes=",OS.get_static_memory_usage())
	last=now
