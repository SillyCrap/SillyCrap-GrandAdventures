# Medusa’s Tarot keys and alternate dimensions

**Owner decision — Dec 21, 2026. Design approved; current card files received; detailed mechanics pending.**

## Core progression
1. Discover Medusa in **Medusa’s Hollow**, her existing hidden retreat, not the separate Hidden Shrine.
2. Complete one of Medusa’s quests to earn a Tarot card.
3. Each Tarot card is a **key** assigned to an entrance at a specific existing world location. The corresponding card opens an alternate-dimensional version of that place.
4. Enter that alternate dimension and defeat its **superboss**.
5. Each superboss awards additional **Honey Pots** needed to complete the game. These rewards matter for progression, not merely optional cosmetics or score.

## Gameplay and persistence design to resolve
- Create a card/quest/entrance/boss/reward mapping from the current owner artwork. Avoid assigning names, powers, locations, boss identities, or exact pot totals in advance.
- The card quest should fit the world location, character mechanics and Medusa’s personality. Some quests may be funny, eerie or exploratory; specific quests remain design proposals.
- The alternate dimension should be recognizable as the corresponding location but noticeably transformed, with a safe way to enter and return.
- Track card acquisition, entrance unlock, superboss completion, and progression-pot rewards in the saved adventure; define how local and LAN co-op share them, re-entry/retry and duplicate reward prevention before implementation.
- Determine how required superboss Honey Pots interact with regular honey, the map, existing final boss and the Part I completion gate; do not hardcode quantities yet.
- Continue using the existing Medusa NPC; the role is now Tarot questkeeper. Do not duplicate her or delete existing weather features without a separate decision.

## Checklist links
- `TAROT-01` in [WORK_CHECKLIST](WORK_CHECKLIST.md): progression system pending; current artwork listed below.
- [Town sidequests](town-side-quests.md): Medusa quest integration.
- [Game design](../GAME_DESIGN.md): overall endgame loop.

## Current owner artwork — Dec 21, 2026 (CST)

The owner uploaded the current card set to [Tarots](https://drive.google.com/drive/folders/1aPvnIhO3ar8l_BwjP1ok3vK3gTOPe-o-). Only direct image files in that folder are the current source; **do not read or import the Archive subfolder.** The folder contains 25 numbered card faces and one shared back. Numbers −1 through 24 appear, except 16 (no current file found; do not invent it). Preserve the filenames and ordering as supplied. Card art inventory is verified by Drive metadata; gameplay assignment is still open.

- [-1 Feral Stiffles](https://drive.google.com/file/d/1I7AaRn_fXyZnzRebfopUiNR9-rxJjqLX/view?usp=drivesdk)
- [0 The Fool](https://drive.google.com/file/d/1ukhfr-lGBezkSHmOyhQKBUa9t51d9ccR/view?usp=drivesdk)
- [1 Spore Rot Alchemist](https://drive.google.com/file/d/12lsJstVy1uxKd83rdJm6GrfWJO4qjfLf/view?usp=drivesdk)
- [2 Venom Coil Medusa](https://drive.google.com/file/d/1IOK5hojisrdR3ZsDC0Mnq0x2S7Z2BnvO/view?usp=drivesdk)
- [3 Swarm Blight Queen](https://drive.google.com/file/d/18PQmXlJ4iSYW84sX7_FEbQalJQzVSkqv/view?usp=drivesdk)
- [4 The Emperor](https://drive.google.com/file/d/1yT1EfMFcy2bsq-SlkHwvBjNDvDSuVnW5/view?usp=drivesdk)
- [5 Larry The Lama](https://drive.google.com/file/d/14PNJuoIs4shZ3cECQ1a5qLJA9tN3Wlrj/view?usp=drivesdk)
- [6 The Lover](https://drive.google.com/file/d/12llRBNVRrpuigvSn3Ztv--PLJqKQAyhD/view?usp=drivesdk)
- [7 Cinder Draught Casey](https://drive.google.com/file/d/1YvU344w2RgzfsX67uGMoefke_tdT7VAQ/view?usp=drivesdk)
- [8 Strength](https://drive.google.com/file/d/1U9Hmja1OzX8VaE8KniMfklNBDZNNDsNT/view?usp=drivesdk)
- [9 Rot Carapace Turtle](https://drive.google.com/file/d/1chDzdgSPaQVU8UFcDcyqy_gv7nmZsu_Z/view?usp=drivesdk)
- [10 The Beast](https://drive.google.com/file/d/1E9m8eAjzzxwBmFbcHtgngKo7HaMS6l_6/view?usp=drivesdk)
- [11 Leapfrog](https://drive.google.com/file/d/11VpjVCsFdRkNxkEhFti9hrwESwicjKOi/view?usp=drivesdk)
- [12 Dread Chord Alpaca](https://drive.google.com/file/d/1tFMbgas3WKEPT4bARvy-ioIccpDAw-0Q/view?usp=drivesdk)
- [13 Tyrant Belton The Bull](https://drive.google.com/file/d/1EmkSU1Mdk5t5jsNcfD1M9I6-vuIqkpJC/view?usp=drivesdk)
- [14 Iron Horn Crone](https://drive.google.com/file/d/1RDyi1PFQkLnqkTUCSlWvZvQgy_PGSz-J/view?usp=drivesdk)
- [15 The Devil](https://drive.google.com/file/d/1ckmI_j-VpRz-Nbfd8NVdZ3FkLHCbDYxf/view?usp=drivesdk)
- [17 The Star](https://drive.google.com/file/d/12MpIA6vISlUi6jtPHxwJ67O8FeaLd3jm/view?usp=drivesdk)
- [18 Feral Honey Thief Cats](https://drive.google.com/file/d/1uhBvBm3gpGqwotNJSyyOoDKkH38-aNR_/view?usp=drivesdk)
- [19 Plague Swarm Village Rats](https://drive.google.com/file/d/1dqkcdnmolSQs5w8nTb1jQ3jFRfTUCfTE/view?usp=drivesdk)
- [20 Riot Croak Ralph](https://drive.google.com/file/d/1dqhTwYccvBJxN1YfHoIs-g8jKSKFPOv5/view?usp=drivesdk)
- [21 Black Siren Patrol](https://drive.google.com/file/d/1jC1DYUc9-ScDUXi2YRxctW94lrUO6ghp/view?usp=drivesdk)
- [22 Berry Mad Jui Jui](https://drive.google.com/file/d/1L-qoSAdltwoqV1n8DWvau0cYRlqqMvZx/view?usp=drivesdk)
- [23 Shadow Ferry Dolphin](https://drive.google.com/file/d/1SpPmI-YrFAeGF1EymFDasInH1KnLEX5e/view?usp=drivesdk)
- [24 The Ring Tyrant Slug](https://drive.google.com/file/d/1w_g8WJETWsZuQLZZXtPjY4Edsq3olKAr/view?usp=drivesdk)
- [Shared Tarot back](https://drive.google.com/file/d/11ogFjQNTPj1uPDFHKP271NxXlJxcTFWy/view?usp=drivesdk)

**Implementation next:** inspect the current face artwork and make a quest/portal/superboss/Honey Pot mapping for every confirmed card. Resolve number 16 only when the owner supplies or clarifies it. No boss, card item, portal or required reward count is shipped by this documentation.
