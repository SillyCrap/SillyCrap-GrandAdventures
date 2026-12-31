extends VBoxContainer
## Compact Settings panel, also reachable at the first explicit interaction.
## Callbacks isolate preference persistence from protocol and rendering.
const TRANSPORT=preload("res://scripts/story/child_ai_setup_transport.gd")
const AUTO=preload("res://scripts/story/child_ai_setup_auto.gd")
const MODELS=preload("res://scripts/story/child_ai_local_models.gd")
const SERVICES:=["auto","lm_studio","ollama","llama_cpp","foundry_local"]
const SERVICE_LABELS:=["Auto (recommended)","LM Studio","Ollama","llama.cpp (manual)","Foundry Local (manual)"]
var _get:Callable
var _save:Callable
var _auto:Node
var _transport:Node
var _fit:Callable
var _service:OptionButton
var _port:LineEdit
var _check:Button
var _models:OptionButton
var _use:Button
var _manual:LineEdit
var _suggest:OptionButton
var _download:Button
var _cancel:Button
var _progress:ProgressBar
var _help:Button
var _status_label:Label
var _voice:Label
var _enable:Button
var _delete:Button
var _remove_confirm:Button
var _remove_cancel:Button
var _remove_note:Label
var _remove_snapshot:Dictionary={}
var _removal_prompt:=false
var _active:=false
var _model_ids:Array[String]=[]
var _current_service:="auto"

func setup(getter:Callable,setter:Callable,detector:Node,fit:Callable)->Control:
	_get=getter;_save=setter;_auto=detector;_fit=fit
	process_mode=Node.PROCESS_MODE_ALWAYS
	name="LocalAISetupPanel"
	custom_minimum_size.x=420
	add_theme_constant_override("separation",6)
	_transport=TRANSPORT.new();add_child(_transport)
	_transport.changed.connect(_refresh)
	_transport.selection_ready.connect(_selected)
	_transport.model_removed.connect(_removed)
	_service=OptionButton.new();_service.name="LocalAIService"
	_service.add_theme_font_size_override("font_size",22)
	for label in SERVICE_LABELS:_service.add_item(label)
	_service.item_selected.connect(_service_changed)
	add_child(_service)
	var port_row:=HBoxContainer.new();port_row.name="PortRow"
	var caption:=Label.new();caption.text="Loopback port";caption.add_theme_font_size_override("font_size",18);port_row.add_child(caption)
	_port=LineEdit.new();_port.name="LocalAIPort";_port.max_length=5;_port.placeholder_text="1024–65535"
	_port.size_flags_horizontal=Control.SIZE_EXPAND_FILL;port_row.add_child(_port);add_child(port_row)
	_port.text_submitted.connect(func(_value):_detect())
	_check=_button("Check local service",_detect)
	_models=OptionButton.new();_models.name="InstalledLocalModels";_models.add_theme_font_size_override("font_size",20)
	_models.item_selected.connect(func(_index):_refresh_selection())
	add_child(_models)
	_manual=LineEdit.new();_manual.name="ManualLocalModel";_manual.max_length=128;_manual.placeholder_text="Exact installed model ID";add_child(_manual)
	_manual.text_changed.connect(func(_value):_refresh_selection())
	_use=_button("Use selected model",_choose)
	_delete=_button("Delete Model",_offer_remove)
	_delete.name="DeleteLocalModel"
	_remove_note=_note("",Color("#F6D397"));_remove_note.hide()
	_remove_cancel=_button("Cancel",_cancel_remove);_remove_cancel.hide()
	_remove_confirm=_button("Delete this model",_confirm_remove);_remove_confirm.hide()
	_remove_confirm.add_theme_color_override("font_color",Color("#FFB4AD"))
	_status_label=_note("Checking…",Color("#BFE9F8"))
	_voice=_note("",Color("#68DFCA"))
	_enable=_button("Enable local AI conversation",func():
		_save.call("child_ai_experimental",true)
		_refresh())
	_help=_button("Local service instructions",_open_help)
	_suggest=OptionButton.new();_suggest.name="SuggestedLocalModels"
	_suggest.add_theme_font_size_override("font_size",19)
	var recommended:=MODELS.suggested_model(int(OS.get_memory_info().get("available",0)))
	for row in MODELS.SUGGESTIONS:
		_suggest.add_item("%s • %s%s"%[row.id,row.size," (suggested)" if row.id==recommended else ""])
		if row.id==recommended:_suggest.select(_suggest.item_count-1)
	add_child(_suggest)
	_suggest.item_selected.connect(func(_i):_refresh_selection())
	_download=_button("Download selected model",_download_clicked)
	_download.tooltip_text="Explicit internet download through your local Ollama server. Model size shown; no speech or save data is sent."
	_progress=ProgressBar.new();_progress.custom_minimum_size.y=24;_progress.show_percentage=true;add_child(_progress)
	_cancel=_button("Cancel request",func():_transport.cancel())
	if is_instance_valid(_auto):_auto.changed.connect(_refresh)
	_refresh()
	return self

func _button(label:String,action:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(420,43)
	b.add_theme_font_size_override("font_size",22);b.pressed.connect(action);add_child(b)
	return b

func _note(label:String,color:Color)->Label:
	var n:=Label.new();n.text=label;n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;n.custom_minimum_size.x=420
	n.add_theme_font_size_override("font_size",17);n.add_theme_color_override("font_color",color);add_child(n)
	return n

func open()->void:
	_active=true
	_voice.text=AUTO.voice_status()
	var saved:String=str(_get.call("child_ai_provider"))
	_current_service="auto" if bool(_get.call("child_ai_auto")) else (saved if saved in SERVICES else "lm_studio")
	_service.select(SERVICES.find(_current_service))
	_port.text=str(_get.call("child_ai_port")) if _current_service==saved else _default_port()
	_manual.text=str(_get.call("child_ai_model")) if _current_service==saved else ""
	if _current_service in ["lm_studio","ollama"]:_detect()
	else:_refresh()

func leave()->void:
	_active=false
	_removal_prompt=false;_remove_snapshot.clear()
	_transport.cancel(false)

func _default_port()->String:
	match _current_service:
		"lm_studio":return "1234"
		"ollama":return "11434"
		"llama_cpp":return "9931"
		"foundry_local":return "5273"
	return ""

func _service_changed(index:int)->void:
	if _transport.removal_committed():return
	_cancel_remove()
	_transport.cancel(false)
	_current_service=SERVICES[index]
	_service.select(index)
	_port.text=_default_port()
	_manual.clear()
	_refresh()
	if _current_service in ["ollama","lm_studio"]:_detect()

func _valid_port()->int:
	var text:=_port.text.strip_edges()
	return int(text) if text.is_valid_int() and MODELS.valid_port(int(text)) else 0

func _detect()->void:
	if _current_service=="auto":
		_save.call("child_ai_auto",true)
		if is_instance_valid(_auto):_auto.start(1234,11434,true)
		_refresh()
	elif _current_service in ["lm_studio","ollama"]:
		if _valid_port()>0:_transport.detect(_current_service,_valid_port())
		else:_status_label.text="Enter a valid loopback port (1024–65535)."

func _choose()->void:
	if _current_service in ["lm_studio","ollama"]:
		if _models.selected>=0 and _models.selected<_model_ids.size():_transport.choose(_model_ids[_models.selected])
	elif _current_service in ["llama_cpp","foundry_local"] and _valid_port()>0 and MODELS.safe_name(_manual.text):
		_selected(_current_service,_valid_port(),_manual.text)
		_status_label.text="Manual settings saved • service will verify during conversation."

func _selected(provider:String,port:int,model:String)->void:
	if not _active:return
	_save.call("child_ai_auto",false)
	_save.call("child_ai_provider",provider)
	_save.call("child_ai_port",port)
	_save.call("child_ai_model",model)
	_status_label.text="Selected "+model+" • voice pack separate"

func _offer_remove()->void:
	if _current_service=="lm_studio":
		_status_label.text="Manage downloaded disk models in LM Studio (My Models). Unload only frees memory, not disk space."
		if _fit.is_valid():_fit.call_deferred()
		return
	if _current_service!="ollama" or _transport.busy or _models.selected<0 or _models.selected>=_model_ids.size():return
	var id:String=_model_ids[_models.selected]
	for row in _transport.candidates:
		if row.id==id:
			_remove_snapshot=row.duplicate()
			_removal_prompt=true
			_remove_note.text="Delete Ollama model:\n%s\nReported model size: %s bytes (%.2f GB). Shared model files may mean less disk space is freed. Other apps using this model may be affected. Continue?"%[id,str(row.bytes),float(row.bytes)/1000000000.]
			_refresh()
			_remove_cancel.grab_focus() # safe default; no delete on simply opening the prompt
			return

func _cancel_remove()->void:
	_removal_prompt=false;_remove_snapshot.clear()
	_refresh()

func _confirm_remove()->void:
	if not _removal_prompt or _remove_snapshot.is_empty():return
	var snapshot:=_remove_snapshot.duplicate()
	_removal_prompt=false;_remove_snapshot.clear()
	_transport.remove_confirmed(snapshot)
	_refresh()

func _removed(provider:String,port:int,model:String)->void:
	# Runs even if the page was closed after the explicit request.
	if _get.call("child_ai_provider")==provider and int(_get.call("child_ai_port"))==port and _get.call("child_ai_model")==model:
		_save.call("child_ai_model","")
	if is_instance_valid(_auto) and _auto.has_method("invalidate_deleted"):_auto.invalidate_deleted(provider,port,model)
	_status_label.text="Removed %s • choose another local model"%model

func _download_clicked()->void:
	if _suggest.selected>=0:_transport.download(MODELS.SUGGESTIONS[_suggest.selected].id)

func _open_help()->void:
	# Explicit user click, no executable operations or automatic login.
	OS.shell_open(MODELS.INSTALL_OLLAMA if _current_service=="ollama" else MODELS.LM_SERVER_HELP)

func _refresh()->void:
	if not is_instance_valid(_service):return
	_enable.visible=not bool(_get.call("child_ai_experimental"))
	var auto_mode:=_current_service=="auto"
	var manual:=_current_service in ["llama_cpp","foundry_local"]
	var detected:=_current_service in ["ollama","lm_studio"]
	_port.get_parent().visible=not auto_mode
	_check.visible=not manual
	_check.text="Use Auto / check again" if auto_mode else "Check local service"
	_models.visible=detected
	_manual.visible=manual
	_use.visible=not auto_mode
	_service.disabled=_transport.busy
	_port.editable=not _transport.busy
	_check.disabled=_transport.busy
	_cancel.visible=_transport.busy and not _transport.removal_committed()
	_progress.visible=_transport.pulling
	_progress.value=_transport.progress*100.
	if auto_mode:
		_status_label.text=(_auto.status if is_instance_valid(_auto) else "Auto checks LM Studio and Ollama at startup.")+"\nChoose a service above to configure manually."
	elif manual:
		_status_label.text="Enter a running loopback service and exact model ID."
	else:
		_status_label.text=_transport.status
		if _current_service=="lm_studio" and not _transport.connected and not _transport.busy:
			_status_label.text+="\nOpen Developer in LM Studio and start its local server."
		if _current_service=="ollama" and not _transport.connected and not _transport.busy:
			_status_label.text+="\nStart your installed Ollama service."
	_help.visible=detected and not _transport.connected and not _transport.busy
	_help.text="Install Ollama (official site)" if _current_service=="ollama" else "LM Studio server instructions"
	var previous:String=_model_ids[_models.selected] if _models.selected>=0 and _models.selected<_model_ids.size() else ""
	_model_ids.clear();_models.clear()
	for row in _transport.candidates:
		_model_ids.append(row.id)
		_models.add_item(row.id.left(33)+(" • loaded" if row.loaded else " • %.1f GB"%(float(row.bytes)/1000000000.)))
	var saved:String=str(_get.call("child_ai_model"))
	if not _model_ids.is_empty():_models.select(maxi(0,_model_ids.find(previous if previous!="" else saved)))
	else:_models.add_item("No verified local model")
	_models.disabled=_transport.busy or _model_ids.is_empty()
	_suggest.visible=_current_service=="ollama" and _transport.connected
	_download.visible=_suggest.visible
	_delete.visible=detected and _transport.connected
	_delete.text="Manage models in LM Studio" if _current_service=="lm_studio" else "Delete Model"
	_delete.disabled=_transport.busy or (_current_service=="ollama" and _model_ids.is_empty())
	_suggest.disabled=_transport.busy
	_refresh_selection()
	_remove_note.visible=_removal_prompt;_remove_cancel.visible=_removal_prompt;_remove_confirm.visible=_removal_prompt
	if _removal_prompt:
		for control in [_service,_port.get_parent(),_check,_models,_manual,_use,_delete,_status_label,_voice,_enable,_help,_suggest,_download,_progress,_cancel]:control.hide()
	else:
		_service.show();_status_label.show();_voice.show()
	if _fit.is_valid() and _active:_fit.call_deferred()

func _refresh_selection()->void:
	if not is_instance_valid(_use):return
	var manual:=_current_service in ["llama_cpp","foundry_local"]
	_use.disabled=_transport.busy or (not MODELS.safe_name(_manual.text) if manual else _model_ids.is_empty())
	if _suggest.selected>=0:
		var row:Dictionary=MODELS.SUGGESTIONS[_suggest.selected]
		_download.text="Download • "+row.size
		_download.disabled=_transport.busy or _model_ids.has(row.id)
