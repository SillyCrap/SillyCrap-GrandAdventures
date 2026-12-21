# Title screen and local adventures

At launch, the title's independent Godot viewport shows a 2.18-second
camera reveal that rises gently out of the snow grass on a continuous
82 × 80 m summit. The dolly keeps following both characters playing
across the letters after the menu appears.
Stiffles and Larry’s actual hoof bones stamp the packed snow when
they make contact, darken the marks on push-off, and never stamp the
stone title. Wind gradually fills the prints. The subdivided pennant
folds in gusts while its stitched edge stays attached to the pole.

The summit blends exposed bedding rock with wind-loaded drifts. It
reuses the project’s Cliff and Gorge Town stone atlas derivatives,
Cloud Dock rock scan and relief, and Snowbound Village rock/boulder
pieces rather than importing another terrain pack. The summit wordmark
is carved into 29 independently bedded glyphs, with **STIFFLES & LARRY**
on the upper shelf and **GRAND ADVENTURES** below. Irregular bevels and
non-repeating, grainy stone replace the earlier striped finish; the
penultimate R still tilts toward the Y. Both actors plant their hooves on
upper stones for the honey-jar gag. The mesh generator and font license are
in `tools/title/`. Options appear at the
end; A, Start, Enter, Space, or a click/tap can skip to the menu without
selecting an option. The title loops a honey-jar gag afterward. The
isolated stage is freed when the player enters the mountain and never
moves the playable heroes.

- **New Game** makes a separate adventure under the name you enter.
- **Load Game** lists named adventures, with a **Rename** button for each.
  An old single-file save appears separately as **Legacy Adventure**.
- **Settings** opens the same graphics, sound, camera and rumble settings
  used during play. Settings are shared across adventures.
- **Local party:** press A on a controller to claim a seat. The first
  registered seat selects the adventure. Players can still join midgame.
  A title-layer press never also starts a game for a newly joined seat.
- **Pause:** Esc backs out one level, and closes the root pause panel.
  It must be released before it can open pause or trigger a leave again.
  P2's keyboard Backspace and the owning controller follow the same
  per-seat ownership. The lead seat can use **Game → Save & Return to Title**.

## Photographic horizon

The isolated title stage reuses the project’s
[Mount Deborah photo](../assets/scenery/west_alpine_parallax/SOURCES.md)
(National Park Service, U.S. public domain) and
[Titlis photo](../assets/scenery/glacier_parallax/SOURCES.md)
(Ricardo Gomez Angel, CC0). The original sky masks and credits are kept.
A shared sunrise grade and low haze soften both cutout bases without
moving or replacing any playable mountain terrain. No duplicate images
are added.

## Title theme

**Beyond the Ridgeline** is an original 18-second, 160 BPM title
loop played from recordings of Fender electric guitar, Yamaha picked
bass and a live acoustic drum kit. It plays quietly (-11 dB relative
to the asset, before the player's volume settings), continues in title
Settings, and stops on entering gameplay. See the
[instrument credits and render instructions](../assets/music/RIDGELINE_SOURCES.md).

**Two Friends, One Bad Idea**, the earlier bouncy theme, now plays from
Officer Brock’s moving Honey Patrol wagon instead of the title screen.
It is a soft positional source (-21 dB ceiling), fades before 24 m,
and stops when parked. Each local player's distance is evaluated
independently. The shared speaker mix uses the strongest nearby gain
once, so Player 2 can hear it without Player 1 and nearby seats do not
stack volume. Remote players do not start the local radio. Both
songs obey the independent **Music** and master-volume controls.
`title_theme_qa.gd` and `patrol_theme_qa.gd` verify the sources in the
actual game scenes, including fade, second-seat audibility, no stacking, mute and title/game transitions.

## Validation

Run tests with separate disposable data directories, never an actual
player's saves. In Godot 4.8, `title_adventure_flow_qa.gd` exercises the
actual launch scene, five controller seats, lead-only settings, new name,
rename, returning to title, and loading the intact legacy save.
`named_saves_qa.gd` checks independent inventories and positions, including
P5's checkpoint and a failed write. Its `-- --reopen` pass reuses the
disposable profile in a second Godot process. `escape_pause_qa.gd` uses
real input events to verify press, hold, echo and release rather than
calling the pause functions directly. The existing split-screen navigation
suite still covers overlapping controller presses. `title_touch_qa.gd`
checks that the pointer can skip the camera but cannot click through to
New Game; a second pointer press opens the name field.

The title was rendered in desktop Godot Compatibility at 1280×720 and
560×900. This is not a Windows, Steam Deck, or Android hardware test.
