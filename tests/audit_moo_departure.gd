extends "res://tests/patrol_side_job_lan_qa.gd"
func local_run():
 var p=host.player(1).pet
 check(offer(),"seeded Moo Shu")
 await prepare(p)
 check(await press(p,"start") and q.state[ID]=="on","actual local Moo Shu acceptance")
 for i in 30:await tick(p,true)
 var phase:int=job().phase();var left:float=q.schedule.remaining(ID)
 p.global_position=yak.global_position+Vector3.UP*100.
 for i in 60:q._process(.15)
 check(job()._pet==null and job()._metres==0. and job().phase()==phase and q.schedule.remaining(ID)<left,"vertical departure clears partial physical escort, timer continues")
 p.global_position=Vector3(-24,159,-650)
 for i in 60:q._process(.15)
 check(job()._pet==null and job()._metres==0. and job().phase()==phase and q._job_pet(ID)==p,"far horizontal no escort scoring")
 print("MOO AWAY SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
