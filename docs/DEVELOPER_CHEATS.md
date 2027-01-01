# Offline developer cheats

While playing offline, the primary player can open **Pause → Settings → Extras → Cheat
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

After opting in, open **Pause → Settings → Extras → Cheat Codes** while offline.
Extras appears only in gameplay. Save & Exit no longer contains cheat codes;
Back returns to the Extras card and then Settings.
You can type a code or use the named code button with a controller. Codes
aren't case-sensitive.

- **ROSTERALL** adds every authored playable character, including **Super Slug**,
  to the local Character picker for this offline session. It leaves the
  ordinary roster and the Ring Island unlock clock unchanged. While using
  an unearned test-only character, saves and LAN are blocked. Switch to
  an earned character (or genuinely earn the normal unlock) before saving,
  joining LAN, or disabling all cheats.
- **BEELANTIS** requests a temporary visit to the **actual authored Bee-lantis**
  city through its existing RoyalAscent provider. It prepares the native
  arrival floor after the menu closes, takes only the owning local seat,
  and never opens the normal campaign seal or awards campaign items.
  Choose the same code again or **Return to Adventure** to return to the
  verified original position. Saves and LAN remain blocked during preparation
  and the visit. The older scenic overlook is no longer the destination.

- **TAROTALL** toggles a local, read-only preview of the available Tarot art
  on the owning player's top-row Tarot carousel in Inventory. It awards no keys and saves
  no collection progress.

The test doesn't award the bear ending, reveal an atlas pin, or update
campfires. Saves and LAN are blocked while any seat is preparing or visiting the test
city. The normal save and campaign remain unchanged from using codes.
