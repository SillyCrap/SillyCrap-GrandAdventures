extends "res://tests/townfolk_combat_qa.gd"
## The real Ja-Wu and honey-high native callback routes. An unaccepted
## contact may not silently become a fallback knockout/foley/whack.
class ContactHost extends Host:
 var narrator=null
 var reactions:=0
 func react(_who,_line,_color):reactions+=1
func clean(p,seat)->void:
 reset_hit(p,seat)
 p.squash=0.
func run()->void:
 host=ContactHost.new();host.name="Main";root.add_child(host);host.folk.main=host
 host.level=Node3D.new();host.add_child(host.level)
 var game=root.get_node("Game")
 game.set_checkpoint(Vector3(0,50.1,0),1);game.set_checkpoint(Vector3(4,50.1,0),2)
 slab(Vector3(0,49.5,0),Vector3(100,1,100))
 first=Seat.new();first.pet=new_pet(1,Vector3(0.,50.03,-21.1));host.players.append(first)
 second=Seat.new();second.slot=2;second.pet=new_pet(2,Vector3(4.,50.03,-21.1));host.players.append(second)
 var p=first.pet;var q=second.pet
 a=load("res://scripts/npc.gd").new().setup({"name":"Ja-Wu","role":"herder","model":"jui_herder","height":1.15,"at":Vector3(0.,50.03,-22.),"voice":"","roam":0.,"speed":0.},host.folk)
 host.add_child(a);a.global_position=Vector3(0.,50.03,-22.);a.set_physics_process(false);host.folk.all.append(a)
 b=new_npc("Honey-high villager",Vector3(8.,50.03,-22.))
 await ticks(4)
 a.extra["foe"]=p;a.state="idle"
 a._whack(p,Vector3.LEFT)
 check(health(p)==3 and not p.rig.ragdolling and host.reactions==0,"Ja-Wu committed swing misses sidestepped target: no HP, fallback ragdoll or reaction")
 clean(p,first)
 a.extra["foe"]=q
 a._whack(p,Vector3.BACK)
 check(health(p)==3 and not p.rig.ragdolling and host.reactions==0,"old Ja-Wu target receipt expired: no fallback hit")
 clean(p,first);a.extra["foe"]=p
 var wall:=slab(Vector3(0,50.45,-21.55),Vector3(.5,.7,.15))
 await ticks(4)
 a._whack(p,Vector3.BACK)
 check(health(p)==3 and not p.rig.ragdolling and host.reactions==0,"native intervening wall blocks every Ja-Wu contact effect")
 wall.queue_free();clean(p,first);await ticks(4)
 a._whack(p,Vector3.BACK)
 check(health(p)==2 and p.rig.ragdolling and host.reactions==1,"authentic valid Ja-Wu staff contact still debits one HP and ragdolls")
 check(health(q)==3 and not q.rig.ragdolling,"other seat untouched")
 clean(p,first);a.global_position=Vector3(10.,50.03,-22.)
 b.global_position=Vector3(0.,50.03,-22.);b.power="honey";b.power_t=0.;b.power_until=10.;b.clock=10.
 b.velocity=Vector3.ZERO;b.extra["bump"]=0.
 await ticks(3)
 b._powered(.1)
 check(health(p)==3 and p.velocity.length()<.01 and float(b.extra.get("bump",0.))==0.,"idle honey proximity cannot launch a Pet or consume moving contact cooldown")
 clean(p,first);b.extra["bump"]=0.;b.velocity=Vector3.FORWARD*3.
 b._powered(.1)
 check(health(p)==3 and p.velocity.length()<.01 and float(b.extra.get("bump",0.))==0.,"honey rush away from target cannot launch behind or consume contact")
 clean(p,first);b.extra["bump"]=0.;b.velocity=Vector3.BACK*3.
 wall=slab(Vector3(0,50.45,-21.55),Vector3(.5,.7,.15))
 await ticks(4)
 b._powered(.1)
 check(health(p)==3 and p.velocity.length()<.01 and float(b.extra.get("bump",0.))==0.,"native intervening wall prevents honey fallback launch and cooldown")
 wall.queue_free();clean(p,first);b.extra["bump"]=0.;b.velocity=Vector3.BACK*3.;await ticks(4)
 b._powered(.1)
 check(health(p)==2 and p.rig.ragdolling and float(b.extra.get("bump",0.))>b.clock,"real moving clear honey rush still inflicts one HP and native response")
 check(health(q)==3 and not q.rig.ragdolling,"valid honey rush affects exact struck seat only")
 host.free();print("TOWNFOLK CONTACT RESULT ",passed,"/",passed+failed);quit(1 if failed else 0)
