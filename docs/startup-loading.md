# Startup progress, Stiffles and graphics warm-up

The bar counts finished stages rather than guessing seconds remaining.
Main draws the cover before building the mountain, then advances it as
players, the world and the adventure are prepared. The largest world
construction calls are still synchronous, so animation can pause inside
a long stage. Headless runs do not wait for graphics. While covered, Main
blocks play input, pauses its title theater and avoids drawing the whole
mountain underneath the panel or the title theater; entering gameplay restores its original viewport setting.

## SillyPad buddy

The original six [SillyPad cutouts and short Stiffles sounds](https://github.com/SillyCrap/SillyPad/tree/7a40c4414e92e4c12cb1c8ff7fc67b695b6f8163)
are reused byte-for-byte. They are assembled at the original pivots. His walk
and bell follow completed meter advances; sparse sounds use the game's
existing Voice level and master mute. On a phone, gravity adds a clamped
lean and slide, just to the loading buddy. Android enables only the gravity
sensor for this. Without a usable sensor, the regular walk and idle still work.

## Shader sample and verification

After applying the saved graphics options, the first graphical start in a
game process draws three small patches in an isolated 126×54 viewport. They
reuse the actual terrain, wood and lantern materials. The temporary viewport
is then removed. This is a targeted load-time warm-up, not a new custom disk
cache or a precompile of all terrain meshes, characters, water, particles or
other render settings. No export presets have changed.

- Render the progress, buddy, and actual shader draw:
  `godot --rendering-method gl_compatibility --script res://tests/startup_progress_qa.gd`.
  Covers stage order, both synthetic tilt directions, neutral dead zone,
  non-background shader pixels, viewport cleanup and main camera.
- Check the live handoff:
  `godot --rendering-method gl_compatibility --script res://tests/startup_main_qa.gd`.
  Use a disposable data profile. Checks the complete stage sequence, blocked
  input, warm-up and an unspent title intro.
- For a cold/warm device A/B, compare normal launch against
  `godot -- --skip-shader-warmup` at the same settings and measure time to title,
  peak memory and frame times across the first minute in Lantern Town.
  Include a named-save reload, five local seats, and confirm tilt direction
  on hardware. If the warm-up adds time without reducing first-use hitching,
  narrow it or remove it. Do not infer a phone or Deck gain from software GL.

See [Godot pipeline precompilation](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)
and [gravity input](https://docs.godotengine.org/en/stable/classes/class_input.html#class-input-method-get-gravity).
