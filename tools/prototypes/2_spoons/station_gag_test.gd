extends SceneTree
const Gag := preload("./patrol_cart_gag.gd")
func _initialize() -> void:
	var gag := Gag.new()
	var events: Array[String] = []
	gag.board_requested.connect(func(id:int): events.append("board:%d" % id))
	gag.dialog_requested.connect(func(id:int,line:String): events.append("%d:%s" % [id,line]))
	gag.player_released.connect(func(id:int): events.append("release:%d" % id))
	var passed := not gag.paid_for_honey(0) and gag.paid_for_honey(2)
	passed = passed and not gag.paid_for_honey(1) and not gag.seated(1)
	gag.step(1.0)
	passed = passed and events == ["board:2"] and gag.seated(2)
	gag.step(1.98)
	passed = passed and gag.passenger == 2 and events.size()==2
	gag.step(0.02)
	passed = passed and gag.passenger == 0 and events[2] == "2:Time’s up!" and events[3] == "release:2"
	passed = passed and gag.paid_for_honey(5)
	gag.cancel(3)
	passed = passed and gag.passenger==5
	gag.cancel(5)
	passed = passed and gag.passenger==0 and events.back()=="release:5"
	passed = passed and gag.paid_for_honey(1)
	gag.step(3.0)
	passed = passed and gag.passenger==0 and events.back()=="release:1"
	print("STATION_GAG_TEST ", "PASS" if passed else "FAIL", " | timed seat, busy guard, cancel, and missed-seat timeout")
	quit(0 if passed else 1)
