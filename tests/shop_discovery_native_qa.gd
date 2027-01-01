extends "res://tests/cosmetic_shop_signs_qa.gd"
## Isolated authentic Lantern Town market and actual merchant/NPC model.
## Uses the same authored floors, shop ledger and marker service, not Main's
## expensive full-world boot. The atlas is the real production Control.
func run():
 role="markers";make_board()
 for i in 6:await physics_frame
 var signs=board.folk.cosmetic_signs
 var seller=board.folk.by_name["Noodles"]
 var p=board.player(1).pet
 var account=board.folk.shop_stock
 var state_before:Dictionary=account.to_save()
 var site:Transform3D=SIG.location(BALLOON)
 var shoppos:Vector3=seller.home
 var open_art:=SIG.badge_texture()
 var closed_art:=SIG.badge_texture(true)
 check(open_art!=null and closed_art!=null and open_art!=closed_art and open_art.get_size()==closed_art.get_size(),"both authored badge textures load at identical dimensions")
 if open_art==null or closed_art==null:quit(1);return
 check(open_art is CompressedTexture2D and closed_art is CompressedTexture2D and open_art.get_width()>=128,"actual imported full-resolution art, never a fixture placeholder")
 for art in [open_art,closed_art]:
  var image:Image=art.get_image()
  var transparent_corners:=image.get_pixel(0,0).a<.10 and image.get_pixel(image.get_width()-1,0).a<.10 and image.get_pixel(0,image.get_height()-1).a<.10 and image.get_pixel(image.get_width()-1,image.get_height()-1).a<.10
  check(transparent_corners and image.detect_alpha()!=Image.ALPHA_NONE,"approved round badge has genuine transparent corners")
 p.global_position=site.origin+Vector3(29,0,0)
 poll()
 check(signs.live.has(BALLOON),"original native sale board enters at 29m instead of 23m")
 var signrow:Dictionary=row(BALLOON)
 check(not signrow.is_empty() and is_instance_valid(signrow.marker) and signrow.marker.name=="PosterMount","original native sale board and original wanted poster mount retained")
 check(not signs.merchant_markers.has(BALLOON),"29m approach shows original physical board but not distant overhead badge")
 p.global_position=shoppos+Vector3(17,0,0);poll()
 var marker=signs.merchant_markers.get(BALLOON)
 check(is_instance_valid(marker) and marker is Sprite3D and marker.get_parent()==seller and marker.texture==SIG.badge_texture() and marker.get_meta("merchant_status")=="open","real Noodles gets the approved image badge, no words")
 if is_instance_valid(marker):
  check(marker.visible and not marker.no_depth_test and marker.fixed_size and marker.position.y>seller.height and marker.visibility_range_end==SIG.BADGE_LEAVE and marker.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"small depth-tested badge above actual animal, camera-specific range")
  var target_pixel_size:float=SIG.BADGE_SPAN/maxi(marker.texture.get_width(),marker.texture.get_height())
  check(marker.pixel_size<target_pixel_size*.2,"badge starts tiny on first interest entry")
  check(await wait_for(func():return marker.pixel_size>=target_pixel_size*1.10,1.),"real native tween springs through overshoot")
  check(await wait_for(func():return absf(marker.pixel_size-target_pixel_size)<target_pixel_size*.0001,1.),"real native tween settles at target projected size")
  check(absf(marker.pixel_size*maxi(marker.texture.get_width(),marker.texture.get_height())-SIG.BADGE_SPAN)<.0001,"settled badge has constant projected angular size")
  # Hysteresis: approaching within 18m enters, moving just beyond 18m
  # retains the same settled icon rather than starting another tween.
  p.global_position=shoppos+Vector3(20,0,0);poll()
  check(signs.merchant_markers.get(BALLOON)==marker and is_equal_approx(marker.pixel_size,target_pixel_size),"interest hysteresis keeps same settled badge at 20m")
  p.global_position=shoppos+Vector3(17,0,0);poll()
  check(signs.merchant_markers.get(BALLOON)==marker and is_equal_approx(marker.pixel_size,target_pixel_size),"re-entry inside hysteresis does not replay pop")
 check(account.to_save()==state_before,"discovering a marker cannot purchase or alter stock")
 check(signs.chart_rows({}).is_empty(),"undiscovered region has no shop pin")
 var discovered:Dictionary={"lantern_town":true}
 var chart:Array=signs.chart_rows(discovered)
 check(chart.size()==1 and chart[0].id=="shop:"+BALLOON and chart[0].at==shoppos,"one discovered real counter, no other-region or alias pin")
 var atlas=load("res://scripts/mountain_atlas.gd").new();root.add_child(atlas);atlas.size=Vector2(900,650)
 atlas.refresh(board.level,{"entries":[],"visited":discovered},p.global_position,1)
 var pin:Dictionary=atlas._feature("shop:"+BALLOON)
 check(not pin.is_empty() and pin.category=="shop" and pin.pos==Vector2(shoppos.x,shoppos.z),"actual atlas projects exact merchant counter")
 atlas.filter=2
 check(atlas._shown(pin) and atlas._color(pin)==atlas.JADE,"shops filter uses distinctive jade pin")
 atlas.refresh(board.level,{"entries":[],"visited":{}},p.global_position,1)
 check(atlas._feature("shop:"+BALLOON).is_empty(),"real map refuses undiscovered private shop")
 # Remain close, hide dialogue overlay instead of stacking competing markers.
 seller.speech.visible=true;poll()
 check(is_instance_valid(marker) and not marker.visible,"speech bubble takes priority over shop icon")
 seller.speech.visible=false;poll()
 check(marker.visible and absf(marker.pixel_size*maxi(marker.texture.get_width(),marker.texture.get_height())-SIG.BADGE_SPAN)<.0001,"merchant badge returns after speech without a second pop")
 board.in_cutscene=true;poll()
 check(not marker.visible,"cutscene takes priority over merchant marker")
 board.in_cutscene=false;poll()
 check(marker.visible,"marker returns in normal play")
 # Ordinary retired/aliased outlet cannot make a second marker.
 var former=board.folk._add({"name":"Honey Fern","role":"keeper","model":"rat","height":.90,"at":seller.home+Vector3(3,0,0),"voice":"rat","roam":0.})
 former.set_physics_process(false)
 poll()
 check(former.get_node_or_null("ActiveMerchantMarker")==null and signs.merchant_markers.size()==1,"ordinary/decorative alias doesn't get a rival merchant icon")
 # Theft is represented as closed, then authentic timer restores it.
 account._empty(KEY,"thief");poll()
 check(marker.get_meta("merchant_status")=="closed" and marker.texture==closed_art and marker.modulate==Color(.85,.78,.83,.90) and is_instance_valid(poster(BALLOON)) and absf(marker.pixel_size*maxi(marker.texture.get_width(),marker.texture.get_height())-SIG.BADGE_SPAN)<.0001,"authentic closed badge/wanted notice agree, no pop replay")
 for i in 180:account.advance(1.,true,true)
 poll()
 check(marker.get_meta("merchant_status")=="open" and marker.texture==open_art and marker.modulate==Color.WHITE,"stock restored by original clock")
 for key in account._catalog:
  if String(account._catalog[key].shop) in ["Noodles","Honey Fern","Carl","Belton"]:account._empty(key,"sold_out")
 poll()
 check(marker.get_meta("merchant_status")=="sold_out" and marker.texture==closed_art and marker.modulate==Color.WHITE and not signs.live[BALLOON].stolen,"ordinary complete sellout distinguished without blaming Thief Cat")
 for i in 180:account.advance(1.,true,true)
 poll()
 # Keep actor marker available when board geometry refuses placement;
 # this blocker is fixture-only and never touches authored world.
 signs._release(BALLOON);await process_frame
 var obstacle:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(1,1,1);shape.shape=box;obstacle.add_child(shape);board.add_child(obstacle);obstacle.global_position=site.origin+Vector3(0,.6,0)
 for i in 3:await physics_frame
 poll()
 check(not signs.live.has(BALLOON) and is_instance_valid(signs.merchant_markers.get(BALLOON)) and marker.visible,"blocked native board does not erase the genuine merchant marker")
 obstacle.queue_free();await process_frame
 for i in 3:await physics_frame
 # Leave beyond the badge interest but still within the physical board
 # radius, then re-enter: only a fresh lease gets a new pop.
 p.global_position=shoppos+Vector3(24,0,0);poll()
 check(not signs.merchant_markers.has(BALLOON) and signs.live.has(BALLOON),"outside 22m releases badge while physical sign remains")
 p.global_position=shoppos+Vector3(17,0,0);poll()
 var new_marker=signs.merchant_markers.get(BALLOON)
 check(is_instance_valid(new_marker) and new_marker!=marker and new_marker.pixel_size*maxi(new_marker.texture.get_width(),new_marker.texture.get_height())<SIG.BADGE_SPAN*.2,"genuine re-approach creates a fresh one-shot popup")
 marker=new_marker
 # Hidden/replaced NPC and far-only viewers don't retain fake markers.
 seller.hidden_for_player=true;poll()
 check(not signs.merchant_markers.has(BALLOON),"hidden merchant releases marker")
 await process_frame
 check(not is_instance_valid(new_marker),"freeing the badge during its popup cancels the node-bound visual lease")
 seller.hidden_for_player=false
 p.global_position=site.origin+Vector3(100,0,100);poll()
 check(signs.merchant_markers.is_empty() and not signs.live.has(BALLOON),"far viewers do not keep marker/board resources")
 check(signs.chart_rows(discovered).size()==1,"discovered valid counter remains mapped during distance unlease")
 check(signs.chart_rows({}).is_empty(),"old discovered counter cannot spoil a reset world")
 signs.clear()
 check(signs._charted.is_empty(),"presentation session reset discards cached receipts")
 check(signs.chart_rows(discovered).size()==1,"discovered region reconstructs actual registered shop even before returning to counter")
 print("SHOP DISCOVERY NATIVE ",checks-failed,"/",checks)
 quit(1 if failed else 0)
