# Honey Bog wardrobe starter wave

The first genuine region assortment uses the original two Bog retailers; no placeholders, no new merchant, no combat stat or physics changes. Five exact authored Blender/native GLBs from `bog-cosmetic-art-stage` with native original-source rest model fit have been added to the existing catalogue. Future batches must use real fitted art, never fake menu entries.

| Existing counter | Character | Actual item | Slot | Gold |
|---|---|---|---|---:|
| Mr. Sticky Fingers, HoneyPotExchange | Stiffles | Moss Mantle | Back | 4 |
| Mr. Sticky Fingers, HoneyPotExchange | Stiffles | Honey Medallion | Neck | 2 |
| Mr. Sticky Fingers, HoneyPotExchange | Stiffles | Cattail Hatpin | Head | 3 |
| Auntie Ribbit, TeaStall | Larry | Frog Kettle | Back | 3 |
| Mr. Sticky Fingers, HoneyPotExchange | Ralph | Lily-Pad Parasol | Back | 4 |

Stiffles has a complete three-item Bog assortment; Larry and Ralph each have an initial one, with more uniquely fitted assets planned before claiming 3–4 per character. Remaining playable characters still need authentic artwork. Original balloon, Walter helmet and Ralph squeaky boots remain distinct elsewhere.

- Existing direct Inventory buy/equip/remove buttons are active at original native counter and accept only the selected eligible living Pet's exact numbered wallet and legal shop range. No other seat may purchase this character's item. Ordinary stock ledger capacity 3/restock180s, real Thief Cat stockout, same site sign. No duplicate purchase charge. Multiple worn items fit nonconflicting body slots; equipping another item within a slot displaces only that slot, keeps ownership and costs nothing. Each existing eligible item has one logical slot, regardless of number of actual GLB pieces.
- Single legacy per-character equipped-string save remains exactly compatible; multi-fit is a validated character-to-slot-ID map within the existing wardrobe save property. No Game or SaveGame file changed, so unrelated honey receipts are not touched.
- Host projection is now current-character-only (no other character's stock/ownership), bounded validated rows. Public worn IDs only may be one legacy string or a nonconflicting array; other player's private inventory is never exposed. One monotonic request serial and authenticated host authority remain. Both host and guest must use this same build.
- Actual GLBs loaded only for worn visible character; no purchase-menu model residency, no collision or skin/rig edits. Unsupported/missing mesh/bone cannot wipe another item's fitted slots. No playable placeholder. Existing original native collar/back/head/boot motion remains; new props follow their source weighted bone transforms. Latest QA verifies native runtime mounting, not overlap through every authored animation frame. Actual counter-preview display deferred to avoid obstructing original Bog tea/honey props; the useful actual shop controls are the conditional Inventory rows.

## Native Godot 4.8 evidence

- `bog_wardrobe_qa.gd` 24/24 native local original Bog geometry, real Pet and Inventory controls, real 3-item Stiffles purchase, exact 9g, theft/restock, original balloon replaced only back slot, free independent removing/equipping, legacy and multi-slot serialize/restore, authentic Larry and Ralph bone-mounted purchases, no collision, private and public projection validation, visible-only leases.
- Same test host7/7 guest14/14 actual ENet: real guest Inventory receives only its own eligible rows, three host-validated item requests (9g exact), actual host and guest multiple 3D attachments, one slot removed free and other seat ownership unchanged.
- `cosmetic_wardrobe_qa.gd` existing local35/35 and ENet host9/9 guest12/12 (original balloon physics appearance, propeller, squeaky boots, legacy SaveGame and wallet/authentication retained). Earlier scoped Bog sign/ordinary authority integration was separate. Existing garage sign ENet host8/8 guest13/13 passed with selected-character rows and expanded public notice state.
- No physical platform, whole-story replay, true online relay or full animated garment deformation claim. No release.
