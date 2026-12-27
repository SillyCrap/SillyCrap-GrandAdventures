extends Node
## Offline helper only; data passes via private child stdin in RAM.
## No shell interpolation, network requests, or saved microphone audio.
signal result(text:String,problem:String)
const TIMEOUT:=8.
var worker:Thread
var mutex:=Mutex.new()
var pid:=-1
var canceled:=false
var age:=0.
var timeout_reason:=""
var binary_path:=""
var model_root:=""

static func linux_root()->String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://tools/voices/offline_desktop/linux_x86_64")
	return OS.get_executable_path().get_base_dir().path_join("voice")

func support_reason()->String:
	match OS.get_name():
		"Linux","FreeBSD","NetBSD","OpenBSD":
			model_root=linux_root()
			binary_path=model_root.path_join("daughter-stt")
			if not FileAccess.file_exists(binary_path) or not FileAccess.file_exists(model_root.path_join("model/mdef")):
				return "Offline voice helper isn't included in this build. You can type instead."
			return ""
		"Windows":
			binary_path=OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
			return "" if FileAccess.file_exists(binary_path) else "Local Windows speech service isn't available. You can type instead."
	return "Offline speech recognition isn't available on this device."

func recognize(pcm:PackedByteArray)->bool:
	if is_instance_valid(worker) and worker.is_started():return false
	if pcm.size()<8000 or pcm.size()>192000 or pcm.size()%2!=0:return false
	var problem:=support_reason()
	if not problem.is_empty():result.emit("",problem);return false
	mutex.lock();canceled=false;pid=-1;mutex.unlock()
	age=0.;timeout_reason=""
	worker=Thread.new()
	var err:=worker.start(_run.bind(pcm,binary_path,model_root,OS.get_name()))
	if err!=OK:worker=null;result.emit("","Couldn't start offline recognition.");return false
	set_process(true)
	return true

func _run(pcm:PackedByteArray,bin:String,model:String,platform:String)->Dictionary:
	var args:PackedStringArray
	if platform=="Windows":
		# Installed local SAPI recognizer only. In-memory stream, no temp WAV,
		# no dictation cloud engine and no shell invocation/user text arguments.
		var script:="""
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Speech
$info=[System.Speech.Recognition.SpeechRecognitionEngine]::InstalledRecognizers()|Where-Object {$_.Culture.Name -eq 'en-US'}|Select-Object -First 1
if(-not $info){[Console]::WriteLine('ERROR|No installed offline English recognizer');exit}
$r=[System.Speech.Recognition.SpeechRecognitionEngine]::new($info)
try {
  $choices=[System.Speech.Recognition.Choices]::new()
  $choices.Add([string[]]@('hello','good morning','good evening','hi dad','hi there','how are you','how is it going','are you okay','who are you','what is your name','what should i call you','who is your dad','who is your father','where is your dad','tell me a joke','can you tell me a joke','say something funny','i need help','can you help me','help me','i am lost','where are we going','where should i go','what do i do','what now','where is the map','where is stiffles','where is larry','do you like stiffles','who is your favorite','i like stiffles','i like larry','i love stiffles','i love larry','can you hear me','are you listening','can you see me','are you real','are we in a game','what do you think','thank you','thanks','goodbye','see you later','bye','stop listening','stop talking','why','why is that','what do you mean','tell me more','and then','what else','can you explain','what about your dad','what about your brother','what about your sister','i am sad','i am tired','i am happy','you are funny','that was funny','hello how are you','hi how are you','hey tell me a joke','what about larry','do you have a brother','do you have a sister'))
  $builder=[System.Speech.Recognition.GrammarBuilder]::new()
  $builder.Culture=$info.Culture
  $builder.Append($choices);$r.LoadGrammar([System.Speech.Recognition.Grammar]::new($builder))
  $buf=[Convert]::FromBase64String([Console]::ReadLine())
  $s=[IO.MemoryStream]::new($buf,$false)
  $fmt=[System.Speech.AudioFormat.SpeechAudioFormatInfo]::new(16000,[System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen,[System.Speech.AudioFormat.AudioChannel]::Mono)
  $r.SetInputToAudioStream($s,$fmt)
  $v=$r.Recognize([TimeSpan]::FromSeconds(6))
  if($v -and $v.Confidence -ge .42){[Console]::WriteLine('OK|'+$v.Text)}else{[Console]::WriteLine('OK|')}
} catch {[Console]::WriteLine('ERROR|Offline Windows speech service unavailable')} finally {$r.Dispose()}
"""
		args=PackedStringArray(["-NoLogo","-NoProfile","-NonInteractive","-EncodedCommand",Marshalls.raw_to_base64(script.to_utf16_buffer())])
	else:
		args=PackedStringArray([model,str(pcm.size())])
	var process:=OS.execute_with_pipe(bin,args,true)
	if process.is_empty():return {"text":"","problem":"Local speech helper couldn't start."}
	mutex.lock();pid=int(process.pid);var abort:=canceled;mutex.unlock()
	if abort:OS.kill(pid);mutex.lock();pid=-1;mutex.unlock();return {"text":"","problem":""}
	var pipe:FileAccess=process.stdio
	if platform=="Windows":pipe.store_line(Marshalls.raw_to_base64(pcm))
	else:pipe.store_buffer(pcm)
	pipe.flush()
	var line:=pipe.get_line().left(500)
	pipe.close()
	mutex.lock();pid=-1;mutex.unlock()
	if line.begins_with("OK|"):return {"text":line.substr(3),"problem":""}
	return {"text":"","problem":line.substr(6) if line.begins_with("ERROR|") else "Offline recognizer returned no result."}

func cancel()->void:
	mutex.lock();canceled=true;var p:=pid;mutex.unlock()
	if p>0:OS.kill(p)

func _process(dt:float)->void:
	if worker==null:return
	age+=dt
	if worker.is_alive():
		if age>TIMEOUT and timeout_reason.is_empty():
			timeout_reason="Offline recognition timed out.";cancel()
		return
	var row=worker.wait_to_finish();worker=null;set_process(false)
	mutex.lock();var was_canceled:=canceled;mutex.unlock()
	if not timeout_reason.is_empty():result.emit("",timeout_reason);return
	if not was_canceled and row is Dictionary:result.emit(row.text,row.problem)

func _exit_tree()->void:
	cancel()
	if worker!=null and worker.is_started():worker.wait_to_finish()
