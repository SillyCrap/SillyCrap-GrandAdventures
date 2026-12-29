extends Node2D
## Original Stiffles & Larry pinball cabinet. Local cabinet state only.
signal exit_requested
const SIZE:=Vector2(960,540)
const GOAT:="res://assets/ui/loading_stiffles/stiffles_"
const LLAMA:="res://assets/ui/title_larry/larry_"
# Authored SillyPad BuddyView paper-piece order and origins, from Pet World.
const STIFFLES_CUTOUT:=[
 ["legs_back",Vector2(-12,241)],["tail",Vector2(26,156)],
 ["body",Vector2(37,126)],["legs_front",Vector2(189,233)],
 ["head",Vector2(103,-12)],["bell",Vector2(119,61)]
]
const LARRY_CUTOUT:=[
 ["legs_back",Vector2(177,258)],["tail",Vector2(-6,280)],
 ["scarf",Vector2(-12,125)],["body",Vector2(-12,96)],
 ["legs_front",Vector2(208,89)],["head",Vector2(110,-12)]
]
const R:=8.
const PIVOTS:=[Vector2(397,449),Vector2(558,449)]
const BALLS:=3
const WALLS:=[
 [Vector2(290,117),Vector2(305,79)],[Vector2(305,79),Vector2(350,51)],
 [Vector2(350,51),Vector2(584,51)],[Vector2(584,51),Vector2(633,63)],
 [Vector2(633,63),Vector2(674,103)],[Vector2(674,103),Vector2(679,472)],
 [Vector2(290,117),Vector2(290,390)],[Vector2(290,390),Vector2(382,449)],
 [Vector2(628,128),Vector2(628,405)],[Vector2(628,405),Vector2(573,449)],
 [Vector2(628,470),Vector2(679,470)]
]
const BUTTONS:=[
 ["LEFT",Rect2(20,412,245,76)],["RIGHT",Rect2(695,412,245,76)],
 ["LAUNCH",Rect2(20,353,245,48)],["NUDGE",Rect2(695,353,245,48)],
 ["RESET",Rect2(20,497,118,34)],["EXIT",Rect2(822,497,118,34)]
]
const BUMPER_DATA:=[
 [Vector2(386,160),29.,250,"BELL","stiffles_happy"],
 [Vector2(536,160),29.,250,"PFFT!","fart"],
 [Vector2(461,246),23.,100,"HONK","larry_tap"],
 [Vector2(333,304),18.,75,"BONK","stiffles_tap"],
 [Vector2(583,306),18.,75,"SCOOT","larry_hey"]
]
const TARGETS:=[Vector2(363,91),Vector2(461,91),Vector2(559,91)]
const STEP:=1./240.
var active:=true
var seed_value:=716
var clock:=0.
var score:=0
var high_score:=0
var balls_left:=BALLS
var game_over:=false
var ready_ball:=true
var ball_pos:=Vector2(653,442)
var ball_vel:=Vector2.ZERO
var last_ball_pos:=Vector2.ZERO
var flippers:Array[float]=[0.,0.]
var flipper_speed:Array[float]=[0.,0.]
var holds:Array[bool]=[false,false]
var fingers:Dictionary={}
var target_hit:Array[bool]=[false,false,false]
var bumper_cool:Array[float]=[0.,0.,0.,0.,0.]
var nudge_cd:=0.
var tilt_neutral:=Vector2.ZERO
var tilt_calibrated:=false
var sensor_available:=false
var last_sensor:=Vector2.ZERO
var flashes:Array[Dictionary]=[]
var art:Dictionary={}
var sounds:Dictionary={}
var _voice:AudioStreamPlayer
var _last_sfx:=-10.
var _acc:=0.
var _rng:=RandomNumberGenerator.new()
var launch_count:=0
var flipper_hits:=0
var bumper_hits:=0
var drained_count:=0
var sound_count:=0

func _ready()->void:
 _rng.seed=seed_value
 for p in [GOAT,LLAMA]:
  for part in (["head","bell","body","tail","legs_front","legs_back"] if p==GOAT else ["head","scarf","body","tail","legs_front","legs_back"]):
   var path:String=p+part+".webp"
   var tex:=load(path) as Texture2D
   if tex:art[path]=tex
 for s in ["stiffles_happy","stiffles_tap","stiffles_hey","larry_tap","larry_hey","larry_happy","fart"]:
  var stream:=load("res://assets/sounds/"+s+".wav") as AudioStream
  if stream:sounds[s]=stream
 _voice=AudioStreamPlayer.new();_voice.volume_db=-20.;add_child(_voice)
 set_process(active)
 queue_redraw()

func _play(key:String)->void:
 # A single local voice, never stack long comedy clips during rapid collisions.
 if not is_instance_valid(_voice) or clock-_last_sfx<.21 or not sounds.has(key):return
 if _voice.playing:return
 _last_sfx=clock;sound_count+=1;_voice.stream=sounds[key];_voice.play()

func reset()->void:
 high_score=maxi(high_score,score);score=0;balls_left=BALLS;game_over=false
 target_hit=[false,false,false];flippers=[0.,0.];flipper_speed=[0.,0.]
 holds=[false,false];fingers.clear();flashes.clear();bumper_cool=[0.,0.,0.,0.,0.]
 launch_count=0;flipper_hits=0;bumper_hits=0;drained_count=0
 nudge_cd=0.;_acc=0.;_park()

func _park()->void:
 ready_ball=true;ball_pos=Vector2(653,442);last_ball_pos=ball_pos;ball_vel=Vector2.ZERO

func launch()->void:
 if game_over:reset();return
 if not ready_ball:return
 ready_ball=false;launch_count+=1;ball_vel=Vector2(_rng.randf_range(-9.,9.),-970.)
 _flash(ball_pos,"GO!",Color("#ffd277"));_play("larry_happy")

func _drain()->void:
 drained_count+=1;balls_left-=1
 _flash(Vector2(480,460),"WHOOPS!",Color("#fe91ac"));_play("stiffles_hey")
 if balls_left<=0:
  game_over=true;ready_ball=false;ball_vel=Vector2.ZERO
 else:_park()

func _flash(at:Vector2,label:String,c:Color)->void:
 flashes.append({"pos":at,"text":label,"color":c,"life":.78})

func _award(points:int)->void:
 score+=points;high_score=maxi(high_score,score)

func set_controls(_move:Vector2,held:Dictionary,fresh:Dictionary,_dt:float)->void:
 holds[0]=bool(held.get("left",false)) or bool(held.get("jump",false))
 holds[1]=bool(held.get("right",false)) or bool(held.get("action",false))
 if fresh.get("interact",false) or fresh.get("up",false):launch()
 if fresh.get("signature",false) or fresh.get("down",false):nudge(0.)
 if fresh.get("swap",false):
  if game_over:reset()
  else:recalibrate()
 if fresh.get("start",false) or fresh.get("leave",false):exit_requested.emit()

func pointer_down(id:int,at:Vector2)->void:
 for button:Array in BUTTONS:
  if (button[1] as Rect2).has_point(at):
   match button[0]:
    "LEFT":fingers[id]=0
    "RIGHT":fingers[id]=1
    "LAUNCH":launch()
    "NUDGE":nudge(0.)
    "RESET":reset()
    "EXIT":exit_requested.emit()
   return
 # Clicking the shooter directly launches too.
 if Rect2(630,410,47,63).has_point(at):launch()

func pointer_move(id:int,at:Vector2)->void:
 if fingers.has(id):
  if (BUTTONS[0][1] as Rect2).has_point(at):fingers[id]=0
  elif (BUTTONS[1][1] as Rect2).has_point(at):fingers[id]=1
  else:fingers[id]=-1

func pointer_up(id:int,_at:Vector2)->void:fingers.erase(id)

func recalibrate()->void:
 tilt_calibrated=false;last_sensor=Vector2.ZERO

func sensor(raw:Vector3,orientation:int,_dt:float)->void:
 sensor_available=raw.is_finite() and raw.length()>1.
 if not sensor_available:recalibrate();return
 var g:=Vector2(-raw.x,raw.y)
 match orientation:
  DisplayServer.SCREEN_LANDSCAPE:g=Vector2(raw.y,raw.x)
  DisplayServer.SCREEN_REVERSE_LANDSCAPE:g=Vector2(-raw.y,-raw.x)
  DisplayServer.SCREEN_REVERSE_PORTRAIT:g=Vector2(raw.x,-raw.y)
 if not tilt_calibrated:tilt_neutral=g;last_sensor=g;tilt_calibrated=true;return
 # Small physical tilt is harmless; only a deliberate change nudges.
 var delta:=g-last_sensor;last_sensor=g
 if absf(delta.x)>2.4 and absf(g.x-tilt_neutral.x)>2.:nudge(signf(delta.x))

func nudge(direction:float)->void:
 if ready_ball or game_over or nudge_cd>0.:return
 nudge_cd=1.8
 ball_vel+=Vector2(clampf(direction,-1.,1.)*95.,-115.)
 _flash(ball_pos,"NUDGE",Color("#82f4c4"))

func _process(dt:float)->void:
 if not active:return
 _acc+=minf(dt,.08)
 while _acc>=STEP:
  _step(STEP);_acc-=STEP
 queue_redraw()

func tip(i:int)->Vector2:
 var a:=lerpf(.34,-.48,flippers[i])
 if i==1:a=PI-a
 return PIVOTS[i]+Vector2(cos(a),sin(a))*73.

func _collide(a:Vector2,b:Vector2,radius:float,bounce:float,omega:=0.)->bool:
 var edge:=b-a
 var t:=clampf((ball_pos-a).dot(edge)/maxf(.01,edge.length_squared()),0.,1.)
 var p:=a+edge*t
 var d:=ball_pos-p
 var length:=d.length()
 if length>=radius:return false
 var normal:=d/length if length>.001 else Vector2(-edge.y,edge.x).normalized()
 ball_pos=p+normal*(radius+.02)
 var surface:=Vector2(-(p-a).y,(p-a).x)*omega
 var toward:=(ball_vel-surface).dot(normal)
 if toward<0.:ball_vel-=normal*toward*(1.+bounce);return true
 return false

func _step(dt:float)->void:
 clock+=dt;nudge_cd=maxf(0.,nudge_cd-dt)
 for i in range(flashes.size()-1,-1,-1):
  flashes[i].life-=dt
  if flashes[i].life<=0.:flashes.remove_at(i)
 for i in 2:
  var pressed:=holds[i] or fingers.values().has(i)
  var old:=flippers[i]
  flippers[i]=move_toward(old,1. if pressed else 0.,dt*(14. if pressed else 10.))
  flipper_speed[i]=(flippers[i]-old)/dt
 for i in bumper_cool.size():bumper_cool[i]=maxf(0.,bumper_cool[i]-dt)
 if ready_ball or game_over:return
 last_ball_pos=ball_pos
 ball_vel.y+=551.*dt;ball_vel*=exp(-.095*dt)
 ball_vel=ball_vel.limit_length(1230.);ball_pos+=ball_vel*dt
 # A sloped chute routes the launched ball toward the upper field, not
 # a hidden teleport. The curved roof and one-way guide are actual walls.
 if ball_pos.x>628. and ball_pos.y<111. and ball_vel.y<0.:ball_vel.x-=1300.*dt
 for _iter in 2:
  for w in WALLS:_collide(w[0],w[1],R+3.,.81)
  for i in 2:
   var struck:=_collide(PIVOTS[i],tip(i),R+7.,.78,flipper_speed[i]*(-.82 if i==0 else .82))
   if struck and flipper_speed[i]>0.:
    ball_vel.y=minf(ball_vel.y,-520.);ball_vel.x+=120. if i==0 else -120.
    flipper_hits+=1;_play("stiffles_tap")
  for i in BUMPER_DATA.size():
   var b:Array=BUMPER_DATA[i];var d:=ball_pos-(b[0] as Vector2)
   if d.length()>=R+float(b[1]):continue
   var n:=d.normalized() if d.length()>.01 else Vector2.UP
   ball_pos=b[0]+n*(R+float(b[1])+.04)
   if bumper_cool[i]<=0.:
    ball_vel=n*maxf(460.,ball_vel.length()*.98+120.);bumper_cool[i]=.23;bumper_hits+=1
    _award(b[2]);_flash(b[0],str(b[3])+" +"+str(b[2]),Color("#ffd578") if i!=1 else Color("#9bf4ae"));_play(b[4])
 for i in 3:
  if not target_hit[i] and ball_pos.distance_to(TARGETS[i])<18.:
   target_hit[i]=true;_award(150);_flash(TARGETS[i],"+150",Color("#f7b5ee"));_play("stiffles_tap")
 if target_hit==[true,true,true]:
  _award(600);target_hit=[false,false,false];_flash(Vector2(480,115),"TRIPLE BELL! +600",Color("#ffdb7d"));_play("stiffles_happy")
 if ball_pos.y>499. or ball_pos.x<270. or ball_pos.x>700.:_drain()

func _label(at:Vector2,s:String,sz:=20,c:=Color("#f9edc9"))->void:
 draw_string(ThemeDB.fallback_font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _picture(path:String,rect:Rect2)->void:
 if art.has(path):
  var tex:Texture2D=art[path];var draw_size:=tex.get_size()
  draw_size*=minf(rect.size.x/draw_size.x,rect.size.y/draw_size.y)
  draw_texture_rect(tex,Rect2(rect.position+(rect.size-draw_size)*.5,draw_size),false)

func _cutout(is_larry:bool,center:Vector2)->void:
 # The same independently authored pieces as Pet World, fully assembled.
 # Thick ink shadow and warm paper edge feel like vintage pinball decals.
 var prefix:=LLAMA if is_larry else GOAT
 var rows:=LARRY_CUTOUT if is_larry else STIFFLES_CUTOUT
 var scale_:=.40 if is_larry else .42
 draw_set_transform(center,0.,Vector2(scale_,scale_))
 draw_circle(Vector2(0,185),75.,Color(0.,0.,0.,.20))
 for row:Array in rows:
  var tex:Texture2D=art.get(prefix+row[0]+".webp")
  if tex==null:continue
  var pos:Vector2=row[1]-Vector2(190,184)
  draw_texture(tex,pos+Vector2(5,7),Color(.30,.23,.18,.8))
  draw_texture(tex,pos)
 draw_set_transform_matrix(Transform2D.IDENTITY)

func _pine(p:Vector2,h:float)->void:
 draw_line(p,p-Vector2(0,h),Color("#614d47"),3.,true)
 for i in 3:
  var y:=p.y-h*(.25+.26*float(i));var w:=h*(.27-.048*float(i))
  draw_colored_polygon(PackedVector2Array([Vector2(p.x-w,y+2),Vector2(p.x+w,y+2),Vector2(p.x,y-h*.44)]),Color("#245254"))
  draw_colored_polygon(PackedVector2Array([Vector2(p.x-w*.65,y-3),Vector2(p.x+w*.38,y-5),Vector2(p.x,y-h*.44)]),Color("#c6d4cf"))

func _roof(p:Vector2,w:float)->void:
 draw_rect(Rect2(p+Vector2(-w*.32,5),Vector2(w*.64,18)),Color("#9a694d"))
 draw_rect(Rect2(p+Vector2(-4,9),Vector2(8,12)),Color("#faac50"))
 draw_colored_polygon(PackedVector2Array([p+Vector2(-w*.60,0),p+Vector2(-w*.31,-7),p+Vector2(0,-17),p+Vector2(w*.31,-7),p+Vector2(w*.60,0),p+Vector2(w*.25,6),p+Vector2(-w*.25,6)]),Color("#253b40"))
 draw_polyline(PackedVector2Array([p+Vector2(-w*.60,0),p+Vector2(-w*.31,-7),p+Vector2(0,-17),p+Vector2(w*.31,-7),p+Vector2(w*.60,0)]),Color("#d8ddd1"),3.,true)

func _bear_summit(at:Vector2)->void:
 # Original miniature illustration of our boxing champion, not a licensed
 # arcade character. Bigger fists, gold title belt, corrupted eyes and paws.
 draw_set_transform(at,0.,Vector2(.72,.72))
 var pink:=Color("#fa73cb");var green:=Color("#6cf9ad");var ink:=Color("#201d31")
 draw_circle(Vector2(0,-3),48.,Color(.44,.23,.39,.55))
 draw_circle(Vector2(0,9),31.,ink);draw_circle(Vector2(0,8),27.,Color("#775344"))
 for side in [-1.,1.]:
  draw_circle(Vector2(side*24,-34),10.,ink);draw_circle(Vector2(side*24,-34),6.5,Color("#94705b"))
  draw_circle(Vector2(side*31,23),13.,ink);draw_circle(Vector2(side*31,23),10.,Color("#62493c"))
  draw_circle(Vector2(side*39,-4),19.,ink)
  draw_circle(Vector2(side*39,-4),15.,Color("#a94250"))
  draw_circle(Vector2(side*43,-8),9.,Color("#d56967"))
  draw_arc(Vector2(side*39,-4),15.,-1.8,.6,15,pink if side<0. else green,2.8,true)
 draw_circle(Vector2(0,-22),29.,ink);draw_circle(Vector2(0,-22),25.,Color("#94664f"))
 draw_circle(Vector2(0,-12),15.,Color("#bf9a71"));draw_circle(Vector2(0,-16),5.5,ink)
 for side in [-1.,1.]:
  var c:=pink if side<0. else green
  draw_line(Vector2(side*20,-30),Vector2(side*5,-25),ink,5.,true)
  draw_circle(Vector2(side*12,-25),4.,c)
  draw_circle(Vector2(side*12,-25),1.8,Color.WHITE)
  draw_polyline(PackedVector2Array([Vector2(side*57,-32),Vector2(side*42,-25),Vector2(side*51,-17),Vector2(side*62,-8),Vector2(side*48,0)]),c,2.2,true)
 draw_rect(Rect2(-20,18,40,9),ink);draw_rect(Rect2(-10,16,20,13),Color("#f4c563"));draw_circle(Vector2(0,22),4.,Color("#976333"))
 draw_set_transform_matrix(Transform2D.IDENTITY)

func _mountain_paint()->void:
 # Painted playfield art only, behind real rails/ball. No collision changes.
 draw_colored_polygon(PackedVector2Array([Vector2(294,179),Vector2(340,100),Vector2(384,123),Vector2(462,56),Vector2(506,117),Vector2(564,77),Vector2(625,145),Vector2(636,353),Vector2(294,353)]),Color("#46666b"))
 draw_colored_polygon(PackedVector2Array([Vector2(340,100),Vector2(365,114),Vector2(384,123),Vector2(462,56),Vector2(506,117),Vector2(564,77),Vector2(609,125),Vector2(561,110),Vector2(544,138),Vector2(506,132),Vector2(463,77),Vector2(421,119),Vector2(376,141)]),Color("#cad8d7"))
 draw_colored_polygon(PackedVector2Array([Vector2(293,255),Vector2(344,214),Vector2(395,230),Vector2(455,169),Vector2(514,218),Vector2(582,190),Vector2(636,229),Vector2(636,440),Vector2(576,440),Vector2(460,461),Vector2(397,449),Vector2(293,390)]),Color("#284f55"))
 draw_colored_polygon(PackedVector2Array([Vector2(294,291),Vector2(352,273),Vector2(416,289),Vector2(476,269),Vector2(539,284),Vector2(636,261),Vector2(636,431),Vector2(576,442),Vector2(462,476),Vector2(397,448),Vector2(294,389)]),Color("#87a8a7"))
 # Zigzagging gold path through the snow: Boots & Pants to Bear's Peak.
 var path:=PackedVector2Array([Vector2(478,457),Vector2(499,422),Vector2(457,401),Vector2(406,378),Vector2(429,353),Vector2(552,339),Vector2(554,312),Vector2(476,289),Vector2(440,262),Vector2(486,234),Vector2(467,210),Vector2(459,177),Vector2(472,135)])
 draw_polyline(path,Color("#54706c"),24.,true)
 draw_polyline(path,Color("#d3b075"),12.,true)
 draw_polyline(path,Color("#9c845d"),2.,true)
 for p:Vector2 in [Vector2(310,241),Vector2(349,252),Vector2(606,267),Vector2(605,214),Vector2(319,342),Vector2(617,384),Vector2(362,391)]:
  _pine(p,29.)
 # Rope bridge over the Painted Honey Chasm.
 draw_line(Vector2(382,371),Vector2(426,347),Color("#375259"),15.,true)
 draw_line(Vector2(384,367),Vector2(424,347),Color("#a77a51"),8.,true)
 for i in 7:
  var q:=Vector2(384,367).lerp(Vector2(424,347),float(i)/6.)
  draw_line(q+Vector2(-2,-6),q+Vector2(2,6),Color("#e3cb94"),2.,true)
 _roof(Vector2(590,352),45.)
 _roof(Vector2(345,414),42.)
 for at in [Vector2(567,342),Vector2(614,341),Vector2(321,405),Vector2(367,405)]:
  draw_line(at,at+Vector2(0,20),Color("#493e45"),2.)
  draw_circle(at+Vector2(0,4),4.,Color("#f6a355"))
 _bear_summit(Vector2(475,66))

func _draw()->void:
 var background:=Color("#1d1529");draw_rect(Rect2(Vector2.ZERO,SIZE),background)
 draw_rect(Rect2(8,8,944,524),Color("#d99249"),false,4.)
 draw_rect(Rect2(15,15,930,510),Color("#8c4f64"),false,1.)
 # Cabinet sides, lacquered neon playfield trim, independent character decals.
 for x in [22.,697.]:
  draw_rect(Rect2(x,23,241,321),Color("#33253d"))
  draw_rect(Rect2(x,23,241,321),Color("#865877"),false,2.)
 _cutout(false,Vector2(136,143))
 _cutout(true,Vector2(817,143))
 _label(Vector2(38,50),"STIFFLES",29,Color("#ffd373"))
 _label(Vector2(711,50),"LARRY",29,Color("#93efc4"))
 _label(Vector2(35,239),"SCORE",17,Color("#d7b695"));_label(Vector2(35,280),str(score)+" pts",33)
 _label(Vector2(710,239),"BEST",17,Color("#d7b695"));_label(Vector2(710,280),str(high_score)+" pts",33)
 _label(Vector2(35,316),"BALLS",18)
 for i in BALLS:draw_circle(Vector2(113+i*27,309),9.,Color("#ffe193") if i<balls_left else Color("#41334a"))
 _label(Vector2(710,313),"TILT ready" if nudge_cd<=0. else "TILT cooling",18,Color("#91caca"))
 draw_rect(Rect2(280,35,411,453),Color("#d4a65c"));draw_rect(Rect2(286,44,399,438),Color("#163535"))
 draw_rect(Rect2(293,52,383,426),Color("#103329"));draw_rect(Rect2(636,110,37,354),Color("#46615c"))
 _mountain_paint()
 _label(Vector2(395,35),"BEAR'S PEAK",22,Color("#ffe1a1"))
 for w in WALLS:
  draw_line(w[0],w[1],Color("#1d1922"),11.,true)
  draw_line(w[0],w[1],Color("#e5ad59"),5.,true)
 for i in 3:
  var c:=Color("#e6ae56") if target_hit[i] else Color("#7f638d")
  draw_rect(Rect2(TARGETS[i]-Vector2(13,7),Vector2(26,14)),c)
  draw_circle(TARGETS[i],5.,Color("#efe0b8") if target_hit[i] else Color("#483441"))
 for i in BUMPER_DATA.size():
  var b:Array=BUMPER_DATA[i];var p:Vector2=b[0];var radius:float=b[1]
  var color:=Color("#c87083") if i==0 else (Color("#75bd87") if i==1 else Color("#e4b56c"))
  if bumper_cool[i]>.07:color=color.lightened(.5)
  draw_circle(p,radius+5.,Color("#101b22"))
  draw_circle(p,radius,color)
  draw_arc(p,radius-4.,0.,TAU,32,Color("#ffdb89"),2.,true)
  if i==0:_picture(GOAT+"bell.webp",Rect2(p-Vector2(20,22),Vector2(40,44)))
  elif i==1:_picture(LLAMA+"head.webp",Rect2(p-Vector2(22,22),Vector2(44,44)))
  else:_label(p+Vector2(-11,6),str(b[2]),13)
 _label(Vector2(343,209),"RING!",13,Color("#f8cf9b"))
 _label(Vector2(514,209),"PFFT!",13,Color("#a6dcca"))
 _label(Vector2(430,365),"HONEY DASH",16,Color("#fff0bf"))
 for i in 2:
  var p:Vector2=PIVOTS[i];var end:=tip(i)
  draw_line(p,end,Color("#643f53"),18.,true)
  draw_line(p,end,Color("#ffd179") if i==0 else Color("#b0efbb"),12.,true)
  draw_circle(p,9.,Color("#ede2c0"));draw_circle(p,4.,Color("#715759"))
 if not game_over:
  draw_circle(ball_pos+Vector2(2,3),R,Color("#101717"))
  draw_circle(ball_pos,R,Color("#eddfc0"));draw_arc(ball_pos,R-1.,0.,TAU,24,Color("#946844"),1.5)
  draw_circle(ball_pos+Vector2(-2,-3),2.7,Color.WHITE)
 if ready_ball:draw_line(Vector2(653,455),Vector2(653,466),Color("#ffe193"),4.)
 # SillyPad fart/bonk reaction expands and dissipates around the hit bumper.
 if bumper_cool[1]>.02:
  var phase:=1.-bumper_cool[1]/.23
  for i in 4:
   var a:=float(i)*TAU/4.+phase*2.
   var p:Vector2=BUMPER_DATA[1][0]+Vector2.from_angle(a)*(34.+phase*17.)
   draw_circle(p,5.+phase*7.,Color(.58,.94,.53,(1.-phase)*.65))
 if bumper_cool[0]>.02:
  var phase:=1.-bumper_cool[0]/.23
  draw_arc(BUMPER_DATA[0][0],34.+phase*18.,0.,TAU,28,Color(1.,.85,.36,1.-phase),3.,true)
 for f in flashes:
  var at:Vector2=f.pos+Vector2(-32.,-.7*30.*(1.-float(f.life)/.78))
  var c:Color=f.color;c.a=minf(1.,float(f.life)*5.);_label(at,f.text,16,c)
 for button:Array in BUTTONS:
  var box:Rect2=button[1];var highlighted:=false
  if button[0]=="LEFT":highlighted=flippers[0]>.25
  elif button[0]=="RIGHT":highlighted=flippers[1]>.25
  elif button[0]=="LAUNCH":highlighted=ready_ball
  draw_rect(box,Color("#936148") if highlighted else Color("#533d59"))
  draw_rect(box,Color("#e5af70"),false,1.7)
  var width:=ThemeDB.fallback_font.get_string_size(button[0],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
  _label(box.get_center()+Vector2(-width*.5,7.),button[0],20)
 if game_over:
  draw_rect(Rect2(314,213,304,107),Color("#2e2037"))
  draw_rect(Rect2(314,213,304,107),Color("#ffd373"),false,3.)
  _label(Vector2(348,253),"GAME OVER!",30,Color("#ffd373"))
  _label(Vector2(330,292),"Launch or Reset for a rematch",16)
 _label(Vector2(284,514),"Left / Jump   |   Right / Action   |   Up / Interact: launch",13)
