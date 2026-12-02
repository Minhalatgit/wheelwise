# Wheelwise

Flutter app (iOS and Android) built with Clean Architecture, Bloc and Supabase.
Architecture rules and conventions are in [AGENTS.md](AGENTS.md).

## Setup

1. Install [FVM](https://fvm.app) and run `fvm install` (uses the version in `.fvmrc`).
2. Copy `.env.example` to `.env.dev` and `.env.prod`, then fill in each Supabase project's URL and publishable key.
3. Run:

```bash
fvm flutter pub get
fvm flutter gen-l10n
fvm flutter run --flavor dev -t lib/main_dev.dart
```

## Checks

```bash
fvm flutter analyze
fvm flutter test --exclude-tags integration
```

Data source integration tests need a local Supabase (`supabase start`, requires Docker), then:

```bash
fvm flutter test --tags integration
```
