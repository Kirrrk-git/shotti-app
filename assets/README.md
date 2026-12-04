# Asset Guidelines

Create these directories as real design assets are added:

- `assets/brand/` — original logo/mark and app icon source files.
- `assets/mascot/svg/` — legacy SVG mascot assets; current UI uses `ClayBuddyPainter` (`lib/core/widgets/mascot/clay_buddy_painter.dart`) synced to the Rive buddy rig in `tool/mascot/rive/` (`scene.rml`, `clay_grain.png`, `rive.yaml`, ready to publish to `assets/mascot/shotti_buddy.riv` once signed into Rive CLI).
- `assets/fonts/` — licensed bundled font files and license texts.
- `assets/illustrations/` — original SVG/PNG illustrations used in empty and onboarding states.
- `assets/sample_references/` — only original, user-supplied, or license-cleared demonstration photos.
- `assets/animations/` — optional small, purposeful animations; do not require remote assets for critical flows.
- `assets/ASSET_SOURCES.md` — record every third-party asset's source URL, author, license, attribution requirements, and date obtained.

Don't create fake production photo assets using scraped social media content. Keep the capture, overlay, and review flows usable without network images.
