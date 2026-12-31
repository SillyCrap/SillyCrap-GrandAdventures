# Wonderland door proof contract (Dec 30)
 
The owner's confirmed reward rooms are unchanged:
 
| Door ID | Character earned in room |
|---|---|
| red | Whe Tu the Rabbit |
| chess | Long the Dragon |
| gate | Hue the Tiger |
| cage | Kai the Cock |
| mouth | She the Snake |
 
Exact **dimension beast → door** assignments have not been decided. No assignment is inferred from visual similarity, creature names, location or Tarot.
 
## Read-only integration
`res://scripts/story/wonderland_door_proof.gd` exposes `has_door_proof(main,pet,door_id)`. Call only on the authoritative live Main with the current controlled Pet for the door interaction. The helper resolves ownership using the same quest carrier seat logic and reads the actual Game Marty ledger's durable personal stabilization receipts. It rejects guest Main, absent/puppet/unowned actors, unknown door IDs, invalid or unmapped required beasts, and duplicate mappings. `owner_receipts(main,pet)` returns a detached array for authoritative inspection without mutating the source.
 
The canonical existing Marty receipt IDs are `niu_hu_crushing_chasm`, `tusker_boar_demon_fengxi`, and `shadow_wing_crane_xianhe`. Huli Jing and Yang Yanguai have no current canonical durable receipt in that ledger. Their review actor outcomes are not a substitute. Quest acceptance, trace/report, possession of the talisman, a debug actor result, an unverified guest projection, or another seat's receipt is not proof. The existing ledger remains unchanged and its JSON migration/strict wire validation is reused. No separate key balance, save fields, minted receipts, reward grant, playable roster entry or RPC is introduced. This is not tamper-proof cryptographic authentication of local save files; it relies on the existing save ledger's validated data as the game does elsewhere.
 
The proof map is deliberately empty: all five doors return false, even if all currently supported personal receipts are present. Once the owner decides the mapping, use only valid canonical Marty IDs and no duplicates. Physical door admission, host-verified fresh interaction/proximity, local visibility of door state, guest presentation, actual room completion and model/roster checks are still separate work. Do not open a shared door for an unentitled seat or grant a character on beast defeat. Keep Wonderland's location secret; do not add UI pins or narration. No model placeholders.
 
## Test scope
`tests/wonderland_door_proof_qa.gd` uses actual Game wallet serialization/migration, current Main/Player/Pet scripts on scoped already-ready nodes, and the existing quest seat registry. It checks local seat isolation, legacy and malformed records, guest denial, registered and revoked remote ownership, forged actors, all five unmapped doors closed and unchanged wallet bytes. A registered guest roster fixture is not an actual physical ENet connection or a Wonderland scene playtest. No save file or world data is changed.

## Who calls it (Claude, Dec 31)
`scripts/world/wonder_doors.gd` does, for the live `Main`: after somebody's knocked on a door, and for whoever comes near one that's been opened (asked again about once a second). A door never opens for a seat without proof; somebody without it can follow one who has it through the open door. What that means for who gets the character in the room is still for the room's reward to check. Wonderland itself isn't put up in the game yet.
