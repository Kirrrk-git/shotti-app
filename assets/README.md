# Asset Guidelines

Create these directories as real design assets are added:

- `assets/brand/` — original logo/mark and app icon source files.
- `assets/mascot/svg/` — 26 resolution-independent SVG mascot states (`pose_*`, `exp_*`, `act_*`), generated deterministically from shared vector parts by running `python tool/mascot/build_mascot.py` (which also updates `lib/core/widgets/mascot/shotti_silhouette.dart`). Legacy `assets/mascot/*.png` raster cutouts are no longer bundled in `pubspec.yaml` and can be deleted once confirmed.
- `assets/fonts/` — licensed bundled font files and license texts.
- `assets/illustrations/` — original SVG/PNG illustrations used in empty and onboarding states.
- `assets/sample_references/` — only original, user-supplied, or license-cleared demonstration photos.
- `assets/animations/` — optional small, purposeful animations; do not require remote assets for critical flows.
- `assets/ASSET_SOURCES.md` — record every third-party asset's source URL, author, license, attribution requirements, and date obtained.

Don't create fake production photo assets using scraped social media content. Keep the capture, overlay, and review flows usable without network images.
