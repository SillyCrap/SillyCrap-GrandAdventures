extends Node
## What nobody can see for the rock in between isn't drawn: while everybody who's playing on this screen is in a cave, the phone doesn't have to draw the mountain and the town over it.
## (The renderer only leaves out what's beside or behind you. It doesn't know that rock's in the way.)
##   add_child(load("res://scripts/world/behind_rock.gd").new().setup(inside, hidden, but))
## inside: func(eye: Vector3) -> bool, is that camera in the cave?   hidden: func(box: AABB) -> bool, can this never be seen from in there?   but: nodes that stay as they are.
## It only tells the renderer: nobody's `visible` is touched, so whoever else shows and hides things isn't in the way of it.

const FINE := preload("res://scripts/visual/how_fine.gd")
const EACH := 800                         # nodes looked at in a frame, so that walking in doesn't stutter
var inside: Callable; var hidden: Callable; var but: Array = []
var root: Node                            # what it goes through; the level, if nobody says
var away: Array[GeometryInstance3D] = []  # what isn't being drawn
var shade := AABB()                       # on phones, whatever's outside this casts no shadow meanwhile: the sun's don't reach as far as you can see out from in there
var flat: Array[GeometryInstance3D] = []
var _todo: Array[Node] = []; var _in := false


func setup(inside_: Callable, hidden_: Callable, but_ := []) -> Node: name = "BehindRock"; inside = inside_; hidden = hidden_; but = but_; process_priority = 100; return self


func _process(_dt: float) -> void:
	var eyes := _eyes(); var now := not eyes.is_empty() and eyes.all(inside)
	if now != _in:
		_in = now; _todo.clear()
		if now: _todo.append(root if root else _level())
		else: _back()
	var n := 0
	while not _todo.is_empty() and n < EACH:
		var it: Node = _todo.pop_back(); n += 1; if not is_instance_valid(it) or it in but: continue
		if it is CharacterBody3D or it is RigidBody3D or it is AnimatableBody3D: continue      # (whoever's on the move might come in after you)
		_todo.append_array(it.get_children())
		if not it is GeometryInstance3D or not it.is_visible_in_tree(): continue
		var box: AABB = it.global_transform * it.get_aabb(); var only: bool = it.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; var dark: bool = FINE.lite and shade.has_volume() and not shade.intersects(box)
		if hidden.call(box) or (only and dark): RenderingServer.instance_set_visible(it.get_instance(), false); away.append(it)
		elif dark and it.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: RenderingServer.instance_geometry_set_cast_shadows_setting(it.get_instance(), RenderingServer.SHADOW_CASTING_SETTING_OFF); flat.append(it)


func _exit_tree() -> void: _back(); _in = false


func _back() -> void:
	for m in away: if is_instance_valid(m) and m.is_inside_tree(): RenderingServer.instance_set_visible(m.get_instance(), m.is_visible_in_tree())
	for m in flat: if is_instance_valid(m) and m.is_inside_tree(): RenderingServer.instance_geometry_set_cast_shadows_setting(m.get_instance(), m.cast_shadow as int as RenderingServer.ShadowCastingSetting)
	away.clear(); flat.clear()


func _level() -> Node:
	var at: Node = self
	while at.get_parent() and at.get_parent() != get_tree().root and not at.name.begins_with("Level") and at.get("terrain") == null: at = at.get_parent()
	return at


## Every camera that's drawing the world just now: one each when the screen's split.
func _eyes() -> Array:
	var out := []; var views: Array = [get_viewport()]; var main := get_tree().current_scene
	if main and main.get("players") is Array:
		for p in main.players: if p.get("cam") and is_instance_valid(p.cam) and p.cam.is_inside_tree() and not p.cam.get_viewport() in views: views.append(p.cam.get_viewport())
	for v in views: var c: Camera3D = v.get_camera_3d() if v else null; if c and not (v is Window and v.disable_3d): out.append(c.global_position)
	return out
