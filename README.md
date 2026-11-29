# BACKROOMS: BELOW ZERO

A first-person liminal horror game by ZORIX. Chapter 01: The Service Floor. Chapter 02: Level 94 (Motion).

A maintenance technician trips in a late-night service corridor and wakes up in
the yellow rooms. Follow Nora's recordings, get through the red hospital hall,
and restore the garage lift. Its next stop is an open-air neighborhood: find the three relays to use the broadcasting station. The new story still ends on **TO BE CONTINUED**.

**Chapter order:** Level 0 → Level ! → Level 1 → Level 94. On a new installation, the title’s **Play Level 94** button jumps straight to the meadow. The game checkpoints each new
level and saves the collected recordings and active breakers within that level.
The Field Archive retains Nora’s three transcripts, the optional garage audit and the outgoing Station 94 signal.
Use the pause menu or title menu to review previously recovered records. No internet connection is
required to play.

## Play

- Android: open the newest successful [Backrooms Android workflow](https://github.com/h1collab/ggme/actions/workflows/backrooms.yml?query=branch%3Abackrooms-below-zero). Download and unzip the artifact, then open the APK. The test build is arm64 and supports landscape. House 01 installs separately from earlier sideloads and does not inherit their device saves.
- Touch: left stick moves, drag the right side to look, tap **USE** on an item,
  and toggle **RUN** or **LIGHT**. Level ! starts with sprint enabled.
- Desktop: open the root project in Godot 4.7.2 and press F6 only when editing
  the Backrooms scene; use F5 to launch the game from the title. WASD moves,
  mouse looks, E uses, Shift runs, F toggles light, and Esc pauses/skips intro.
- The pause menu has audio and reduced camera-motion settings.

## Build and verify

```sh
python -m pip install Pillow==11.3.0
python tools/fetch_backrooms_94_assets.py
godot --headless --path . --import
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path . --script backrooms/smoke.gd -- --touch --require-photo94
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

Level 94 uses original hills, two-storey houses and grass geometry. The paved road curves right under a low overcast, with a physical arrow sign and weathered yellow center line. The user-supplied visual reference was used for layout and atmosphere only and is not packaged. Wind and footsteps animate the grass blades in one instanced shader. The level was inspired by [Backrooms Wiki: Level 94 — Motion](https://backrooms-wiki.wikidot.com/level-94), without reusing its prose or images.

### Level 94 photographic sources

The environment uses original 3D terrain, structures and animation with the following [Poly Haven CC0](https://polyhaven.com/license) surfaces and photographs: [Grass Ground](https://polyhaven.com/a/grass_ground), [Grass Path 2](https://polyhaven.com/a/grass_path_2), [Weathered Plank Siding](https://polyhaven.com/a/weathered_plank_siding), [Grey Roof 01](https://polyhaven.com/a/grey_roof_01), [Suburban Field 01](https://polyhaven.com/a/suburban_field_01) and [Kloppenheim 01](https://polyhaven.com/a/kloppenheim_01). The two photographic panoramas are prepared at 4096×2048; they do not require network when playing. The build script verifies the source checksums; the Android smoke test refuses flat-color fallbacks.

Version 1.3.2 removes grass cards entirely. Grass blades have closed tapered 3D cross-sections, folded profiles and physically shaded surfaces. Visible patches use more or fewer mesh segments by distance; no grass atlas is downloaded or shipped. Terrain materials remain photographic.

Version 1.4.0 adds a Level 0 encounter in the first east corridor. Five banks of lights fail in order without strobe flashes. Toggle the handheld flashlight (LIGHT / F) and hold its beam on the eyes and grin until they fade. Looking away stops the fade. The original illustrated face is an in-world texture, and the completed encounter is saved.

Version 1.4.1 opens House 01 in Level 94. It has a working hinged front door, walkable bedroom, three clear mullioned windows onto the playable hillside, a folded linen bed and a visible railing above. The interior displays an in-game camcorder timestamp and an optional bedside tape. The reference image was not copied into the game.

Version 1.5.0 adds two independent experiences. Under **Other Modes → Treasure Hunt**, **Salvage Shift** is an offline solo run: scan for randomized caches, carry up to three, deposit at least 320 credits and take the lift before time runs out. Louder movement attracts the Watcher. Only completed extractions count toward the separate high score. Controls: Q or SCAN, E or USE, F or LIGHT, and Shift or RUN. Inspired by the search–deposit–extract format of Eggy Party's Treasure Hunt, with original props, map, fiction and game logic. In **Level 94**, enter House 01 and use the VHS cassette on the cabinet to the right to see a future scene dated the following morning. It can be replayed or stopped and does not replace Nora's original bedside recording.

Version 1.6.0 adds Storage Wing, Pump Station and Cold Archive to Treasure Hunt. Each has its own floor plan, colors and landmarks. Open supply boxes, steel safes and gilt trunks with USE, then use the same action again to take the value revealed inside. Opened chests stay in the scene and their contents stay available if your bag is full. MAP (M on desktop) pauses the clock and shows position, heading, deposit and lift; actively scanned nearby chests appear blue. No creatures spawn in Treasure Hunt. The countdown, bank quota, optional extra loot, and separate best score still apply. Story levels and the House 01 recording are unchanged.

Version 1.6.1 remakes all three chests as original 3D props. The supply box uses layered painted planks and iron hardware; the steel safe has a rotating dial and a side-hinged door; the walnut trunk has a curved lid with weathered brass ribs. A staged opening performs the unlocking, actual hinge movement, small in-world light pulse, and loot/value reveal before TAKE is enabled. It draws on [Eggy Party’s official treasure-hunt demonstration](https://www.taptap.cn/moment/718800084354990957) and its in-world treasure discovery presentation. The meshes, materials, timing, UI and audio are original and use no extracted game files. Treasure Hunt remains creature-free.

## Version 1.7.0 — Beyond the Signal

Treasure Hunt no longer ships and has no menu entry. The campaign route is **Level 0 → Level ! → Level 1 → Level 94 → Level 37 → Level 188**. Continue the story by using the Level 94 broadcast station after tuning the three relays. Level 37 has wadeable tiled basins, two pump activators, and an observation exit. Level 188 has a multi-storey courtyard and a directory puzzle that lights up real windows. Its service door leads to **TO BE CONTINUED**. The House 01 future tape and legacy archive remain. When an older completed Level 94 save is available to this installation, Continue advances to the Poolrooms; separate Android app installations do not automatically transfer saves.

The new levels use original geometry, shaders, puzzles, narrative, and sound. Setting inspiration: [Level 37 – Sublimity](https://backrooms-wiki.wikidot.com/level-37) by egglord and [Level 188 – The Courtyard of Windows](https://backrooms-wiki.wikidot.com/level-188) by Kai4C, originally by 1000dumplings, from the Backrooms Wiki ([CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/)). No wiki images or text are shipped. The layout and path between levels are this game's interpretation.

Version 1.7.1 replaces the flat Poolrooms water overlay. Each basin uses its own inlet-to-drain current, a subdivided surface, scene-and-depth refraction, depth absorption, reflected ceiling panels, and eight recent footstep impulses. Pump controls increase the corresponding current and local water sound. Curved outlet streams, 3D droplets, drain grates, steel ladders, wall waterlines and wet coping are modeled in the scene. The water is a lightweight procedural simulation for the game, not a full 3D fluid solver. Existing levels and objectives are unchanged.

Version 1.7.2 moves Android controls to a fixed lower edge control rail. It includes original vector artwork for move, interact, run, flashlight, pause, skip and tape stop. Icons keep a consistent location, disabled actions are visibly muted, and the current action appears inside the rail rather than over the scene. The right-hand swipe area remains available above the rail; the left side or thumb pad captures motion independently. The lower rail respects available display insets. Desktop keyboard movement and interactions are unchanged.

Version 1.7.3 removes the mobile action bar and joystick art. The same PC-style E keycap and action text appear on both Android and desktop, only when the player faces something usable. Keyboard controls are WASD, mouse, E to interact, F for light, Shift to sprint and Esc to pause or skip. On touch, drag left to move and right to look, tap the prompt to use it, hold a full left drag briefly to sprint, tap two fingers on the right together for light, and tap the small Esc prompt to pause or skip. No Steam distribution is implied by the UI style.

Version 1.7.4 presents a full-screen field archive loading card on Start, Continue, and between major sectors, with the destination name/number and a short atmospheric line. The running signal is indeterminate rather than a fabricated percentage. The card is presented before scene construction; reduced-motion settings keep the signal marker stationary.

Version 1.7.5 adds destination-specific scene stills to the load card, including the prologue, all six levels and Lift 01. The eight images are screenshots rendered from the actual game without HUD or puzzle solutions. They are compressed 1152×648 WebP, and only the current destination texture is retained while loading.

Version 1.7.6 puts a single full-width Backrooms still above an animated amber loading line and a centered destination tip. The game's eight original views are shuffled between loading screens, with no repeat until the set is used and no immediate repeat at the shuffle boundary. Each load keeps its chosen image until arrival and only holds one still in memory; the footer always labels the actual destination, not the random image. Reduced motion keeps the bar still.

Version 1.7.7 updates all seven Level 94 homes. Photographic siding and roof normals remain, surrounded by actual window recess layers and projecting sills, age-marked trim and metal gutters, a jointed rain pipe, cast concrete steps, and staggered chimney bricks. Glass shading changes with view angle, and some houses gain shutters or a gable vent. Details are combined by material per house. The entrance, walkable bedroom and both tapes at No. 01 are unchanged.

Version 1.7.8 replaces the distant placeholder with a modeled castle on a ridge beyond Level 94: gatehouse, curtain wall, four towers, and warm-lit slits emerging at dusk. The castle is a scenery landmark, not a new destination. Playable boundaries, the numbered houses, and the campaign route are unchanged.

Version 1.7.9 moves the castle farther beyond the town, extends the background hill mesh and the Level 94-only camera range, and preserves the fog and natural distance scale. It remains scenery, outside the playable boundaries.

Version 1.8.0 refines the Level 94 landscape at ground level: the scanned turf varies across the hillside, asphalt has wheel wear and subtle repairs, faded paint and irregular dirt replace the artificial verge stripe, and stones use actual batched geometry. Distance haze keeps the foreground clearer and the castle in its distant position. The broadcast station now has photographed cladding, a concrete footing, and a modeled metal double door. Story and collision targets are unchanged. The Level 94 loading still was recaptured from the updated scene.

Version 1.8.1 reworks Level 0 and Level !. The lobby has offset woven wallpaper, damp seams, worn carpet and stained ceiling tiles, with recessed fluorescent fixtures still controlled by the original blackout. The emergency corridor has weathered two-tone walls, worn tile, raised metal door frames with inset glass, conduit, caged emergency lamps and more fully modeled medical carts. The routes, blackout timing, collision, chase and controls are unchanged. The loading stills for both levels were recaptured.

Version 1.8.2 adds real scanned relief to the indoor walls: an original printed wallpaper motif layered over the [Hessian 380 scan](https://polyhaven.com/a/hessian_380) (Poly Haven, colormass and Rico Cilliers), plus [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) (Poly Haven, Amal Kumar) in the emergency corridor. Both sources are CC0. Pinned 2K color and OpenGL normal maps combine with location-dependent wear; the art is visual, and collision and gameplay are unchanged.

Version 1.8.3 lights the Level 0 surfaces with a compact fixture layout that matches occupied cells, fluorescent orientation, and the existing blackout groups. Nearby strips contribute directional falloff rather than a flat fill. Level ! uses red light pools under actual lamp positions and camera-dependent highlights on the polished parts of the tile floor, without adding any strobe. No route, encounter timing, or interaction changes. The two loading stills were recaptured.

Version 1.8.4 adds a short first-person Level 0 to Level ! transition: open the EXIT after listening to all three recorders, lose the signal and fall into the hall, look back as the chase score starts, then follow Nora’s radio subtitle toward the steel door. The camera sequence can be skipped, mapped handoff preserves the original chase grace period, and smooth localized red emergency light pulses stay steady in reduced-motion mode. Existing Level ! checkpoints resume at the chase without replaying the entrance.

Version 1.8.5 replaces the Level ! pursuer with an original modeled Skinstealer with a textured coat, molded fingers, a face map and a jointed chase pose. An original Smiler silhouette briefly emerges by a ward door as players approach; it is atmospheric and adds no hitbox. The original Level 0 flashlight encounter and Level 1 patrol are unchanged.

Version 1.8.6 replaces the handmade Skinstealer with a downloaded, skinned and textured GLB. The historical model is credited in the 1.8.6 source. The hall Smiler uses the user’s RGB-fringed reference image, with its black background masked in-engine. Pursuit timings and the Level 0 encounter are unchanged.

Version 1.8.7 removes Skinstealer and uses the reference Smiler as the sole Level ! pursuer. The emergency ward now has modeled ceiling grids and vents, varied door faces and handles, revised wall rails, open medical carts, and scanned [Terrazzo Tiles](https://polyhaven.com/a/terrazzo_tiles) by Amal Kumar / Poly Haven (CC0). Cart footprints and the chase course are unchanged.
