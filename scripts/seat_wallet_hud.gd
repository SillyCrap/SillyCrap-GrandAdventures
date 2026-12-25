extends VBoxContainer
## Existing pickup counters attached to one player view, not the whole split.
var owner_slot := 0
var guest := false
var _found := 0
var _parts := 0
var gold_label: Label
var honey_label: Label
var map_label: Label

func setup(slot: int, is_guest: bool, found: int, parts: int) -> VBoxContainer:
	owner_slot = slot
	guest = is_guest
	_found = found
	_parts = parts
	return self

func _ready() -> void:
	name = "SeatWallet"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	map_label = _counter(Color(0.92,0.82,0.55))
	gold_label = _counter(Color(1.0,0.86,0.35))
	honey_label = _counter(Color(1.0,0.8,0.3))
	Game.wallet_changed.connect(_wallet_changed)
	# Legacy callers emit aggregate signals directly; never display their values.
	Game.gold_changed.connect(func(_count): refresh())
	Game.honey_changed.connect(func(_count,_total): refresh())
	refresh()

func _counter(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",20)
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_outline_color",Color(0.1,0.08,0.15))
	label.add_theme_constant_override("outline_size",4)
	add_child(label)
	return label

func set_seat(slot: int, is_guest: bool) -> void:
	owner_slot = slot
	guest = is_guest
	refresh()

func set_map(found: int) -> void:
	_found = found
	refresh()

func _wallet_changed(slot: int) -> void:
	if slot == owner_slot:
		refresh()

func refresh() -> void:
	if not is_instance_valid(gold_label):
		return
	var assigned := owner_slot >= 1 and owner_slot <= 5
	gold_label.text = "Gold  %s" % (str(Game.gold_for(owner_slot)) if assigned else "—")
	honey_label.text = "Honey  %s" % (str(Game.honey_for(owner_slot)) if assigned else "—")
	# LAN syncs individual wallets, not entire campaign clues.
	map_label.visible = not guest
	map_label.text = "Map  %d / %d" % [_found,_parts]
