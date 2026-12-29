extends SceneTree
const FIELD=preload("res://scripts/arcade/stiffles_pinball_field.gd")
var checks:=0
var failures:=0
func check(ok:bool,what:String)->void:
 checks+=1
 if not ok:failures+=1;push_error("FAIL "+what)
 else:print("PASS ",what)
func run_steps(f:Node,seconds:float)->void:
 for i in int(seconds*240.):f._step(1./240.)
func _initialize()->void:call_deferred("run")
func run()->void:
 var f:=FIELD.new()
 root.add_child(f);f.set_process(false)
 await process_frame
 check(f.art.size()==12,"all authentic puppet textures imported")
 for pair in [[FIELD.STIFFLES_CUTOUT,FIELD.GOAT],[FIELD.LARRY_CUTOUT,FIELD.LLAMA]]:
  var seen:Dictionary={}
  for row in pair[0]:
   var path:String=pair[1]+row[0]+".webp"
   if f.art.has(path) and row[1].is_finite():seen[row[0]]=true
  check(seen.size()==6,"all six original paper-doll pieces assembled: "+str(pair[1]))
 check(f.sounds.size()==7,"all authentic sound streams imported")
 check(f.ready_ball and f.balls_left==3 and f.score==0,"three-ball ready start")
 f.set_controls(Vector2.ZERO,{},{"interact":true},.016)
 check(not f.ready_ball and f.launch_count==1,"controller launch via actual controls")
 run_steps(f,.26)
 check(f.ball_pos.y<300. and f.ball_vel.y<0.,"physical plunger sends ball up lane")
 run_steps(f,.5)
 print("first launch pos ",f.ball_pos," vel ",f.ball_vel)
 check(f.ball_pos.x<628.,"launcher travels into main playfield")
 var was:=f.score
 f.ball_pos=Vector2(386,120);f.ball_vel=Vector2(0,400)
 run_steps(f,.08)
 check(f.score==was+250 and f.bumper_hits>0,"actual bell bumper scored and reflected")
 check(f.ball_vel.y<0.,"bumper impulse reverses incoming shot")
 run_steps(f,.12)
 check(f.score==was+250,"contact latch prevents frame-by-frame score")
 f.ball_pos=Vector2(536,120);f.ball_vel=Vector2(0,400)
 run_steps(f,.08)
 check(f.score>=was+500 and f.bumper_hits>=2,"actual Larry fart bumper scores")
 check(f.high_score==f.score,"local high score updates")
 f.pointer_down(2,Vector2(127,450))
 f.pointer_down(3,Vector2(810,450))
 run_steps(f,.1)
 check(f.flippers==[1.,1.],"independent simultaneous touch flippers")
 f.pointer_up(2,Vector2.ZERO);run_steps(f,.14)
 check(f.flippers[0]==0. and f.flippers[1]==1.,"touch release independent")
 f.pointer_up(3,Vector2.ZERO);run_steps(f,.14)
 check(f.flippers==[0.,0.],"touch release both")
 f.ball_pos=Vector2(438,450);f.ball_vel=Vector2(15,85)
 f.set_controls(Vector2.ZERO,{"jump":true},{},.016)
 run_steps(f,.08)
 check(f.flipper_hits>0 and f.ball_vel.y<0.,"left active flipper hits ball with real upward impulse")
 f.set_controls(Vector2.ZERO,{}, {},.016);run_steps(f,.16)
 f.ball_pos=Vector2(518,450);f.ball_vel=Vector2(-15,85)
 var count:=f.flipper_hits
 f.set_controls(Vector2.ZERO,{"action":true},{},.016)
 run_steps(f,.08)
 check(f.flipper_hits>count and f.ball_vel.y<0.,"right active flipper hits ball with real upward impulse")
 f.set_controls(Vector2.ZERO,{}, {},.016)
 f.ball_pos=Vector2(480,480);f.ball_vel=Vector2(0,270);run_steps(f,.2)
 check(f.ready_ball and f.balls_left==2 and f.drained_count==1,"actual drain parks next ball and consumes one")
 f.pointer_down(-1,Vector2(100,377));run_steps(f,.1)
 check(f.launch_count==2 and not f.ready_ball,"mouse launches second ball")
 var v:=f.ball_vel
 f.nudge(1.);var moved:=f.ball_vel;f.nudge(1.)
 check(moved!=v and f.ball_vel==moved and f.nudge_cd>0.,"bounded cooldown nudge")
 f.ball_pos=Vector2(480,497);f.ball_vel=Vector2(0,300);run_steps(f,.1)
 check(f.balls_left==1 and f.ready_ball,"second physical drain leaves one")
 f.launch();f.ball_pos=Vector2(480,497);f.ball_vel=Vector2(0,300);run_steps(f,.1)
 check(f.game_over and f.balls_left==0 and not f.ready_ball,"finite third drain game over")
 var best:=f.high_score
 f.set_controls(Vector2.ZERO,{},{"swap":true},.016)
 check(f.ready_ball and f.score==0 and f.balls_left==3 and f.high_score==best,"reset retains session high score only")
 f.active=false;var tick:=f.clock;f._process(.1)
 check(f.clock==tick,"inactive attract display no simulation")
 var bot:=FIELD.new();root.add_child(bot);bot.set_process(false)
 for t in 240*80:
  if bot.ready_ball:bot.launch()
  if bot.game_over:break
  # Use only normal controller input and physical launch, no ball injection.
  var timely:bool=bot.ball_pos.y>382. and bot.ball_vel.y>100.
  bot.set_controls(Vector2.ZERO,{"left":timely and bot.ball_pos.x<480.,"right":timely and bot.ball_pos.x>=480.},{},1./240.)
  bot._step(1./240.)
 print("Natural session: score=",bot.score," flips=",bot.flipper_hits," drains=",bot.drained_count," hits=",bot.bumper_hits)
 check(bot.score>1000 and bot.flipper_hits>1 and bot.bumper_hits>3,"natural whole-table play scores using only real launch/flipper inputs")
 check(bot.game_over and bot.drained_count==3,"natural full session reaches finite game over")
 check(f.score==0 and f.balls_left==3,"independent field sessions do not share score/balls")
 check(bot.sound_count>0,"gameplay dispatches original stream")
 var attract:=FIELD.new();attract.active=false;root.add_child(attract)
 await process_frame
 check(not attract.is_processing() and attract.sound_count==0 and attract.ready_ball,"attract starts silent and inactive")
 for field in [attract,bot,f]:
  field._voice.stop();field.queue_free()
 await process_frame
 await process_frame
 print("PINBALL QA ",checks-failures,"/",checks)
 quit(failures)
