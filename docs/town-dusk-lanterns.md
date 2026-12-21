# Lantern Town: light on the snow at dusk

The day still lasts 420 seconds and bottoms out at 3° above the horizon.
Warm spill fades in between 19° and 7° solar elevation, then fades out on
the way back up. Existing plaza lanterns reach the snow below the cords;
lower street posts get a slightly larger, warmer pool. The existing
Cookshop and Inn lights now sit at the window and aim down and out onto
the snow instead of shining equally across the building.

The same emitters are reused; no light count or shadow passes were added.
Lights fade by distance. Swing and flicker remain on the hanging paper
lanterns. The cookshop's glowing paper, the weather cycle, and untagged
lights are unchanged.

- `tests/dusk_snow_spill_qa.gd` checks the 3° low point, fade back to day,
  porch direction, lantern flicker, distance fading, and untouched lights.
- `tests/dusk_snow_spill_views.gd -- /absolute/output` compares the real
  Cookshop and a hanging lantern at the same low-sun angle in Godot.
  It is an isolated snow-floor stage, not a full-world or device test.
