extends RefCounted
## Three Lantern City's ground (docs/three-lantern-city.md; docs/WORLD_ROUTE.md, stop 7; assets/concept_atlas has only the idea of it). A river goes into the rock up in the Spires and comes
## out again here, summer and winter equally cold, and never freezes. Whoever found that out first had honey with them. They're still brewing.
##
## From its pool (POOL) the river goes over the edge into the basin, down through the middle of town between its quays (RIVER) and out under the wall, to the falls at the camp below (falls_land.gd).
## On its left bank lie the market (as high as MAIN there), over that Paper Street (PAPER) and at the very top the park round the spring (SPRING). On its right bank, over the stone bridge, the
## brewers (BREW), and over them the upper town (LANE, UPPER) with the temple on its rock (TEMPLE), from where you see all the way down to where you've come from.
## MAIN goes through all of it: in by the East Gate, out by the west one, to Lantern Pass.
##
## It's cut out of the high mountain (tools/land/open_mountain.gd leaves it open for us) and comes to meet it, and Two Falls Camp, at its edges.

const BOX := Rect2(-60, -432, 224, 178)
const EDGE := [Vector2(-56.0, -306.4), Vector2(-57.0, -330.0), Vector2(-56.4, -352.0), Vector2(-57.4, -376.0), Vector2(-55.0, -396.0), Vector2(-56.0, -409.4), Vector2(-47.0, -411.0), Vector2(-42.0, -420.4), Vector2(-30.0, -421.6), Vector2(-26.4, -419.4), Vector2(-20.0, -419.4), Vector2(-16.0, -421.6), Vector2(-9.0, -420.6), Vector2(-3.0, -420.0), Vector2(12.0, -424.0), Vector2(20.0, -429.6), Vector2(40.0, -430.6), Vector2(62.0, -429.6),
	Vector2(84.0, -430.6), Vector2(106.0, -429.6), Vector2(126.0, -428.0), Vector2(127.6, -412.0), Vector2(126.4, -398.0), Vector2(122.4, -390.0), Vector2(121.8, -374.0), Vector2(123.0, -361.0), Vector2(131.0, -354.6), Vector2(144.0, -352.4), Vector2(159.0, -351.0), Vector2(160.6, -334.0), Vector2(160.8, -316.0), Vector2(158.0, -300.0), Vector2(155.0, -284.0),
	Vector2(149.0, -271.0), Vector2(136.0, -262.0), Vector2(120.0, -257.0), Vector2(103.4, -257.6), Vector2(105.0, -267.0), Vector2(105.0, -283.2), Vector2(98.2, -286.4), Vector2(86.6, -284.5), Vector2(74.6, -290.5), Vector2(64.8, -299.6), Vector2(40.9, -301.0), Vector2(30.0, -296.4), Vector2(23.0, -299.0), Vector2(12.0, -307.0), Vector2(-20.0, -305.6)]
const SNOW := 0.36                    # (as deep as it lies on the level: works.gd puts it on top afterwards)
## The road up from Two Falls Camp, and the main street from gate to gate; the other streets; and how high each of them is.
const ROAD := [Vector3(109.0, 32.3, -280.4), Vector3(119.0, 33.7, -284.4), Vector3(130.0, 35.4, -290.6), Vector3(140.0, 37.6, -299.0), Vector3(147.4, 40.0, -310.4), Vector3(150.4, 42.2, -322.0), Vector3(149.0, 43.7, -332.6), Vector3(141.6, 45.0, -338.2), Vector3(134.0, 46.0, -338.6), Vector3(128.0, 46.6, -338.0)]
const PIRATES := [Vector3(149.0, 43.7, -332.6), Vector3(152.0, 45.5, -336.9), Vector3(156.0, 47.1, -337.0), Vector3(160.6, 47.1, -334.4)]      # (from there on it's planks: pirate_cat_docks.gd, SWITCHBACK)
const MAIN := [Vector3(128.0, 46.6, -338.0), Vector3(118.0, 47.7, -336.8), Vector3(108.0, 48.6, -335.0), Vector3(98.0, 49.0, -335.0), Vector3(89.6, 49.0, -337.6), Vector3(80.0, 49.2, -340.9), Vector3(71.0, 49.7, -344.4), Vector3(63.0, 50.2, -346.0), Vector3(58.4, 50.4, -345.6), Vector3(41.6, 52.8, -344.4), Vector3(35.0, 53.6, -345.6),
	Vector3(28.0, 54.4, -349.0), Vector3(21.0, 55.7, -354.4), Vector3(14.0, 57.4, -360.0), Vector3(8.0, 59.3, -364.6), Vector3(3.0, 61.0, -370.4), Vector3(0.6, 62.0, -377.0), Vector3(1.2, 62.5, -384.6), Vector3(-3.0, 63.2, -391.6), Vector3(-10.0, 64.4, -396.6), Vector3(-20.0, 66.0, -399.8), Vector3(-31.0, 67.2, -401.6), Vector3(-42.0, 67.6, -402.4), Vector3(-55.0, 67.2, -404.4)]
const PAPER := [Vector3(94.0, 49.1, -351.0), Vector3(98.4, 50.0, -357.0), Vector3(103.4, 51.5, -362.0), Vector3(106.4, 53.0, -368.0), Vector3(103.4, 53.6, -374.0), Vector3(96.0, 53.6, -376.8), Vector3(86.0, 53.6, -376.2), Vector3(77.0, 53.5, -373.8), Vector3(70.4, 53.2, -369.0), Vector3(67.0, 52.2, -362.0), Vector3(66.0, 51.0, -354.6), Vector3(66.0, 50.1, -347.0)]
const STEPS := [Vector3(98.6, 53.6, -378.0), Vector3(99.8, 54.6, -382.0), Vector3(97.8, 57.6, -387.4), Vector3(94.4, 60.7, -392.2), Vector3(92.2, 61.7, -396.6), Vector3(91.8, 61.8, -400.4)]
const SPRING := [Vector3(116.0, 63.6, -413.0), Vector3(108.0, 62.9, -407.4), Vector3(98.0, 62.1, -403.0), Vector3(88.0, 61.7, -400.8), Vector3(78.0, 61.7, -400.4), Vector3(69.0, 61.9, -400.2), Vector3(52.0, 62.0, -398.8), Vector3(44.0, 62.1, -398.6), Vector3(36.0, 62.2, -397.4), Vector3(27.0, 62.4, -395.0), Vector3(18.0, 62.6, -392.4), Vector3(9.4, 62.7, -391.8), Vector3(3.8, 62.7, -389.4), Vector3(0.2, 62.65, -386.3)]
const CLIFF := [Vector3(1.4, 62.4, -383.0), Vector3(10.0, 62.2, -379.6), Vector3(20.0, 62.1, -377.0), Vector3(29.0, 62.0, -374.0), Vector3(35.0, 62.0, -368.4)]
const LANE := [Vector3(0.6, 62.0, -377.0), Vector3(-4.6, 62.0, -368.0), Vector3(-6.2, 62.0, -356.0), Vector3(-5.6, 62.0, -344.0), Vector3(-2.4, 62.0, -333.0), Vector3(0.0, 62.0, -326.0)]
const UPPER := [Vector3(-4.6, 62.0, -368.0), Vector3(-16.0, 62.5, -369.0), Vector3(-28.0, 63.4, -372.6), Vector3(-35.6, 64.8, -380.0), Vector3(-36.0, 66.3, -390.0), Vector3(-32.0, 67.2, -401.0)]
const BREW := [Vector3(31.0, 54.0, -347.4), Vector3(28.8, 54.0, -339.0), Vector3(27.6, 54.0, -329.0), Vector3(30.0, 54.0, -319.6)]
const BACK_STAIRS := [Vector3(23.6, 54.0, -321.4), Vector3(18.4, 55.8, -319.6), Vector3(12.0, 59.2, -320.2), Vector3(6.4, 61.7, -322.6), Vector3(1.6, 62.0, -326.0)]
const TEMPLE_STAIRS := [Vector3(-6.0, 62.0, -342.4), Vector3(-8.8, 62.3, -342.2), Vector3(-17.6, 67.0, -341.5), Vector3(-25.0, 67.05, -341.2)]
const TEMPLE := 67.0
const CHEEKS := [Vector3(18.0, 62.6, -392.4), Vector3(23.0, 63.2, -398.6), Vector3(26.2, 64.4, -407.0), Vector3(25.6, 66.2, -418.0), Vector3(28.6, 67.8, -426.0), Vector3(31.6, 68.8, -430.4)]
const FOREST := [[Vector3(-40.0, 67.6, -402.2), Vector3(-43.6, 67.3, -406.0), Vector3(-46.6, 67.5, -410.0)], [Vector3(-13.0, 64.9, -398.0), Vector3(-10.4, 66.8, -405.4), Vector3(-9.0, 68.3, -411.0), Vector3(-7.6, 70.0, -416.0)]]      # (to the monks: snow_city_plan.gd, FOREST_ROUTE)
## The river: how high the water stands along it. It comes out of the rock, fills its pool, goes over the lip and is a town river from there to the wall.
const RIVER := [Vector3(61.4, 61.3, -403.0), Vector3(60.2, 61.2, -397.4), Vector3(59.4, 61.1, -394.0), Vector3(58.4, 48.4, -390.6), Vector3(56.8, 48.3, -384.0), Vector3(53.6, 48.0, -375.0), Vector3(51.0, 47.5, -366.0), Vector3(50.0, 47.0, -356.0), Vector3(50.0, 46.5, -345.0), Vector3(49.0, 45.9, -334.0),
	Vector3(49.4, 45.2, -323.0), Vector3(50.8, 44.6, -313.0), Vector3(50.2, 43.9, -305.2)]      # (from there on it's falls_land.gd's: COURSE)
const LIP := Vector3(59.4, 61.1, -394.0)
const POOL := [Vector2(56.4, -400.4), Vector2(53.0, -404.0), Vector2(52.4, -408.6), Vector2(55.0, -412.6), Vector2(59.0, -414.4), Vector2(65.4, -414.6), Vector2(70.0, -412.4), Vector2(72.0, -408.4), Vector2(70.4, -404.2), Vector2(66.0, -401.0)]
const POOL_Y := 61.3
const BASIN := Vector3(57.0, 7.4, -385.6)               # (x, how far round, z)
## What's level: [the way it's as high as, its outline, how it goes up at the back: "wall" (somebody's built one) or "rock", how far down it goes in front before it's a cliff]
const FLOORS := [
	[MAIN, [Vector2(133.0, -352.0), Vector2(124.0, -353.6), Vector2(113.0, -357.4), Vector2(107.0, -357.0), Vector2(102.4, -354.0), Vector2(98.0, -357.2), Vector2(90.0, -358.4), Vector2(78.0, -357.6), Vector2(70.0, -356.0), Vector2(58.0, -357.0), Vector2(56.4, -346.0), Vector2(55.6, -334.0), Vector2(56.0, -323.0), Vector2(57.6, -314.0), Vector2(64.0, -309.0), Vector2(78.0, -308.6), Vector2(98.0, -310.0), Vector2(116.0, -314.6), Vector2(127.0, -322.0), Vector2(133.0, -326.0)], "wall"],
	[PAPER, [Vector2(118.0, -390.0), Vector2(110.0, -391.6), Vector2(96.0, -388.4), Vector2(84.0, -390.0), Vector2(74.0, -388.0), Vector2(66.6, -383.0), Vector2(62.0, -376.0), Vector2(59.4, -366.0), Vector2(58.0, -354.0), Vector2(69.0, -354.0), Vector2(73.0, -361.4), Vector2(84.0, -362.4), Vector2(93.6, -361.4), Vector2(101.0, -363.6), Vector2(108.0, -361.4), Vector2(118.0, -361.0)], "rock"],
	[SPRING, [Vector2(123.4, -424.0), Vector2(110.0, -425.0), Vector2(100.0, -418.0), Vector2(88.0, -414.6), Vector2(78.0, -416.0), Vector2(70.0, -416.6), Vector2(56.0, -416.4), Vector2(46.0, -412.0), Vector2(34.0, -409.0), Vector2(30.0, -402.0), Vector2(16.0, -398.0), Vector2(4.6, -395.4), Vector2(2.0, -389.0), Vector2(8.0, -384.0), Vector2(20.0, -384.0), Vector2(32.0, -386.0), Vector2(43.0, -389.6), Vector2(54.0, -393.6), Vector2(66.0, -393.8), Vector2(80.0, -394.6), Vector2(94.0, -395.0), Vector2(108.0, -396.4), Vector2(123.4, -396.0)], "rock"],
	[BREW, [Vector2(43.6, -354.0), Vector2(34.0, -354.0), Vector2(26.0, -356.0), Vector2(18.0, -351.6), Vector2(13.6, -343.0), Vector2(13.0, -330.0), Vector2(17.0, -322.6), Vector2(20.0, -315.0), Vector2(30.0, -311.6), Vector2(41.0, -312.6), Vector2(43.6, -324.0), Vector2(43.0, -336.0)], "rock"],
	[CLIFF, [Vector2(43.4, -390.0), Vector2(30.0, -387.0), Vector2(10.0, -386.0), Vector2(4.0, -384.0), Vector2(6.0, -372.0), Vector2(14.0, -367.6), Vector2(24.0, -363.0), Vector2(33.0, -360.0), Vector2(41.0, -360.0), Vector2(44.4, -368.0), Vector2(46.6, -378.0)], "rock"],
	[LANE, [Vector2(6.6, -372.0), Vector2(3.0, -366.0), Vector2(6.0, -356.0), Vector2(8.0, -344.0), Vector2(8.6, -330.0), Vector2(8.0, -319.0), Vector2(0.0, -316.6), Vector2(-12.0, -317.6), Vector2(-14.4, -326.0), Vector2(-15.4, -340.0), Vector2(-15.0, -356.0), Vector2(-16.0, -366.0), Vector2(-14.0, -374.0), Vector2(-4.0, -380.0)], "rock"],
	[UPPER, [Vector2(-10.0, -380.0), Vector2(-14.0, -390.0), Vector2(-26.0, -396.0), Vector2(-40.0, -400.0), Vector2(-47.0, -394.0), Vector2(-48.6, -380.0), Vector2(-47.4, -364.0), Vector2(-34.0, -361.6), Vector2(-16.0, -361.0), Vector2(-10.0, -364.0)], "rock"],
	[[Vector3(-46, TEMPLE, -340), Vector3(-19, TEMPLE, -340)], [Vector2(-18.6, -357.0), Vector2(-34.0, -358.0), Vector2(-46.6, -356.6), Vector2(-47.6, -340.0), Vector2(-46.0, -322.6), Vector2(-34.0, -319.6), Vector2(-20.0, -320.6), Vector2(-18.2, -334.0)], "rock"],
	[ROAD, [Vector2(106.0, -276.0), Vector2(118.0, -278.6), Vector2(133.0, -284.0), Vector2(147.0, -294.6), Vector2(155.0, -308.0), Vector2(157.6, -324.0), Vector2(157.0, -346.0), Vector2(142.0, -349.0), Vector2(128.0, -350.0), Vector2(128.0, -327.0), Vector2(141.0, -329.0), Vector2(143.8, -318.0), Vector2(140.0, -308.0), Vector2(132.0, -300.4), Vector2(121.0, -293.4), Vector2(108.0, -287.4), Vector2(102.0, -287.0)], "rock"]]
## The main street goes up through the middle of them, and over what's between: how far to each side of it it's level.
const THROUGH := [[MAIN, 6.4], [PAPER, 4.4], [ROAD, 4.6]]
## What's paved or trodden: [the way, half as wide]. Where the river is there's a bridge (city_town.gd), so there's nothing of it there.
static var STREETS := [[MAIN.slice(0, 9), 3.9], [MAIN.slice(9), 3.7], [PAPER, 2.7], [SPRING.slice(0, 6), 2.4], [SPRING.slice(6), 2.4], [CLIFF, 1.9], [LANE, 2.6], [UPPER, 2.4], [BREW, 2.6], [FOREST[0], 1.6], [FOREST[1], 1.6]]
const HOW := {"snow": 0.86, "cold": 0.95, "green": 0.12, "wet": 0.0, "mud": 0.0, "water": 0.0}      # what it's like here (Two Falls Camp's: they're neighbours)
## The mountain round it, every 8 m from (-64, -436), as it was; what's inside us doesn't count.
const MASSIF := [
	[72, 73, 73, 73, 74, 74, 75, 74, 71, 68, 70, 71, 71, 71, 73, 74, 75, 75, 74, 72, 71, 70, 68, 66, 64, 64, 71, 76, 84, 85], [69, 71, 72, 72, 73, 73, 73, 72, 69, 67, 68, 68, 69, 70, 72, 73, 74, 72, 70, 69, 68, 67, 67, 66, 62, 57, 61, 63, 69, 68], [69, 69, 69, 71, 70, 72, 70, 71, 67, 66, 66, 66, 67, 69, 70, 74, 76, 74, 68, 66, 66, 66, 66, 66, 63, 56, 52, 52, 62, 50],
	[69, 68, 68, 70, 70, 70, 70, 68, 66, 66, 66, 64, 64, 64, 65, 67, 68, 68, 64, 64, 65, 66, 66, 66, 64, 57, 52, 48, 50, 38], [69, 68, 67, 70, 70, 70, 70, 66, 66, 66, 66, 62, 62, 63, 64, 64, 63, 63, 62, 62, 64, 65, 65, 66, 63, 56, 51, 44, 41, 27], [70, 71, 69, 69, 68, 67, 66, 65, 64, 62, 61, 60, 61, 62, 63, 63, 63, 62, 60, 61, 62, 62, 61, 62, 59, 53, 48, 38, 37, 27],
	[71, 70, 69, 69, 67, 67, 66, 64, 65, 67, 63, 59, 59, 59, 59, 59, 59, 58, 57, 58, 55, 50, 56, 55, 54, 51, 44, 36, 27, 24], [65, 64, 65, 65, 65, 65, 64, 63, 64, 66, 63, 59, 58, 57, 57, 56, 56, 55, 55, 54, 51, 44, 52, 53, 51, 50, 45, 36, 25, 22], [57, 58, 62, 65, 64, 64, 63, 63, 62, 62, 60, 59, 57, 57, 57, 56, 56, 55, 54, 53, 52, 51, 52, 50, 49, 49, 46, 39, 32, 26],
	[52, 54, 62, 64, 63, 62, 62, 62, 62, 62, 60, 59, 57, 56, 56, 55, 54, 55, 53, 52, 51, 51, 50, 50, 49, 47, 45, 40, 33, 29], [48, 49, 58, 63, 62, 62, 62, 62, 62, 60, 59, 57, 55, 55, 54, 53, 52, 51, 51, 50, 50, 50, 50, 49, 48, 48, 45, 39, 36, 34], [45, 42, 50, 62, 62, 62, 62, 62, 61, 60, 59, 56, 55, 55, 54, 53, 52, 50, 50, 49, 49, 49, 50, 49, 47, 47, 47, 45, 43, 41],
	[44, 39, 47, 61, 62, 62, 62, 62, 61, 61, 59, 54, 54, 54, 54, 54, 52, 49, 49, 49, 49, 49, 49, 49, 47, 46, 45, 46, 46, 42], [47, 43, 48, 61, 62, 62, 62, 62, 61, 60, 58, 55, 54, 54, 54, 54, 52, 49, 49, 49, 49, 49, 49, 49, 49, 48, 44, 44, 46, 44], [50, 46, 51, 61, 62, 62, 62, 61, 61, 60, 58, 56, 55, 54, 54, 54, 52, 49, 49, 49, 49, 49, 49, 49, 51, 49, 42, 45, 46, 43],
	[49, 48, 51, 53, 51, 50, 49, 50, 53, 54, 53, 54, 53, 53, 53, 53, 51, 50, 49, 48, 48, 48, 48, 48, 50, 44, 41, 46, 42, 36], [47, 47, 47, 44, 37, 35, 37, 39, 45, 48, 48, 50, 47, 46, 48, 48, 49, 47, 43, 40, 39, 44, 46, 47, 47, 40, 40, 43, 38, 29], [46, 45, 42, 39, 33, 36, 39, 39, 44, 47, 48, 49, 48, 47, 46, 44, 42, 40, 38, 39, 40, 44, 48, 48, 42, 37, 39, 41, 36, 24],
	[45, 43, 39, 33, 30, 35, 39, 39, 42, 44, 44, 45, 46, 45, 43, 41, 39, 38, 39, 40, 41, 44, 47, 41, 36, 38, 40, 40, 34, 21], [46, 43, 39, 34, 31, 36, 39, 40, 40, 41, 41, 40, 40, 41, 41, 40, 39, 38, 39, 39, 38, 36, 35, 35, 38, 43, 44, 41, 36, 28], [49, 47, 44, 41, 39, 40, 40, 41, 41, 40, 37, 35, 34, 36, 40, 41, 40, 38, 37, 34, 32, 33, 39, 46, 50, 50, 50, 47, 42, 40],
	[57, 56, 52, 49, 47, 46, 45, 44, 44, 43, 36, 30, 29, 32, 40, 44, 39, 32, 30, 33, 41, 51, 57, 59, 59, 58, 57, 57, 54, 55], [65, 64, 60, 56, 52, 51, 50, 50, 51, 50, 35, 25, 25, 30, 38, 33, 28, 32, 44, 58, 65, 67, 66, 67, 68, 67, 66, 65, 65, 66], [71, 69, 66, 61, 56, 55, 55, 56, 56, 54, 36, 22, 22, 27, 28, 29, 43, 62, 72, 75, 75, 75, 74, 74, 75, 76, 75, 73, 73, 73]]


const FILE := "res://assets/land/three_lantern_city.res"
static var _land
static var _boxes := []
static var _peak := PackedFloat32Array()
const HIGH := "res://assets/land/high_mountain.res"
const FROM := Vector2(-460.0, -1120.0)          # (the first of its points; every 2 m from there, 401 of them across)
const FALLS := preload("res://scripts/world/falls_land.gd")


static func order() -> Dictionary:
	return {"form": _form, "high": 1.0, "at": BOX.get_center(), "size": BOX.size, "seed": 97, "step": 1.0, "frozen": 0.12, "wear": 0.0, "blocky": 0.5, "meets": _meets,
		"place": HOW, "climate": true, "snow_line": 0.0, "mist": 0.0,
		"scatter": {"pine": {"per": 0.006}, "tall pine": {"per": 0.0022}, "crag": false, "spire": false, "willow": false, "blossom": false, "bamboo": false, "fern": false, "reeds": false},
		"floors": bare(), "clear": [],
		"with": [
			{"add": "lake", "shore": POOL, "level": POOL_Y, "deep": 1.9, "ragged": 0.5, "shelf": 2.4, "lip": 4.0},
			{"add": "river", "through": _flat(RIVER), "levels": RIVER.map(func(q): return [Vector2(q.x, q.z), q.y]), "wander": 0.0, "wide": 6.6, "deep": 1.0, "source": 0.8, "frozen": 0.12, "sheets": 0, "step": 0.5, "lip": 4.0, "walls": 11.0, "pool": 2.0},
			_road(ROAD, 4.4, {"lamps": 10.0, "rail": false, "flags": 1, "shrines": 1, "cairns": 1, "banks": 1}), _road(PIRATES, 3.0, false),
			_road(STEPS, 2.4, CUT.merged({"rail": false, "step": 3.2}, true), "stairs", 40.0), _road(BACK_STAIRS, 2.6, CUT, "stairs"), _road(TEMPLE_STAIRS, 5.0, CUT, "stairs"),
			_road(CHEEKS, 3.8, {"lamps": 9.0, "rail": false, "flags": 0, "shrines": 0, "cairns": 1, "banks": 1}),
			{"add": "city streets"},
		] + load("res://scripts/world/city_town.gd").yards()}


const CUT := {"lamps": 0.0, "rail": true, "flags": 0, "shrines": 0, "cairns": 0, "banks": 0, "kerb": 0.0}      # (stairs: real steps, and a rope where there's a drop)


static func _road(line: Array, wide: float, beside_: Variant, kind := "track", sheer := 4.0) -> Dictionary:
	return {"add": "road", "kind": kind, "through": _flat(line), "find": false, "wide": wide, "edge": "", "beside": beside_, "levels": line.map(func(q): return [Vector2(q.x, q.z), q.y]), "ends": [line[0].y, line[-1].y], "steep": 0.62 if kind == "stairs" else 0.32, "fills": sheer, "walls": sheer, "most_fill": 30.0, "most_cut": 30.0}
static func _flat(line: Array) -> Array: return line.map(func(p): return Vector2(p.x, p.z))


## Where nothing should grow: [[where, how far round it], ...]
static func bare() -> Array:
	var out := []
	for q in [[ROAD, 3.4], [MAIN, 5.4], [PAPER, 4.0], [SPRING, 3.6], [CLIFF, 3.0], [LANE, 3.6], [UPPER, 3.4], [BREW, 3.6], [STEPS, 2.4], [BACK_STAIRS, 2.4], [TEMPLE_STAIRS, 3.6], [CHEEKS, 2.6], [FOREST[0], 2.4], [FOREST[1], 2.4], [PIRATES, 2.4]]:
		for i in q[0].size() - 1:
			for k in 4: out.append([Vector2(q[0][i].x, q[0][i].z).lerp(Vector2(q[0][i + 1].x, q[0][i + 1].z), k / 4.0), q[1]])
	for way in small_ways(): for q: Vector3 in way[0]: out.append([Vector2(q.x, q.z), way[1] * 3.4])
	out.append([Vector2(62.0, -415.6), 5.0]); out.append([Vector2(78.0, -389.6), 6.5]); for q in [[Vector2(27.9, -356.6), 5.4], [Vector2(28.0, -351.8), 3.2], [Vector2(23.4, -357.8), 3.4], [Vector2(24.0, -361.6), 3.4]]: out.append(q)      # (and the barrel chain)
	return out + load("res://scripts/world/city_town.gd").plots()


static func land():
	if _land == null: _land = load(FILE).land() if ResourceLoader.exists(FILE) else planned()
	return _land


## The same, worked out from scratch: a quarter of a minute (tools/land/bake_big_city.gd does it, and keeps it in FILE).
static func planned():
	var maker = load("res://scripts/land/land_maker.gd"); maker.register("city streets", _streets, 45); return maker.plan(order())


## The rock, the water, the snow and the trees, ready to be put up.
static func put_up() -> Node3D:
	var root: Node3D = load(FILE).build() if ResourceLoader.exists(FILE) else land().build(); root.name = "CityLand"; return root


## What the file was made from: if this has changed since, it's out of date.
static func made_of() -> String: return (FileAccess.get_file_as_string("res://scripts/world/city_land.gd") + str(bare()) + str(small_ways()) + str(load("res://scripts/world/city_sights.gd").HIGH) + str(load("res://scripts/world/city_sights.gd").LIFT) + str(load("res://scripts/world/city_town.gd").yards())).md5_text()


## The streets, all in one go: level across, a little higher in the middle, and what's beside them is dug or filled to suit.
static func _streets(land_, _f: Dictionary) -> void:
	var g = land_.g; var road: PackedFloat32Array = g.layer("road"); var kept: PackedFloat32Array = g.layer("kept"); var green: PackedFloat32Array = g.layer("green"); var wet: PackedFloat32Array = g.layer("wet"); var boxes := STREETS.map(func(q): return _box(_flat(q[0])).grow(q[1] + 4.0))
	for k in g.h.size():
		var p: Vector2 = g.spot(k); var near := INF; var y := 0.0; var half := 0.0; var on := 0.0; var sum := 0.0
		for i in STREETS.size():
			if not boxes[i].has_point(p): continue
			var by := beside(STREETS[i][0], p); var off: float = by.x - STREETS[i][1]; if off < near: near = off; half = STREETS[i][1]; on = by.x
			if off < 1.5: var much := smoothstep(1.5, -1.0, off) + 0.001; y += by.y * much; sum += much      # (where two of them meet they agree on something in between)
		if sum <= 0.0 or wet[k] > 0.9: continue
		y /= sum; var t := maxf(near - 0.3, 0.0); road[k] = maxf(road[k], smoothstep(0.5, -0.5, near)); kept[k] = maxf(kept[k], smoothstep(1.4, 0.5, near)); if near < 0.0: green[k] = 0.0
		g.h[k] = y + 0.06 * maxf(1.0 - on / half, 0.0) if t <= 0.0 else lerpf(clampf(g.h[k], y - 4.0 * t, y + 4.0 * t), g.h[k], smoothstep(0.8, 1.5, near))
	# Barrel Alley, and the ways to the high bridge: narrow, swept, and level across
	for way in small_ways():
		var line: Array = way[0]; var half: float = way[1]; var about := _box(_flat(line)).grow(half + 2.5)
		for k in g.h.size():
			var p: Vector2 = g.spot(k); if not about.has_point(p): continue
			var by := beside(line, p); var off: float = by.x - half; if off < 0.6: g.h[k] = lerpf(by.y, g.h[k], smoothstep(-0.1, 0.6, off))
			kept[k] = maxf(kept[k], smoothstep(1.0, 0.0, off)); road[k] = maxf(road[k], smoothstep(0.4, -0.4, off))
	# in front of the houses on the cliff there's no cliff, or nobody would see out; and nothing comes up through their fourth floor
	for h in load("res://scripts/world/city_town.gd").HUNG:
		var turn := deg_to_rad(h[2]); var side := Vector2(cos(turn), -sin(turn)); var out := Vector2(sin(turn), cos(turn))
		for k in g.h.size():
			var d: Vector2 = g.spot(k) - h[1]; if d.length_squared() > 200.0: continue
			var x := absf(d.dot(side)); var z := d.dot(out)
			if z > -0.9 and z < 9.0: g.h[k] = minf(g.h[k], 50.9 + maxf(x - 6.7, 0.0) * 4.0)
			elif z > -3.9 and x < 5.5: g.h[k] = minf(g.h[k], 61.5)
	# and under the high bridge there's air from the first plank on
	var high: Array = load("res://scripts/world/city_sights.gd").HIGH; var from := Vector2(high[0].x, high[0].z); var over := (Vector2(high[1].x, high[1].z) - from).normalized()
	for k in g.h.size():
		var d: Vector2 = g.spot(k) - from; var along := d.dot(over); if along > 0.9 and along < 9.0 and absf(d.cross(over)) < 2.2: g.h[k] = minf(g.h[k], 61.0 - minf(along, 4.0) * 0.45)
	# the water lift stands in a slot in the hill: level at the bottom, level at the top, and a wall between
	var sights = load("res://scripts/world/city_sights.gd"); var lift: Vector3 = sights.LIFT; var upper: float = lift.y + sights.LIFT_UP
	for k in g.h.size():
		var d: Vector2 = g.spot(k) - Vector2(lift.x, lift.z); if d.x < -9.0 or d.x > 11.0 or d.y < -11.0 or d.y > 7.0: continue
		var side := maxf(-3.7 - d.x, d.x - 5.0)
		if d.y > -2.5: g.h[k] = lerpf(minf(g.h[k], lift.y - 0.28 + maxf(side, 0.0) * 5.0), g.h[k], smoothstep(3.6, 6.6, d.y)); kept[k] = maxf(kept[k], smoothstep(1.0, 0.0, side) * smoothstep(5.0, 3.0, d.y))
		else: g.h[k] = lerpf(upper - 0.02, g.h[k], maxf(smoothstep(0.6, 4.0, side), smoothstep(-6.0, -10.0, d.y)))
	# where the river comes out: deep between the bars, and the hill comes down over it as far as the arch
	for k in g.h.size():
		var p: Vector2 = g.spot(k); var x := absf(p.x - 62.0); if x > 9.0 or p.y > -410.0 or p.y < -424.0: continue
		if x < 2.1 and p.y > -414.0: g.h[k] = minf(g.h[k], 59.5)
		else: g.h[k] = lerpf(g.h[k], maxf(g.h[k], 64.9 - maxf(x - 3.0, 0.0) * 1.1), smoothstep(-413.5, -414.5, p.y) if x < 3.4 else smoothstep(-413.0, -416.5, p.y))


## [[line, half as wide], ...]
static func small_ways() -> Array:
	var high: Array = load("res://scripts/world/city_sights.gd").TO_HIGH; var lift_: Array = load("res://scripts/world/city_sights.gd").TO_LIFT
	return [[load("res://scripts/world/city_yard.gd").ALLEY, 1.6], [lift_[0], 1.0], [lift_[1], 1.2], [high[0], 1.2], [high[1] + [Vector3(42.0, 61.9, -378.0), Vector3(45.6, 61.9, -377.0)], 1.8], [load("res://scripts/world/city_town.gd").BACK_WAY, 1.0]]



static func ground_y(x: float, z: float) -> float: return land().height(x, z)
static func covers(x: float, z: float) -> bool: return BOX.has_point(Vector2(x, z)) and rim(Vector2(x, z)) > 1.6
static func rim(p: Vector2) -> float: return _farm()._in(EDGE, p)
static func _farm(): return load("res://scripts/world/farm_land.gd")
static func crag(far: float, p: Vector2, tall: float, deep: float) -> float: return load("res://scripts/world/jade_land.gd").crag(far, p, tall, deep)
static func lumps(p: Vector2) -> float: return load("res://scripts/world/bog_land.gd").lumps(p + Vector2(3300, 1500))
static func beside(line: Array, p: Vector2) -> Vector3: return load("res://scripts/world/canyon_land.gd").beside(line, p)


## The high mountain's own ground, as it was sculpted, whatever's been opened in it since.
static func mountain(x: float, z: float) -> float:
	if _peak.is_empty():
		var it: Resource = load(HIGH); _peak = it.h; var before: Dictionary = it.notes.get("before", {})
		if not before.is_empty(): _peak = _peak.duplicate()
		for was: Dictionary in before.values():
			for k in was.h.size(): _peak[(was.at.y + k / was.w) * 401 + was.at.x + k % was.w] = was.h[k]
	var fx := (x - FROM.x) * 0.5; var fz := (z - FROM.y) * 0.5; var i := int(fx); var j := int(fz); var s := fx - i; var t := fz - j; var o := j * 401 + i
	return _peak[o] + (_peak[o + 1] - _peak[o]) * s + (_peak[o + 401] - _peak[o]) * t if s + t <= 1.0 else _peak[o + 402] + (_peak[o + 401] - _peak[o + 402]) * (1.0 - s) + (_peak[o + 1] - _peak[o + 402]) * (1.0 - t)


static func massif(p: Vector2) -> float:
	var q := ((p - Vector2(-64.0, -436.0)) / 8.0).clamp(Vector2.ZERO, Vector2(28.999, 22.999)); var i := int(q.x); var j := int(q.y); var s := q.x - i; var t := q.y - j
	return lerpf(lerpf(MASSIF[j][i], MASSIF[j][i + 1], s), lerpf(MASSIF[j + 1][i], MASSIF[j + 1][i + 1], s), t) + 2.6 * lumps(p * 0.055) + 1.2 * lumps(p * 0.14)


static func _form(q: Vector2, _half: Vector2, _n) -> float:
	var p := q + BOX.get_center(); var farm = _farm(); var y := massif(p); var soft := lumps(p * 0.055) * 0.6 + lumps(p * 0.15) * 0.3; var on := []
	if _boxes.is_empty(): for f in FLOORS: _boxes.append(_box(f[1]).grow(22.0))
	for i in FLOORS.size():                                                 # first everything's filled up to where it has to be, and drops off round that,
		if not _boxes[i].has_point(p): continue
		var far: float = -farm._in(FLOORS[i][1], p) + (0.0 if FLOORS[i][2] == "wall" else 1.5 * lumps(p * 0.11 + Vector2(i * 9.0, 4.0)) + 0.6 * lumps(p * 0.31)); if far > 20.0: continue
		var top: float = beside(FLOORS[i][0], p).y - SNOW + 0.10 * soft; on.append([far, top, FLOORS[i][2]]); y = maxf(y, top - (0.0 if far <= 0.0 else crag(far + 0.6, p, 30.0, 11.0) + 0.5 * far))
	for o in on:                                                            # and then it's cut down to it, and goes up behind
		y = minf(y, o[1] + (14.0 * smoothstep(0.1, 1.3, o[0]) if o[2] == "wall" else crag(o[0], p, 26.0, 6.5) + maxf(o[0], 0.0) * 0.4) if o[0] > 0.0 else o[1])
	for w in THROUGH: var by := beside(w[0], p); if by.x < w[1] + 3.0: y = lerpf(by.y - SNOW, y, smoothstep(w[1], w[1] + 3.0, by.x))
	var line := beside(RIVER, p)
	if line.x < 24.0:                                                       # the river: quays in town, rock where the upper town hangs over it
		var pool := p.distance_to(Vector2(BASIN.x, BASIN.z)) - BASIN.y; var off := line.x - 4.7 if p.y > -391.0 else 99.0; if p.y > -393.4: off = minf(off, pool)
		if off < 14.0: var sheer := maxf(off, 0.0) * 9.0; y = minf(y, minf(line.y, 48.3) - 0.8 + (sheer if line.z < 0.0 and p.y > -388.0 else crag(off + 0.5, p, 30.0, 5.5) + maxf(off, 0.0) * 1.2))
	return y


static func _box(line: Array) -> Rect2:
	var out := Rect2(line[0], Vector2.ZERO)
	for p in line: out = out.expand(p)
	return out


## Level with the high mountain all round, and with Two Falls Camp's back wall. In underneath them at the very edge.
static func _meets(p: Vector2) -> Vector2:
	var far := rim(p); var tucked := lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, far)); var next := 0.0; var share := 0.0
	var in_: float = FALLS.rim(p) if p.y > -308.0 and p.x < 110.0 else -INF
	if in_ > -0.9: var much := smoothstep(-0.9, 1.2, in_); next += much * (FALLS.ground_y(p.x, p.y) - lerpf(-0.7, 0.04, smoothstep(0.0, 1.8, in_)) + tucked - 0.05 * smoothstep(1.3, 1.9, in_) - 0.8 * smoothstep(2.4, 3.4, in_)); share += much
	if far < 7.0 and share < 0.999:
		var up := (1.0 - smoothstep(3.1, 7.0, far)) * (1.0 - share); var them := mountain(p.x, p.y); if p.y < -404.0 and p.x < -8.0 and p.x > -44.0: them = lerpf(them, maxf(them, massif(p)), smoothstep(1.7, 3.4, far))      # (there was a hole there, right by the road)
		if p.y > -312.0 and p.y < -290.0: up *= smoothstep(4.4, 8.4, absf(p.x - 50.0))                    # (the river goes out there)
		next += (them + tucked) * up; share += up
	return Vector2(next / share, minf(share, 1.0)) if share > 0.001 else Vector2.ZERO
