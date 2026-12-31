extends RefCounted
## Whole bounded per-seat visual projection of real host Jui leases. No
## client-authored gameplay requests, collision, respawn or power timers.
const REACH:=88.0
const MAX_Y:=28.0
const BUDGET:=850
const KINDS:=["","honey","gloves","giant","spicy"]
var _replicas:Dictionary={}
var _seen:Dictionary={}
var _last_whack:=0

static func _grove(main):
	var level=main.get("level") if is_instance_valid(main) else null
	return level.get("jui") if is_instance_valid(level) else null

static func packets(main,focus:Vector3)->Array:
	var rows:Array=[]
	var grove=_grove(main)
	if is_instance_valid(grove):rows.append_array(grove.lan_grove_rows(focus))
	for p in main.powerups:
		if not is_instance_valid(p) or not p.has_method("lan_row") or p.lan_replica:continue
		if absf(p.global_position.y-focus.y)>MAX_Y or p.global_position.distance_squared_to(focus)>REACH*REACH:continue
		var row:Array=p.lan_row()
		if not row.is_empty():rows.append(row)
	var chunks:Array=[]
	var chunk:Array=[]
	for row in rows:
		var next:=chunk.duplicate();next.append(row)
		if var_to_bytes(next).size()>BUDGET:
			if not chunk.is_empty():chunks.append(chunk);chunk=[]
		if var_to_bytes([row]).size()<=BUDGET:chunk.append(row)
	if not chunk.is_empty() or chunks.is_empty():chunks.append(chunk)
	return chunks if chunks.size()<=24 else [[]]

static func _numeric(v)->bool:
	return (v is float or v is int) and is_finite(float(v))

static func _valid_power(r:Array)->bool:
	return r.size()==13 and r[1] is String and r[1].length()<=80 and r[2] is Vector3 and r[2].is_finite() \
		and r[3] is String and r[3] in KINDS and r[4] is String and r[4] in KINDS and r[5] is bool \
		and r[6] is Vector3 and r[6].is_finite() and r[7] is Vector3 and r[7].is_finite() and r[7].length()<2.0 \
		and r[8] is bool and r[9] is bool and r[10] is int and r[10]>=0 and r[11] is String and r[11].length()<=80 \
		and r[12] is String and r[12] in ["","plain","stored","confiscate","honey","gloves","giant","spicy"]

static func _valid_grove(r:Array)->bool:
	if r.size()!=5 or not r[1] is String or r[1].length()>32 or not r[2] is PackedVector3Array or r[2].size()>4 or not r[3] is Vector3 or not r[3].is_finite() or not r[4] is PackedFloat32Array or r[4].size()!=r[2].size():return false
	for p in r[2]:
		if not p.is_finite():return false
	for shake in r[4]:
		if not is_finite(shake) or shake<0. or shake>3.:return false
	return true

func apply(main,all:Array)->void:
	if not is_instance_valid(main) or not main.guest or not main.get("powerups") is Array:return
	var grove=_grove(main)
	var layouts:Dictionary={}
	var wanted:Dictionary={}
	for r in all:
		if not r is Array or r.is_empty():continue
		if r[0]=="g" and _valid_grove(r):layouts[r[1]]=r
		elif r[0]=="p" and _valid_power(r):
			if r[8]:wanted[r[1]]=r
			if r[10]>int(_seen.get(r[1],0)):
				_seen[r[1]]=r[10];_consume_fx(main,r)
		elif r[0]=="h" and r.size()==4 and r[1] is int and r[1]>_last_whack and r[2] is String and r[3] is Vector3 and r[3].is_finite():
			_last_whack=r[1]
			var actor=_actor(main,r[2])
			if is_instance_valid(actor):
				Anime.emote(actor,"anger")
				if not preload("res://scripts/jui_foley.gd").stick_impact(r[3]+Vector3.UP):
					Sfx.play("punch",r[3]+Vector3.UP,-2.,.8,.2)
				if main.has_method("react"):main.react(actor,"OUCH!!",Color(.9,.3,.2))
	if is_instance_valid(grove):grove.apply_lan_layout(layouts)
	# The disconnected local adventure owns these original areas. On a
	# guest eradicate them instead of retaining invisible offscreen berries.
	for p in main.powerups.duplicate():
		main.powerups.erase(p)
		if is_instance_valid(p):
			p.monitoring=false;p.hide()
			if p.get_parent():p.get_parent().remove_child(p)
			p.queue_free()
	for key in _replicas.keys():
		if not wanted.has(key):
			_retire(key)
	for key in wanted:
		var row:Array=wanted[key]
		var p=_replicas.get(key)
		var first:=not is_instance_valid(p)
		if first:
			p=PowerUp.new().build(row[2],main,row[4])
			p.name="RemoteBerry"
			p.make_lan_replica()
			main.add_child(p,true);_replicas[key]=p
		p.apply_lan_row(row,first)

func _actor(main,name_:String):
	for p in main.all_pets():
		if is_instance_valid(p) and p.char_name==name_:return p
	var folk=main.get("folk")
	return folk.by_name.get(name_) if is_instance_valid(folk) else null

func _consume_fx(main,row:Array)->void:
	var actor=_actor(main,row[11])
	if not is_instance_valid(actor):return
	if row[12] not in ["stored","spicy"] and not (row[12]=="plain" and actor is Pet) and actor.has_method("chew"):actor.chew(true)
	if row[12] in ["plain","stored"]:Anime.emote(actor,"hearts",1.)
	elif row[12] in ["honey","gloves","giant"]:Anime.emote(actor,"sparkle")
	if actor is Pet:Sfx.play("pop",row[2],0.,.8,.3)

func _retire(key:String)->void:
	var p=_replicas.get(key)
	_replicas.erase(key)
	if is_instance_valid(p):
		p.hide()
		if p.get_parent():p.get_parent().remove_child(p)
		p.queue_free()

func clear(main)->void:
	for key in _replicas.keys():_retire(key)
	_seen.clear();_last_whack=0
	var grove=_grove(main)
	if is_instance_valid(grove) and main.guest:grove.apply_lan_layout({})
