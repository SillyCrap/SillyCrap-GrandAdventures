extends "res://tests/market_training_jobs_lan_qa.gd"
func local_run():
 var p=host.player(1).pet
 await prepare_belton()
 check(offer(BELTON),"seeded Belton")
 await settle(p,ground(-1.8,26.4))
 check(await press(p,"b_start") and q.state[BELTON]=="on","actual local Belton acceptance")
 check(await await_cue(p),"actual local native cue")
 var left:float=q.schedule.remaining(BELTON)
 p.global_position=belton.global_position+Vector3.UP*100.
 for i in 60:q._process(.15)
 check(market()._cue_left==0. and market().phase(BELTON)==0 and q.schedule.remaining(BELTON)<left,"vertical departure clears cue, preserves timer")
 p.global_position=Vector3(-24,159,-650)
 for i in 60:q._process(.15)
 check(market()._cue_left==0. and market().phase(BELTON)==0 and q._job_pet(BELTON)==p,"far horizontal departure no cue or scoring")
 print("BELTON AWAY SUMMARY ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
