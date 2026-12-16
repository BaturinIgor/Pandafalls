# Panda Falls

Cozy iOS puzzle: turn stone channel tiles so the water reaches ponds and flower beds, then restore floating islands with the stars you win. Red panda explorer, art by Igor (Gemini).

- `PandaFalls/` — the app (SwiftUI, iPhone, iOS 16+). `xcodegen generate` in that folder makes the Xcode project.
- `tools/cut_art.py` — cuts Gemini sheets (raw files live in the private repo AI-arts, `pandafalls/raw`) into `PandaFalls/Resources/Art`. Names: `tools/art_map.json`.
- `tools/gen_levels.py` — makes `PandaFalls/Resources/levels.json`; every level stores its solution.
- `.github/workflows/ios.yml` — compile / test / screens / testflight. `asc.yml` — App Store Connect API tasks.
- `docs/` — lessons from Bug Restorers, UI/UX rules, review rubric. Read them before changing UI.
