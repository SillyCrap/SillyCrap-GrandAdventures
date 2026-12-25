@tool
extends EditorPlugin

func _enter_tree()->void:
	call_deferred("_run")

func nodes(root:Node)->Array[Node]:
	var out:Array[Node]=[root]
	for ch in root.get_children():
		out.append_array(nodes(ch))
	return out

func wait_frames(n:=10)->void:
	for _i in n:
		await get_tree().process_frame

func wait_import()->void:
	var fs:=EditorInterface.get_resource_filesystem()
	await wait_frames(5)
	while fs.is_scanning() or fs.is_importing():
		await get_tree().process_frame

func _run()->void:
	await wait_frames()
	await wait_import()
	for folder in ["standard","streamed"]:
		for name in ["footing_albedo.webp","wool_016_color.webp"]:
			var path="res://%s/%s"%[folder,name]
			EditorInterface.get_file_system_dock().navigate_to_path(path)
			await wait_frames(12)
			var dock:Node
			for n in nodes(EditorInterface.get_base_control()):
				if n.get_class()=="ImportDock":
					dock=n
			var selector:OptionButton
			var inspector:EditorInspector
			var reimport:Button
			for ch in nodes(dock):
				if ch is OptionButton and ch.item_count>0:
					selector=ch
				if ch is EditorInspector:
					inspector=ch
				if ch is Button and not ch is OptionButton and ch.text=="Reimport":
					reimport=ch
			if not selector or not inspector or not reimport:
				push_error("Native import UI absent "+path)
				get_tree().quit(2)
				return
			var target="streamed_texture_2d" if folder=="streamed" else "texture"
			var i=-1
			for j in selector.item_count:
				if str(selector.get_item_metadata(j))==target: i=j
			if i<0:
				push_error("Native importer missing "+target)
				get_tree().quit(3)
				return
			selector.select(i)
			selector.emit_signal("item_selected",i)
			await wait_frames(7)
			var obj:Object=inspector.get_edited_object()
			if not obj:
				push_error("Native ImportDockParameters absent")
				get_tree().quit(4)
				return
			print("SETUP ",path," target=",target)
			for prop in obj.get_property_list():
				print("PROP ",prop.name," = ",obj.get(prop.name))
			for param in {"compress/mode":2,"compress/high_quality":true,"mipmaps/generate":true,"detect_3d/compress_to":0}:
				if param in obj:
					obj.set(param,{"compress/mode":2,"compress/high_quality":true,"mipmaps/generate":true,"detect_3d/compress_to":0}[param])
					inspector.emit_signal("property_edited",StringName(param))
			await wait_frames(4)
			reimport.emit_signal("pressed")
			await wait_frames(6)
			for n in nodes(dock):
				if n is ConfirmationDialog and n.visible:
					print("NATIVE_CONFIRM ",n.dialog_text)
					n.emit_signal("confirmed")
					n.hide()
			await wait_import()
			print("DONE ",path)
	get_tree().quit(0)
