extends "res://tests/pip_rope_side_job_lan_qa.gd"
func local_run():
 var p=host.player(1).pet
 check(offer(),"seeded Pip")
 if not await prepare(p):quit(2);return
 check(await press(p,"start") and q.state[ID]=="on","actual local Pip acceptance")
 check(await wait_cue(p),"native rope cue")
 var left:float=q.schedule.remaining(ID)
 p.global_position=pip.global_position+Vector3.UP*100.
 for i in 60:q._process(.15)
 check(job()._cue_end<0. and not job()._jumping and job().phase()==0 and q.schedule.remaining(ID)<left,"vertical departure cancels cue, timer continues")
 p.global_position=Vector3(-24,159,-650)
 for i in 60:q._process(.15)
 check(job()._cue_end<0. and job().phase()==0 and q._job_pet(ID)==p,"far horizontal no skip scoring")
 print("PIP AWAY SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
