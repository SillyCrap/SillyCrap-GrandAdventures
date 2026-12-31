# Wonderland keys and door proof (Dec 31)

The owner delegated the dimension-beast assignments and requested an all-keys test code. Their five reward characters stay behind their original doors.

| Door ID | Key | Required beast | Character earned in room |
|---|---|---|---|
| red | Red Key | Huli Jing / Phantom Blizzard Fox | Whe Tu the Rabbit |
| chess | Looking-Glass Key | Fengxi / Tusker Boar Demon | Long the Dragon |
| gate | Lightning Key | Niu Hu the Crushing Chasm | Hue the Tiger |
| cage | Cage Key | Xianhe / Shadow-Wing Crane | Kai the Cock |
| mouth | Throat Key | Yang Yanguai / Thunderhorn Bellwraith | She the Snake |

Niu Hu's tiger identity matches Hue; the crane matches the bird room, Fengxi's tabletop encounter suits chess, Huli's deceptive blizzard spirit fits the eerie red dining hall, and Yang's bell motif fits the operatic throat. No Tarot, other characters, or ordinary boss receipts are interchangeable.

## Personal permanent inventory

Pause → Inventory → **Strange Keys** (appears with the personal Jade Chrono Talisman, or in offline testing). Five metal/enamel key cards show permanent keys, absent keys, and any temporary test keys separately. Guests see their own strict host-supplied Marty inventory projection, not other seats' wallets. This does not divulge the hidden entrance or grant the character directly.

There is exactly one permanent key per canonical saved Marty stabilization ID, derived from the existing validated personal wallet; no duplicate save field or separate mutable key balance. Three durable IDs exist now: `niu_hu_crushing_chasm`, `tusker_boar_demon_fengxi`, and `shadow_wing_crane_xianhe`. Huli Jing (`phantom_blizzard_fox`) and Yang Yanguai (`thunderhorn_bellwraith`) use their exact existing source encounter identities but cannot confer permanent keys until the actual Marty ledger supports their verified durable receipts. Ordinary acceptance, trace/report, talisman possession, an unsupported debug actor result, malformed or another seat's receipt cannot create a key. Existing real receipt migration and wire rules remain unchanged. This is not cryptographic local-save authentication; it uses the game's existing validated save ledger.

## Offline room testing

Pause → Settings → Extras → Cheat Codes → Enable for This Session (Player 1). Enter **WONDERKEYS** or select **WONDERKEYS — All Five Test Keys**. This gives the current local seat access proof for five doors temporarily; select again to remove. Disable All Cheats removes every local seat's test keys. Test-only icons say TEST; they are not earned keys and never saved, sent to LAN or interpreted as actual capture. Existing save and LAN admission guards refuse a live test key/door lease; disable keys and leave any test-open room first. No new receipt, character, reward, roster entry, or actual missing room is made.

## Who calls it (Claude / Dot, Dec 31)

`scripts/story/wonderland_door_proof.gd` exposes `has_door_proof(main,pet,door_id)` on authoritative live Main using actual controlled Pet identity. `scripts/world/wonder_doors.gd` calls it after a knock and as players come near opened doors. The separate `earned_door_proof(main,pet,door_id)` excludes temporary keys and is the only eligible gate for eventual room reward logic. A test-open stays-open door is held for any occupant's safe exit, then re-locks when the test evidence and occupants are gone; genuine earned ownership can promote an active preview. Friends may follow someone through a physically open door and always exit, but room attendance alone never awards them a character. An eventual host-owned room completion grant must still verify the exact actor, earned door proof, puzzle completion, actual supplied character model and roster rules. Guest door replication and full scene admission are separate work.

Wonderland's location stays secret. Claude is building the room geometry; at the integration baseline only red, chess and gate were instantiated. Cage and mouth remain unavailable until their genuine rooms exist. No placeholder models.

## Test scope

`tests/wonderland_door_proof_qa.gd` exercises actual Game wallet restoration, ownership, actual named PauseMenu control, real key art, code toggle and actual Claude Door controller lifetime in a scoped native fixture. It is not an in-world/full-room geometry or physical device/LAN test. No user save file is modified.
