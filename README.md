# ScaleShade

Scale model build tracker for Android tablets: annotated manuals, painting plan per step, paint stock and
cross-brand paint matches, decals, scheme variants and shopping list. Works offline.

## Development

```sh
flutter pub get
dart run build_runner build   # after changing database tables
flutter analyze
flutter test
flutter run                    # with the tablet plugged in
```

Code layout: `lib/core/` (database, theme, navigation, shared widgets) and one folder per feature under
`lib/features/`. Functional specs are in `docs/specs.md`, validated screens in `docs/screens.md`.
