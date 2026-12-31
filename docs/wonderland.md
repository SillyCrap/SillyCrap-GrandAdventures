# Wonderland

**State: being built (Claude, from Dec 30).** Nothing of it is in the game yet: no way in, nothing to find. What's on main so far is this page.

What the owner asked for, in their own words: "an Alice in wonderland tree that takes you to its inside down world"; "There should be doors. I don't have concepts to the other side other than that where you get new characters for the hard work. It should be a demented version of Alice in wonderland." And on Dec 30, late, when they'd seen the first pictures of it: "Make sure everything is errie here." And: "A torn puppet that is dressed like alice". Their picture: [refs/wonderland-owner-concept.jpg](refs/wonderland-owner-concept.jpg). The five characters: [CHARACTER_BIBLE](CHARACTER_BIBLE.md#wonderland--five-unlockable-characters-owner-dec-30-14341436-cst).

*Where it is stays between us: no sign, no map pin, no line of the narrator's that gives it away.*

## Where

A bowl in the mountain north of Lantern Pass, behind the empty ledge up the way behind the inn, round (-100, -641). A rock floats over a sink in it, with an enormous hollow tree on it. Larry gets across from the east with the flight he has; once somebody's over, the tree lets down a root, so everybody can.

The world really is under it. The hollow goes on down through the rock, through the tree's roots, through the ground, and comes out of the roof of a ravine about seventy metres further down. Nobody's moved anywhere: you fall, and you go on falling. One player going in changes nothing for the others.

## What it's like

**Eerie, all of it** (the owner's rule for this place). Dim, with mist you can't see the end of; quiet enough that you hear what's there; and it notices you. What frightens you in here is never what's in front of you: it's that it was facing the other way a moment ago. So: nothing jumps out and nothing screams, but nothing's ever quite innocent either. Anything new that's put in here has to pass that: what does it do when you're not looking?

Alice in Wonderland gone wrong. Not a storybook: things are the wrong size and the wrong way up, everybody's been at tea for far too long, and whatever smiles has too many teeth. It's a joke, but it isn't a nice one. Nothing in here kills you and nothing keeps you: you fall slowly, and there's always the teapot, which boils over and blows you back up the way you came.

- **The slab** you land on, with a cage hung under it.
- **The tea party**, hung from the roots over your head, their floor your ceiling. A badger, a grown rat and a clockwork monkey. The rabbit's chair has a coat on it and nobody in it. (That's Whe Tu's chair: no stand-in for them.)
- **The roots** of the tree, seen from below, holding on to both walls.
- Lanterns on strings, chairs and cups and cards adrift, mushrooms you bounce on, a brook at the bottom, a fall that falls up.

## The five doors

The new characters are got on the other side of them. Five characters, five doors:

| Door | Where | What's wrong with it |
|---|---|---|
| The red one | High on the wall, over a rope ladder | Skulls, barbed wire, and a label: TASTE ME |
| The chessboard | Leaning on a ledge, no wall behind it | Broken looking-glass all round it, and somebody's put a hoof through two squares |
| The gate | In an arch on a stone that hangs in chains | It's shut with lightning |
| The cage | Under the slab | It's the only door here that's locked from the outside |
| The mouth | A tree that grew teeth. The door's at the back of the throat | DRINK ME |

**Decided:** there are doors, the characters are behind them, it's demented. **Open, and the owner's or Dot's to say:** which beast opens which door, who's behind which, how the proof of a beaten beast is carried (Dot: quests, saves and rewards), what each can do. No placeholder models: a door stays shut until there's somebody to be behind it.

## How it's made

`tools/land/sculpt_wonder.py` and `.gd` carve the ravine, the slab, the arch, the roots, the toothed tree and the shaft (`assets/models/wonderland/`). `scripts/world/wonderland.gd` puts them up, `scripts/world/wonder_things.gd` draws what's in it.
