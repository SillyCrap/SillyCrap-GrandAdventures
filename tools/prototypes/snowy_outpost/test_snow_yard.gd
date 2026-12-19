extends SceneTree
const Snow=preload("./snow_ball_state.gd")
func _initialize() -> void:
	var a:=Snow.new()
	for i in 75: a.tick(1.0/60,Vector2.RIGHT,false)
	var dry_ok:=is_equal_approx(a.radius,Snow.BASE)
	var wet:=Snow.new()
	var rewards:=0
	for i in 158:
		if wet.tick(1.0/60,Vector2.RIGHT*5.0,true): rewards+=1
	for i in 20:
		if wet.tick(1.0/60,Vector2.RIGHT,true): rewards+=1
	var split_ok:=wet.rebuilds==1 and rewards==1 and wet.spot.is_equal_approx(Snow.HOME)
	var boundary:=Snow.new()
	for i in 300: boundary.tick(1.0/60,Vector2.DOWN,true)
	var clamp_ok:=is_equal_approx(boundary.spot.y,Snow.YARD.end.y)
	var freeze_ok:=not boundary.tick(-1.0,Vector2.RIGHT,true)
	print("SNOW_YARD dry=",dry_ok," deposit_once=",split_ok," stays_off_trail=",clamp_ok," rejects_negative_dt=",freeze_ok)
	quit(0 if dry_ok and split_ok and clamp_ok and freeze_ok else 1)
