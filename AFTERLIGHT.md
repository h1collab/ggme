# Backrooms: Exit Protocol — Afterlight

Finish the original Floor 1000 ending and select **AFTERLIGHT / START CHAPTER**.
On an existing completed save, **CONTINUE** opens the same ending menu. Afterlight
has its own checkpoint and does not change the original first or second ending.

| Order | Backrooms Wiki level | This game's adaptation |
|---|---|---|
| 1 | [Level 36 · Timeless Airport](https://backrooms-wiki.wikidot.com/level-36) | Follow baggage belts and the transfer manifest to board from Gate 02. |
| 2 | [Level 2 · Abandoned Utility Halls](https://backrooms-wiki.wikidot.com/level-2) | Navigate narrow industrial passages and complete a timed pressure transfer. |
| 3 | [Level 4 · Abandoned Office](https://backrooms-wiki.wikidot.com/level-4) | Black out the false windows and identify the safe Almond Water dispenser. |
| 4 | [Level 5 · Terror Hotel](https://backrooms-wiki.wikidot.com/level-5) | Use the guest ledger and vintage record players to reply to a signal. |
| 5 | [Level 11 · The City That Never Sleeps](https://backrooms-wiki.wikidot.com/level-11) | Look for a call box that transmits rather than echoes. |

The levels, visual references and attributions are from the cited Wiki. Afterlight's
characters, route, puzzles and inter-level transitions are game adaptations, not the
Wiki's standard itinerary. See [level credits](backrooms/CREDITS-AFTERLIGHT.txt).

From a checkout with Godot 4.7.2, run the usual photo fetch/import first. For an
isolated local hosted test (do not point tests at a personal game save):

```sh
python3 tools/fetch_backrooms_94_assets.py
godot --headless --path . --editor --import
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script tools/backrooms_afterlight_test.gd
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --resolution 864x396 \
  --script tools/backrooms_afterlight_test.gd -- --touch --android-title
```

The desktop smoke suite walks through collision and actual interaction prompts, tries
wrong answers and countdown expiry, reloads at two different checkpoints, and checks
that Afterlight replay leaves original endings intact. Android real-device frame time,
upgrade install and native Play Games need separate checks before any release.
