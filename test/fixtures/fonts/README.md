# Bundled test fonts (goldens only)

These font files are **not** app font assets and are not declared in
`pubspec.yaml` (spec §5.2 forbids a custom app font asset). They are copied
from the pinned Flutter 3.50.4 SDK cache
(`bin/cache/artifacts/material_fonts/`) so golden tests render deterministic
text and icons on any host without depending on system fonts:

- `Roboto-Regular.ttf`, `Roboto-Medium.ttf`, `Roboto-Bold.ttf`
  — Roboto, Apache License 2.0, see `Roboto_LICENSE.txt`.
- `MaterialIcons-Regular.otf`
  — Material Icons, CC BY 4.0 (Attribution 4.0 International), see
  `MaterialIcons_LICENSE.txt`.

They are loaded in-process via `FontLoader` by `test/helpers/golden_fonts.dart`.
