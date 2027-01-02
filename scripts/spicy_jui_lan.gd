extends RefCounted
## Host-authoritative one-shot presentation: guest sees only admitted actors
## and never creates a physical seed, hit query, power charge or reward.
const SPICY:=preload("res://scripts/spicy_jui.gd")
const ACTING:=preload("res://scripts/visual/jui_acting.gd")
var revision:=-1
var last_ms:=0
var shown:Dictionary={}
var heard_chew:Dictionary={}
var heard_spit:Dictionary={}

static func valid_row(r:Variant)->bool:
	if not r is Array or r.size()!=10:return false
	if not r[0] is String or r[0].is_empty() or r[0].length()>64 or not r[1] is int or r[1]<=0:return false
	for i in [2,3,4,5]:
		if not (r[i] is float or r[i] is int) or not is_finite(float(r[i])):return false
	if r[2]<0. or r[2]>5. or r[3]<ACTING.AIM or r[3]>ACTING.FIRE+.001 or absf(r[4])>PI+.001 or absf(r[5])>.541:return false
	if not r[6] is bool or not r[7] is bool or not r[8] is Vector3 or not r[8].is_finite() or not r[9] is Vector3 or not r[9].is_finite():return false
	if r[9].length_squared()>1.01:return false
	if r[7] and (not r[6] or not r[9].is_normalized() or maxf(absf(r[8].x),maxf(absf(r[8].y),absf(r[8].z)))>10000.):return false
	return true

func clear()->void:
	for key in shown.keys():_retire(key)
	revision=-1;last_ms=0;heard_chew.clear();heard_spit.clear()

func tick(dt:float)->void:
	if last_ms>0 and Time.get_ticks_msec()-last_ms>650:
		for key in shown.keys():_retire(key)
		last_ms=0
	for key in shown.keys():
		var q:Dictionary=shown[key]
		var p=q.get("actor")
		if not is_instance_valid(p) or not p.visible or p.death_active:
			_retire(key);continue
		q.elapsed=minf(.15,float(q.get("elapsed",0.))+maxf(0.,dt))
		if is_instance_valid(p.face_pose) and p.face_pose.action=="spicy":
			p.face_pose.heat_clock=minf(q.age+q.elapsed,q.fire+ACTING.RECOVER)
		if is_instance_valid(q.get("sight")):
			q.sight.left=clampf((q.fire-q.age-q.elapsed)/(ACTING.FIRE-ACTING.AIM),0.,1.)
			q.sight.queue_redraw()
		if is_instance_valid(q.get("seed")):
			q.seed.global_position=q.seed.global_position.lerp(q.point,minf(dt*24.,1.))

func _retire(key:String)->void:
	var old:Dictionary=shown.get(key,{})
	shown.erase(key)
	var actor=old.get("actor")
	if is_instance_valid(actor) and is_instance_valid(actor.face_pose):actor.face_pose.stop_spicy()
	for n in [old.get("sight"),old.get("seed")]:
		if is_instance_valid(n):n.hide();n.queue_free()

func apply(net,stamp:int,rows:Array)->void:
	if not net.is_guest() or stamp<=revision or rows.size()>5:return
	var names:Dictionary={}
	for row in rows:
		if not valid_row(row) or names.has(row[0]):
			return
		names[row[0]]=true
	revision=stamp;last_ms=Time.get_ticks_msec()
	for key in shown.keys():
		if not names.has(key):_retire(key)
	for row in rows:
		var actor
		for p in net.main.all_pets():
			if is_instance_valid(p) and p.char_name==row[0] and p.puppet and p.visible and not p.death_active:
				actor=p;break
		if not is_instance_valid(actor) or not is_instance_valid(actor.face_pose):
			_retire(row[0]);continue
		var q:Dictionary=shown.get(row[0],{})
		if q.get("serial")!=row[1] or q.get("actor")!=actor:
			_retire(row[0])
			q={"serial":row[1],"actor":actor,"sight":null,"seed":null,"fired":false}
			shown[row[0]]=q
			if row[2]<row[3]+ACTING.RECOVER:
				actor.face_pose.chew(true,true)
				if row[2]<.35 and heard_chew.get(row[0],0)!=row[1]:
					heard_chew[row[0]]=row[1]
					preload("res://scripts/jui_foley.gd").eating(actor,actor.face_pose,true)
		q.age=float(row[2]);q.fire=float(row[3]);q.elapsed=0.
		var face=actor.face_pose
		face.heat_clock=row[2];face.spit_at=row[3];face.aim_yaw=row[4];face.aim_pitch=row[5]
		if row[2]>=row[3]+ACTING.RECOVER:face.stop_spicy()
		var seat=net.main.player(1)
		var own:bool=seat!=null and seat.pet==actor and actor.char_name==net.my_pet_name and not actor.menu_input_blocked and not net.main.in_cutscene
		if own and row[2]>=ACTING.AIM and not row[6] and is_instance_valid(seat.view):
			if not is_instance_valid(q.sight):q.sight=SPICY.make_sight(seat.view,net.main,seat)
			q.sight.left=clampf((row[3]-row[2])/(ACTING.FIRE-ACTING.AIM),0.,1.)
			q.sight.queue_redraw()
		elif is_instance_valid(q.sight):q.sight.hide();q.sight.queue_free();q.sight=null
		if row[6] and not q.fired:
			q.fired=true
			if row[2]-row[3]<.35 and heard_spit.get(row[0],0)!=row[1]:
				heard_spit[row[0]]=row[1]
				preload("res://scripts/jui_foley.gd").seed_spit(actor.global_position+Vector3.UP*actor.body_h*.7)
		if row[7]:
			if not is_instance_valid(q.seed):
				var art:=Node3D.new()
				art.name="RemoteSpicySeed"
				art.top_level=true
				actor.add_child(art,true)
				art.global_position=row[8]
				var core:=SPICY.make_seed_art(art,row[9])
				# Match the actor's native scope immediately; subsequent room
				# actor leases also traverse this visual-only child.
				if actor.has_meta("dungeon_visual_lease") and net.dungeon_wire.token>0:
					var msk:int=preload("res://scripts/dungeons/dungeon_surface_owner.gd").ROOM_MASKS.get(net.dungeon_wire.active_id,1)
					for geo:GeometryInstance3D in core.find_children("*","GeometryInstance3D",true,false):geo.layers=msk
				q.seed=art
			q.point=row[8]
		elif is_instance_valid(q.seed):q.seed.hide();q.seed.queue_free();q.seed=null
