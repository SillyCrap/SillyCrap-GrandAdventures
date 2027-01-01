extends RefCounted
## Independent logical schedule points acquire visuals only for real local
## rendered cameras. Bounds include wing spread and a small prefetch margin.
## No transport, interaction or simulation state is owned by this helper.

static func cameras(host:Node)->Array[Camera3D]:
 var out:Array[Camera3D]=[]
 if not is_instance_valid(host) or not host.is_inside_tree() or host.players.is_empty():return out
 for seat in host.players:
  if "vp" in seat and is_instance_valid(seat.vp):
   var cam=seat.vp.get_camera_3d()
   if _valid(cam,host) and not cam in out:out.append(cam)
 var root_cam=host.get_viewport().get_camera_3d()
 if _valid(root_cam,host) and not root_cam in out:out.append(root_cam)
 return out

static func _valid(cam:Camera3D,host:Node)->bool:
 return is_instance_valid(cam) and cam.is_inside_tree() and cam.is_current() and cam.get_world_3d()==host.get_world_3d()

static func sees(cam:Camera3D,point:Vector3,radius:float,reach:float,frusta:Variant=null)->bool:
 if not is_instance_valid(cam) or not cam.is_inside_tree() or not point.is_finite():return false
 var r:=maxf(0.,radius)
 if cam.global_position.distance_squared_to(point)>pow(reach+r,2.):return false
 # Godot's actual frustum is projection/aspect-aware. Determine its interior
 # side from a genuine point midway along the view, including lens offset.
 # Reuse projection data only inside a single read-only survey. Other
 # callers retain their direct path and never inherit a previous view.
 var inside:Vector3
 var planes:Array[Plane]
 if frusta!=null and frusta.has(cam):
  inside=frusta[cam][0]
  planes=frusta[cam][1]
 else:
  inside=cam.project_position(cam.get_viewport().get_visible_rect().size*.5,lerpf(cam.near,cam.far,.5))
  planes=cam.get_frustum()
  if frusta!=null:frusta[cam]=[inside,planes]
 for plane:Plane in planes:
  if plane.distance_to(point)*signf(plane.distance_to(inside)) < -r:return false
 return true

static func any_view(views:Array[Camera3D],point:Vector3,radius:float,reach:float,frusta:Variant=null)->bool:
 for cam in views:
  if sees(cam,point,radius,reach,frusta):return true
 return false

static func any_near(host:Node,at:Vector3,reach:float)->bool:
 if not is_instance_valid(host) or host.players.is_empty():return false
 for seat in host.players:
  if is_instance_valid(seat.pet) and seat.pet.global_position.distance_squared_to(at)<reach*reach:return true
 return false
