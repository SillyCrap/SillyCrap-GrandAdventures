# Two-seat startup and pickup display regression

Status: candidate, native scope passed (Godot 4.8). Full campaign test below still required before release.

- v0.5.0 and current pre-fix Main had the global bottom-left Honey/Gold labels hardwired to P1; wallet authority already credited the actual player's slot. New HUD control moves the existing counters into each local player viewport, keeps map clues shared, avoids a false guest map count and follows LAN assigned host seat. Remote players do not create host HUDs. No new quest HUD.
- Explicit fresh-title start used to call start() before StumpMorning.wake(); missing house silently returned; missing surveyed StumpHomeFire silently left the default Lantern Town checkpoint. Fresh path now checks house + transformed bunks + actual 5-pad fire, seeds home before joins and preserves Load/guest paths. P1 is sole opening skip owner. This is protection against known fallback paths, not proof which path caused the owner's observed P1 spawn.
- Native scope (with unrelated Game dependencies stubbed): actual Game + wallet HUD 13/13; actual GoldNugget and HoneyDrop callbacks on fixture Pet bodies 5/5; actual StumpMorning on transformed home surrogate, 12/12. Exact modified Main method blocks parsed/executed in native Godot surrogate scene, 10/10 including per-view layout bounds, P5, remote suppression, slot remap and fresh-title guard. Total 40/40 scoped.
- Full world was not available in the restored cloud snapshot; no claim of full-world validation. Run actual title regression with a disposable data directory before release:
  XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 --script res://tests/title_two_seat_pickup_qa.gd
- Wallet-only actual project test:
  godot --headless --script res://tests/seat_wallet_hud_qa.gd
