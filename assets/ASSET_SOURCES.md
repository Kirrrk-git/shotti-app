# Asset Sources

All bundled media assets in Shotti must be original, fully licensed, or in the public domain. Record entries using this template before shipping any asset:

| Asset / file | Source | Creator | License / terms | Attribution needed? | Date added | Used in |
|---|---|---|---|---|---|---|
| `assets/sample_references/sample_portrait.jpg` | Original generation for Shotti | Antigravity AI Image Model | Project-owned / Free commercial use | No | 2026-10-28 | Phase 3 "Try a Sample" reference photo flow |
| `assets/sample_references/sample_flatlay_coffee.jpg` | Original generation for Shotti | Antigravity AI Image Model | Project-owned / Free commercial use | No | 2026-10-28 | Phase 3 "Try a Sample" reference photo flow |
| `assets/sample_references/sample_architecture.jpg` | Original generation for Shotti | Antigravity AI Image Model | Project-owned / Free commercial use | No | 2026-10-28 | Phase 3 "Try a Sample" reference photo flow |
| `assets/demo_gallery/demo_*.jpg` (6 demo photos) | Original generation for Shotti | Antigravity AI Image Model | Project-owned / Free commercial use | No | 2026-11-29 | Explore Pinterest grid, Home popular strip, Friends feed & Profile showcase |
| `assets/mascot/svg/*.svg` (26 states) | Legacy ghost-cat SVG set retained on disk during transition | Project-built (`tool/mascot/build_mascot.py`) | Project-owned / Free commercial use | No | 2026-11-21 | Superseded by Heartbeat Clay Buddy (`ClayBuddyPainter` + `tool/mascot/rive/`) |
| `tool/mascot/rive/` (`scene.rml`, `clay_grain.png`, `rive.yaml`) & `lib/core/widgets/mascot/clay_buddy_painter.dart` | Original clay pocket-camera buddy rig & procedural grain texture based on the user's Option A character render | Project-built (Rive CLI RML + custom Flutter GPU painter) | Project-owned / Free commercial use | No | 2026-12-02 | Onboarding coach, Empty states, Camera HUD, Review, Home, Profile |
| `assets/recreation_pairs/recreated_*.jpg` (4 layout-matched recreation pairs) | Original AI recreation pairs matched to bundled sample and demo photos | Antigravity AI Image Model (`image-generator`) | Project-owned / Free commercial use | No | 2026-12-02 | Onboarding showcase reel, Versatility pairs, Camera coach preview, Compare finale |
| `assets/media/shotti_splash.mp4`, `assets/media/shotti_splash_v2.mp4` & `assets/media/shotti_splash_poster.png` | User-supplied Shotti 3D clay mascot splash animation (`v2` edited locally for `9:20` fit, `48 fps` `'o'` outro, and `#FFFBF7` fade) & poster still | Project owner / derived in-repo | Project-owned / Free commercial use | No | 2026-12-09 | `SplashScreen` intro playback (`v2`) and reduced-motion / fallback poster |
| `assets/brand/shotti_app_icon.png` & launcher icon sets (`android/`, `ios/`, `windows/`) | User-supplied winking `'S'` mascot shaded with 3D clay coral-pink volume, deep berry eyes, and pink ambient glow | Project owner / derived in-repo | Project-owned / Free commercial use | No | 2026-12-09 | App launcher thumbnails and Android adaptive icon |
| `assets/fonts/PlusJakartaSans-*.ttf` & `assets/fonts/JetBrainsMono-*.ttf` | Google Fonts / GitHub official releases (SIL Open Font License 1.1; licenses included in `assets/fonts/`) | Tokotype & JetBrains | SIL OFL 1.1 | License bundled (`*-OFL.txt`) | 2026-12-03 | App typography system (`PlusJakartaSans`) and camera telemetry readouts (`JetBrainsMono`) |

## Guidelines
- Prefer original or project-generated assets.
- Do not assume that an image can be bundled merely because it is visible on a public website or social feed.
- All 3 sample reference photographs are clean, non-copyrighted, high-aesthetic compositions designed specifically to validate alignment, level sensing, and review workflows without requiring account creation.
