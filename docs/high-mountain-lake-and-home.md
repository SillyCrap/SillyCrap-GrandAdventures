# High Mountain lake and hidden stump home

The lake uses the top-right of the four pockets the owner circled on
the older aerial, on the Spires-to-Frostbite Monastery stretch. The
naturally low bowl holds a roughly 100 × 75 m lake. Its southwest
outlet falls about 6.7 m into a separate plunge pool before disappearing
into a fractured-rock soakaway on the uphill side of the road. The
existing switchbacks, approach to the monastery, mine and rail routes
remain in place. The Glacier River spring is a separate older feature.

A dry branch from the main road climbs to a view of the water. The
suspension bridge spans the southeast throat: lake water lies under
the deck and opens up on its north side, while the falls drop away
to the south. The bridge opens a walk along the west shoreline.
Clusters of snowy pines break up the shore while leaving sightlines
at the crossing. One route explores the eastern shore; another
bends behind the trees into a sheltered snow swamp. Mud and two real
shallow thaw pools sit outside the dry approach. The cottage has a
sturdy doorstep and the muddy verge to the outhouse has short boards. The cottage is not a map pin, automatic
discovery, checkpoint or fast-travel stop. Its exterior includes the
split root stump, warm windows, hand-drawn sign, crooked crescent
outhouse, half-built fence and muddy table with one honey pot. The
old home/base and all existing story state remain untouched.

The real upper lake, cascade and plunge pool join the existing water
contact registry. The vertical parts still don't count as a standing
surface. The scope does not include swimming, house entry or new quests.

## Build checks

- `tests/high_lake_adventure_qa.gd` uses Main and both controlled heroes.
  It checks the lake and fall join, verifies the map stays unchanged,
  samples main terrain height along the new trail, checks distance
  sightlines, and walks the house trail each way and the shore branch.
- `tests/stump_hidden_home_qa.gd` checks the house fixtures and clear
  approach before placement. The existing 20-check open-water test
  continues to cover the older river and its pools as well.
- Desktop screenshots are scoped Godot renders using production
  terrain heights/assets. No handheld/network performance is claimed.
