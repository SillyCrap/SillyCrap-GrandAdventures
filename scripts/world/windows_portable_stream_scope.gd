extends RefCounted
## Platform-specific portable candidate metadata; not native certification.
const COMMON=preload("res://scripts/world/portable_stream_scope_common.gd")
const FEATURE="windows_portable_stream"
const MARKER=FEATURE
const CONTRACT="windows_x86_64_full_desktop_portable_stream_v1"
const HOST_PATH=COMMON.HOST_PATH
const BUILDING_PATH=COMMON.BUILDING_PATH
static func requested()->bool:
 return OS.has_feature("template") and OS.get_name()=="Windows" and OS.has_feature("x86_64") and OS.has_feature(FEATURE)
static func runtime_target_allowed(lite:bool,plain:bool,handheld:int)->bool:
 return requested() and not lite and not plain and handheld in [-1,0]
static func _hex(value:Variant,n:int=64)->bool:return COMMON._hex(value,n)
static func _profile(value:Variant,platform:String)->Dictionary:return COMMON._profile(value,platform,"Windows")
static func payload_digest(m:Dictionary)->String:return COMMON.payload_digest(m,"Windows")
static func inspect(m:Dictionary)->Dictionary:return COMMON.inspect(m,"Windows")
