# Grand Bee-lantis: dormant skyline and threshold study

**This is history.** The city is live, behind the gate in the Queen's cave, and opens for good once the bear's been fed. How it is now:
[bee-latis-honey-sky.md](bee-latis-honey-sky.md) and [queen-cave.md](queen-cave.md#the-gate-to-bee-lantis). What's below is about the old study scene only.

This scene is deliberately **not instanced in Main or Valley**, not listed as a
playable atlas destination, and never opens. It has no story listeners, portals,
teleports, inputs, checkpoints, city collision, or physical traversable spans.
The only walkable model in the isolated scene is the overlook inside the
closed carved gate. The distant span, stepped pagodas, honeycomb towers, amber
falls, and cloud tiers borrow the main shapes from the [owner's reference](https://drive.google.com/file/d/1ODvaxCeQ7FxDadYnVKyWQMESoblnqf4D/view?usp=drivesdk)
at blockout scale. No global effects are attached to the scene.

## True ending and why the reveal stays dormant
- Main.bear_beaten() is the real ending; it says the Queen is delighted.
  Main.win() is also reachable by simply taking the summit photo. Both set
  Game.won; that flag cannot safely distinguish the conditions.
- The real bear ending now offers **Save and keep exploring** without moving
  either player. The save restores the sleeping bear without replaying the
  scene. Old saves without the explicit flag remain locked; a guest does not
  update the local save. The ordinary summit photo still offers a restart.
- The rear Bee Cave uses the optional Bee Keeper ledges from the Queen’s
  spiral, ending at **Old Hive**. The far shelf center is approximately
  (-189.95, -50.16, -224.67) from BeeCavePassage.CHAMBER and the rear
  ledge local BACK. No true exit saddle or safe above-ground sightline is
  authored there. The current daylight apertures are overhead and the known
  return is the south tunnel back to Honey Bog. A lower chamber portal cut
  risks exposing the terrain underside or reintroducing the gray obstruction.

## Next implementation gate
1. Use the dedicated `bear_ending_completed` save field, not the summit
   photo. The native bear test checks five feeds, two-seat continuation,
   loading without replay, guest saving and new game reset.
2. Scout and build a physical uphill outlet from the Old Hive shelf to an
   exterior protected overlook. First verify floor, headroom, the existing
   Queen route and both directions on both heroes. Only then position the
   skyline in its actual shared world and place the real bars at its junction.
3. Wire the closed gate to the true postgame flag; retain route collision
   until both art and playable route are built. Keep the city fog and lighting
   distance-local. Do not reveal early from an ordinary north-facing route.

## Check the model only
Run godot --headless --rendering-method gl_compatibility --script tests/grand_bee_latis_gate_qa.gd
to check the isolated scene’s floor, gate and two capsule sizes (not native
character progression). tests/grand_bee_latis_capture.gd is for one closed
gate shot and an exterior art camera angle for silhouette critique, both saved to `user://`.
