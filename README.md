# The Grand Adventures of Stiffles & Larry: Mountain Mayhem

A 3D couch co-op climb for a goat and a llama, made in **Godot 4.8**. Two players play split screen, each with their own camera.

## Playing
- **Player 1 is Stiffles**: jumps high and jumps again in the air; **X** head-butts (smashes ice).
- **Player 2 is Larry**: the fastest runner with a lower jump; **X** is a fart-powered glide, Superman style (once per jump).
- Land on the other one's back to bounce much higher (they get squished).
- The mountain needs both of you: Stiffles bounces off Larry to reach the high shelf and starts the lift for him,
  Stiffles smashes the ice wall, Larry glides the gap and slides the bridge out for Stiffles. Campfires are checkpoints.
- On your own: press **Y** (or **Tab**) to switch pets; the other one follows.

| | Player 1 (Stiffles) | Player 2 (Larry) |
|---|---|---|
| Controller | first pad | second pad |
| Move | WASD / left stick | arrow keys / left stick |
| Camera | Q / E (R / V up-down) / right stick | [ ] (numpad 4 8 6 5) / right stick |
| Jump | Space / A | Period / A |
| Action | F / X | Slash / X |

SillyPad phones and Steam Decks show up as Xbox controllers, so each phone is a player.

## Building
Open the folder in Godot 4.8, or headless:
```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script tests/run_tests.gd     # gameplay tests
godot --headless --path . --export-release "Windows" build/windows/GrandAdventures.exe
godot --headless --path . --export-release "Linux (Steam Deck)" build/linux/GrandAdventures.x86_64
godot --path . --script tools/shot.gd -- shots                           # screenshots (needs a display)
```
CI builds both on every push (see the Actions tab: GrandAdventures-Windows, GrandAdventures-Linux-SteamDeck).

## Layout
- `scripts/main.gd`: title, split screen, HUD, summit
- `scripts/pet_camera.gd`: the third-person camera behind each pet
- `scripts/pet.gd`: Stiffles and Larry (movement, abilities, animation)
- `scripts/level.gd`: the mountain, built in code; `scripts/props/`: ice, plates, lift and bridge, honey, campfires, summit
- `assets/models/`: the pets (the same rigged models as SillyPad's Pet World)
