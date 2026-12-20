# Continuing an adventure

Use **Pause → Game → Save Game** before quitting. Starting the game again
continues the local adventure, not the exact positions where everyone stopped:
each of the five numbered seats resumes at its latest saved checkpoint when
it reconnects. A new seat with no saved checkpoint starts with the current
party. Matching character choices on different controllers do not combine
their checkpoints.

The save keeps shared honey and gold, collected and outstanding authored
honey, story-map pieces, discovered places, the ice wall and Bear ending,
and the three side jobs. The saved side jobs keep Bo's crate, Wen's hat and
Rocco's clapper. If their original seat has not rejoined, an available local
player can carry them so a solo resume does not strand a quest. A completed
job cannot pay again after reload.

Freshly smashed pots leave recoverable honey; a restart keeps one drop and
does not regrow the pot or pay it twice. A cat stopped mid-chase with authored
honey leaves a recoverable drop at the original safe pot site; already
consumed honey stays consumed. Honey taken from the pouch that is still
recoverable on save returns to the saved balance instead of losing the
transient chase. Repeatable world gold keeps the remaining cool-down; it is
not treated like a one-time collectible. Ordinary temporary power-ups,
active animations, and current character selection are not persisted.

Older saves without the new fields still load. They cannot reconstruct items
the old version had already forgotten or infer absent secondary-seat history.

## Native checks

- `tests/save_continue_qa.gd`: launch twice, once with `-- write` and then
  `-- read`, with the same dedicated new directory under /tmp as both
  `XDG_DATA_HOME` and `SAVE_QA_PROFILE`. The test uses the actual Save Game
  button and reconnects the local seats after a fresh process.
- `tests/side_quest_save_qa.gd`: with one isolated profile, start fresh
  processes with `QA_PHASE=take`, `finish`, then `replay`. Confirms carried
  items follow controller seats, and completed jobs cannot pay twice.
- `tests/honey_collectible_roundtrip.gd`, `tests/honey_collectible_cat.gd`:
  native pickup and theft/persistence checks. Use a disposable test profile.
