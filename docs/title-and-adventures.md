# Title screen and local adventures

At launch, the title's independent Godot viewport plays a short honey-jar
gag with the actual Stiffles and Larry models. It sleeps when the player
enters the mountain. The title scene does not move, freeze, or swap the
playable heroes to stage the gag.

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
suite still covers overlapping controller presses.

The title was rendered in desktop Godot Compatibility at 1280×720 and
560×900. This is not a Windows, Steam Deck, or Android hardware test.
