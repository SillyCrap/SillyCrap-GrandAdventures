extends Node
# Only for parsing unused static harbour fitting functions; actual hemp code runs.
func handheld_materials_enabled() -> bool: return false
func stone() -> StandardMaterial3D: return StandardMaterial3D.new()
func wood() -> StandardMaterial3D: return StandardMaterial3D.new()
func dark_wood() -> StandardMaterial3D: return StandardMaterial3D.new()
