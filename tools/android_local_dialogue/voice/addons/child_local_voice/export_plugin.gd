@tool
extends EditorPlugin

var _voice_exporter: EditorExportPlugin

func _enter_tree() -> void:
	_voice_exporter = VoiceExport.new()
	add_export_plugin(_voice_exporter)

func _exit_tree() -> void:
	remove_export_plugin(_voice_exporter)
	_voice_exporter = null

class VoiceExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "Child Local Voice"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid and OS.get_environment("SILLYCRAP_CHILD_LOCAL_VOICE_ANDROID") == "1"

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["res://addons/child_local_voice/child-local-voice.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["com.microsoft.onnxruntime:onnxruntime-android:1.32.0"])

	func _get_android_dependencies_maven_repos(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray(["https://repo.maven.apache.org/maven2/"])
