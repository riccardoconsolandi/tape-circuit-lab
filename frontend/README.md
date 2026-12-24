# TAPE Circuit Lab editor

The Flutter desktop editor. It talks only to the local service in `../backend`
and holds no circuit logic of its own.

- `lib/design_system`: tokens, dialogs, guide and texts shared by every window
- `lib/interactive_lab`: live simulation and Smart Probe
- `lib/physical_editor`: boards, assembly guide and 3D view
- `lib/l10n`: English and Italian texts
- `macos`: the platform that is built and tested; `linux` and `windows` are the
  untouched Flutter templates

Run `flutter analyze` and `flutter test` here. The app itself is built and
started from the project root, as described in the [main README](../README.md).
