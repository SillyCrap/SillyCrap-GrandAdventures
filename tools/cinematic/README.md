# Native opening review plan

Reference is the owner's actual 15.21-second opening approved on Jan 2, exact video Git blob 6eb13828c6b3396ff3ccb741aeb5fe33a3db8878. Source cut boundaries measured using FFmpeg scene-change detection: 35,69,92,126,160,183,206,229,263,286,320 at 24 fps. Add 30 original native frames (1.25 sec) for a quiet fade in at Stump House; the existing authorized soundtrack begins on frame 30. No substitute music or external fetch.

| Frame | Beat | Actual game location/cast/camera |
|---|---|---|
| 0 | Quiet fade-in | Stump House actual bunk positions, Stiffles/Larry sleeping, restrained interior dolly |
| 30 | Hard musical cut | Punk Bear in Bee Cave approach, actual boxing rig and circling mine-bee models, front low hero angle |
| 65 | Cat chaos | Chef Whiskers charging away from chicks down Lantern Town street, original gold nugget meshes, tracking camera |
| 99 | Casey and Carl | Genuine Casey bottle contact, Carl's surprised native acting, actual hand cart, medium three-quarter angle |
| 122 | Alf | Actual upside-down mounted guitar, chicks swarming, frontal shot |
| 156 | Carl's crush | Carl sends hearts; Stiffles startles and leans away, side-by-side medium front |
| 190 | Cat close | Same Chef/Chicks/gold gag, tighter perspective |
| 213 | Ralphs | Authored Honey Bog, a crowd of laughing frogs and Ralph's rude acting, low front angle |
| 236 | Jui Jui bite | Actual goat eating and authored fruit/mouth contact, tight close-up |
| 259 | Spicy reaction | Native ear heat, eyes and hopping expression, tighter close-up |
| 293 | Belton | Original boxer acting with chicks surrounding him, medium full body front |
| 316 | Finale | Bear's Peak, Punk Bear punches into view, Stiffles and Larry foreground facing inward, low hero angle |
| 350 | Title | Real Lantern Town background and authentic game title with gold letters |

395 frames at 24 fps, 16.458 sec. Includes no generated still imagery. Actual rigs/models only; use original authored world and native actions. Camera/story composition pending graphical review, not pixel-identical AI footage.

## Capture workflow

Run only from an isolated, fully imported source checkout using Godot 4.8 stable. This is a developer tool, never a gameplay feature; use a disposable user-data directory / isolated project identity and do not run alongside the player's active game. No desktop access is needed for the source-native audit.

```sh
# Native scene/rig/pose audit (does not render a video):
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --fixed-fps 24 --script res://tools/cinematic/native_opening_trailer.gd -- --trailer-qa --startup-profile
# On an authorized graphical renderer:
TRAILER_CAPTURE_DIR=/absolute/review/frames TRAILER_WIDTH=1920 godot --path . --rendering-method forward_plus --fixed-fps 24 --script res://tools/cinematic/native_opening_trailer.gd
python tools/cinematic/assemble_native_opening.py /absolute/review/frames /absolute/review/Native-Opening-Review.mp4
```

On Windows, set `TRAILER_CAPTURE_DIR` / `TRAILER_WIDTH` as process environment variables. Capture from an isolated test installation, no owner's normal save/settings changes. The 4090 is for rendered review and final quality only; the resulting approved movie will still be a standard 1080p/720p Theora video, not a real-time startup scene. Keep the interim approved OGV untouched until review. Render samples first when practical; if camera composition, animation, lips, lighting or terrain are poor, fix and rerender before requesting the final asset swap.
