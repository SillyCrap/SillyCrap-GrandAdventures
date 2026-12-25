extends SceneTree
## godot --headless --path . --script res://tools/land/pack_cells.gd -- source=res://assets/land/lower_slopes.res sha=<source SHA256> out=res://assets/land/cell_packs/lower_slopes_<sha-prefix>
const PACKER = preload("res://tools/land/baked_cell_pack.gd")
func _initialize() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var split := arg.split("=",true,1)
		if split.size()==2:
			args[split[0]] = split[1]
	var result := PACKER.new().pack(String(args.get("source","")),String(args.get("sha","")),String(args.get("out","")))
	print("BAKED CELL PACK ",result)
	quit(0 if result.get("ok",false) else 1)
