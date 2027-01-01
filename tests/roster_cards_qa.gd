extends SceneTree
## Actual Main, scoped character picker regression (not physical hardware).
func _initialize()->void:run.call_deferred()
func button(device:int,idx:int,down:=true)->void:
 var e:=InputEventJoypadButton.new()
 e.device=device;e.button_index=idx;e.pressed=down
 root.push_input(e,true)
func tap(device:int,idx:int)->void:
 button(device,idx);button(device,idx,false)
func check(ok:bool,msg:String)->bool:
 if not ok: push_error(msg);quit(1)
 else: print("PASS ",msg)
 return ok
func run()->void:
 root.size=Vector2i(1280,720)
 var game=load("res://scenes/main.tscn").instantiate()
 game.force_mobile_budget=true
 root.add_child(game);current_scene=game
 while game.pause==null or not game.is_processing():await process_frame
 game.start(0,0)
 # The real solo swap now requires supported native ground before pickup.
 for i in 120:
  if game.player(1).pet.is_on_floor():break
  await physics_frame
 game.open_menu(1)
 var m=game.menu_for(1)
 m._show("chars")
 await process_frame
 if not check(m.roster_cards.cards.size()==12 and m.pick_button.disabled and m.roster_cards.labels[0].text=="YOU","Solo roster, current hero disabled"):return
 for i in 12:
  if not check(m.roster_cards.cards[i].get_child(1).get_child(0).texture!=null,"Portrait %d imported"%i):return
 tap(0,JOY_BUTTON_DPAD_RIGHT)
 if not check(m.char_i==1 and not m.pick_button.disabled,"Solo D-pad browses to Larry"):return
 tap(0,JOY_BUTTON_A)
 await process_frame
 if not check(game.player(1).pet.char_name=="Larry","Solo A selects Larry"):return
 for i in range(2,6):game.join(i,i-1)
 # Joining players are inside the real arrival blob for 1.62 seconds, during which play_as is intentionally refused.
 for tick in 150:
  if not game.player(2).pet.dozing:break
  await process_frame
 if not check(not game.player(2).pet.dozing,"P2 arrival completed before changing character"):return
 game.open_menu(1);game.open_menu(2);game.open_menu(5)
 var p1=game.menu_for(1);var p2=game.menu_for(2);var p5=game.menu_for(5)
 for menu in [p1,p2,p5]:menu._show("chars")
 await process_frame
 p5._fit_to_player()
 for i in 4: await process_frame
 p5._fit_to_player()
 await process_frame
 if not check(is_equal_approx(p5.fit_rect.size.x,p5.fit_rect.size.y) and p5.roster_layout=="compact" and p5.roster_cards.columns==4 and p5.roster_cards.cards.filter(func(c):return c.visible).size()==12 and p5.roster_scroll.get_v_scroll_bar().max_value>p5.roster_scroll.get_v_scroll_bar().page,"P5 actual square center bubble uses readable scrollable grid"):return
 if not check(p5.root_box.scale.x*20.>=12. and p5.fit_rect.grow(1.).encloses(p5.pick_button.get_global_rect()) and p5.fit_rect.grow(1.).encloses(p5.char_back.get_global_rect()),"P5 info and both actions fit actual center-seat rectangle"):return
 var one:int=p1.char_i
 var five:int=p5.char_i
 tap(1,JOY_BUTTON_DPAD_RIGHT)
 if not check(p1.char_i==one and p5.char_i==five,"P2 direction leaves P1/P5 unchanged"):return
 p2._char(one,1)
 if not check(not p2.pick_button.disabled and p2.char_taken.text.begins_with("Also"),"Local duplicate hero allowed with seat label"):return
 tap(1,JOY_BUTTON_A);await process_frame
 if not check(game.player(2).pet.char_name==game.player(1).pet.char_name,"P2 duplicates P1 hero without swapping P1"):return
 Characters.set_slug(true);p5._char(12,1)
 for i in 4:await process_frame
 if not check(p5.roster_cards.cards.size()==13 and p5.char_name_label.text=="Super Slug" and not p5.pick_button.disabled and p5.turntable.get_child_count()==1 and p5.roster_cards.cards[12].get_child(1).get_child(0).texture!=null and p5.roster_scroll.get_global_rect().grow(1.).encloses(p5.roster_cards.cards[12].get_global_rect()),"Earned original Super Slug appears within scroll view with authentic portrait and preview"):return
 Characters.set_slug(false);p5._char(0,1)
 if not check(p5.roster_cards.cards.size()==12,"Conditional slug removed from roster when absent"):return
 # Host policy, without opening an actual external LAN listener.
 game.net.mode=1 # NetCoop.Mode.HOST
 p5._char(one,1)
 if not check(p5.pick_button.disabled and p5.char_taken.text.begins_with("Taken"),"LAN duplicate hero blocked"):return
 game.net.mode=0 # NetCoop.Mode.OFF
 tap(4,JOY_BUTTON_B)
 if not check(p5.page!="chars" and p1.page=="chars","P5 Back belongs to P5 only"):return
 print("ROSTER CARD QA PASS")
 game.queue_free();await process_frame;quit()
