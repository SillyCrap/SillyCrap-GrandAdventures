# The Grand Adventures of Stiffles & Larry: Mountain Mayhem

A 3D couch co-op climb for a goat and a llama (and friends), made in **Godot 4.8**.
It starts as Stiffles on his own. Anyone can join at any time by pressing **A** on another controller, up to five:
2 Larry, 3 Carl, 4 Belton, 5 Alf. Everyone gets their own view: full screen, side by side, one tall and two
stacked, a 2 x 2 grid, and with five, player 5's view is a wobbly blob over the middle.
Hold **Back / Select** to leave: a shotgun pumps, BANG, you faint and fade away, and the views slide round.
Stiffles and Larry stay on as sidekicks when nobody's playing them (every puzzle needs one of each).

## Support development

Enjoying Stiffles & Larry? Help support the continued development of the game on [GoFundMe](https://gofund.me/6173370f7).

## Playing
- **Player 1 is Stiffles**: jumps high and jumps again in the air; **X** head-butts (smashes ice).
- **Player 2 is Larry**: the fastest runner with a lower jump; **X** is a fart-powered glide, Superman style (once per jump).
- Land on the other one's back to bounce much higher (they get squished).
- The first climb works for everyone, however many of you there are: a rock path up the cliff (or Stiffles bounces
  off Larry as a shortcut), an ice wall Stiffles' head-butt smashes and anyone can crack with a few shoves, and a
  rope bridge over the chasm, with a treat out on a rock pillar only Larry's glide reaches (pull back to land).
  Campfires are checkpoints.
- On your own: press **Y** (or **Tab**) to switch between Stiffles and Larry; the other one follows.
- Carl (cow) glides like Larry; Belton (bull) jumps and head-butts like Stiffles; Alf (alpaca) glides like Larry.
  For now they borrow Larry's and Stiffles' bodies, recoloured.

| | Player 1 (Stiffles) | Player 2 (Larry) |
|---|---|---|
| Controller | first pad | second pad |
| Move | WASD / left stick | arrow keys / left stick |
| Camera | Q / E (R / V up-down) / right stick | [ ] (numpad 4 8 6 5) / right stick |
| Jump | Space / A | Period / A |
| Action | F / X | Slash / X |

SillyPad phones and Steam Decks show up as Xbox controllers, so each phone is a player. The first actively used ordinary controller shares Player 1 with the keyboard. An updated Windows SillyPad Bridge reports logical seats through PADMAP, so a requested seat is honored regardless of device registration order; legacy bridges and unsupported controller types retain deliberate local joining.

## Building

**Android quick build:** Open [Build Android Preview](https://github.com/SillyCrap/SillyCrap-GrandAdventures/actions/workflows/build-android-preview.yml) in a browser, choose **Run workflow**, and confirm. Leave the branch on `main` for the latest merged game. When the run succeeds, its **Summary** links to the signed APK in an unpublished, private draft. The preview installs separately from the regular game and does not use its saves.

**Windows quick build (64-bit PC):** Open [Build Windows Preview](https://github.com/SillyCrap/SillyCrap-GrandAdventures/actions/workflows/build-windows-preview.yml), choose **Run workflow**, and confirm. Use `main` for the latest merged game. Download the ZIP from the run's **Summary**, unzip it, and open `GrandAdventures-Preview.exe`. It uses a separate save folder.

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
- `scripts/level.gd`: the mountain, built in code; `scripts/props/`: ice, rope bridges, honey, campfires, summit
- `assets/models/`: the pets (the same rigged models as SillyPad's Pet World)
