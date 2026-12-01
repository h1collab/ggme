# Level 0 material pass
Based on the Afterlight branch. The reference image guided the palette and fixture shapes but is not shipped. The playable layout, collision, original objectives, blackout timing and all Afterlight levels are unchanged.

- The campaign and title share one seamless short-loop carpet data texture. The ground uses world coordinates, mip filtering, compressed-pile tonal variation and soft isolated damp marks, rather than sampling the wallpaper.
- A small R8 contact-occlusion map bakes from the wall/skirting positions once during level preparation and follows alternate map openings. The mobile-safe shader blends existing light pools; there are no new dynamic lights or always-on shadow render passes.
- Narrow skirting, low-contrast vertical wallpaper weave, warmer T-bars and four-tube recessed fixtures match the reference better.
- To regenerate the original asset: run `python tools/make_backrooms_carpet.py` with NumPy and Pillow. No external image files are needed for the carpet.
