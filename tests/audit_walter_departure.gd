extends "res://tests/terrace_jobs_lan_qa.gd"
func local_run():
 var p=host.player(1).pet
 var id:="walter_ground_school"
 check(offer(id),"seeded Walter")
 await local_click(p,near(walter,Vector3(.8,0,.5)))
 check(q.state[id]=="on","actual local Walter acceptance")
 var phase:int=q.terrace_jobs.phase(id);var left:float=q.schedule.remaining(id)
 p.global_position=walter.global_position+Vector3.UP*100.
 for i in 120:await fly_step(p,false)
 check(q.terrace_jobs.phase(id)==phase and q.schedule.remaining(id)<left,"vertical distance prevents observing native flight while timer advances")
 p.global_position=Vector3(-24,159,-650)
 for i in 120:await fly_step(p,false)
 check(q.terrace_jobs.phase(id)==phase and q._job_pet(id)==p,"horizontal distance prevents observing native flight")
 print("WALTER AWAY SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
