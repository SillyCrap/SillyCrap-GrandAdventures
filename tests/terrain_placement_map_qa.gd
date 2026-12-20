extends SceneTree
func _initialize() -> void:
	var map=load("res://scripts/visual/terrain_placement_map.gd")
	var image_:Image=map.source_image()
	var biggest:=0.0
	for j in image_.get_height():
		for i in image_.get_width():
			var p:=image_.get_pixel(i,j)
			biggest=maxf(biggest,absf(p.r+p.g+p.b+p.a-1.0))
	var passes:=true
	for row in [["Cloud Dock",Vector2(104,-65),0],["Alpine",Vector2(-130,-550),0],
			["Honey Bog",Vector2(-175,-112),1],["Mount Gloom",Vector2(-205,-905),2],
			["Lantern Town",Vector2(1,10),3]]:
		var p:Color=map.sample_world(row[1])
		var w:float=[p.r,p.g,p.b,p.a][row[2]]
		passes=passes and w>.72
		print("BIOME ",row[0]," ",p," dominant=",w)
	var img:=Image.create_empty(image_.get_width(),image_.get_height(),false,Image.FORMAT_RGB8)
	for j in img.get_height():
		for i in img.get_width():
			var p:=image_.get_pixel(i,j)
			img.set_pixel(i,j,Color("#cfe1f5")*p.r+Color("#446c58")*p.g+Color("#52425d")*p.b+Color("#b29465")*p.a)
	var dest:=OS.get_environment("BIOME_OUT")
	if not dest.is_empty():
		print("MAP ",img.save_png(dest))
	print("MAP CHECK ",image_.get_size()," max weight error ",biggest," mipmaps=",image_.has_mipmaps())
	quit(0 if passes and biggest<.015 else 2)
