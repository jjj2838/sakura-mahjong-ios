# Sakura Mahjong: Zen Garden

Native iPhone mahjong solitaire. SwiftUI shell, SceneKit 3D board, iOS 17+, portrait only.

Home-screen name: **Sakura Mahjong**. App Store name: **Sakura Mahjong: Zen Garden**.

## Open

```bash
brew install xcodegen
xcodegen generate
open Mahjong.xcodeproj
```

Bundle id `com.jjj2838.mahjong`, version 1.0 (1), automatic signing.

## Engine checks

On Linux, with Swift installed:

```bash
./scripts/verify-engine.sh
```

The campaign has 1,000 seeded levels in 20 chapters. Flowers match any flower, and seasons match any season. Xcode unit tests live in `MahjongTests` and check free-tile rules plus solvability of every campaign level and a run of daily boards.

## Preview renders

```bash
python3 scripts/rebuild_logo.py
python3 scripts/render_previews.py
```

Blender renders the same 3D tile, pedestal, camera, and lighting setup as the SceneKit scene. Pillow composites the garden backdrop and HUD into `previews/home_preview.png`, `previews/early_level_preview.png`, `previews/level_12_preview.png`, and `previews/level_250_preview.png`.

## TestFlight

`.github/workflows/testflight.yml` is manual (`workflow_dispatch`). It selects Xcode 26 on `macos-15`, generates the project, archives unsigned, then exports and uploads with App Store Connect API key secrets:

- `ASC_KEY_ID`
- `ASC_ISSUER_ID`
- `ASC_PRIVATE_KEY` (raw `.p8` PEM or base64)
- `APPLE_TEAM_ID`

Optional input: `build_number`.

## Art

See `ASSETS.md`. Drop replacement 3x PNGs into `Mahjong/Assets.xcassets` using the same filenames.
