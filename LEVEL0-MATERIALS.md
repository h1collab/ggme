# Level 0 material pass
Based on the Afterlight branch. The reference image guided the palette and fixture shapes but is not shipped. The playable layout, collision, original objectives, blackout timing and all Afterlight levels are unchanged.

- The campaign and title share one seamless short-loop carpet data texture. The ground uses world coordinates, mip filtering, compressed-pile tonal variation and soft isolated damp marks, rather than sampling the wallpaper.
- A small R8 contact-occlusion map bakes from the wall/skirting positions once during level preparation and follows alternate map openings. The mobile-safe shader blends existing light pools; there are no new dynamic lights or always-on shadow render passes.
- Narrow skirting, low-contrast vertical wallpaper weave, warmer T-bars and four-tube recessed fixtures match the reference better.
- To regenerate the original asset: run `python tools/make_backrooms_carpet.py` with NumPy and Pillow. No external image files are needed for the carpet.

## Photoreal pass
The actual floor detail comes from Rohit Seervi's [Dirty Carpet](https://polyhaven.com/a/dirty_carpet) from Poly Haven, CC0. Derived texture: `backrooms/lobby/scan.webp`. Its packed channels contain cleaned pile luminance and tangent-normal XY, with the original roughness modulating micro-relief. The original variation map supplies low-frequency wear. The player's supplied reference remains unshipped.

- Light spill uses the existing fixture grid and circuit timing, with surface-facing cosine and distance falloff, continuous sampling across open cell boundaries, and a recessed fixture's weaker ceiling bounce. Local dynamic lamps light props only; the player's real flashlight still lights the environment. No extra dynamic lights or full-screen post-processing.
- The room geometry is independent of the look: all collision boundaries and entrances remain where they were. Full native Android performance needs a device run.
- Optional reproduction: download the CC0 Diffuse, normal GL and Rough 1K JPGs as `Diffuse.jpg`, `nor_gl.jpg`, `Rough.jpg` respectively. The packer checks the original file hashes before using them.

## Wallpaper and acoustic ceiling
Level 0 uses the **wallpaper** and **ceiling_tiles_2** texture sets from [Backrooms PBR texture pack](https://opengameart.org/content/backrooms-pbr-texture-pack) by **methodical pixel**, CC0. These are independently authored game materials, not extracted from Escape the Backrooms.
`tools/make_backrooms_room_surfaces.py <backrooms.tar.gz>` verifies the six source images and packs graded luminance and roughness-modulated XY relief for the lobby shader. It preserves shallow paper seams and normal detail without the large original material maps, and avoids adding any lighting or draw passes. The acoustic ceiling uses the texture's real joints aligned to the four-tube troffers. The old wallpaper image is still available to the other areas that use it, but no longer bound in Level 0.
