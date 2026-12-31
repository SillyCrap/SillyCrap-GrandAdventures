extends SceneTree
## source=lower or high. High is the exact existing cut/prepared native
## source before platform-specific Bee Bowl scatter append. Keep all
## original sources; this command grants no route/host streaming authority.
func _initialize():call_deferred("_run")
func _run()->void:
	var args:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		var fields:=arg.split("=",true,1)
		if fields.size()==2:args[fields[0]]=fields[1]
	var source:String=args.get("source","")
	var out:String=args.get("out","")
	var author=load("res://tools/land/slope_split_author.gd").new()
	if source=="lower":source="res://assets/land/lower_slopes.res"
	elif source=="high":
		source="user://slope-split-high.prepared-draft.res"
		var result:Dictionary=author.prepare_high(source)
		if not result.ok:print("SLOPE SPLIT PREPARE ",result);quit(1);return
	else:print("SLOPE SPLIT unsupported source");quit(1);return
	var result:Dictionary=author.pack(source,FileAccess.get_sha256(source),out)
	print("SLOPE SPLIT ",result)
	quit(0 if result.get("ok",false) else 1)
