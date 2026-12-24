extends RefCounted
## Seat-local cinematic captions: preserve the existing letterbox proportions
## wherever the complete authored subtitle fits, including split-seat views.
static func safe_region(size: Vector2, blockers: Array[Rect2], bar_height: float = -1.0) -> Rect2:
	var region := Rect2(Vector2.ZERO, size)
	var bottom := minf(size.y, maxf(58.0, size.y*0.16) if bar_height < 0.0 else bar_height)
	var band := Rect2(Vector2(0.0,size.y-bottom),Vector2(size.x,bottom))
	for blocker in blockers:
		var overlap := band.intersection(blocker)
		if not overlap.has_area():
			continue
		# P5 can overlap P1's bottom-right corner. Keep the subtitle
		# in the wider unobstructed horizontal side, not on P5.
		var current := region.intersection(overlap)
		if not current.has_area():
			continue
		var left := maxf(0.0,current.position.x-region.position.x-4.0)
		var right := maxf(0.0,region.end.x-current.end.x-4.0)
		if left >= right:
			region.size.x=left
		else:
			region.position.x=current.end.x+4.0
			region.size.x=right
	return region

static func _measure(caption: Label, value: String, width: float, font_size: int) -> float:
	var font := caption.get_theme_font("font")
	# The actual Label minimum can retain the previous width for one
	# frame. Measure fresh wrapping with pixel-safe width, theme line
	# spacing and ascender padding. Avoid fractional-width wrap races.
	var measure := font.get_multiline_string_size(value,HORIZONTAL_ALIGNMENT_CENTER,maxf(1.,floorf(width)-3.),font_size,-1,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
	var line_count := maxi(1,roundi(measure.y/maxf(1.0,font.get_height(font_size))))
	return ceilf(measure.y)+maxi(0,line_count-1)*caption.get_theme_constant("line_spacing")+7.0

static func apply(overlay: Control, caption: Label, hint: Label, speaker: String, line: String, blockers: Array[Rect2]) -> void:
	var size := overlay.size
	var w := size.x
	var h := size.y
	if w < 80.0 or h < 64.0:
		overlay.hide()
		return
	overlay.show()
	var region := safe_region(size,blockers)
	var width := region.size.x*0.88
	var x := region.position.x+region.size.x*0.06
	if width < 50.0:
		# A transient resize can leave no safe subtitle band.
		overlay.hide()
		return
	var bottom := minf(h,maxf(58.0,h*0.16))
	var inset := minf(5.0,bottom*0.05)
	var font_size := int(clampf(h*0.040,13,24))
	var expanded := line if speaker.is_empty() else "%s\n%s" % [speaker,line]
	var compact := line if speaker.is_empty() else "%s: %s" % [speaker,line]
	var fitted := false
	var actual_height := 0.0
	while font_size >= 10:
		caption.add_theme_font_size_override("font_size",font_size)
		# Original two-line style first; inline speaker if it preserves a
		# larger readable size. Never truncate or replace authored words.
		for variant in [expanded,compact]:
			caption.text = variant
			caption.size = Vector2(width,0.0)
			actual_height = _measure(caption,variant,width,font_size)
			if actual_height <= bottom-2.0*inset+0.01:
				fitted=true
				break
		if fitted:break
		font_size-=1
	if not fitted:
		# On very small seats grow only the amount needed at the minimum
		# size. Recheck the P5 exclusion if the bottom bar grows upward.
		for _iteration in range(3):
			bottom=minf(h,maxf(bottom,actual_height+2.0*inset))
			var expanded_region := safe_region(size,blockers,bottom)
			var expanded_width := expanded_region.size.x*0.88
			if expanded_width < 50.0:
				overlay.hide()
				return
			x=expanded_region.position.x+expanded_region.size.x*0.06
			if is_equal_approx(expanded_width,width):
				break
			width=expanded_width
			caption.size=Vector2(width,0.0)
			actual_height=_measure(caption,compact,width,10)
		if actual_height > bottom-2.0*inset+0.01 or bottom > h-maxf(h*0.07,23.0):
			overlay.hide()
			return
	caption.position=Vector2(x,h-bottom+inset)
	caption.size=Vector2(width,bottom-2.0*inset)
	# One deferred size resolves the previous shot's cached minimum before
	# the next draw, without rebuilding the label or theme every frame.
	caption.set_deferred("size",Vector2(width,bottom-2.0*inset))
	overlay.get_node("Bottom").position=Vector2(0,h-bottom)
	overlay.get_node("Bottom").size=Vector2(w,bottom)
	var top_font:=int(clampf(h*0.027,11,17))
	hint.add_theme_font_size_override("font_size",top_font)
	hint.text="P1: B / G to skip" if w>=320.0 else "P1 skip"
	hint.size=Vector2(w*0.40,0)
	var top:=maxf(h*0.07,hint.get_combined_minimum_size().y+4.0)
	overlay.get_node("Top").size=Vector2(w,top)
	hint.position=Vector2(w*0.58,2)
	hint.size=Vector2(w*0.40,top-4.0)
	hint.set_deferred("size",Vector2(w*0.40,top-4.0))
