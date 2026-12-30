extends Node
## Real consumption and stick foley, not another movement or animation clock.
## A single dormant observer per eater follows the existing mouth action age.
const ACTING:=preload("res://scripts/visual/jui_acting.gd")
const DIR:="res://assets/sfx/ambient/"
const PATHS:={
	"bite":"jui_bite.ogg","munch":"jui_munch.ogg","swallow":"jui_swallow.ogg",
	"hiss":"jui_spicy_hiss.ogg","spit":"jui_seed_spit.ogg",
	"swing":"ja_wu_stick_swing.ogg","impact":"ja_wu_stick_impact.ogg"}
const GAINS:={"bite":-7.,"munch":-10.,"swallow":-11.,"hiss":-11.,"spit":-7.,"swing":-7.,"impact":-5.}
static var _clips:Dictionary={}
var _pose:WeakRef
var _kind:=""
var _last_age:=-1.
var _bitten:=false
var _munches:=0
var _swallowed:=false
var _hissed:=false
func _ready()->void:
	process_mode=Node.PROCESS_MODE_PAUSABLE
	set_process(false)
static func _sound(kind:String,at:Vector3)->bool:
	if not at.is_finite() or not PATHS.has(kind):return false
	if not _clips.has(kind):
		var path:String=DIR+PATHS[kind]
		_clips[kind]=load(path) as AudioStream if ResourceLoader.exists(path,"AudioStream") else null
	var clip:AudioStream=_clips[kind]
	if clip==null:return false
	# Short, close spatial voice, regular SFX settings, no global bass.
	var pitch:=randf_range(.96,1.07)
	Sfx.play_stream(clip,at,GAINS[kind],pitch,"SFX",14. if kind in ["swing","impact","spit"] else 9.,1.6)
	return true
static func eating(actor:Node3D,pose,spicy:=false)->void:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or not is_instance_valid(pose):return
	var wanted:="spicy" if spicy else "chew"
	if pose.action!=wanted or pose.action_age>.08:return
	var observer=actor.get_node_or_null("JuiEatingAudio")
	if observer==null:
		observer=load("res://scripts/jui_foley.gd").new()
		observer.name="JuiEatingAudio"
		actor.add_child(observer)
	observer._arm(pose,wanted)
func _arm(pose,wanted:String)->void:
	_pose=weakref(pose);_kind=wanted;_last_age=-1.
	_bitten=false;_munches=0;_swallowed=false;_hissed=false
	set_process(true)
func _stop()->void:
	_pose=null;_kind="";set_process(false)
func _mouth(actor:Node3D,pose)->Vector3:
	var height:float=float(actor.get("body_h")) if "body_h" in actor else float(actor.get("height")) if "height" in actor else 1.
	var backup:=actor.global_position+Vector3.UP*height*.8
	var snack=pose.get("snack")
	if is_instance_valid(snack) and snack.get("last_lip") is Vector3:
		var lip:Vector3=snack.last_lip
		if lip.is_finite() and lip.distance_to(actor.global_position)<maxf(height*2.,2.):return lip
	return backup
func _process(_dt:float)->void:
	var actor:=get_parent() as Node3D
	var pose=_pose.get_ref() if _pose!=null else null
	if not is_instance_valid(actor) or not actor.is_visible_in_tree() or not is_instance_valid(pose) or pose.action!=_kind or pose._protected():
		_stop();return
	var age:float=pose.action_age
	if not is_finite(age) or age<0. or age+.001<_last_age or age>=pose.action_length:
		_stop();return
	_last_age=age
	var mouth:=_mouth(actor,pose)
	var voiced:=false
	if not _bitten and age>=ACTING.BITE:
		_bitten=true;voiced=_sound("bite",mouth)
	var profile:Array=ACTING.PROFILES.get(pose.character,[])
	var count:int=int(profile[6]) if profile.size()>6 else 3
	var limit:=ACTING.AIM if _kind=="spicy" else ACTING.SWALLOW
	var next:=_munches
	while next<count:
		var peak:=ACTING.BITE+(float(next)+.5)*.74/float(count)
		if peak>limit or age<peak:break
		next+=1
	# No burst to catch up after a long frame, and no chewing after heat
	# has pushed the real character into its aiming pose.
	if next>_munches:
		_munches=next
		if age<limit and not voiced:voiced=_sound("munch",mouth)
	if _kind=="spicy":
		if not _hissed and age>=.47:
			_hissed=true
			if age<ACTING.AIM:_sound("hiss",mouth)
	elif not _swallowed and age>=ACTING.SWALLOW:
		_swallowed=true
		_sound("swallow",mouth)
static func seed_spit(at:Vector3)->bool:
	return _sound("spit",at)
static func stick_swing(actor:Node3D)->bool:
	if not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.is_visible_in_tree():return false
	var height:float=float(actor.get("height")) if "height" in actor else 1.
	return _sound("swing",actor.global_position+Vector3.UP*height*.65)
static func stick_impact(at:Vector3)->bool:
	return _sound("impact",at)
