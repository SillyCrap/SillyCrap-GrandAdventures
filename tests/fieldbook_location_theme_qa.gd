extends SceneTree
## Native classification/cache checks; does not build the mountain or discover
## anything. Uses the production ExplorationMap and its authored coordinates.
const BOOK := preload("res://scripts/pause_fieldbook.gd")
const ESTATE := preload("res://scripts/scary_mansion_plan.gd")
const ROYAL := preload("res://scripts/bee_latis_path.gd")
var passes := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, message: String) -> void:
	if ok:
		passes += 1
		print("PASS ", message)
	else:
		failures += 1
		push_error(message)

func run() -> void:
	var chart := ExplorationMap.new()
	var estate_roof := ESTATE.CENTER + Vector3.UP * 24.0
	expect(chart.decorative_site(1, estate_roof) == "", "uncharted estate is not revealed by appearance")
	chart._seen = {"lantern_town":true,"haunted_mansion":true,"honey_bog":true,"bee_cave":true,"jade_mine":true,"cliffworks":true}
	chart._built = {"haunted_mansion":{}}
	chart._markers = {2:"cliffworks"}
	var discovered := chart._seen.duplicate(true)
	var markers := chart._markers.duplicate(true)
	expect(chart.decorative_site(1, Vector3(-181,-31.4,-91)) == "honey_bog", "physical bog haze, not nearest global landmark")
	expect(chart.decorative_site(1, BeeCavePassage.CHAMBER) == "bee_cave", "physical bee cavern receives honey finish")
	var royal_walk := ROYAL.ORIGIN + (ROYAL.point(50.) + Vector3.UP*1.0).rotated(Vector3.UP,ROYAL.YAW)
	expect(chart.decorative_site(1, royal_walk) == "bee_cave", "known royal walkway remains honey style")
	expect(chart.decorative_site(1, estate_roof) == "haunted_mansion", "upper estate floors remain violet")
	expect(chart.decorative_site(1, ESTATE.CENTER+Vector3.UP*100.) == "", "flying well above estate receives no violet hint")
	expect(chart.decorative_site(1, JadeMine.INSIDE) == "jade_mine", "actual deep mine entry receives jade")
	expect(chart.decorative_site(2, Vector3.ZERO) == "cliffworks" and chart.decorative_site(1, Vector3.ZERO) == "", "independent seat marker fallback")
	expect(chart.decorative_site(2, Vector3(INF,INF,INF)) == "", "invalid position has no geographic finish")
	expect(chart._seen == discovered and chart._markers == markers, "cosmetic classification never changes discoveries or markers")
	expect(BOOK.finish_for_marker("honey_bog") == BOOK.Finish.HONEY and BOOK.finish_for_marker("jade_mine") == BOOK.Finish.JADE and BOOK.finish_for_marker("haunted_mansion") == BOOK.Finish.VIOLET and BOOK.finish_for_marker("") == BOOK.Finish.FROST, "location material mapping")
	var frost := BOOK.book(BOOK.Finish.FROST)
	var amber := BOOK.book(BOOK.Finish.HONEY)
	var green := BOOK.book(BOOK.Finish.JADE)
	var violet := BOOK.book(BOOK.Finish.VIOLET)
	expect(frost.texture != amber.texture and amber.texture != green.texture and green.texture != violet.texture, "different regional textures")
	expect(BOOK.book(BOOK.Finish.HONEY).texture == amber.texture and BOOK.book(BOOK.Finish.JADE).texture == green.texture, "identical finishes reuse immutable textures")
	var same_layout := true
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		same_layout = same_layout and frost.get_content_margin(side) == amber.get_content_margin(side) and frost.get_content_margin(side) == green.get_content_margin(side) and frost.get_content_margin(side) == violet.get_content_margin(side)
	expect(same_layout, "no layout change between finishes")
	for finish in [BOOK.Finish.FROST,BOOK.Finish.HONEY,BOOK.Finish.JADE,BOOK.Finish.VIOLET]:
		var overlay := BOOK._region_rime(finish)
		expect(overlay.get_size() == Vector2i(224,224) and overlay.get_pixel(112,112).a <= .01, "transparent reading area for finish %d"%finish)
	print("FIELDBOOK LOCATION QA ",passes," passed / ",failures," failed")
	quit(0 if failures == 0 else 1)
