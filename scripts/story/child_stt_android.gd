extends Node
## Android 12+ system on-device SpeechRecognizer only. Never uses the default
## network-capable recognizer or requests model download. UI-thread lifecycle.
signal result(text:String,problem:String)
signal checked(available:bool,why:String)
signal turn_state(state:String)
var generation:=0
var active:=false
var device_ready:=false
var hearing:=false
var finishing:=false
var supported:=false
var runtime
var activity
var wrapper
var recognizer
var listener
var proxy

class Listener extends RefCounted:
	var target:WeakRef
	var serial:int
	var ended:=false
	func post(text:String,problem:String)->void:
		var node=target.get_ref()
		if is_instance_valid(node):node.call_deferred("_deliver",serial,text,problem)
	func state(value:String)->void:
		var node=target.get_ref()
		if is_instance_valid(node):node.call_deferred("_state",serial,value)
	func onReadyForSpeech(_params):state("ready")
	func onBeginningOfSpeech():state("hearing")
	func onRmsChanged(_rms):pass
	func onBufferReceived(_buffer):pass # never retain audio or route it over network
	func onEndOfSpeech():ended=true;state("processing")
	func onError(code:int):
		ended=true
		if code in [6,7]:post("","")
		elif code==8:state("busy");post("","")
		elif code==3:post("","Android could not record microphone audio (code 3).")
		elif code==9:post("","Android denied microphone access (code 9). Check app permissions.")
		elif code==12:post("","This device's offline recognizer does not support English (US) (code 12).")
		elif code==13:post("","English (US) offline speech unavailable (code 13). Check installed offline languages.")
		else:post("","On-device speech recognition unavailable (code %d)."%code)
	func onResults(bundle):
		ended=true
		if bundle==null:post("","");return
		var words=bundle.getStringArrayList("results_recognition")
		var confidence=bundle.getFloatArray("confidence_scores")
		var first=null
		if words is Array or words is PackedStringArray:
			if not words.is_empty():first=words[0]
		elif words!=null:
			var iterator=words.iterator()
			if iterator!=null and iterator.hasNext():first=iterator.next()
		if first!=null:
			if confidence is PackedFloat32Array and not confidence.is_empty() and confidence[0]>=0. and confidence[0]<.35:post("","")
			else:
				# Avoid ArrayList.get: JavaObject also inherits Godot Object.get.
				# Iterator.next returns the erased Java Object, not necessarily
				# a GDScript String. Convert via Java toString, never GDScript
				# str(JavaObject) (which can produce only a wrapper label).
				post(_java_text(first),"")
		else:post("","")
	static func _java_text(value)->String:
		if value is String:return value.strip_edges().left(240)
		if value is Object:
			var actual=value.toString()
			if actual is String:return actual.strip_edges().left(240)
		return ""
	func onPartialResults(_params):pass
	func onEvent(_type,_params):pass
	func onSegmentResults(_params):pass
	func onEndOfSegmentedSession():pass
	func onLanguageDetection(_params):pass

func check_support()->void:
	if OS.get_name()!="Android" or not Engine.has_singleton("JavaClassWrapper") or not Engine.has_singleton("AndroidRuntime"):
		checked.emit(false,"On-device Android speech recognition isn't available.");return
	runtime=Engine.get_singleton("AndroidRuntime");wrapper=Engine.get_singleton("JavaClassWrapper")
	activity=runtime.getActivity()
	if activity==null:checked.emit(false,"Android activity unavailable.");return
	var serial:=generation
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(func():_check_ui(serial)))

func _check_ui(serial:int)->void:
	var version=wrapper.wrap("android.os.Build$VERSION")
	var ok:=false
	if version!=null and int(version.SDK_INT)>=31:
		var klass=wrapper.wrap("android.speech.SpeechRecognizer")
		if klass!=null:ok=bool(klass.isOnDeviceRecognitionAvailable(runtime.getApplicationContext()))
	call_deferred("_checked",serial,ok)

func _checked(serial:int,ok:bool)->void:
	if serial!=generation:return
	supported=ok
	checked.emit(ok,"" if ok else "No installed on-device speech recognition service. Network recognition is disabled.")

func permission_granted()->bool:
	return "android.permission.RECORD_AUDIO" in OS.get_granted_permissions()

func start()->bool:
	if not supported or not permission_granted() or activity==null or active:return false
	active=true;device_ready=false;hearing=false;finishing=false;generation+=1
	var serial:=generation
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(func():_start_ui(serial)))
	return true

func _start_ui(serial:int)->void:
	if generation!=serial or not active:return
	var klass=wrapper.wrap("android.speech.SpeechRecognizer")
	var intent_klass=wrapper.wrap("android.content.Intent")
	if klass==null or intent_klass==null or not bool(klass.isOnDeviceRecognitionAvailable(runtime.getApplicationContext())):
		call_deferred("_deliver",serial,"","Offline speech service disappeared.")
		return
	# Explicitly on-device. Never call createSpeechRecognizer (could use network).
	recognizer=klass.createOnDeviceSpeechRecognizer(runtime.getApplicationContext())
	if recognizer==null or wrapper.get_exception()!=null:
		call_deferred("_deliver",serial,"","Unable to create the on-device speech service.")
		return
	listener=Listener.new();listener.target=weakref(self);listener.serial=serial
	proxy=wrapper.create_proxy(listener,PackedStringArray(["android.speech.RecognitionListener"]))
	if proxy==null:
		recognizer.destroy();recognizer=null
		call_deferred("_deliver",serial,"","On-device speech listener unavailable.");return
	recognizer.setRecognitionListener(proxy)
	var intent=intent_klass.Intent("android.speech.action.RECOGNIZE_SPEECH")
	intent.putExtra("android.speech.extra.LANGUAGE_MODEL","free_form")
	intent.putExtra("android.speech.extra.LANGUAGE","en-US")
	intent.putExtra("android.speech.extra.PREFER_OFFLINE",true)
	intent.putExtra("android.speech.extra.PARTIAL_RESULTS",false)
	intent.putExtra("android.speech.extra.MAX_RESULTS",1)
	recognizer.startListening(intent)
	if wrapper.get_exception()!=null:call_deferred("_deliver",serial,"","On-device speech service couldn't start.")

## Request a result from speech already captured, without cancelling the
## active RecognitionListener. Normal provider endpointing remains preferred.
func finish()->bool:
	if not active or not hearing or finishing or activity==null or runtime==null:return false
	finishing=true;hearing=false
	var serial:=generation
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(func():_finish_ui(serial)))
	return true

func _finish_ui(serial:int)->void:
	if serial!=generation or not active or not finishing:return
	# A natural end/result may have arrived on the UI thread while queued.
	if listener!=null and listener.ended:return
	if recognizer==null:
		call_deferred("_deliver",serial,"","On-device speech service disappeared.")
		return
	recognizer.stopListening()
	if wrapper!=null and wrapper.get_exception()!=null:
		call_deferred("_deliver",serial,"","On-device speech service could not finish listening.")

func stop()->void:
	generation+=1;active=false;device_ready=false;hearing=false;finishing=false
	if activity!=null and runtime!=null:
		activity.runOnUiThread(runtime.createRunnableFromGodotCallable(_release_ui))

func _release_ui()->void:
	if recognizer!=null:
		recognizer.cancel();recognizer.destroy();recognizer=null
	proxy=null;listener=null

func _state(serial:int,value:String)->void:
	if serial!=generation or not active:return
	if finishing and value in ["ready","hearing"]:return
	match value:
		"ready":device_ready=true
		"hearing":device_ready=true;hearing=true
		"processing":hearing=false
	turn_state.emit(value)

func _deliver(serial:int,text:String,problem:String)->void:
	if serial!=generation or not active:return
	stop()
	result.emit(text,problem)

func _exit_tree()->void:
	stop()
