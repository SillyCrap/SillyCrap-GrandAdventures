extends RefCounted
## How finely the world made by the tools (land, buildings, roads) is drawn: everything on a PC, less on phones and handhelds.
## What's there, what's solid and what happens are the same either way; only how it's drawn changes. To see what a place costs either way,
## and what it looks like: tools/how_heavy.gd, with lite=1.
##
## The sun's shadows are most of the bill: everything that casts one is drawn again for each. So on a phone the plain shape casts it (shade() below).

static var lite := OS.has_feature("mobile") or OS.get_environment("LIGHT_WORLD") == "1"      # (LIGHT_WORLD=1 to try it, or run a test with it, on a PC)


## How far off the detailed one gives way to the plain one, and how far the small stuff goes on. [m] is what a PC gets.
static func swap(m: float, least := 0.0) -> float: return maxf(m * 0.4, least) if lite else m
static func reach(m: float) -> float: return m * 0.75 if lite else m
static func cuts(n: int) -> int: return maxi(roundi(n * 0.7), 3) if lite else n      # (how many faces across one side of a stone, close to)
static func thick() -> float: return 0.6 if lite else 1.0


## [near] stops casting a shadow and [plain], the same thing with fewer faces, does it instead. Gives the one that casts it,
## to add beside it, or null: on a PC, or with no [plain] (then nothing casts it).
static func shade(near: GeometryInstance3D, plain: Resource) -> GeometryInstance3D:
	if not lite: return null
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var s: GeometryInstance3D
	if plain == null: return null
	if plain is MultiMesh: s = MultiMeshInstance3D.new(); s.multimesh = plain
	else: s = MeshInstance3D.new(); s.mesh = plain
	s.name = "Shade"; s.material_override = near.material_override; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; s.visibility_range_end = near.visibility_range_end; s.transform = near.transform; s.set_meta(&"kind", "Shade"); return s


## Does this machine get the plainer materials? (mats.gd sets [handheld]: -1 whatever suits the machine, 0 no, 1 yes. It's kept here so the
## tools can ask without loading the whole game.)
static var handheld := -1
static func plain_materials() -> bool: return OS.has_feature("android") if handheld < 0 else handheld == 1
