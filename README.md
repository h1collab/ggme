# BACKROOMS: BELOW ZERO

A first-person liminal horror game by ZORIX. Chapter 01: The Service Floor (Archive Edition).

A maintenance technician trips in a late-night service corridor and wakes up in
the yellow rooms. Follow Nora's recordings, get through the red hospital hall,
and restore the garage lift. The chapter ends on **TO BE CONTINUED**.

**Chapter order:** Level 0 → Level ! → Level 1. The game checkpoints each new
level and saves the collected recordings and active breakers within that level.
The Field Archive retains Nora’s three transcripts and the optional garage audit.
Use the pause menu or title menu to review previously recovered records. No internet connection is
required to play.

## Play

- Android: open the newest successful [Backrooms Android workflow](https://github.com/h1collab/ggme/actions/workflows/backrooms.yml?query=branch%3Abackrooms-below-zero). Download and unzip the artifact, then open the APK. The test build is arm64 and supports landscape. Archive Edition installs as a separate app from the initial sideload, which was signed with a temporary key.
- Touch: left stick moves, drag the right side to look, tap **USE** on an item,
  and toggle **RUN** or **LIGHT**. Level ! starts with sprint enabled.
- Desktop: open the root project in Godot 4.7.2 and press F6 only when editing
  the Backrooms scene; use F5 to launch the game from the title. WASD moves,
  mouse looks, E uses, Shift runs, F toggles light, and Esc pauses/skips intro.
- The pause menu has audio and reduced camera-motion settings.

## Build and verify

```sh
godot --headless --path . --import
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script backrooms/smoke.gd -- --touch
```

This branch's project entry point is `backrooms/main.tscn`. The older game
remains on its own branch. Static architecture is batched, procedural surface
detail renders at native resolution, and sounds are synthesized inside the game.
Artwork, layout and story are original for this project. The intro and the lift scene can be skipped, and reduced motion is available in the pause menu. It takes its liminal-space
premise from common Backrooms lore; no wiki text or images are embedded.
Font licenses are in `ferry/fonts/`.

To add a level, extend the chapter sequence and checkpoint routing in
`backrooms/game.gd`, then give the stage an environment and exit in
`backrooms/world.gd`. Existing chapters should retain their checkpoint indices.
