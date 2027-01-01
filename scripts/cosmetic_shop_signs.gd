extends Node3D
## Fixed porch/market sign assets at existing cosmetic retailers. Only
## actual local viewers lease the meshes; stock remains host logic.
const WARDROBE:=preload("res://scripts/cosmetic_wardrobe.gd")
const STOCK:=preload("res://scripts/shop_stock.gd")
const PLAN:=preload("res://scripts/high_lake_market_plan.gd")
const YARD:=preload("res://scripts/world/lantern_yard.gd")
const LAND:=preload("res://scripts/world/lantern_land.gd")
const RETAIL:=preload("res://scripts/shop_site_registry.gd")
const BOG:=preload("res://scripts/bog_retail_sites.gd")
const ART:=preload("res://scripts/thief_cat_wanted_notice.gd")
const SIGN:="res://assets/models/cosmetics/garage_sale_sign.glb"
const MERCHANT_BADGE:="res://assets/ui/merchant_star_badge.webp"
const MERCHANT_BADGE_SOLD_OUT:="res://assets/ui/merchant_star_badge_sold_out.webp"
# Fixed projected angular size: about 45–50 pixels at 720p and 22–25
# pixels in a 360p view, independent of the source artwork's dimensions.
const BADGE_SPAN:=.078
# The physical boards remain visible farther along the street; the
# animated overhead shop badge is only leased in this nearer interest zone.
const BADGE_ENTER:=18.
const BADGE_LEAVE:=22.
const BADGE_POP_UP_SECONDS:=.18
const BADGE_POP_SETTLE_SECONDS:=.15
static var _badge_texture:Texture2D
static var _sold_out_texture:Texture2D
# Stable surveyed sites, one per seller even when more catalogue items share it.
const REGION_VENDORS:={"high_lake_shop":"Wrong-Way Ren","three_lantern_city_shop":RETAIL.CITY_ACTIVE,"lantern_pass_shop":"Auntie Ginger","spires_shop":"Juniper","boot_camp_shop":"Cheeks","terrace_shop":"Granny Ram","wind_bell_shop":"Copper Nose"}
const SITE_IDS:=["lantern_party_balloon","walter_cloud_helmet","ralph_squeak_boots","bog_honey_exchange","high_lake_shop","three_lantern_city_shop","lantern_pass_shop","spires_shop","boot_camp_shop","terrace_shop","wind_bell_shop"]
# Boards are authored small props. Lease them early enough to be present
# before a player reaches the counter; only nearby local viewers incur cost.
const ENTER:=35.
const LEAVE:=40.
const CHART_REGIONS:={"lantern_party_balloon":["lantern_town"],"walter_cloud_helmet":["cloud_dock"],"ralph_squeak_boots":["jade_valley"],"bog_honey_exchange":["honey_bog"],"high_lake_shop":["high_lake_bridge","great_wall_lakeshore","great_wall_play_shore"],"three_lantern_city_shop":["three_lantern_city"],"lantern_pass_shop":["lantern_pass"],"spires_shop":["frost_spires"],"boot_camp_shop":["chick_camp"],"terrace_shop":["granny_ram","ice_canyon"],"wind_bell_shop":["wind_bell"]}
const POLL:=.20
const POSTER_WIDTH:=.335
const ARRIVE:=.88
const BLOW_AWAY:=1.02
const MASK:=1|8
var main
var folk
const SHOP_GAGS:=["res://assets/sfx/voices/shop_oh_not_again.wav","res://assets/sfx/voices/shop_who_took_honey.wav","res://assets/sfx/voices/shop_catch_that_cat.wav"]
var _passage:Dictionary={}
var _gag_next:Dictionary={}
var live:Dictionary={}
var merchant_markers:Dictionary={}
var _charted:Dictionary={}
var elapsed:=POLL
var _guest_mode:=false

func setup(owner,retailers)->Node3D:
 main=owner;folk=retailers;name="CosmeticShopSigns"
 return self

## One compact public fact per catalog item: the existing real stock ledger
## was emptied by Thief Cat. Ordinary sellout and a full/restocked counter
## both yield false. No ownership, positions, rewards or other player info.
static func stolen_state(ledger)->Dictionary:
 var state:Dictionary={}
 for site in SITE_IDS:
  state[site]=RETAIL.closed_seconds(ledger,site_vendor(site))>0
 return state

static func valid_stolen_state(state:Variant)->bool:
 if not state is Dictionary or state.size()!=SITE_IDS.size():return false
 for id in SITE_IDS:
  if not state.get(id) is bool:return false
 return true

static func site_vendor(id:String)->String:
 if BOG.SIGN_IDS.has(id):return BOG.SIGN_IDS[id]
 if REGION_VENDORS.has(id):return REGION_VENDORS[id]
 return str(WARDROBE.CATALOG[id].vendor)

static func location(id:String,vendor=null)->Transform3D:
 if REGION_VENDORS.has(id):
  match id:
   "high_lake_shop":
    var site:=PLAN.vendor_site(10);var basis:=Basis(Vector3.UP,float(site.face))
    return Transform3D(basis,Vector3(site.seller)+basis*Vector3(1.40,0.,1.60))
   "spires_shop","lantern_pass_shop":
    var site:Dictionary=PLAN.RELOCATED["Juniper" if id=="spires_shop" else "Auntie Ginger"];var basis:=Basis(Vector3.UP,float(site.face))
    return Transform3D(basis,Vector3(site.seller)+basis*Vector3(1.25,0.,1.25))
   "boot_camp_shop":
    var basis:=Basis(Vector3.UP,-PI*.5)
    var seller:Vector3=load("res://scripts/chick_camp_landform.gd").SELL
    return Transform3D(basis,seller+basis*Vector3(1.25,0.,1.4))
   "terrace_shop":
    return Transform3D(Basis.IDENTITY,Vector3(1.1,2.44,-36.7))      # (beside her, at the end of her own lane: past that it goes up into the canyon)
   "three_lantern_city_shop","wind_bell_shop":
    if not is_instance_valid(vendor):return Transform3D.IDENTITY
    var yaw:float=vendor.routine[0][3] if not vendor.routine.is_empty() else 0.
    var basis:=Basis(Vector3.UP,yaw)
    return Transform3D(basis,vendor.home+basis*(Vector3(-2.5,0.,1.4) if id=="wind_bell_shop" else Vector3(1.30,0.,1.25)))      # (Copper Nose's stall has the gatehouse on its other side)
 if BOG.SIGN_IDS.has(id):
  var row:Dictionary=BOG.SITES[BOG.SIGN_IDS[id]]
  return Transform3D(Basis(Vector3.UP,float(row.yaw)),row.sign)
 if id=="lantern_party_balloon":
  var row:Array=YARD.STALLS["noodles"]
  var yaw:=deg_to_rad(float(row[2]))
  var basis:=Basis(Vector3.UP,yaw)
  # Beside the right-hand basket, ahead of the counter but well outside
  # its centre buyer approach. Original lowland grade supplies the y.
  var xz:Vector2=row[1]
  var at:=Vector3(xz.x,0.,xz.y)+basis*Vector3(2.03,0.,1.28)
  at.y=LAND.ground_y(at.x,at.z)
  return Transform3D(basis,at)
 # Relocated sellers retain catalogue IDs and public state; the sign
 # travels with their new fixed surveyed counter, not the walking NPC.
 var name_:String=WARDROBE.CATALOG[id].vendor
 var site:Dictionary=PLAN.RELOCATED[name_]
 return Transform3D(Basis(Vector3.UP,float(site.face)),site.sign)

## Check three actual post/floor samples and the complete sign envelope
## against existing native world collision before mounting. When the
## streamed region is not ready, wait rather than build a floating sign.
static func supported(space:PhysicsDirectSpaceState3D,site:Transform3D,bog:=false)->Dictionary:
 if space==null:return {}
 var ys:Array[float]=[]
 for x in ([-.28,0.,.28] if bog else [-.35,0.,.35]):
  var p:=site*Vector3(x,0.,0.)
  var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.28,p-Vector3.UP*.42,MASK)
  var h:=space.intersect_ray(q)
  if h.is_empty() or h.normal.y<.78:return {}
  ys.append(float(h.position.y))
 var low:float=minf(ys[0],minf(ys[1],ys[2]))
 var high:float=maxf(ys[0],maxf(ys[1],ys[2]))
 if high-low>.16:return {}
 var anchor:=site
 # Ground the short feet into a sloped snow verge rather than hover above.
 anchor.origin.y=low
 var shape:=BoxShape3D.new();shape.size=Vector3(.70,.79,.15) if bog else Vector3(.92,1.03,.22)
 var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=MASK
 q.transform=anchor*Transform3D(Basis.IDENTITY,Vector3(0.,.50 if bog else .68,0.))
 q.margin=.002
 if not space.intersect_shape(q,1).is_empty():return {}
 return {"transform":anchor,"relief":high-low}

static func fit_site(space:PhysicsDirectSpaceState3D,id:String,at:Transform3D)->Dictionary:
 var fit:=supported(space,at,BOG.SIGN_IDS.has(id))
 if not fit.is_empty() or not REGION_VENDORS.has(id):return fit
 for offset in [Vector3(.6,0.,0.),Vector3(-2.6,0.,0.),Vector3(1.2,0.,0.),Vector3(-3.2,0.,0.),Vector3(0.,0.,.65),Vector3(-2.6,0.,.65)]:
  var candidate:=at
  candidate.origin+=at.basis*offset
  fit=supported(space,candidate,false)
  if not fit.is_empty():return fit
 return {}

func _viewer_near(at:Vector3,radius:float)->bool:
 if not is_instance_valid(main) or not main.is_playing():return false
 for slot in range(1,6):
  var seat=main.player(slot)
  if seat==null or seat.remote or seat.leaving:continue
  if is_instance_valid(seat.pet) and seat.pet.is_inside_tree() and seat.pet.get("roster_dormant")!=true and seat.pet.global_position.distance_to(at)<=radius:return true
  if "vp" in seat and is_instance_valid(seat.vp):
   var cam:Camera3D=seat.vp.get_camera_3d()
   if is_instance_valid(cam) and cam.global_position.distance_to(at)<=radius:return true
 return false

# The stock identity and fixed storefront are independent of walking NPCs.
# A dormant, decorative or replaced actor is never a merchant marker.
func _merchant(id:String):
 var seller:String=site_vendor(id)
 var vendor=BOG.find_active_actor(main) if BOG.SIGN_IDS.has(id) else folk.by_name.get(seller)
 if not is_instance_valid(vendor) or not vendor.is_inside_tree() or vendor.get("char_name")!=seller or vendor.get_meta("retail_scenic",false):return null
 if vendor.get("hidden_for_player")==true or not vendor.is_visible_in_tree():return null
 if RETAIL.active_seller(seller)!=seller:return null
 # Cheeks' only egg counter is his own sell station, not his armed patrol.
 if id=="boot_camp_shop" and vendor.global_position.distance_to(load("res://scripts/chick_camp_landform.gd").SELL)>3.2:return null
 return vendor

func _merchant_status(id:String,state:Dictionary)->String:
 if bool(state.get(id,false)):return "closed"
 # Guests see authenticated closure facts, not their local shadow ledger.
 if main.guest:return "open"
 var ledger=folk.shop_stock
 var found:=false
 for key in ledger._catalog:
  var sku:Dictionary=ledger._catalog[key]
  if RETAIL.active_seller(sku.shop)!=site_vendor(id):continue
  found=true
  if int(ledger.status(key).get("quantity",0))>0:return "open"
 return "sold_out" if found else "open"

func _drop_merchant_marker(id:String)->void:
 var marker=merchant_markers.get(id)
 if is_instance_valid(marker):marker.hide();marker.queue_free()
 merchant_markers.erase(id)

static func badge_texture(unavailable:=false)->Texture2D:
 var cached:=_sold_out_texture if unavailable else _badge_texture
 if cached!=null:return cached
 var path:=MERCHANT_BADGE_SOLD_OUT if unavailable else MERCHANT_BADGE
 if ResourceLoader.exists(path,"Texture2D"):
  cached=load(path) as Texture2D
 elif FileAccess.file_exists(path):
  # Native source-only QA may use the exact image before importing.
  # No generated substitute is included in the game.
  var im:=Image.load_from_file(path)
  if im!=null and not im.is_empty():cached=ImageTexture.create_from_image(im)
 if unavailable:_sold_out_texture=cached
 else:_badge_texture=cached
 return cached

func _sync_merchant_marker(id:String,vendor,state:Dictionary)->void:
 if not is_instance_valid(vendor) or not _viewer_near(vendor.global_position,BADGE_LEAVE if merchant_markers.has(id) else BADGE_ENTER) or not vendor.has_method("has_visual") or not vendor.has_visual():
  _drop_merchant_marker(id);return
 var marker:Sprite3D=merchant_markers.get(id)
 if is_instance_valid(marker) and marker.get_parent()!=vendor:
  _drop_merchant_marker(id);marker=null
 if not is_instance_valid(marker):
  var art:=badge_texture()
  if art==null:return
  marker=Sprite3D.new();marker.name="ActiveMerchantMarker"
  marker.texture=art;marker.centered=true
  var target_pixel_size:=BADGE_SPAN/float(maxi(art.get_width(),art.get_height()))
  marker.pixel_size=target_pixel_size*.08
  marker.fixed_size=true;marker.shaded=false;marker.transparent=true
  marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.no_depth_test=false
  # Camera-specific visual culling avoids a fixed-size badge in another
  # distant split-screen seat when one local seat is beside this shop.
  marker.visibility_range_end=BADGE_LEAVE;marker.visibility_range_end_margin=0.
  marker.position=Vector3(0,maxf(.65,float(vendor.height))+.72,0)
  marker.set_meta("cosmetic_shop",site_vendor(id))
  vendor.add_child(marker);merchant_markers[id]=marker
  # A single node-bound tween per lease, so freeing the marker also
  # cancels the pop. Animating pixel_size works with fixed-size billboards;
  # status updates and hiding for dialogue never restart the tween.
  var pop:=marker.create_tween()
  pop.tween_property(marker,"pixel_size",target_pixel_size*1.14,BADGE_POP_UP_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
  pop.tween_property(marker,"pixel_size",target_pixel_size,BADGE_POP_SETTLE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
 var status:=_merchant_status(id,state)
 if marker.get_meta("merchant_status","")!=status:
  marker.set_meta("merchant_status",status)
  # Both art variants share the same anchor and projected diameter. The
  # actual stock state selects the art without making a second sprite.
  var art:=badge_texture(status!="open")
  # Certified badge textures are the same dimensions. Reject a mismatched
  # future asset rather than change the size or interrupt the current pop.
  if art!=null and art.get_size()==marker.texture.get_size():marker.texture=art
  marker.modulate=Color(.85,.78,.83,.90) if status=="closed" else Color.WHITE
 # Dialogue and reactions retain priority over the badge.
 var speech=vendor.get("speech")
 marker.visible=main.get("in_cutscene")!=true and (not is_instance_valid(speech) or (not speech.speaking() and not (is_instance_valid(speech.reaction) and speech.reaction.visible)))

# No shop discovery or save mutation: use only actual observed counters and
# the existing chart's discovery gates. Cached local receipts survive a
# regional unload while the original chart still knows that region.
func chart_rows(visited:Dictionary)->Array:
 var rows:Array=[]
 for id in SITE_IDS:
  if not CHART_REGIONS[id].any(func(region):return visited.has(region)):continue
  # A discovered region may be charted from its already registered real
  # seller even before the player has walked into the 35m marker radius.
  if not _charted.has(id):
   var vendor=_merchant(id)
   if not is_instance_valid(vendor):continue
   _charted[id]=vendor.home
  rows.append({"id":"shop:"+id,"title":site_vendor(id)+" • Shop","at":_charted[id]})
 return rows

func _state()->Dictionary:
 if main.guest:
  if is_instance_valid(main.get("net")) and "guest_wardrobe_notices" in main.net and valid_stolen_state(main.net.guest_wardrobe_notices):return main.net.guest_wardrobe_notices
  return {}
 return stolen_state(folk.shop_stock)

static func _scene(id:String="")->Node3D:
 var path:String=WARDROBE.DIR+BOG.SITES[BOG.SIGN_IDS[id]].art if BOG.SIGN_IDS.has(id) else SIGN
 if ResourceLoader.exists(path,"PackedScene"):
  var scene:=load(path) as PackedScene
  if scene:return scene.instantiate() as Node3D
 if not FileAccess.file_exists(path):return null
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 return doc.generate_scene(state) as Node3D

func _mount(id:String,xf:Transform3D,status:Dictionary)->void:
 var mesh:=_scene(id)
 if mesh==null:return
 var marker:=mesh.find_child("PosterMount",true,false) as Node3D
 if marker==null:mesh.free();return
 var root:=Node3D.new()
 root.name=("BogRetail_" if BOG.SIGN_IDS.has(id) else "GarageSale_")+id;root.set_meta("cosmetic_shop",site_vendor(id))
 add_child(root);root.global_transform=xf
 root.add_child(mesh)
 var row:Dictionary={"root":root,"marker":marker,"notice":null,"known":status.has(id),"stolen":bool(status.get(id,false)),"phase":"","age":0.,"wind":1.,"angle":(.11 if absi(id.hash())%2==0 else -.12)}
 live[id]=row
 # A late join or returning viewer sees the current settled state, never
 # a fabricated historical wind event.
 if row.known and row.stolen:_make_notice(id,row,true)

func _make_notice(id:String,row:Dictionary,settled:bool)->void:
 if not is_instance_valid(row.notice):
  row.notice=ART.mount(row.marker,Vector3.ZERO,0.,.20 if BOG.SIGN_IDS.has(id) else POSTER_WIDTH,float(SITE_IDS.find(id)),false)
 if not is_instance_valid(row.notice):return
 if settled:
  _settle(row)
 else:
  row.phase="arrive";row.age=0.;row.wind=_wind_side(row)
  _animate(row,0.)

func _settle(row:Dictionary)->void:
 var notice:Node3D=row.notice
 if not is_instance_valid(notice):return
 notice.position=Vector3.ZERO;notice.rotation=Vector3(0.,0.,float(row.angle));notice.scale=Vector3.ONE
 _tacks(row,true)
 row.phase="settled";row.age=0.

func _wind_side(row:Dictionary)->float:
 var marker:Node3D=row.marker
 var wind_owner:=get_node_or_null("/root/Wind")
 var wind:Vector3=wind_owner.at(marker.global_position) if is_instance_valid(wind_owner) else Vector3.ZERO
 var local:=marker.global_basis.inverse()*wind
 return -1. if local.x<-.01 else 1.

func _tacks(row:Dictionary,show_:bool)->void:
 if not is_instance_valid(row.notice):return
 for pin in row.notice.get_children():
  if pin is MeshInstance3D and str(pin.name).begins_with("PaperTack"):pin.visible=show_

func _drop_notice(row:Dictionary)->void:
 if is_instance_valid(row.notice):
  row.notice.hide();row.notice.queue_free()
 row.notice=null;row.phase="";row.age=0.

func _animate(row:Dictionary,dt:float)->void:
 if not is_instance_valid(row.notice) or row.phase not in ["arrive","leave"]:return
 var notice:Node3D=row.notice
 row.age+=maxf(0.,dt)
 var arriving:bool=row.phase=="arrive"
 var u:=clampf(row.age/(ARRIVE if arriving else BLOW_AWAY),0.,1.)
 var side:float=row.wind
 _tacks(row,false)
 if arriving:
  # The loose crumpled sheet rides the local breeze, flips/fluttering
  # toward the existing board, then snaps precisely flush to its mount.
  var rest:=1.-smoothstep(0.,1.,u)
  notice.position=Vector3(-side*.92*rest,.54*rest+.10*sin(u*PI),.56*rest)
  notice.rotation=Vector3(sin(u*TAU*2.8)*.31*rest,side*(1.18*rest+sin(u*TAU*1.75)*.22*rest),float(row.angle)*(1.-rest)+side*sin(u*TAU*2.1)*.35*rest)
  notice.scale=Vector3(1.-.12*rest,1.,1.)
  if u>=1.:_settle(row)
 else:
  # Peel away from the face first, then ride the actual wind off the
  # sign. No physics body, per-frame world particles or duplicate paper.
  var ease:=smoothstep(0.,1.,u)
  notice.position=Vector3(side*.98*ease,.60*ease,.12*sin(u*PI)+.46*ease)
  notice.rotation=Vector3(sin(u*TAU*2.3)*.30*ease,side*1.35*ease,float(row.angle)+side*sin(u*TAU*1.8)*.45*ease)
  notice.scale=Vector3.ONE*(1.-.35*smoothstep(.65,1.,u))
  if u>=1.:_drop_notice(row)

func _sync_notice(id:String,row:Dictionary,state:Dictionary)->void:
 if not state.has(id):return
 var next:bool=state[id]
 if not row.known:
  row.known=true;row.stolen=next
  if next:_make_notice(id,row,true)
  return
 if row.stolen==next:return
 row.stolen=next
 if next:_make_notice(id,row,false)
 elif is_instance_valid(row.notice):
  row.phase="leave";row.age=0.;row.wind=_wind_side(row)
  _animate(row,0.)

func _release(id:String)->void:
 if not live.has(id):return
 var row:Dictionary=live[id]
 if is_instance_valid(row.root):row.root.hide();row.root.queue_free()
 live.erase(id)

func clear()->void:
 for id in live.keys():_release(id)
 for id in merchant_markers.keys():_drop_merchant_marker(id)
 _charted.clear()
 _passage.clear()

## This is a viewer-local occasional passing gag, not an NPC order,
## inventory interaction or simulated voice on remote seats.
func _local_visible_passer(at:Vector3)->bool:
 if main.get("in_cutscene")==true:return false
 for slot in range(1,6):
  var seat=main.player(slot)
  if seat==null or seat.remote or seat.leaving or not is_instance_valid(seat.pet):continue
  var pet=seat.pet
  if not pet.visible or pet.get("roster_dormant")==true or pet.get("fainted")==true or pet.global_position.distance_to(at)>10.:continue
  var cam:Camera3D=seat.vp.get_camera_3d() if "vp" in seat and is_instance_valid(seat.vp) else get_viewport().get_camera_3d()
  if is_instance_valid(cam) and cam.is_position_in_frustum(at+Vector3.UP*.65):return true
 return false

static func gag_clip(path:String=SHOP_GAGS[0])->AudioStream:
 if path not in SHOP_GAGS:return null
 if ResourceLoader.exists(path,"AudioStream"):return load(path) as AudioStream
 # Native source-only fixture: packages use the actual imported WAV.
 if FileAccess.file_exists(path):return AudioStreamWAV.load_from_file(path)
 return null

func _closed_passage(id:String,at:Vector3,closed:bool)->void:
 var entered:bool=closed and _local_visible_passer(at)
 var previous:bool=bool(_passage.get(id,false))
 _passage[id]=entered
 if not entered or previous:return
 var now:=Time.get_ticks_msec()
 if now<int(_gag_next.get(id,0)):return
 # Mark the attempt even when silent: threshold dancing cannot farm it.
 _gag_next[id]=now+randi_range(45000,70000)
 if randf()>.4:return
 var clip:=gag_clip(SHOP_GAGS[randi_range(0,SHOP_GAGS.size()-1)])
 var audio_manager=get_node_or_null("/root/Sfx")
 if is_instance_valid(audio_manager) and clip:audio_manager.play_stream(clip,at+Vector3.UP*.75,-16.,randf_range(.96,1.04),"Voice",13.,1.2)

func poll()->void:
 if not is_instance_valid(main) or not main.is_playing():clear();return
 # Switching authority is a new presentation session, never a local
 # historic theft/restore transition inherited from the previous world.
 if _guest_mode!=bool(main.guest):clear();_guest_mode=bool(main.guest)
 var state:=_state()
 for id in SITE_IDS:
  var merchant=_merchant(id)
  _sync_merchant_marker(id,merchant,state)
  # Preserve existing physical sign/paper leases at actual owner sites,
  # even while an authentic merchant's visual is being streamed.
  var vendor=folk.by_name.get(site_vendor(id))
  var at:=location(id,vendor)
  var present:bool=BOG.owner_ready(main,site_vendor(id)) if BOG.SIGN_IDS.has(id) else is_instance_valid(vendor) and vendor.is_inside_tree() and not vendor.get_meta("retail_scenic",false)
  if is_instance_valid(merchant) and _viewer_near(merchant.global_position,ENTER):
   _charted[id]=merchant.home
  var needed:bool=present and _viewer_near(at.origin,LEAVE if live.has(id) else ENTER)
  if not needed:_release(id);_passage.erase(id);continue
  if not live.has(id):
   var fit:=fit_site(get_world_3d().direct_space_state,id,at)
   if not fit.is_empty():_mount(id,fit.transform,state)
  if live.has(id):
   _sync_notice(id,live[id],state)
   _closed_passage(id,live[id].root.global_position,bool(state.get(id,false)))

func _physics_process(dt:float)->void:
 elapsed+=dt
 if elapsed>=POLL:
  elapsed=0.;poll()

func _process(dt:float)->void:
 for row in live.values():_animate(row,dt)
