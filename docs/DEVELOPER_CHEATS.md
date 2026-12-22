# Offline developer cheats

While playing offline, the primary player can open **Pause → Settings → Cheat
Codes** and select **Enable for This Session**. It is a visible button on
Windows, Linux/Steam Deck and Android, including controller navigation.
Other local players can use their own Cheat Codes menu once the primary
player has enabled it. The old seven-tap Game Version shortcut remains
available. Cheats are disabled in LAN and title settings.

The desktop launch flag still works. In Godot, pass `--dev-cheats` as a **user
argument** (after the standalone `--`). On a Windows export, launch
`"Grand Adventures.exe" -- --dev-cheats`. In Steam's launch options on
Steam Deck, enter `-- --dev-cheats`. From a Linux shell, use
`./GrandAdventures.x86_64 -- --dev-cheats` with your actual filename.
`GRAND_ADVENTURES_DEV_CHEATS=1` is an alternative for local development.
Normal launches do not enable cheats until you opt in.

After opting in, open **Pause → Settings → Cheat Codes** while offline.
The Save & Exit shortcut also works after enabling cheats.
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
