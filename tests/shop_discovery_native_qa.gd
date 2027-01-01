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
 p.global_position=site.origin+Vector3(29,0,0)
 poll()
 check(signs.live.has(BALLOON),"original native sale board enters at 29m instead of 23m")
 var signrow:Dictionary=row(BALLOON)
 check(not signrow.is_empty() and is_instance_valid(signrow.marker) and signrow.marker.name=="PosterMount","original native sale board and original wanted poster mount retained")
 var marker=signs.merchant_markers.get(BALLOON)
 check(is_instance_valid(marker) and marker.get_parent()==seller and marker.text=="SHOP","real Noodles gets the active merchant marker")
 if is_instance_valid(marker):
  check(marker.visible and not marker.no_depth_test and marker.fixed_size and marker.position.y>seller.height and marker.visibility_range_end==SIG.LEAVE,"small depth-tested billboard above actual animal, camera-specific range")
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
 check(marker.visible,"merchant icon returns after speech")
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
 check(marker.text=="SHOP • CLOSED" and is_instance_valid(poster(BALLOON)),"authentic closed status and existing wanted notice agree")
 for i in 180:account.advance(1.,true,true)
 poll()
 check(marker.text=="SHOP","stock restored by original clock")
 for key in account._catalog:
  if String(account._catalog[key].shop) in ["Noodles","Honey Fern","Carl","Belton"]:account._empty(key,"sold_out")
 poll()
 check(marker.text=="SHOP • SOLD OUT" and not signs.live[BALLOON].stolen,"ordinary complete sellout distinguished without blaming Thief Cat")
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
 # Hidden/replaced NPC and far-only viewers don't retain fake markers.
 seller.hidden_for_player=true;poll()
 check(not signs.merchant_markers.has(BALLOON),"hidden merchant releases marker")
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
