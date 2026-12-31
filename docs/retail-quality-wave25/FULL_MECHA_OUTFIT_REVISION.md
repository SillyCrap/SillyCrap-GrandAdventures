# Full mecha costume first pass (owner accepted Dec 30)

After owner feedback that the original back armor was too unlike Zoids, retain the original two four-gold SKU identities but replace the wearable fit and visual art with full articulated animal-mecha costumes: blue Stiffles Storm-Ram Mech Suit (16 mounted parts), heavy two-tone green Larry Jadeite Heavy Panzer Suit (12 mounted parts). Original designs, no exact franchise assets/logos or weapons. Actual character rigs, expressions, all moves, hitboxes, player stats and locations unchanged. Both still use their existing sellers and prices.

Wearable selection occupies back, head, neck, hands, feet and waist for these two full-body costumes. Buying/equipping removes conflicting visible attire only; previous purchases remain owned, and are freely re-equipable. Old saves with the old back armor plus other attire retain all ownership and use the full outfit on restore. No packet or save schema change; remote visual validation rejects conflicting combinations and the current same-catalogue projection validates.

Final actual import/fit scope: Stiffles 26/26, Larry 80/80, combined stock and old-save/fit coexistence rules 65/65. Actual native imported rig previews and fitting only, not full-world/device acceptance. Owner accepted these as a starting point rather than a final art polish.

## Remaining art checklist
- [ ] Overhaul these two costumes to strengthen distinctive mecha silhouette, body/head coverage, materials and mechanical joint detail; retain intentional original expressions and animations. The owner accepted the current first pass for now. Do not change armor mechanics: they are cosmetic only.

Replay scope: `python tools/review/mecha_full_outfit/rebuild_scope.py . /path/to/prior/cosmetic_wardrobe.gd /tmp/mecha-review` (prior exact source blob d40c38ead9a83264f10bc7e282d198e1d0d42ab8); with writable XDG directories, `godot --headless --editor --path /tmp/mecha-review --import --quit`, then `godot --headless --path /tmp/mecha-review --script res://review/outfit_scope.gd`.
