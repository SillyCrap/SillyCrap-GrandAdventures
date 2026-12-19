# Quick access: Atlas flyover screenshots

Refresh the atlas after terrain, building, path, lighting, or NPC changes. This is a developer capture tool, not a player-facing camera mode.

## Run it

Use Godot 4.8 in a desktop session with a display. Check out the exact game revision you want to show, with its assets downloaded and imported. If your game branch predates the helper, copy [the capture script](../tools/atlas_flyby_capture.gd) from main into its `tools/` folder without merging unrelated changes.

From the game checkout root on Linux:

```sh
qa="$(mktemp -d)"
XDG_DATA_HOME="$qa/data" XDG_CACHE_HOME="$qa/cache" XDG_CONFIG_HOME="$qa/config" \
  ATLAS_LIVE_DIR="$qa/shots" ATLAS_CAPTURE_WIDTH=1440 \
  godot --path . --disable-vsync --audio-driver Dummy --rendering-method forward_plus \
  --resolution 1440x810 --fixed-fps 60 \
  --script res://tools/atlas_flyby_capture.gd -- lantern_town
printf 'Raw captures: %s/shots\n' "$qa"
```

Use a separate test profile or account on other platforms: the helper sets graphics options in its own test save. Use Forward+ on a GPU when available. Replace `forward_plus` with `gl_compatibility` for a Compatibility reference or a software-rendered machine; note the renderer in the handoff. Do not use `--headless` for capture. Override width with `ATLAS_CAPTURE_WIDTH` (720–2560, default 1536; 16:9).

Pass several IDs after `--` to recapture only changed areas, or omit the separator and IDs to capture all presets:

- `lantern_town`, `jade_valley`, `honey_bog`, `bee_cave`
- `cloud_dock`, `wind_bell`, `bears_peak`, `mount_gloom`
- `glacier_overlook`, `monastery`, `alfs_plateau`, `jade_mine`

## Review before using

1. A `LIVE_PLATE` line reports a written PNG, not an approved frame. Open it and verify the actual location, distant three-quarter framing, normal fog/weather/characters, and no terrain clipping. If a location moved, adjust its stand and look-at coordinates in `LOCATIONS` and rerun that ID. The separate survey camera avoids the normal gameplay camera snapping back.
2. Keep raw PNGs clean and in color. Convert only approved map copies to monochrome and apply the light grain to the map treatment, not the original screenshots or discovery art. Preserve the overlapping, slightly rotated scraps and the inline color reveal.
3. Open the in-game pause atlas and check markers, routes, and at least one real discovery. Record commit, renderer, dimensions, and checked areas in [ATLAS-02](WORK_CHECKLIST.md). A capture is visual evidence, not a performance benchmark. No game build, tag, or merge is required to refresh screenshots.

The survey camera was verified in the live Godot desktop capture of Lantern Town using Compatibility, with fog, weather and characters left on. Other presets still require visual review after each relevant world edit.
