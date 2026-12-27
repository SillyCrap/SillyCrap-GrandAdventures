@tool
extends EditorPlugin
var export_plugin:EditorExportPlugin
class VoiceExport extends EditorExportPlugin:
	const QUERY:=preload("res://addons/child_mic_export/android_queries.gd")
	func _get_name()->String:return "ChildOfflineRecognitionQuery"
	func _supports_platform(platform:EditorExportPlatform)->bool:return platform is EditorExportPlatformAndroid
	func _get_android_manifest_element_contents(_platform:EditorExportPlatform,_debug:bool)->String:
		return '<queries><intent><action android:name="android.speech.RecognitionService"/></intent></queries>'
	func _update_android_prebuilt_manifest(_platform:EditorExportPlatform,manifest_data:PackedByteArray)->PackedByteArray:
		return QUERY.patch(manifest_data)
func _enter_tree()->void:
	export_plugin=VoiceExport.new()
	add_export_plugin(export_plugin)
func _exit_tree()->void:
	if is_instance_valid(export_plugin):remove_export_plugin(export_plugin)
	export_plugin=null
