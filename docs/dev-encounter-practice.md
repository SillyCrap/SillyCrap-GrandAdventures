# Developer encounter practice — unreleased main
Owner-approved developer testing controls. These are **not** campaign encounter or capture progression.

* In local offline play, Player 1 enables development cheats. Enter `TAROTTEST` to toggle Tarot testing for the current local seat. The inventory's top carousel shows a focused Activate Tarot #n (Test) button for imported, implemented practice bosses. `TAROTALL` is still the artwork reveal only. Unsupported cards/reward cards cannot summon placeholder bosses.
* `BEASTTEST` independently enables five authentic rigged capture creatures in Inventory. Activate the selected model. Demonstrate capture only following a verified defeat; this is not a permanent pet unlock.
* Each local player gets a separate temporary arena, physical collision, real animated models, telegraphs, health and a return button. Practice does not advance the Tarot chain, award gold/honey/creatures, change checkpoints or get saved. The game blocks practice during a cutscene, an active ordinary Tarot encounter, an opening ambush, or an occupied active snow battle. Practice positions are excluded from atlas discovery, town-travel cooldown and narrator travel.
* In Cheats, Player 1 can use **Disable All Cheats** to return all test visitors and clear all seat flags, deck reveals, roster override and test gate. Normal earned inventory remains intact. Network guests/hosts cannot use developer encounter practice.

Practice Tarot bosses: #1 Spore-Rot/Moldfang (Alchemist); #2 Venom-Coil Serpent Queen; #3 Swarm Blight Queen (the owner's Wasp Queen, distinct from regular Tiny Bee Queen). The normal #3 location is the Queen's Cave per owner direction; the isolated dev arena is not that campaign portal. Six-wing razor surge and venom-stinger dive are development mechanics for testing, not a final story reward encounter.

Native QA: tests/dev_encounter_cheats_qa.gd exercises actual Pet, PauseMenu and Game interfaces: 45 checks passed, including two seats, real actor contact, wrong-seat/duplicate-gesture rejection, Wasp animations and telegraph, actual master button, privacy/isolation, and actual SaveGame rejection. Independent capture actor QA passed 126. These are scoped native desktop-headless checks, not full campaign/physical device certification.

No release tag/assets changed. Live campaign portals, normal capture progression and full device playtests are separate pending work.
