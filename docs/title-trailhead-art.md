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

## Dawn, wind, and selection characters

The cooler dawn replaces the orange sunset. The far sky stays cheap to
draw: the cold grading and cloud bank sit in the sky material; the
moving anime-style strokes are short, tapered world meshes in the sky and
over the snow surface. Ground texture blends compressed damp soil, radial
gravel and two directions of sampled footing to break up broad flat areas.
Snow still records and gradually fills hoof scuffs. Gusts brush the powder
surface and drive low strokes without moving the hill or its collision.

One narrow title-only creek crosses the foreground. Its bed is cut into
the snowbank mesh, the water has a continuous downhill grade, and a
small piece of ice drifts out of view every so often. Rounded gravel is shaded into the banks; it darkens at the waterline and gives way to patchy snow uphill, without loose rock props. Larry slows his
goofing off to follow the ice, then goes back to the idle loop. The creek
and ice do not add gameplay objects or change saves.

Stiffles and Larry run around the title from the start. A passing chunk of
ice can distract Larry. A separate, grounded sweep of the chase puts
Stiffles into the loose outer S, which tips and stays down. Adjacent glyphs
are damped springs, so they rock without taking down the whole wordmark.

The title sky drifts two thin layers of clouds at slightly different
rates without moving either mountain photo. The light cubemap has no
animated clouds, so the wind does not pulse the scene lighting.

There is one jui jui bush. Its berry lands ahead of a performer, who
picks it up without player input. Honey Rush, Giant Mode and Boxing
Gloves take turns; both actors get to start trouble and retaliate. The
short buffs and impacts are title choreography, not gameplay or save data.

The main menu uses the original [SillyPad Stiffles](https://github.com/SillyCrap/SillyPad/blob/main/app/src/main/java/com/sillypad/BuddyView.kt)
paper-doll as its selection marker. The title's save, settings and
co-op panels use the original Larry art from that same project. Both
wiggle and play a short character voice on focus changes. The first focus
is silent, fast navigation is rate-limited, audio honors the Voice setting,
and neither cursor captures input.
 
## Reproduce
- `godot --headless --fixed-fps 60 --script res://tests/cliffside_title_ui_qa.gd`
- Set `TITLE_CAPTURE_DIR` to an existing directory and run
  `godot --rendering-method gl_compatibility --script res://tests/title_cinematic_preview.gd`
  for the reveal and landscape/portrait screens.
- `sh tests/title_online_coop_qa.sh` checks that the restyled lobby still
  hosts or joins two actual game instances.

- Capture the native 5.8-second opener and early creek loop:
  `godot --rendering-method gl_compatibility --fixed-fps 30 --write-movie /tmp/summit-trail.avi --script res://tests/title_creek_clip.gd`. The movie uses the shipped scene and normal spring strength. The three power-up variants can be checked with `godot --headless --fixed-fps 60 --script res://tests/title_jui_qa.gd`.
