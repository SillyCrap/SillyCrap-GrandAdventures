extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
	var bridge=load("res://scripts/props/high_lake_stone_crossing.gd").new()
	root.add_child(bridge)
	var ornament=load("res://scripts/props/high_lake_bridge_ornament.gd").new().build(bridge)
	bridge.add_child(ornament)
	var good:bool=ornament.get_meta("bridge_hoists")==2 and ornament.get_meta("wind_banners")==6 and ornament.find_children("*","CollisionObject3D",true,false).is_empty()
	print("BRIDGE ADORNMENT ", ornament.get_meta("bridge_hoists")," hoists, ",ornament.get_meta("wind_banners")," wind banners; no collision ",good)
	quit(0 if good else 1)
