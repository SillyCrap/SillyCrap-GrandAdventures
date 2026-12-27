extends Node
## In-memory microphone capture with bounded energy/VAD turn detection.
## No recording file, no monitoring, only explicit caller-owned sessions.
signal utterance(pcm:PackedByteArray)
signal unavailable(message:String)
const TARGET_RATE:=16000.
const MAX_BYTES:=192000 # 6 seconds, mono signed 16-bit
const PRE_BYTES:=6400 # 0.20s
const START_RMS:=0.025
const END_RMS:=0.014
var player:AudioStreamPlayer
var effect:AudioEffectCapture
var bus_name:=""
var enabled:=false
var receiving:=false
var before:PackedByteArray
var utter:PackedByteArray
var quiet:=0.
var spoken:=0.
var start_count:=0
var carry:=0.
var sum:=0.
var count:=0
var idle_age:=0.
var got_frames:=false
var frame_wait:=0.
var saved_enable_input:=false

func start()->bool:
	if enabled:return true
	if AudioServer.get_driver_name()=="Dummy":
		unavailable.emit("No microphone audio driver. You can type instead.")
		return false
	saved_enable_input=bool(ProjectSettings.get_setting("audio/driver/enable_input",false))
	ProjectSettings.set_setting("audio/driver/enable_input",true)
	bus_name="ChildMic_"+str(get_instance_id())
	AudioServer.add_bus()
	var index:=AudioServer.bus_count-1
	AudioServer.set_bus_name(index,bus_name)
	AudioServer.set_bus_volume_db(index,-80.)
	effect=AudioEffectCapture.new();effect.buffer_length=.25
	AudioServer.add_bus_effect(index,effect)
	player=AudioStreamPlayer.new()
	player.stream=AudioStreamMicrophone.new()
	player.bus=bus_name
	player.volume_db=0.
	add_child(player)
	enabled=true
	got_frames=false;frame_wait=0.
	_reset_turn()
	player.play()
	set_process(true)
	return true

func stop()->void:
	enabled=false;set_process(false)
	if is_instance_valid(player):player.stop();player.queue_free()
	player=null
	if effect:effect.clear_buffer()
	effect=null
	var index:=AudioServer.get_bus_index(bus_name)
	if index>=0 and not bus_name.is_empty():AudioServer.remove_bus(index)
	if not bus_name.is_empty():ProjectSettings.set_setting("audio/driver/enable_input",saved_enable_input)
	bus_name=""
	_reset_turn()
	got_frames=false;frame_wait=0.

func _reset_turn()->void:
	before=PackedByteArray();utter=PackedByteArray();quiet=0.;spoken=0.;start_count=0;receiving=false;carry=0.;sum=0.;count=0;idle_age=0.

func _process(dt:float)->void:
	if not enabled or effect==null:return
	var chunk_size:=maxi(1,roundi(AudioServer.get_mix_rate()*.02))
	frame_wait+=dt
	while effect.get_frames_available()>=chunk_size:
		got_frames=true
		consume(effect.get_buffer(chunk_size),AudioServer.get_mix_rate())
		if not enabled:return
	if not got_frames and frame_wait>1.8:
		stop()
		unavailable.emit("Microphone produced no audio frames. Check device permissions.")

## Testable exact same path for real capture blocks and known PCM fixtures.
func consume(frames:PackedVector2Array,rate:float)->void:
	if rate<=0. or frames.is_empty():return
	var pcm:=PackedByteArray();var energy:=0.
	for f in frames:
		var v:=clampf((f.x+f.y)*.5,-1.,1.)
		energy+=v*v;sum+=v;count+=1;carry+=TARGET_RATE/rate
		if carry>=1.:
			carry-=1.
			var n:=pcm.size();pcm.resize(n+2)
			pcm.encode_s16(n,roundi(clampf(sum/maxi(1,count),-1.,1.)*32767.))
			sum=0.;count=0
	var seconds:=float(frames.size())/rate
	var rms:=sqrt(energy/float(frames.size()))
	if not receiving:
		before.append_array(pcm)
		if before.size()>PRE_BYTES:before=before.slice(before.size()-PRE_BYTES)
		start_count=start_count+1 if rms>=START_RMS else 0
		if start_count>=3:
			receiving=true;utter=before.duplicate();before.clear();quiet=0.;spoken=.06
		return
	utter.append_array(pcm)
	if rms>=END_RMS:quiet=0.;spoken+=seconds
	else:quiet+=seconds
	if quiet>=.62 or utter.size()>=MAX_BYTES:
		var captured:=utter.slice(0,mini(MAX_BYTES,utter.size()))
		var good:=spoken>=.25
		_reset_turn()
		if good:utterance.emit(captured)
