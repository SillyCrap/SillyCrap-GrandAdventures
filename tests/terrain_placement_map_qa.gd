extends SceneTree
func _initialize() -> void:
	var map=load("res://scripts/visual/terrain_placement_map.gd")
	var img:Image=map.source_image()
	var points=[
		["Cloud Dock",Vector2(104,-65),0,true],["Alpine",Vector2(-130,-550),0,true],
		["Honey Bog",Vector2(-175,-112),1,true],["Mount Gloom",Vector2(-205,-905),2,false],
		["Lantern Town",Vector2(1,10),3,false],["Glacier Tarn",Vector2(102,-11),-1,false]]
	for row in points:
		var p:Color=map.sample_world(row[1])
		var palettes:=[p.r,p.g,p.b,maxf(0.0,1.0-p.r-p.g-p.b)]
		var primary := 0.0 if row[2] < 0 else float(palettes[row[2]])
		var rollout_ok := p.a > .62 if row[3] else p.a <= .002
		if (row[2] >= 0 and primary < .72) or not rollout_ok:
			push_error("Wrong material or rollout at "+row[0])
			quit(2)
			return
		print("PLACEMENT ",row[0]," primary ",primary," rollout ",p.a)
	var max_step:=0.0
	var max_weight_over:=0.0
	for y in range(1,img.get_height()):
		for x in range(1,img.get_width()):
			var at:=img.get_pixel(x,y)
			var west:=img.get_pixel(x-1,y)
			var north:=img.get_pixel(x,y-1)
			max_step=maxf(max_step,maxf(absf(at.a-west.a),absf(at.a-north.a)))
			max_weight_over=maxf(max_weight_over,at.r+at.g+at.b-1.)
	var visual:=Image.create_empty(img.get_width(),img.get_height(),false,Image.FORMAT_RGB8)
	for y in img.get_height():
		for x in img.get_width():
			var texel:=img.get_pixel(x,y)
			var rest:=maxf(0.,1.0-texel.r-texel.g-texel.b)
			var color:=Color("#d2e7fc")*texel.r+Color("#527557")*texel.g+Color("#6c5666")*texel.b+Color("#b29465")*rest
			visual.set_pixel(x,y,color.lerp(Color("#263342"),(1.0-texel.a)*.61))
	var dest:=OS.get_environment("BIOME_OUT")
	if not dest.is_empty():visual.save_png(dest)
	print("ROLLOUT MAP ",img.get_size()," mipmaps ",img.has_mipmaps()," max step ",max_step," max weight overflow ",max_weight_over)
	quit(0 if max_step<.16 and max_weight_over<.012 and img.has_mipmaps() else 3)
