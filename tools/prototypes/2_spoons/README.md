# 2 Spoons Ice Cream — station blockout

Unplaced art prototype for COP-01. Not loaded by the game. Includes the curved double roof, patrol lamps, ice cream counter, honey-milk pumps, patrol wagon, snowman, and one hidden Karlson poster. No NPCs, interactions, or collision changes yet.

Run from an open checkout with the Godot editor executable (desktop display required):

```sh
SHOT_PATH="$PWD/2-spoons-blockout.png" godot --path . --rendering-method gl_compatibility --script res://tools/prototypes/2_spoons/station_studio.gd
```

The first pullout rendered too close to existing houses despite clearing the trail. Do not place there. Find a genuinely empty stretch and survey the approach and footprint before adding it to the map. Keep the ridge outpost visually and mechanically distinct.
