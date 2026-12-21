# Title screen and local adventures

At launch, the title's independent Godot viewport shows a 2.18-second
cliffside camera move that rises from frosted meadow grass to the ledge.
Stiffles and Larry kick up powder and leave cloven prints before hopping
onto beveled sandstone title letters. Loose snow skims the ground. The
wordmark uses the existing Cloud Dock rock scan for pitting and relief;
the source mesh generator and font license are in `tools/title/`. Options appear at the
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

**Two Friends, One Bad Idea** is an original 16-bar instrumental in 6/8:
a mallet melody, plucked strings and a woodwind answer phrase. Its
17.14-second loop continues in title Settings, follows the **Music** and
master volume sliders, and stops on entering gameplay. The source score
and offline synthesizer are in `tools/title/render_title_theme.py`.
`title_theme_qa.gd` verifies the loop setting, independent volume bus,
pause-menu behavior and disposal through the actual game scene.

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
