extends RefCounted
class_name GameGraphics
const OPTIONS := {}
static func clean_value(_key, value): return value
static func apply_output_resolution(_v): pass
static func apply_texture_detail(_v): pass
static func display_settings(): pass
static func apply_current(): pass
static func default_value(_key): return 0
static func can_set_window_resolution(): return false
