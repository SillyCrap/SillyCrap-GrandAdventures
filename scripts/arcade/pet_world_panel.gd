extends Control
## Per-seat viewport within the existing split-screen view. No global pause,
## no focus steals from another seat, no campaign simulation/reward authority.
signal closed
const FIELD:=preload("res://scripts/arcade/pet_world_field.gd")
const ACTIONS:=["left","right","up","down","jump","action","interact","signature","start","leave","swap"]
var slot:=1
var mode:="pet_world"
var field_script:Script=FIELD
var field:Node2D
var viewport:SubViewport
var screen:TextureRect
var prior:Dictionary={}
var cursor:=Vector2(480,265)
var controller_hold:=false
var open_guard:=0.
var _closed:=false
var _screen_orientation:=-1
var _joy_device:=-1
var _enabled_joy:=false

func setup(seat:int,device:=-1,kind:="pet_world",script:Script=FIELD)->Control:
 slot=seat;_joy_device=device;mode=kind;field_script=script;name="%sArcade%d"%[kind,seat]
 return self
func _ready()->void:
 mouse_filter=MOUSE_FILTER_STOP
 clip_contents=true
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 z_index=45
 var backdrop:=ColorRect.new();backdrop.color=Color("#172c32");backdrop.mouse_filter=MOUSE_FILTER_IGNORE;add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 viewport=SubViewport.new();viewport.size=Vector2i(field_script.SIZE)
 viewport.disable_3d=true;viewport.transparent_bg=false
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(viewport)
 field=field_script.new();field.seed_value=716+slot*173;viewport.add_child(field)
 field.exit_requested.connect(close)
 screen=TextureRect.new();screen.texture=viewport.get_texture()
 screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 screen.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 screen.mouse_filter=MOUSE_FILTER_STOP;add_child(screen)
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 screen.gui_input.connect(_pointer)
 for a in ACTIONS:prior[a]=_pressed(a)
 open_guard=.16
 _enable_joy()
func game_texture()->Texture2D:
 return viewport.get_texture() if is_instance_valid(viewport) else null

func _enable_joy()->void:
 if _joy_device<0 or not Input.has_joy_motion_sensors(_joy_device):return
 _enabled_joy=not Input.is_joy_motion_sensors_enabled(_joy_device)
 if _enabled_joy:Input.set_joy_motion_sensors_enabled(_joy_device,true)
func _release_joy()->void:
 if _enabled_joy and _joy_device>=0 and Input.has_joy_motion_sensors(_joy_device):
  Input.set_joy_motion_sensors_enabled(_joy_device,false)
 _enabled_joy=false
func set_device(device:int)->void:
 if device==_joy_device:return
 _release_joy();_joy_device=device;_enable_joy()
 if is_instance_valid(field) and field.has_method("recalibrate"):field.recalibrate()
func _exit_tree()->void:_release_joy()
func _pressed(a:String)->bool:return Input.is_action_pressed("p%d_%s"%[slot,a])
func _fresh(a:String)->bool:return _pressed(a) and not prior.get(a,false)
func _process(dt:float)->void:
 if _closed or not is_instance_valid(field):return
 open_guard=maxf(0.,open_guard-dt)
 var gravity:=Input.get_gravity() if OS.has_feature("android") or OS.has_feature("ios") else Vector3.ZERO
 if gravity.length_squared()<1. and (OS.has_feature("android") or OS.has_feature("ios")):gravity=Input.get_accelerometer()
 if gravity.length_squared()<1. and _joy_device>=0 and Input.has_joy_motion_sensors(_joy_device):gravity=Input.get_joy_accelerometer(_joy_device)
 # Android Godot's sensor bridge already rotates the reported x/y into
 # its screen-oriented frame (unlike the raw SensorEvent in SillyPad).
 # Do not rotate twice; use the source portrait-axis conversion here,
 # and recalibrate if Godot reports a changed display orientation.
 var orientation:=DisplayServer.screen_get_orientation() if OS.has_feature("mobile") else DisplayServer.SCREEN_LANDSCAPE
 if orientation!=_screen_orientation:
  _screen_orientation=orientation
  if field.has_method("recalibrate"):field.recalibrate()
 if field.has_method("sensor"):field.sensor(gravity,DisplayServer.SCREEN_PORTRAIT,dt)
 var move:=Input.get_vector("p%d_left"%slot,"p%d_right"%slot,"p%d_up"%slot,"p%d_down"%slot,.20)
 if mode!="pet_world":
  var held:Dictionary={};var fresh:Dictionary={}
  for a in ACTIONS:
   held[a]=_pressed(a) and open_guard<=0.;fresh[a]=_fresh(a) and open_guard<=0.
  if open_guard<=0.:
   if fresh.start or fresh.leave:close()
   else:field.set_controls(move,held,fresh,dt)
  for a in ACTIONS:prior[a]=_pressed(a)
  return
 if move.length_squared()>.01:
  cursor=(cursor+move*dt*430.).clamp(Vector2(4,4),field_script.SIZE-Vector2(4,4))
  field.cursor=cursor;field.show_cursor=true
  if controller_hold:field.pointer_move(-100,cursor)
 if open_guard<=0.:
  if _fresh("jump"):
   controller_hold=true;field.show_cursor=true;field.pointer_down(-100,cursor)
  if controller_hold and not _pressed("jump"):
   controller_hold=false;field.pointer_up(-100,cursor)
  if _fresh("action"):field.throw_ball()
  if _fresh("interact"):field.drop_treat()
  if _fresh("signature"):field.command("Moon")
  if _fresh("swap"):field.command("Reset tilt")
  if _fresh("start") or _fresh("leave"):close()
 for a in ACTIONS:prior[a]=_pressed(a)

func logical_pos(at:Vector2)->Vector2:
 if not is_instance_valid(screen):return Vector2.INF
 var ratio:=minf(screen.size.x/field_script.SIZE.x,screen.size.y/field_script.SIZE.y)
 if ratio<=0.:return Vector2.INF
 var inset:Vector2=(screen.size-field_script.SIZE*ratio)*.5
 return (at-inset)/ratio
func _pointer(e:InputEvent)->void:
 if _closed or not is_instance_valid(field):return
 if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device==-1 and OS.has_feature("mobile"):return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
  var point:=logical_pos(e.position);
  if mode=="pet_world":field.show_cursor=false
  if e.pressed:
   if Rect2(Vector2.ZERO,field_script.SIZE).has_point(point):field.pointer_down(-1,point)
  else:field.pointer_up(-1,point)
  screen.accept_event()
 elif e is InputEventMouseMotion:
  if e.button_mask&MOUSE_BUTTON_MASK_LEFT:field.pointer_move(-1,logical_pos(e.position));screen.accept_event()
 elif e is InputEventScreenTouch:
  var point:=logical_pos(e.position);
  if mode=="pet_world":field.show_cursor=false
  if e.pressed:
   if Rect2(Vector2.ZERO,field_script.SIZE).has_point(point):field.pointer_down(e.index,point)
  else:field.pointer_up(e.index,point)
  screen.accept_event()
 elif e is InputEventScreenDrag:
  field.pointer_move(e.index,logical_pos(e.position));screen.accept_event()
func close()->void:
 if _closed:return
 _closed=true
 _release_joy()
 if is_instance_valid(field):field.active=false;field.set_process(false)
 if is_instance_valid(viewport):viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if is_instance_valid(screen):screen.texture=null
 hide();closed.emit();queue_free()
