extends Node2D
## Godot port of the user's SillyPad Pet World core: spring-hinged paper pets,
## independent needs/personality, toys, screen-axis gravity and touch play.
## This sandbox has no access to campaign inventory/progression or network state.
signal exit_requested
const SIZE:=Vector2(960,540)
const FLOOR:=478.
const TOP:=65.
const ART_CENTER:=Vector2(190,184)
const SCALE:=.39
const FLOATY:=.12 # actual SillyPad PetWorld.FLOATY
const GOAT:="res://assets/ui/loading_stiffles/stiffles_"
const LLAMA:="res://assets/ui/title_larry/larry_"
# Authored original BuddyView.kt x/y, pivots, order. The bell hangs on head.
const STIFFLES:=[
 ["legs_back",Vector2(-12,241),Vector2(92,276),55.,7.],
 ["tail",Vector2(26,156),Vector2(72,215),35.,2.5],
 ["body",Vector2(37,126),Vector2(149,218),40.,7.],
 ["legs_front",Vector2(189,233),Vector2(261,261),55.,7.],
 ["head",Vector2(103,-12),Vector2(244,189),90.,6.],
 ["bell",Vector2(119,61),Vector2(172,75),14.,1.2],
]
const LARRY:=[
 ["legs_back",Vector2(177,258),Vector2(200,312),55.,7.],
 ["tail",Vector2(-6,280),Vector2(55,318),35.,2.5],
 ["scarf",Vector2(-12,125),Vector2(159,160),18.,1.6],
 ["body",Vector2(-12,96),Vector2(154,239),40.,7.],
 ["legs_front",Vector2(208,89),Vector2(248,191),55.,7.],
 ["head",Vector2(110,-12),Vector2(222,130),80.,5.],
]
const BUTTONS:=[
 ["Treat",Rect2(14,491,136,38)],["Ball",Rect2(159,491,136,38)],
 ["Moon",Rect2(304,491,136,38)],["Tilt",Rect2(449,491,136,38)],
 ["Reset tilt",Rect2(594,491,170,38)],["Exit",Rect2(773,491,173,38)],
]
var pets:Array[Dictionary]=[]
var toys:Array[Dictionary]=[]
var art:Dictionary={}
var floaty:=false
var tilt_enabled:=false
var sensor_available:=false
var gravity:=Vector2(0,760)
var neutral:=Vector2.ZERO
var calibrated:=false
var clock:=0.
var active:=true
var touches:Dictionary={}
var farts:Array[Dictionary]=[]
var cursor:=Vector2(480,270)
var show_cursor:=false
var snack_count:=0
var bounce_count:=0
var head_pets:=0
var fling_count:=0
var play_count:=0
var seed_value:=716
var _rng:=RandomNumberGenerator.new()
var _voice:AudioStreamPlayer
var _last_sfx:=-100.
var _pair_cd:=0.
var _grass:PackedVector2Array=[]
var _flowers:PackedVector2Array=[]
var _sound_cache:Dictionary={}

func _ready()->void:
 _rng.seed=seed_value
 for i in 2:
  var is_larry:=i==1
  var joints:Dictionary={}
  for row:Array in (LARRY if is_larry else STIFFLES):
   var path:=(LLAMA if is_larry else GOAT)+str(row[0])+".webp"
   var texture:=load(path) as Texture2D
   if texture!=null:art[path]=texture
   joints[row[0]]={"a":0.,"v":0.,"stiff":float(row[3]),"damp":float(row[4])}
  pets.append({"larry":is_larry,"pos":Vector2(285. if i==0 else 675.,FLOOR-76.),"v":Vector2.ZERO,
   "roll":0.,"spin":0.,"flip":1. if i==0 else 1.,"yaw":0.,"target_flip":1.,
   "joints":joints,"energy":1.,"bored":.25,"affection":.3,"annoyance":0.,"excitement":.0,
   "act":"REST","timer":1.1+i*.9,"facing":1. if i==0 else -1.,"held":false,"reaction":"","react_t":0.})
 for i in 135:
  _grass.append(Vector2(_rng.randf_range(0.,SIZE.x),_rng.randf_range(8.,30.)))
 for i in 25:_flowers.append(Vector2(_rng.randf_range(12.,SIZE.x-12.),_rng.randf_range(3.,23.)))
 _voice=AudioStreamPlayer.new();_voice.volume_db=-18.
 add_child(_voice)
 set_process(active)
 queue_redraw()

static func screen_axes(raw:Vector3,orientation:int)->Vector2:
 # Original SillyPad PetWorld.screenGravity, Android reports acceleration
 # away from the ground. Godot's screen orientation supplies the rotation.
 match orientation:
  DisplayServer.SCREEN_LANDSCAPE:return Vector2(raw.y,raw.x)
  DisplayServer.SCREEN_REVERSE_LANDSCAPE:return Vector2(-raw.y,-raw.x)
  DisplayServer.SCREEN_REVERSE_PORTRAIT:return Vector2(raw.x,-raw.y)
  _:return Vector2(-raw.x,raw.y)

func sensor(raw:Vector3,orientation:int,dt:float)->void:
 sensor_available=raw.is_finite() and raw.length()>1.
 if not sensor_available:
  calibrated=false;gravity=gravity.lerp(Vector2(0,760),minf(1.,dt*8.));return
 var g:=screen_axes(raw,orientation)
 if not calibrated:neutral=g;calibrated=true
 # Comfortable neutral hold with deadzone; real change in phone tilt
 # controls both axes, with a stable floor fallback and bounded magnitude.
 var delta:=g-neutral
 if absf(delta.x)<.35:delta.x=0.
 if absf(delta.y)<.35:delta.y=0.
 var want:=Vector2(0,760)
 if tilt_enabled:want=(Vector2(0,760)+delta*124.).limit_length(1120.)
 gravity=gravity.lerp(want,minf(1.,dt*7.))

func recalibrate()->void:
 calibrated=false;gravity=Vector2(0,760)

func _process(dt:float)->void:
 if not active:return
 # Fixed bounded steps keep fast flings safe across handheld frame spikes.
 var left:=minf(dt,.095)
 while left>0.0001:
  var step:=minf(left,1./90.);_step(step);left-=step
 queue_redraw()

func _step(dt:float)->void:
 clock+=dt
 _pair_cd=maxf(0.,_pair_cd-dt)
 for i in farts.size()-1:
  farts[i].life-=dt
  if farts[i].life<=0.:farts.remove_at(i)
 for i in toys.size()-1:
  var t:Dictionary=toys[i]
  if not t.alive:toys.remove_at(i);continue
  if not t.held:
   t.v+=gravity*dt*(FLOATY if floaty else 1.)
   t.v*=exp((-0.15 if floaty else -.4)*dt)
   t.pos+=t.v*dt
   var r:float=t.r
   var bounce:=.7 if t.kind=="ball" else .25
   var old:Vector2=t.pos
   t.pos=Vector2(clampf(old.x,r,SIZE.x-r),clampf(old.y,TOP+r,FLOOR-r))
   if old.x!=t.pos.x:
    if absf(t.v.x)>85.:bounce_count+=1
    t.v.x*=-bounce
   if old.y!=t.pos.y:
    if absf(t.v.y)>85.:bounce_count+=1
    t.v.y*=-bounce;t.v.x*=exp(-2.*dt)
   t.spin+=t.v.x*dt/maxf(12.,r)*.16
 for i in pets.size():
  _buddy(pets[i],pets[1-i],dt)
 # Two playful pets can genuinely bump / head-butt the ball or each
 # other. No damage, gold, campaign inventory, or global actor calls.
 if pets.size()==2 and _pair_cd<=0.:
  var a:=pets[0];var b:=pets[1]
  var d:Vector2=b.pos-a.pos
  if d.length()<115. and not a.held and not b.held:
   var n:=d.normalized() if d.length()>.5 else Vector2.RIGHT
   a.v-=n*105.;b.v+=n*105.;a.v.y-=55.;b.v.y-=55.;a.excitement=.7;b.excitement=.7
   a.reaction="BONK!";b.reaction="HEY!";a.react_t=.75;b.react_t=.75
   _pair_cd=1.5;play_count+=1
   _sound(a,"hey")

func _choose(p:Dictionary,friend:Dictionary)->void:
 var larry:bool=p.larry
 var bored:float=p.bored
 var energy:float=p.energy
 var excitement:float=p.excitement
 var weights:Dictionary={"REST":.4+(1.-bored)*.3,"WANDER":bored*.9+energy*.2,"SCRATCH":.28,
  "NAP":maxf(0.,.55-energy)*2.,"SULK":p.annoyance*1.3 if p.annoyance>.5 else 0.,
  "ZOOMIES":energy*(excitement*1.4+bored*.4)* (1.9 if larry else .5),
  "ROLL":(.12+excitement*.4)*energy,"SCOOT":.15+bored*.25 if larry else 0.,
  "FROLIC":(.08+excitement*.9+bored*.25)*energy,"PLAY":.16+bored*.45}
 var total:=0.
 for a in weights:weights[a]=pow(float(weights[a]),2.);total+=weights[a]
 var pick:=_rng.randf()*total
 p.act="REST"
 for a in weights:
  pick-=weights[a]
  if pick<=0.:p.act=a;break
 p.timer=_rng.randf_range(1.3,3.6)
 if p.act in ["WANDER","ZOOMIES","FROLIC","SCOOT"]:p.facing=1. if _rng.randf()>.5 else -1.
 if p.act=="NAP":p.timer=3.9

func _buddy(p:Dictionary,friend:Dictionary,dt:float)->void:
 var larry:bool=p.larry
 p.timer-=dt;p.react_t=maxf(0.,p.react_t-dt)
 p.energy=clampf(p.energy+dt/45. if p.act=="NAP" else p.energy-dt/(450. if larry else 240.),0.,1.)
 p.bored=clampf(p.bored+dt/(50. if larry else 45.),0.,1.)
 p.annoyance=maxf(0.,p.annoyance-dt/(110. if larry else 40.))
 p.excitement*=exp(-dt/4.)
 var grounded:bool=p.pos.y>=FLOOR-76.5
 var nearest:Dictionary={}
 var best:=INF
 for toy in toys:
  if not toy.alive or toy.held:continue
  var dist:float=p.pos.distance_to(toy.pos)
  var cost:=dist*(.7 if toy.kind=="treat" else 1.)
  if cost<best:nearest=toy;best=cost
 if not p.held:
  if p.timer<=0.:_choose(p,friend)
  var dir:=0.
  var speed:=78. if larry else 46.
  if not nearest.is_empty() and p.energy>.12:
   var d:Vector2=nearest.pos-p.pos
   dir=signf(d.x)
   speed=185. if larry else 105.
   p.act="EAT" if nearest.kind=="treat" else "CHASE"
   if d.length()<82.:
    if nearest.kind=="treat":
     nearest.alive=false;snack_count+=1;p.energy=minf(1.,p.energy+.15);p.affection=minf(1.,p.affection+.06);p.annoyance=maxf(0.,p.annoyance-.25)
     p.bored=0.;p.react_t=1.;p.reaction="YUM!";_sound(p,"happy")
    elif _pair_cd<=0.:
     nearest.v+=Vector2(float(p.facing)*230.,-185.);p.v.y-=90.;p.excitement=.85;p.reaction="KICK!";p.react_t=.7;_pair_cd=.45;play_count+=1
  elif p.act in ["WANDER","ZOOMIES","FROLIC","SCOOT"]:
   dir=float(p.facing);speed*=2. if p.act in ["ZOOMIES","SCOOT"] else 1.
  elif p.act=="PLAY":dir=signf(friend.pos.x-p.pos.x)
  if grounded and absf(dir)>.1:
   p.v.x=move_toward(float(p.v.x),dir*speed,dt*370.)
   if not larry and _rng.randf()<dt*.8:p.v.y=-210.-p.excitement*100.
  p.v+=gravity*dt*(FLOATY if floaty else 1.)
  p.v*=exp((-0.15 if floaty else -.46)*dt)
  p.pos+=p.v*dt
  var old:Vector2=p.pos
  p.pos=Vector2(clampf(old.x,78.,SIZE.x-78.),clampf(old.y,TOP+75.,FLOOR-76.))
  if old.x!=p.pos.x:
   if absf(p.v.x)>100.:p.reaction="BONK!";p.react_t=.5;bounce_count+=1
   p.v.x*=-.48;p.facing=-float(p.facing)
  if old.y!=p.pos.y:
   if absf(p.v.y)>170.:bounce_count+=1;p.spin+=p.v.x*.005;p.reaction="BOING!";p.react_t=.5
   p.v.y*=-.34
   if absf(p.v.y)<40.:p.v.y=0.
   p.v.x*=exp(-1.25*dt)
  if absf(p.v.x)>20.:p.facing=signf(p.v.x)
  p.roll+=p.spin*dt
  p.spin*=exp(-2.0*dt)
  if grounded and absf(p.spin)<.4:p.roll=lerp_angle(float(p.roll),.12*sin(clock*5.) if p.act=="ROLL" else 0.,minf(1.,dt*5.))
 p.flip=move_toward(float(p.flip),float(p.facing),dt*3.5)
 var sway:=clampf(float(p.v.x)*.002,-.42,.42)
 var flop:=clampf(float(p.spin)*.18,-.5,.5)
 var phase:=clock*(8. if larry else 5.)+(.7 if larry else 0.)
 for key in p.joints:
  var j:Dictionary=p.joints[key]
  var target:=0.
  match key:
   "head":target=-sway*.35+sin(phase*.65)*.10+flop*.4
   "legs_front":target=sin(phase)*clampf(absf(p.v.x)/200.,.08,.48)+flop
   "legs_back":target=-sin(phase)*clampf(absf(p.v.x)/200.,.08,.48)-flop*.8
   "tail":target=-sway*.5+sin(phase*.64)*.23-flop
   "scarf":target=-sway*.8+sin(phase*.8)*.24-flop*.9
   "bell":target=-sway*.55+sin(phase*1.4)*.18-flop*.6
   "body":target=sin(phase*.7)*.035
  if p.held:target+=sin(phase+float(str(key).length()))*.24
  if p.act=="NAP":target*=.16
  if p.act=="SCRATCH" and key=="legs_back":target+=sin(clock*18.)*.40
  if p.act=="SCOOT" and key=="legs_front":target-=.25
  j.v=clampf(float(j.v)+((target-float(j.a))*float(j.stiff)-float(j.v)*float(j.damp))*dt,-10.,10.)
  j.a=clampf(float(j.a)+float(j.v)*dt,-.95,.95)

func drop_treat(at:=Vector2.INF)->void:
 while toys.filter(func(t):return t.kind=="treat" and t.alive).size()>=6:
  for t in toys:
   if t.kind=="treat" and t.alive:t.alive=false;break
 var pos:=at if at.is_finite() else Vector2(_rng.randf_range(65.,895.),TOP+20.)
 toys.append({"kind":"treat","pos":pos.clamp(Vector2(18,TOP+18),Vector2(942,FLOOR-18)),"v":Vector2(_rng.randf_range(-55.,55.),12.),"r":16.,"spin":0.,"held":false,"alive":true,"look":_rng.randi_range(0,2)})
func throw_ball(at:=Vector2.INF)->void:
 var ball:Dictionary={}
 for t in toys:
  if t.kind=="ball" and t.alive:ball=t;break
 if ball.is_empty():
  ball={"kind":"ball","pos":at if at.is_finite() else Vector2(480,TOP+70),"v":Vector2.ZERO,"r":23.,"spin":0.,"held":false,"alive":true,"look":0}
  toys.append(ball)
 ball.held=false
 ball.v=Vector2(440. if _rng.randf()>.5 else -440.,-360.)

func command(which:String)->void:
 match which:
  "Treat":drop_treat()
  "Ball":throw_ball()
  "Moon":floaty=not floaty
  "Tilt":tilt_enabled=not tilt_enabled if sensor_available else false
  "Reset tilt":recalibrate()
  "Exit":exit_requested.emit()
 queue_redraw()

func pointer_down(id:int,pos:Vector2)->void:
 if touches.has(id):return
 for row:Array in BUTTONS:
  if row[1].has_point(pos):command(row[0]);return
 for t in toys:
  if t.alive and not t.held and pos.distance_to(t.pos)<float(t.r)+12.:
   t.held=true;t.v=Vector2.ZERO;touches[id]={"kind":"toy","obj":t,"start":pos,"last":pos,"v":Vector2.ZERO,"clock":clock,"drag":true};return
 for p in pets:
  if not p.held and pos.distance_to(p.pos)<94.:
   touches[id]={"kind":"pet","obj":p,"start":pos,"last":pos,"v":Vector2.ZERO,"clock":clock,"drag":false};return
 # A plain meadow tap is a small playground curiosity, not an in-game attack.
 for p in pets:
  p.facing=signf(pos.x-float(p.pos.x));p.act="WANDER";p.timer=.9

func pointer_move(id:int,pos:Vector2)->void:
 if not touches.has(id):return
 var t:Dictionary=touches[id]
 var delta:Vector2=pos-t.last
 t.v=(delta/maxf(1./60.,clock-float(t.clock))).limit_length(1050.)
 t.last=pos;t.clock=clock
 var obj:Dictionary=t.obj
 if t.kind=="pet" and not t.drag:
  var delta_origin:=pos-Vector2(t.start)
  # Gentle strokes across the head increase affection. Sustained movement
  # greater than a paw-width instead lifts the whole paper puppet.
  if pos.y<obj.pos.y-10. and delta_origin.length()<40. and delta.length()>1.:
   obj.affection=minf(1.,obj.affection+.012);obj.annoyance=maxf(0.,obj.annoyance-.02);obj.reaction="♡";obj.react_t=.45;head_pets+=1
  if delta_origin.length()>40.:
   t.drag=true;obj.held=true;obj.v=Vector2.ZERO
 if t.drag:
  obj.pos=pos.clamp(Vector2(25,TOP+20),Vector2(935,FLOOR-20))
  if t.kind=="pet":obj.spin=float(t.v.x)*.004

func pointer_up(id:int,pos:Vector2)->void:
 if not touches.has(id):return
 var t:Dictionary=touches[id];touches.erase(id)
 var obj:Dictionary=t.obj;obj.held=false
 if t.drag:
  obj.v=Vector2(t.v).limit_length(900.)
  if t.kind=="pet":obj.spin=clampf(float(t.v.x)*.013,-11.,11.);obj.excitement=1.;obj.bored=0.;fling_count+=1;_sound(obj,"hey")
  return
 if t.kind=="pet":
  if pos.y<obj.pos.y-8.:
   obj.affection=minf(1.,obj.affection+.04);obj.annoyance=maxf(0.,obj.annoyance-.12);obj.reaction="♡";head_pets+=1;_sound(obj,"happy")
  elif absf(pos.x-obj.pos.x)>34.:
   obj.annoyance=minf(1.,obj.annoyance+.12);obj.reaction="PFFT!";farts.append({"pos":obj.pos+Vector2(-float(obj.facing)*57.,24.),"life":1.1});_sound(obj,"fart")
  else:obj.v.y=-185.;obj.reaction="HEY!";_sound(obj,"tap")
  obj.react_t=.8;obj.bored=0.

func _sound(p:Dictionary,kind:String)->void:
 if clock-_last_sfx<.19 or not is_instance_valid(_voice):return
 _last_sfx=clock
 var name_:String="larry" if p.larry else "stiffles"
 var path:="res://assets/sounds/"+name_+"_"+kind+".wav"
 if kind=="fart" and not ResourceLoader.exists(path):path="res://assets/sounds/fart.wav"
 if not ResourceLoader.exists(path):return
 if not _sound_cache.has(path):_sound_cache[path]=load(path)
 _voice.stream=_sound_cache[path];_voice.play()

func _draw()->void:
 # Authentic PetMeadow design: blue gradient, paper clouds, grass and tiny
 # flowers. No borrowed recordings or music; original puppet pieces below.
 for i in 20:
  var t:=float(i)/19.
  draw_rect(Rect2(0,i*24.,960,25.),Color("#61a9d3").lerp(Color("#e3f4d1"),t))
 for cloud in [Vector2(125,122),Vector2(430,101),Vector2(755,137)]:
  var q:Vector2=cloud+Vector2(sin(clock*.1+cloud.x)*11.,0)
  draw_circle(q,27.,Color(1,1,1,.55));draw_circle(q+Vector2(30,5),22.,Color(1,1,1,.5));draw_circle(q-Vector2(27,0),19.,Color(1,1,1,.5))
 draw_colored_polygon(PackedVector2Array([Vector2(0,350),Vector2(130,245),Vector2(275,330),Vector2(455,242),Vector2(622,315),Vector2(815,253),Vector2(960,337),Vector2(960,480),Vector2(0,480)]),Color("#a4c9a0"))
 draw_rect(Rect2(0,425,960,55),Color("#7fa84e"))
 draw_rect(Rect2(0,456,960,25),Color("#668b3c"))
 for q in _grass:
  var base:=Vector2(q.x,468.);var bend:=sin(clock*2.+q.x*.035)*5.
  draw_line(base,base+Vector2(bend,-q.y),Color("#629441") if int(q.x)%2==0 else Color("#a1c666"),2.,true)
 for q in _flowers:
  var c:=Vector2(q.x,453.-q.y)
  draw_line(c,Vector2(q.x,468),Color("#618a42"),2.)
  for side in 5:draw_circle(c+Vector2.from_angle(side*TAU/5.)*4.,3.5,Color("#ffe083") if int(q.x)%2==0 else Color("#f5b0cf"))
  draw_circle(c,3.2,Color("#e8b24e"))
 for f in farts:
  var age:=1.1-float(f.life)
  for i in 4:draw_circle(f.pos+Vector2(-age*34.+i*8.,-age*20.-i*6.),10.+age*7.,Color(.56,.8,.27,float(f.life)*.33))
 for t in toys:
  if not t.alive:continue
  _draw_toy(t)
 for p in pets:
  _draw_pet(p)
 draw_set_transform_matrix(Transform2D.IDENTITY)
 var font:=ThemeDB.fallback_font
 draw_rect(Rect2(0,0,960,65),Color("#253b43"))
 draw_line(Vector2(0,64),Vector2(960,64),Color("#e3b768"),3.)
 draw_string(font,Vector2(17,29),"SILLYPAD  /  PET WORLD",HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("#ffe6a5"))
 draw_string(font,Vector2(19,52),"Drag / stroke • Stick + A grab • B treat • X ball • RB moon • Start exit",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#e6f4ed"))
 draw_string(font,Vector2(748,29),"Snacks: %d"%snack_count,HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("#ffe6a5"))
 draw_string(font,Vector2(748,51),"Moon on" if floaty else ("Tilt on" if sensor_available and tilt_enabled else "Stick / touch"),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#b5e4cb"))
 draw_rect(Rect2(0,480,960,60),Color("#253b43"))
 for row:Array in BUTTONS:
  var r:Rect2=row[1];var label:String=row[0];var current:=label=="Moon" and floaty or label=="Tilt" and tilt_enabled
  draw_rect(r,Color("#d69b4d") if current else Color("#3b6265") if label!="Exit" else Color("#914859"))
  draw_rect(r,Color("#ede2b8"),false,1.5)
  var display:=label if label!="Tilt" or sensor_available else "No tilt sensor"
  draw_string(font,r.position+Vector2(0,25),display,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,18,Color.WHITE)
 if show_cursor:
  draw_arc(cursor,15.,0.,TAU,20,Color("#ffdf65"),3.,true);draw_circle(cursor,3.,Color.WHITE)

func _draw_toy(t:Dictionary)->void:
 draw_set_transform(t.pos,float(t.spin))
 var r:float=t.r
 if t.kind=="ball":
  draw_circle(Vector2(1,3),r,Color(0,0,0,.15));draw_circle(Vector2.ZERO,r,Color("#f7f1d8"))
  for i in 5:
   var c:=Vector2.from_angle(i*TAU/5.)*r*.62
   draw_circle(c,r*.23,Color("#36494b"))
  draw_circle(Vector2.ZERO,r*.25,Color("#36494b"))
 else:
  match int(t.look):
   0:
    draw_circle(Vector2.ZERO,r*.85,Color("#e45647"));draw_circle(Vector2(-5,-4),r*.47,Color("#f78461"));draw_line(Vector2(0,-11),Vector2(2,-20),Color("#65441e"),3.);draw_ellipse_compat(Vector2(8,-14),Color("#387744"))
   1:
    draw_colored_polygon(PackedVector2Array([Vector2(-12,-13),Vector2(12,-11),Vector2(0,17)]),Color("#ee952e"));draw_line(Vector2(0,-11),Vector2(-9,-19),Color("#397f37"),4.);draw_line(Vector2(0,-11),Vector2(8,-20),Color("#397f37"),4.)
   _:
    draw_circle(Vector2.ZERO,r,Color("#bc8950"));for_i_cookie()
 draw_set_transform_matrix(Transform2D.IDENTITY)
func for_i_cookie()->void:
 for c in [Vector2(-6,4),Vector2(2,-7),Vector2(7,7)]:draw_circle(c,3.,Color("#70452e"))
func draw_ellipse_compat(c:Vector2,col:Color)->void:
 draw_colored_polygon(PackedVector2Array([c+Vector2(-7,2),c+Vector2(0,-5),c+Vector2(9,-1),c+Vector2(1,5)]),col)

func _draw_pet(p:Dictionary)->void:
 var larry:bool=p.larry
 var prefix:String=LLAMA if larry else GOAT
 var rows:Array=LARRY if larry else STIFFLES
 var squash:=.9 if p.act=="NAP" else 1.
 var fx:float=p.flip
 if absf(fx)<.12:fx=.12 if fx>=0. else -.12
 var world:=Transform2D(float(p.roll),Vector2(SCALE*fx,SCALE*squash),0.,p.pos)
 # Ground shadow stays on the meadow; artwork remains 2.5D paper pieces,
 # independently hinged and visibly layered even while flinging/turning.
 draw_set_transform(Vector2(p.pos.x,FLOOR-5.),0.,Vector2(1.,.18))
 draw_circle(Vector2.ZERO,62.,Color(0,0,0,.16))
 for row:Array in rows:
  var tex:Texture2D=art.get(prefix+str(row[0])+".webp")
  if tex==null:continue
  var angle:float=p.joints[row[0]].a
  var pivot:Vector2=row[2];var origin:Vector2=row[1]
  var xf:Transform2D
  if row[0]=="bell":
   var head:Vector2=STIFFLES[4][2]
   xf=Transform2D(float(p.joints.head.a),head-ART_CENTER)*Transform2D(angle,pivot-head)*Transform2D(0.,origin-pivot)
  else:xf=Transform2D(angle,pivot-ART_CENTER)*Transform2D(0.,origin-pivot)
  # Two dark offset layers imitate the source papercraft edge without
  # altering the original textures or their authored pivot transforms.
  var thickness:=absf(fx)*2.2+1.
  draw_set_transform_matrix(world*xf*Transform2D(0.,Vector2(-thickness,thickness)))
  draw_texture(tex,Vector2.ZERO,Color(.28,.26,.20,.7))
  draw_set_transform_matrix(world*xf)
  draw_texture(tex,Vector2.ZERO)
 draw_set_transform_matrix(Transform2D.IDENTITY)
 var font:=ThemeDB.fallback_font
 draw_string(font,p.pos+Vector2(-70.,-81.),"Larry" if larry else "Stiffles",HORIZONTAL_ALIGNMENT_CENTER,140,18,Color("#284746"))
 if p.react_t>0.:
  var at:Vector2=p.pos+Vector2(-44.,-118.)
  draw_rect(Rect2(at,Vector2(88,28)),Color("#fcf9df"))
  draw_string(font,at+Vector2(0,20),p.reaction,HORIZONTAL_ALIGNMENT_CENTER,88.,18,Color("#69522d"))
