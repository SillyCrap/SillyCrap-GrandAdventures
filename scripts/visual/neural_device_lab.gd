extends Control
## Experimental captured-feature inference test, not the graphics adapter.
signal close_requested
const BRIDGE=preload("res://scripts/visual/neural_device_bridge.gd")
var bridge:Node
var devices_box:VBoxContainer
var device_buttons:Array[CheckButton]=[]
var count_button:Button
var cpu_button:Button
var fallback:CheckButton
var status:Label
var details:Label
var probe:Button
var run_button:Button
var cancel_button:Button
var result_view:TextureRect
var loaded:Texture2D
var gpu_count:=0
var cpu_count:=1
var registry_fingerprint:=""
var ready_lab:=false

func _ready()->void:
 process_mode=Node.PROCESS_MODE_ALWAYS
 custom_minimum_size=Vector2(530,388);size_flags_horizontal=SIZE_EXPAND_FILL
 bridge=BRIDGE.new();add_child(bridge);bridge.changed.connect(_refresh)
 var column:=VBoxContainer.new();add_child(column);column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 column.add_theme_constant_override("separation",5)
 var note:=Label.new();note.text="Captured sample only • no gameplay or graphics-adapter changes.";note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.add_theme_font_size_override("font_size",16);column.add_child(note)
 var row:=HBoxContainer.new();column.add_child(row);row.size_flags_vertical=SIZE_EXPAND_FILL
 var controls:=VBoxContainer.new();row.add_child(controls);controls.custom_minimum_size.x=330;controls.size_flags_horizontal=SIZE_EXPAND_FILL
 probe=_button(controls,"Probe installed devices",func():bridge.start_probe(),"DeviceProbe")
 var scroll:=ScrollContainer.new();scroll.custom_minimum_size.y=105;scroll.size_flags_vertical=SIZE_EXPAND_FILL
 controls.add_child(scroll);devices_box=VBoxContainer.new();devices_box.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(devices_box)
 count_button=_button(controls,"",_cycle_count,"DeviceGpuCount")
 cpu_button=_button(controls,"",_cycle_cpu,"DeviceCpuCount")
 fallback=CheckButton.new();fallback.name="DeviceFallback";fallback.text="Allow auto CPU fallback";controls.add_child(fallback)
 var actions:=HBoxContainer.new();controls.add_child(actions)
 run_button=_button(actions,"Run sample",_run,"DeviceRun")
 cancel_button=_button(actions,"Cancel",func():bridge.cancel(),"DeviceCancel")
 var visual:=VBoxContainer.new();row.add_child(visual);visual.custom_minimum_size.x=150
 var label:=Label.new();label.text="Computed result";label.add_theme_font_size_override("font_size",16);visual.add_child(label)
 result_view=TextureRect.new();result_view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;result_view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;result_view.custom_minimum_size=Vector2(144,216)
 result_view.size_flags_vertical=SIZE_EXPAND_FILL;result_view.size_flags_horizontal=SIZE_EXPAND_FILL;visual.add_child(result_view)
 status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.add_theme_font_size_override("font_size",16);column.add_child(status)
 details=Label.new();details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;details.add_theme_font_size_override("font_size",14);column.add_child(details)
 _button(column,"Close",func():close_requested.emit(),"DeviceClose")
 visibility_changed.connect(_visibility)
 ready_lab=true;_refresh()

func _button(into:Control,label:String,cb:Callable,n:String)->Button:
 var b:=Button.new();b.name=n;b.text=label;b.custom_minimum_size=Vector2(96,34);b.add_theme_font_size_override("font_size",17);b.pressed.connect(cb);into.add_child(b);return b

func _cycle_count()->void:
 gpu_count=(gpu_count+1)%9;_update_count_labels()

func _cycle_cpu()->void:
 var cap:=mini(OS.get_processor_count(),32)
 var options:Array=[1,2,4,8,16,32].filter(func(n):return n<=cap)
 if options.is_empty():options=[1]
 cpu_count=options[posmod(options.find(cpu_count)+1,options.size())];_update_count_labels()

func _update_count_labels()->void:
 count_button.text="Physical GPUs: Auto / exact IDs" if gpu_count==0 else "Physical GPUs requested: "+str(gpu_count)
 cpu_button.text="CPU worker lanes: "+str(cpu_count)

func _run()->void:
 var ids:Array=[]
 for b in device_buttons:
  if b.button_pressed:ids.append(b.get_meta("device_id"))
 bridge.start_infer(ids,gpu_count,fallback.button_pressed,2048,cpu_count)

func _visibility()->void:
 if not is_visible_in_tree() and is_instance_valid(bridge) and bridge.busy():bridge.cancel("Closed device test; no result accepted.")

func _update_devices()->void:
 var next:=JSON.stringify(bridge.device_rows)
 if next==registry_fingerprint:return
 registry_fingerprint=next
 for b in device_buttons:
  devices_box.remove_child(b);b.queue_free()
 device_buttons.clear()
 for row in bridge.device_rows:
  var b:=CheckButton.new();b.name="DeviceChoice%d"%device_buttons.size()
  b.text=("[GPU] " if row.physical_gpu else "[CPU/SW] ")+str(row.name)
  b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  b.tooltip_text=str(row.id);b.set_meta("device_id",row.id);b.add_theme_font_size_override("font_size",16)
  b.custom_minimum_size=Vector2(300,30);devices_box.add_child(b);device_buttons.append(b)

func _refresh()->void:
 probe.disabled=bridge.busy() or not bridge.supported()
 run_button.disabled=bridge.busy() or bridge.device_rows.is_empty()
 cancel_button.disabled=not bridge.busy()
 count_button.disabled=bridge.busy();cpu_button.disabled=bridge.busy();fallback.disabled=bridge.busy()
 _update_count_labels();_update_devices()
 for b in device_buttons:b.disabled=bridge.busy()
 status.text=bridge.detail
 if not bridge.supported():status.text=bridge.setup_note+" Graphics adapter unchanged."
 if bridge.command=="probe" and bridge.state=="ready":
  var n:int=bridge.device_rows.filter(func(d):return d.physical_gpu).size()
  details.text="Physical GPUs: %d. Select exact devices or request a count; software never counts as GPU."%n
  if not bridge.discovery_notes.is_empty():details.tooltip_text="\n".join(bridge.discovery_notes)
 if bridge.preview!=null:
  loaded=ImageTexture.create_from_image(bridge.preview);result_view.texture=loaded
  details.text="Selected: "+", ".join(bridge.result.selected.map(func(d):return str(d.id)))+" • 21,600 captured samples."
 else:
  loaded=null;result_view.texture=null
