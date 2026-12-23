extends Node3D
class Player:
	var slot := 1
	var device := 0
	var remote := false
	var leaving := false
	var vp: Viewport
	var cam
	var compact_shadows := false
	var area: Rect2
var players: Array[Player] = []
var menus := {}
var narrator
var sun: DirectionalLight3D
var menu_start_guard := {}

func _ready() -> void:
	sun=DirectionalLight3D.new()
	add_child(sun)
	var world:= WorldEnvironment.new()
	world.environment = Environment.new()
	add_child(world)
	add_to_group(GameGraphics.HOST_GROUP)

func player(slot: int):
	for pl in players:
		if pl.slot == slot: return pl
	return null
func menu_for(slot: int): return menus.get(slot)
func local_split_menu_mode() -> bool: return true
func free_slot() -> int: return 0
func open_menu(_slot: int) -> void: pass
func add_player(slot: int, area: Rect2):
	var pl := Player.new()
	pl.slot=slot
	pl.device=slot-1
	pl.area=area
	pl.vp=SubViewport.new()
	pl.vp.disable_3d=true
	add_child(pl.vp)
	players.append(pl)
	return pl

func apply_graphics_settings() -> void:
	var scale_percent: int = SaveGame.get_setting("render_scale")
	var shadows: int = SaveGame.get_setting("shadow_quality")
	var reflections: int = SaveGame.get_setting("reflections")
	var aa: int = SaveGame.get_setting("anti_aliasing")
	GameGraphics.viewport_settings(get_viewport(), scale_percent, shadows, false, aa)
	GameGraphics.sun_settings(sun, shadows)
	GameGraphics.snow_shadow_settings(get_tree(), shadows)
	GameGraphics.environment_settings(get_world_3d().environment, reflections)
	GameGraphics.display_settings()
	GameGraphics.material_settings(SaveGame.get_setting("material_quality"))
	for pl: Player in players:
		GameGraphics.viewport_settings(pl.vp, scale_percent, shadows, pl.compact_shadows, aa)
		if is_instance_valid(pl.cam) and is_instance_valid(pl.cam.cam):
			GameGraphics.environment_settings(pl.cam.cam.environment, reflections)

