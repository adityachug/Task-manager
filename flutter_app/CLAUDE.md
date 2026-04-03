# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run the app
flutter run

# Run tests
flutter test

# Run a specific test file
flutter test path/to/test_file.dart

# Lint/analyze the codebase
flutter analyze

# Format code
dart format .

# Clean and rebuild
flutter clean && flutter pub get
```

## Architecture

- **Entry point**: `lib/main.dart` - Contains the `MyApp` root widget and `MyHomePage` counter demo
- **Structure**: Standard Flutter layout with Material Design
- **State management**: Uses Flutter's built-in `setState` for local widget state
- **Theming**: Configured via `ThemeData` in `MyApp` with color scheme customization
- **Linting**: Uses `flutter_lints` package with default Flutter lint rules (`analysis_options.yaml`)

## Dependencies

- `flutter` (SDK)
- `cupertino_icons` (iOS-style icons)
- `flutter_test` (testing, dev dependency)
- `flutter_lints` (linting, dev dependency)
