extends RefCounted
## Platform-specific portable candidate metadata; not native certification.
const COMMON=preload("res://scripts/world/portable_stream_scope_common.gd")
const FEATURE="android_portable_stream"
const MARKER=FEATURE
const CONTRACT="android_arm64_lite_plain_portable_stream_v1"
const HOST_PATH=COMMON.HOST_PATH
const BUILDING_PATH=COMMON.BUILDING_PATH
static func requested()->bool:
 return OS.has_feature("template") and OS.get_name()=="Android" and OS.has_feature("arm64") and OS.has_feature(FEATURE) and RenderingServer.get_current_rendering_method()=="gl_compatibility"
static func runtime_target_allowed(lite:bool,plain:bool,handheld:int)->bool:
 return requested() and lite and plain and handheld==1
static func _hex(value:Variant,n:int=64)->bool:return COMMON._hex(value,n)
static func _profile(value:Variant,platform:String)->Dictionary:return COMMON._profile(value,platform,"Android")
static func payload_digest(m:Dictionary)->String:return COMMON.payload_digest(m,"Android")
static func inspect(m:Dictionary)->Dictionary:return COMMON.inspect(m,"Android")
