@tool
extends EditorPlugin

var _child_ai_exporter: EditorExportPlugin

func _enter_tree() -> void:
	_child_ai_exporter = ChildAIExport.new()
	add_export_plugin(_child_ai_exporter)

func _exit_tree() -> void:
	remove_export_plugin(_child_ai_exporter)
	_child_ai_exporter = null

class ChildAIExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "Child Local AI"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid and OS.get_environment("SILLYCRAP_CHILD_LOCAL_AI_ANDROID") == "1"

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["res://addons/child_local_ai/child-local-ai.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray()

	func _get_android_dependencies_maven_repos(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray()
