# Offline developer cheats

Opt in for this launch only. In Godot, pass `--dev-cheats` as a **user
argument** (after the standalone `--`). On a Windows export, launch
`"Grand Adventures.exe" -- --dev-cheats`. In Steam's launch options on
Steam Deck, enter `-- --dev-cheats`. From a Linux shell, use
`./GrandAdventures.x86_64 -- --dev-cheats` with your actual filename.
`GRAND_ADVENTURES_DEV_CHEATS=1` is an alternative for local development.
Launch normally to hide the menu.

Open **Pause → Game / Save & Quit → Developer Cheats** while playing offline.
You can type a code or use the named code button with a controller. Codes
aren't case-sensitive.

- **ROSTERALL** enables a local roster override until the next title reload or
  quit. All current roster entries are already available in **Pause →
  Character**; no campaign unlock was added or removed. When a story
  unlock is added, pass its availability to the shared `can_select` guard.
- **BEELANTIS** opens the actual gate mesh and collider in the isolated
  Grand Bee-latis test overlook. Choose **Visit Test Gate** to take only
  the seat whose menu is open. Walk through onto the short, railed test
  platform. Choose **Return to Adventure** from the same seat's cheat
  menu to go back. The city skyline is still scenery; the normal
  Bee Cave outlet and walkable city aren't wired through this code.

The test doesn't award the bear ending, reveal an atlas pin, or update
campfires. Saves and LAN are blocked while any seat is visiting the test
overlook. The normal save and campaign remain unchanged from using codes.
