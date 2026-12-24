extends RefCounted
## Who's about at Cloud Dock (docs/cloud-dock.md; harbour_folk.gd has the floating harbour's, tread_crane_rat.gd is Ballast). Dockmaster Wu is at lunch. Her porters aren't, and
## each of them carries one box all day. Under the boardwalk live the rest of the family. What they say to whoever's passing goes through folk_heckle.gd like everybody else's.

static func build(folk, _place) -> void:
	_one(folk, "Dockmaster Wu", "ram", 1.1, "ram", 1.0, [
		[Vector3(50.9, 32.0, -54.9), "work", 9.0, -PI * 0.5], [Vector3(50.9, 32.0, -54.9), "idle", 6.0, -PI * 0.5], [Vector3(54.4, 32.0, -62.4), "idle", 3.5, PI], [Vector3(50.9, 32.0, -54.9), "work", 12.0, -PI * 0.5]],
		["I'm at lunch, dear.", "Lunch is from nine till closing.", "Permits? After lunch. Complaints? After that.", "You can't park a goat there.", "The hall? Nobody's in the hall. I'm in the hall. I'm at lunch.", "Is it urgent? Then have some noodles. It'll stop being."])
	_one(folk, "Porter Pak", "rat", 0.95, "rat", 0.9, [
		[Vector3(57.4, 32.0, -69.4), "dock_pickup", 1.25, PI], [Vector3(56.4, 32.0, -76.4), "dock_drop", 1.0, PI * 0.5], [Vector3(57.2, 32.0, -71.4), "idle", 1.9, PI]],
		["Mind your tail. Mind my box. Mostly my box.", "It goes there. Tomorrow it comes back.", "Careful. I'll put that on your timesheet.", "You're standing where I was going to stand."])
	_one(folk, "Porter Tam", "ratkid", 0.6, "rat", 1.4, [
		[Vector3(82.6, 28.4, -76.4), "dock_pickup", 1.4, 0.0], [Vector3(89.0, 28.4, -76.6), "dock_drop", 1.3, PI * 0.5], [Vector3(85.4, 28.4, -77.0), "idle", 3.2, PI]],
		["When I'm big I'm going to be ballast. Like Uncle.", "You smell like upstairs.", "I'm not little. The box is big.", "Bet you can't carry this. Bet I can't either."])
	_one(folk, "Porter Min", "rat", 0.91, "rat", 0.96, [
		[Vector3(82.4, 28.4, -81.0), "dock_pickup", 1.55, PI * 0.5], [Vector3(90.4, 28.4, -81.0), "dock_drop", 1.5, PI * 0.5], [Vector3(85.0, 28.4, -80.6), "idle", 2.2, PI]],
		["Don't stand under the hook. We don't clean under the hook.", "Union rules: dramatic adventuring is unpaid.", "Upstairs people. Always looking for the stairs."])
	_one(folk, "Nim", "rat", 0.91, "rat", 1.02, [
		[Vector3(76.0, 32.0, -75.3), "idle", 5.0, PI], [Vector3(84.0, 32.0, -75.3), "walk", 0.09, 0.0], [Vector3(91.0, 32.0, -75.6), "idle", 9.0, PI], [Vector3(83.0, 32.0, -75.5), "idle", 3.0, -PI * 0.5]],
		["I'm guarding the plank with the hole in it. Somebody has to.", "That's our roof you're walking on.", "Third board from the left owes me money.", "Lovely drop, isn't it? Don't answer it."])
	_one(folk, "Ming", "rat", 1.0, "rat", 0.89, [
		[Vector3(141.0, 33.3, -72.0), "idle", 8.0, -PI * 0.5], [Vector3(145.6, 33.3, -71.4), "idle", 7.0, PI], [Vector3(143.0, 33.3, -73.0), "walk", 0.09, 0.0]],
		["The bridge moves. The island moves. I don't. That's my job.", "Hold the rope. No, the other one. No, that's my tail.", "If you fall off, shout which bit of you we should look for."])
	_one(folk, "Lookout Lu", "gomez", 1.2, "gomez", 1.1, [
		[Vector3(35.6, 35.65, -78.6), "idle", 6.5, PI * 0.75], [Vector3(36.4, 35.65, -80.6), "idle", 4.0, PI]],
		["Dolphin! ...No. Cloud. *hic* Dolphin-shaped cloud.", "I see everything from up here. Twice, after noon.", "Somebody's coming! Oh. It's you. Somebody's here!", "Quiet a moment. ...There. That's one of the big ones, singing."])


static func _one(folk, name_: String, model: String, height: float, voice: String, pitch: float, stops: Array, says: Array) -> void:
	folk._dockhand(name_, model, height, voice, pitch, stops); var n = folk.by_name.get(name_); if n: n.extra["heckles"] = says
