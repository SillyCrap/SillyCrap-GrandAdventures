extends SceneTree
## Focused native QA: game preference/permission UI state and nearby actual
## conversation controller. Run with a disposable user profile; no physical
## Android speech service is simulated as working and no audio is captured.
var MIC
var CHAT
var SAVE
var checks:=0
var failures:=0
class Board extends Node3D:
	var players:Array=[]
	var in_cutscene:=false
	var guest:=true
	var menu_open:=false
	func is_playing()->bool:return true
	func menu_for(_slot):return self if menu_open else null
class Hero extends CharacterBody3D:
	var controlled:=true
	var fainted:=false
	var death_active:=false
	var roster_dormant:=false
	var dozing:=false
	var bubble_visit:=false
	var frozen:=false
	var menu_input_blocked:=false
	var puppet:=false
class Seat extends RefCounted:
	var slot:=1
	var remote:=false
	var leaving:=false
	var pet:Hero
	var view:Control
class SpeechStub extends RefCounted:
	func speaking()->bool:return false
class Child extends Node:
	var available:=true
	var body:CharacterBody3D
	var shadow_active:=false
	var story_owner:=""
	var mansion_glitch:=-1.
	var story_departing:=false
	var current_form:="daughter"
	var network_point:=Vector3.ZERO
	var face_overlay=null
	var speech:=SpeechStub.new()
	var giggle=null

func _initialize()->void:run.call_deferred()
func check(ok:bool, label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("CHILD MIC SETTINGS ", "PASS " if ok else "FAIL ", label)

func run()->void:
	MIC=load("res://scripts/story/child_mic_settings.gd")
	CHAT=load("res://scripts/story/child_conversation.gd")
	SAVE=load("res://scripts/save_game.gd")
	SAVE.settings=SAVE.DEFAULTS.duplicate()
	check(bool(SAVE.get_setting("child_voice_conversation")) and MIC.game_label(true).ends_with("ON"),"default-on feature and clear text")
	check(MIC.game_label(false).ends_with("OFF"),"saved OFF has independent clear label")
	var allowed:Dictionary=MIC.android_permission_presentation(false,true)
	check(allowed.label.contains("Allowed") and not allowed.can_request,"OS grant remains allowed when game feature is turned OFF")
	var denied:Dictionary=MIC.android_permission_presentation(true,false)
	check(denied.label.contains("Allow access") and denied.can_request and denied.hint.contains("Android won't ask"),"OS denial separately offers user-directed request and system fallback")
	check(not MIC.android_permission_presentation(false,false).can_request,"game OFF disables permission request")
	check(not MIC.android_permission_presentation(true,true).can_request,"already granted permission not requested again")
	var board:=Board.new();root.add_child(board)
	var child:=Child.new();board.add_child(child)
	child.body=CharacterBody3D.new();board.add_child(child.body)
	var seat:=Seat.new();seat.pet=Hero.new();board.add_child(seat.pet);seat.pet.position.x=2.
	seat.view=Control.new();board.add_child(seat.view);board.players.append(seat)
	var chat=CHAT.new().setup(board,child);board.add_child(chat);chat.set_process(false)
	await physics_frame
	chat.scan_left=0.;chat._process(.26)
	check(chat.seat==seat and chat.feature_enabled and not chat.capture.enabled and not chat.android.active,"eligible nearby local seat gets panel without false headless listening")
	chat.opted=true;chat.permission_request_authorized=false
	# Desktop native process has no Android grant; exercise the actual
	# denied permission callback without claiming a physical Android test.
	chat._android_support(true,"")
	check(not chat.opted and not chat.enabled_backend and chat.toggle.text.begins_with("Retry mic"),"Android permission denial exposes real Retry instead of ON/Disable")
	check(chat.caption.text.contains("Android microphone not allowed") and not chat.caption.text.contains("Off in Settings"),"Android denial clearly distinguished from in-game setting OFF")
	chat._toggle()
	check(chat.feature_enabled and bool(SAVE.get_setting("child_voice_conversation")),"retry never silently inverts the game preference")
	chat.opted=true
	chat._toggle()
	check(not chat.feature_enabled and not chat.opted and not chat.capture.enabled and not chat.android.active and chat.toggle.text.begins_with("Enable mic") and chat.caption.text.contains("OFF"),"disable stops session and updates persistent preference")
	chat._toggle()
	check(chat.feature_enabled and bool(SAVE.get_setting("child_voice_conversation")),"enable restores preference without treating it as permission")
	board.menu_open=true;chat._process(.01)
	check(chat.seat==null and not chat.capture.enabled and not chat.android.active,"open seat menu closes panel and microphone immediately")
	board.menu_open=false;chat.scan_left=0.;chat._process(.26)
	check(chat.seat==seat,"closing menu restores nearby eligibility")
	board.in_cutscene=true;chat._process(.01)
	check(chat.seat==null and not chat.capture.enabled and not chat.android.active,"cutscene closes panel and stops recognition")
	board.in_cutscene=false;seat.remote=true;chat.scan_left=0.;chat._process(.26)
	check(chat.seat==null and not chat.capture.enabled,"remote seat cannot use local microphone")
	seat.remote=false;seat.pet.global_position=Vector3(20,0,0);chat.scan_left=0.;chat._process(.26)
	check(chat.seat==null,"distant seat cannot attach or request microphone")
	seat.pet.global_position=Vector3(2,0,0);chat.scan_left=0.;chat._process(.26)
	check(chat.seat==seat,"returning nearby restores panel")
	chat._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT);chat._process(.01)
	check(chat.seat==null and not chat.capture.enabled and not chat.android.active,"background/focus loss stops microphone and panel")
	board.queue_free()
	await process_frame
	await process_frame
	print("CHILD MIC SETTINGS QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
