extends Speech
## The hidden Bee-lantis city already has a private camera-access layer.
## Daughter text follows that layer; never toggles player access.
var city_mask:=0
func _presentation()->void:
	super._presentation()
	if city_mask!=0:
		bubble.layers=city_mask
		label.layers=city_mask
		bubble.visible=visible
		label.visible=visible
