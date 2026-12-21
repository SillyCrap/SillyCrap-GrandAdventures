# Summit Trail title direction

This stays a real 3D opener, not a title card. The short camera move starts
low to the snow, then pulls back to reveal both rows of separately quarried
letters and the two characters on their own perches. Soft foreground
snow, track marks, alpine scrub, cliff layers, and a warm honey-pot bounce
light leave the existing mountain palette intact.

The text in the menu no longer repeats the scene's stone wordmark. A trail
sign palette, line icons, and quieter controls keep the art in view.
Landscape gives the performers the right side of the shot; portrait
puts the controls below the carved title. The Online Co-op panel borrows
the same palette. Music, menu shortcuts, and save behavior are unchanged.

[SillyPad's little performers](https://github.com/SillyCrap/SillyPad/blob/main/app/src/main/java/com/sillypad/MainActivity.kt)
are the reference for a small reward when somebody taps a character.
Here, both imported characters react directly in the title scene without
moving focus or starting a game. The scene-first platformer references
are [Spyro Reignited Trilogy](https://blog.activision.com/spyro/archives/the-spyro-reignited-trilogy-lands-worldwide-today)
and the [Mario/Cappy double act](https://supermario.nintendo.com/mario-cappy/);
no borrowed artwork, controls, animation, or music.

## Reproduce
- `godot --headless --fixed-fps 60 --script res://tests/cliffside_title_ui_qa.gd`
- Set `TITLE_CAPTURE_DIR` to an existing directory and run
  `godot --rendering-method gl_compatibility --script res://tests/title_cinematic_preview.gd`
  for the reveal and landscape/portrait screens.
- `sh tests/title_online_coop_qa.sh` checks that the restyled lobby still
  hosts or joins two actual game instances.
