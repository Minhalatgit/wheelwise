# AGENTS.md — Wheelwise

## Project overview

- **App:** Wheelwise — Flutter mobile app
- **Platforms:** iOS and Android only (no web, no desktop)
- **Backend:** Supabase
- **Architecture:** Clean Architecture, feature-first, Bloc for state management
- **Flutter SDK:** pinned with FVM (`.fvmrc`, currently 3.50.1). Always run Flutter through `fvm flutter ...`, never a global `flutter`.
- **Material import:** Material lives in the `material_ui` package. Import `package:material_ui/material_ui.dart` — never the deprecated `package:flutter/material.dart`.
- **Org / bundle ID:** TBD — do not invent one; ask if it is needed.

## Implementation patterns

How screens, forms, errors, snackbars, images, data access and tests are written is defined in `docs/PATTERNS.md`. Read it before writing feature code; this file wins if they disagree.

## Golden rules

1. **Bloc only.** Never use `Cubit`, `ChangeNotifier`, `setState` for business state, Riverpod, Provider-based state, or any other state solution. Exceptions:
   - `setState` for purely local, ephemeral widget UI state (e.g. an animation toggle).
   - Exactly one `ChangeNotifier`: the stateless `GoRouterRefreshStream` adapter in `app/router/`, which only relays the auth Bloc's stream to go_router's `refreshListenable`. No other `ChangeNotifier`/`ValueNotifier` may be created for app state.
2. **Blocs never call repositories or data sources.** A Bloc depends only on use cases. This applies even when a use case is a simple pass-through.
3. **Dependency direction:** `presentation → domain ← data`.
   - `domain` is pure Dart: no imports from `package:flutter`, `supabase_flutter`, `data/`, or `presentation/`.
   - `data` imports `domain` (to implement its interfaces) — never `presentation`.
   - `presentation` imports `domain` — never `data`.
4. **Everything is testable.** Every class receives its dependencies through its constructor and depends on abstractions. No class may access `Supabase.instance`, `GetIt.I`/`getIt`, or other global singletons internally. Exceptions — the composition root only:
   - `main_*.dart` and `core/di/` may create and register concrete implementations.
   - `app/` (route builders in `app/router/` and root providers in `app/app.dart`) may resolve Blocs via `getIt<XBloc>()`.
   - Pages, widgets, Blocs, use cases, repositories and data sources may **not** touch `getIt` — pages read Blocs from `context` only.
5. **No code generation for models/state.** No `freezed`, no `json_serializable`, no `injectable`. Write entities, models, events and states by hand using `Equatable`. (The only codegen allowed is `flutter gen-l10n` for localization.)
6. **Tests ship with the code.** Every new use case, repository implementation, model, and Bloc must have tests in the same change.
7. **No hardcoded user-facing strings or colors.** Strings come from localization (ARB files); colors and text styles come from the theme.

## Folder structure

```
lib/
  app/
    app.dart                    # MaterialApp.router, themes, localization, root BlocProviders
    router/app_router.dart      # go_router configuration and redirects
    theme/
      app_theme.dart            # AppTheme.light / AppTheme.dark (ThemeData)
      app_colors.dart           # color palette / ColorSchemes
      app_text_styles.dart
      theme_extensions.dart     # custom ThemeExtensions for non-Material tokens
    config/
      env.dart                  # loads .env.<flavor> and exposes typed values
      flavor.dart               # Flavor enum (dev, prod)
    bootstrap.dart              # shared startup called by main_*.dart
    app_bloc_observer.dart      # logs Bloc transitions (dev flavor only)
  core/
    di/injection.dart           # get_it registrations (the ONLY place concrete types are wired)
    error/
      exceptions.dart           # exceptions thrown inside the data layer
      failures.dart             # sealed Failure returned by repositories
    result/result.dart          # sealed Result<T>: Success<T> | Err<T>
    usecase/usecase.dart        # UseCase<T, Params> interface + NoParams
    widgets/                    # shared, feature-agnostic widgets
    utils/
  features/
    <feature_name>/
      domain/
        entities/
        repositories/           # abstract interfaces only
        usecases/               # one class per action
      data/
        models/                 # DTOs: fromJson / toJson / toEntity
        datasources/            # remote (Supabase) and local (shared_preferences): interface + impl
        repositories/           # *_repository_impl.dart
      presentation/
        bloc/                   # *_bloc.dart, *_event.dart, *_state.dart
        pages/
        widgets/
  l10n/
    app_en.arb                  # source of truth for strings
  main_dev.dart
  main_prod.dart
test/                           # mirrors lib/ exactly
  helpers/                      # shared mocks, pump helpers, test utilities
  fixtures/                     # JSON fixtures for model tests
supabase/                       # Supabase CLI project: migrations, seed.sql, functions
analysis_options.yaml           # flutter_lints
.env.example                    # committed template; .env.dev / .env.prod are git-ignored
```

A new feature must follow the `domain / data / presentation` layout exactly. The only exception is `features/home/`, a presentation-only placeholder page that will be replaced once the first real feature exists. Do not create shared "utils" dumping grounds inside features; anything shared across features goes in `core/`.

## Core contracts

These live in `core/` and must be used as-is. Do not introduce `fpdart`, `dartz`, or an alternative `Either`.

```dart
// core/result/result.dart
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}
```

```dart
// core/usecase/usecase.dart
abstract interface class UseCase<T, Params> {
  Future<Result<T>> call(Params params);
}

final class NoParams extends Equatable {
  const NoParams();
  @override
  List<Object?> get props => [];
}
```

Use cases that expose a stream (e.g. auth state) may use a separate `StreamUseCase<T, Params>` interface returning `Stream<T>`; add it to `core/usecase/` rather than inventing per-feature variants.

### Error handling flow

| Layer | Responsibility |
|---|---|
| Data source | Calls Supabase or local storage. On error, **throws** an exception from `core/error/exceptions.dart` (e.g. `ServerException`, `AuthenticationException`, `RateLimitException`, `NotFoundException`, `CacheException`). Never returns `Result`. |
| Repository impl | Calls data sources, **catches** exceptions, maps them to a `Failure`, maps models → entities, returns `Result<T>`. Never throws. |
| Use case | Contains business logic, returns `Result<T>`. Never throws. |
| Bloc | Pattern-matches on `Result` with `switch` and emits success/failure states. Never sees exceptions. |
| UI | Maps the failure in state to a localized message. |

Exceptions must never cross into `domain` or `presentation`. Never use raw strings as errors.

**Failures:** `Failure` is a `sealed` class, and Dart only allows a sealed class to be subclassed inside its own library. Therefore **all Failure subclasses live in `core/error/failures.dart`** — never declare a Failure in a feature folder (it will not compile). The core set: `ServerFailure`, `NetworkFailure`, `AuthenticationFailure`, `RateLimitFailure`, `NotFoundFailure`, `PermissionFailure`, `ValidationFailure`, `CacheFailure`, `UnexpectedFailure`. Bloc/UI code switches over `Failure` exhaustively. If a genuinely feature-specific failure is ever needed, ask first; the agreed escape hatch is a non-sealed `abstract class FeatureFailure extends Failure` in `core/error/failures.dart` that features may extend.

**Exception naming:** app exception and failure names must not shadow types exported by `supabase_flutter` — notably `AuthException`, `PostgrestException`, `StorageException`, `FunctionException`. Data sources catch Supabase's exceptions and rethrow ours (e.g. Supabase `AuthException` → our `AuthenticationException`).

## Naming conventions

| Thing | Class name | File name |
|---|---|---|
| Entity | `Vehicle` | `vehicle.dart` |
| Model (DTO) | `VehicleModel` | `vehicle_model.dart` |
| Repository interface | `VehicleRepository` | `vehicle_repository.dart` |
| Repository impl | `VehicleRepositoryImpl` | `vehicle_repository_impl.dart` |
| Remote data source (Supabase) | `VehicleRemoteDataSource` / `VehicleRemoteDataSourceImpl` | `vehicle_remote_data_source.dart` (interface + impl) |
| Local data source (shared_preferences) | `ThemeLocalDataSource` / `ThemeLocalDataSourceImpl` | `theme_local_data_source.dart` (interface + impl) |
| Use case | `GetVehicles` (verb phrase) | `get_vehicles.dart` |
| Use case params | `GetVehiclesParams` (in the use case file) | — |
| Bloc | `VehiclesBloc` | `vehicles_bloc.dart` |
| Events | `sealed class VehiclesEvent`; subclasses in past tense: `VehiclesRequested`, `VehicleDeleted` | `vehicles_event.dart` (`part of` the bloc) |
| States | `sealed class VehiclesState`; subclasses: `VehiclesInitial`, `VehiclesLoadInProgress`, `VehiclesLoadSuccess`, `VehiclesLoadFailure` | `vehicles_state.dart` (`part of` the bloc) |
| Page | `VehiclesPage` | `vehicles_page.dart` |

Files are `snake_case`; one public class per file except for event/state `part` files and a use case's own params class.

## Layer rules

### Domain
- Entities are immutable, extend `Equatable`, contain no JSON logic.
- Repository interfaces return `Future<Result<T>>` or `Stream<...>` of domain types only.
- Each use case is a single class implementing `UseCase<T, Params>` with one public `call` method.
- Params classes extend `Equatable`. Use `NoParams` when there are none.

### Data
- Models are separate from entities. A model has `fromJson`, `toJson`, and `toEntity()` (and a `fromEntity` factory if writes need it).
- Data sources are an abstract interface plus one implementation, of two kinds:
  - **Remote** (`XRemoteDataSource`): talks to Supabase; receives `SupabaseClient` via its constructor.
  - **Local** (`XLocalDataSource`): persists small key-value data (theme mode, flags); receives `SharedPreferencesAsync` via its constructor. Keys are private constants inside the data source. Never store secrets or auth tokens here (Supabase manages its own session).
- Data sources contain no business logic and no mapping to entities — only storage calls and raw → model conversion.
- Repository implementations depend on data source **interfaces**, never implementations.

### Presentation
- A Bloc's constructor takes use cases only (plus other plain value dependencies if truly needed).
- Blocs must not depend on other Blocs. Coordinate through use cases/streams or at the widget layer (`BlocListener`).
- Events and states are `sealed` classes with `Equatable`. States are immutable.
- Register event handlers with `on<Event>`. Use `bloc_concurrency` transformers (`droppable`, `restartable`, `sequential`) when concurrency matters (e.g. search → `restartable`).
- Blocs are created in the **route builder** in `app/router/` (`BlocProvider(create: (_) => getIt<XBloc>()..add(...), child: const XPage())`), or at the app root for app-wide Blocs. Pages and widgets never call `getIt`; they read Blocs with `context.read` / `BlocBuilder` / `BlocListener` / `BlocSelector`.
- Widgets contain no business logic and never call use cases directly.
- One Bloc per screen or flow — no giant feature-wide Blocs.

## Dependency injection (`get_it`)

- All registrations live in `core/di/injection.dart`, split into one function per feature (e.g. `_initAuth()`), called from a single `configureDependencies(...)`, which also initializes Supabase. `app/bootstrap.dart` loads the env file, then calls it with values from `env.dart`.
- `SupabaseClient`, `SharedPreferencesAsync`, data sources, repositories, use cases → `registerLazySingleton`.
- Blocs → `registerFactory` (a fresh instance per page). App-wide Blocs (e.g. `AuthBloc`) may be singletons provided at the app root.
- Always register against the abstract type: `getIt.registerLazySingleton<VehicleRepository>(() => VehicleRepositoryImpl(getIt()))`.

## Supabase

- Supabase is initialized once, in `configureDependencies` (`core/di/injection.dart`), with `publishableKey` (not the deprecated `anonKey`); the resulting `SupabaseClient` is registered in DI.
- **Never** reference `Supabase.instance` outside `main_*.dart` / `core/di/`.
- Schema changes are made **only** through migrations in `supabase/migrations/` via the Supabase CLI (`supabase migration new <name>`). Never rely on manual dashboard edits.
- **Row Level Security is enabled on every table**, with explicit policies, in the same migration that creates the table.
- Logic that must not be trusted to the client (payments, pricing, privileged writes) goes in Postgres functions (RPC) or Edge Functions in `supabase/functions/`, not in the app.
- Separate Supabase projects for `dev` and `prod`. Local development uses `supabase start` (requires Docker).
- Never commit Supabase keys. The service-role key must never appear in the app.

## Flavors & environment

- Two flavors: `dev` and `prod`. Entry points: `lib/main_dev.dart`, `lib/main_prod.dart`.
- Configuration lives in `.env.dev` and `.env.prod` at the project root (`KEY=value` lines), loaded at startup with `flutter_dotenv` by `Env.load(flavor)` in `app/config/env.dart`. No other file may read `dotenv` directly.
- The files are declared in `pubspec.yaml` as **flavor-specific assets**, so a build only bundles its own flavor's file.
- Required keys: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` (see `.env.example`). A missing key fails fast at startup.
- `.env.dev` and `.env.prod` are git-ignored. When adding a key, update `.env.example` and `env.dart` together.
- Env files ship inside the app and can be extracted from it, so they may only hold values that are safe to be public (URLs, publishable keys). Never put the Supabase service-role key or other secrets in them.
- Do not use `--dart-define` / `--dart-define-from-file` for configuration.
- Native flavor setup:
  - **Android:** `productFlavors` `dev` / `prod` in `android/app/build.gradle.kts`. `dev` adds the `.dev` application ID suffix; the app label comes from the `app_name` resValue.
  - **iOS:** build configurations `Debug-dev`, `Release-dev`, `Profile-dev` (and `-prod`) plus shared schemes `dev` and `prod` in `ios/Runner.xcodeproj`. The bundle ID (`.dev` suffix for dev) and `APP_DISPLAY_NAME` are set per configuration. When adding a flavor, add the configurations **and** a scheme with the same name.
- The org / bundle ID is still the placeholder `com.example.wheelwise`. When it is decided, change it in `build.gradle.kts` (`namespace`, `applicationId`, Kotlin package path) and in every iOS `PRODUCT_BUNDLE_IDENTIFIER`.

## Theming (light & dark)

- `AppTheme.light` and `AppTheme.dark` are both defined from the start, using Material 3 `ColorScheme`s.
- `MaterialApp.router` always sets `theme`, `darkTheme`, and `themeMode`. Default `themeMode` is `ThemeMode.system`.
- Widgets read colors/typography from `Theme.of(context).colorScheme`, `textTheme`, or a `ThemeExtension` — never `Colors.xxx` or hex literals in widgets.
- Design tokens that Material doesn't cover (e.g. success/warning colors, spacing) go in a `ThemeExtension` with both light and dark values.
- Theme mode (system/light/dark) is user-selectable and persisted: `ThemeBloc` (app root) → use cases (`GetThemeMode`, `SetThemeMode`) → `ThemeRepository` → `ThemeLocalDataSource` (shared_preferences). The domain stores its own enum (e.g. `AppThemeMode`), not Flutter's `ThemeMode`; map it in `app/`.
- Every new screen must be checked in both light and dark mode.

## Localization

- Uses `flutter_localizations` + `intl` with `flutter gen-l10n` (configured in `l10n.yaml`, `generate: true` in `pubspec.yaml`).
- `lib/l10n/app_en.arb` is the source of truth. Every user-facing string goes there with a `@description`.
- Access strings via `AppLocalizations.of(context)` (or a `context.l10n` extension in `core/utils/`).
- Failures map to localized messages in the presentation layer — the domain and data layers never produce user-facing text.
- Use ARB placeholders and plurals instead of string concatenation.

## Routing (`go_router`)

- All routes are defined in `app/router/app_router.dart`. Use named routes / route constants — no hardcoded path strings scattered in widgets.
- Auth gating is done with `redirect`, driven by the app-level auth state. `refreshListenable` uses the `GoRouterRefreshStream` adapter (the single allowed `ChangeNotifier`, see Golden rule 1), which wraps the auth Bloc's `stream` and must cancel its subscription in `dispose`.
- Route builders create the page's `BlocProvider`.

## Testing

Tests mirror `lib/` paths (`lib/features/x/domain/usecases/get_x.dart` → `test/features/x/domain/usecases/get_x_test.dart`).

| Layer | Required tests | Tooling |
|---|---|---|
| Use case | Unit tests with a mocked repository interface | `mocktail` |
| Repository impl | Unit tests with mocked data sources: success → `Success(entity)`, each exception → correct `Failure` | `mocktail` |
| Model | `fromJson` / `toJson` / `toEntity` against JSON fixtures in `test/fixtures/` | `flutter_test` |
| Bloc | State sequences for every event, success and failure paths, with mocked use cases | `bloc_test`, `mocktail` |
| Page / widget | Widget tests with a `MockBloc` (and `whenListen`) | `bloc_test`, `flutter_test` |
| Remote data source | **Integration tests against local Supabase** (`supabase start`), tagged `integration` — these also verify migrations and RLS policies | `flutter_test` |
| Local data source | Unit tests with a mocked `SharedPreferencesAsync` | `mocktail` |

- Do not mock the Supabase query builder chain in unit tests; data sources are covered by the integration tests above.
- Shared mocks live in `test/helpers/`. Register `mocktail` fallback values in a shared setup when needed.
- Widget tests must pump with localization delegates and run under both light and dark themes where appearance matters.
- Unit/widget tests: `fvm flutter test --exclude-tags integration`
- Integration (requires `supabase start`): `fvm flutter test --tags integration`

## Packages

Approved dependencies:

- `supabase_flutter`, `flutter_bloc`, `bloc`, `bloc_concurrency`, `equatable`, `get_it`, `go_router`, `shared_preferences`, `flutter_dotenv`, `material_ui`, `flutter_localizations` (SDK), `intl`
- Dev: `bloc_test`, `mocktail`, `flutter_lints`
- Feature packages: everything in `docs/PLAN.md` section 5 is approved. Add each one only in the ticket/step that needs it.

**Do not add any other package without asking first.** Explicitly disallowed: `freezed`, `json_serializable`, `injectable`, `dartz`, `fpdart`, `provider` (for state), `riverpod`, `get`, `dio`/`http` for Supabase calls, `very_good_analysis` (or any other lint package).

## Code quality

- Lints: the standard `flutter_lints` set (`include: package:flutter_lints/flutter.yaml` in `analysis_options.yaml`). Do not add, remove or `// ignore:` lint rules without asking. `fvm flutter analyze` must report zero issues.
- Doc comments go on core contracts (`core/`) and non-obvious logic — not on every member.
- Format with `dart format .` before committing.
- Prefer `final` variables, `const` constructors, and `sealed`/`final` class modifiers — **except on classes that tests mock directly**. A `final` class cannot be implemented outside its library, so use cases (mocked in Bloc tests) and Blocs must be plain `class`. Repository and data source implementations, entities, models, events and states may be `final` because tests mock their interfaces instead.
- Constructors use private named parameters where the field is private (e.g. `ThemeBloc({required this._getThemeMode})`, called as `getThemeMode:`).
- No `print`; use `dart:developer` `log` (or a logger approved later).
- No `dynamic` outside JSON parsing in models.
- No commented-out code or TODOs without context.

## Commands

```bash
fvm flutter pub get
fvm flutter gen-l10n
fvm flutter analyze
fvm flutter test --exclude-tags integration
fvm flutter run --flavor dev -t lib/main_dev.dart
fvm flutter run --flavor prod -t lib/main_prod.dart
supabase start                      # local Supabase (Docker)
supabase migration new <name>
supabase db reset                   # re-apply migrations + seed locally
```

## Adding a feature — checklist

Work in this order, with tests at each step:

1. **Domain:** entity → repository interface → use case(s) + params → tests for use cases.
2. **Data:** migration (+ RLS) if needed → model + fixtures + tests → remote and/or local data source (interface + impl) → repository impl + tests → remote data source integration tests / local data source unit tests.
3. **Presentation:** events → states → Bloc + `blocTest`s → page/widgets + widget tests.
4. **Wiring:** register in `core/di/injection.dart` → add route in `app_router.dart` → add strings to `app_en.arb`.
5. **Verify:** `fvm flutter analyze` clean, all tests pass, screen checked in light and dark mode.

## Agent workflow

- Do not proceed beyond the agreed scope; ask before starting a new feature or adding a package.
- Never edit generated files (`lib/l10n/gen/`, platform build outputs) by hand.
- Never commit `.env.dev` / `.env.prod` (only `.env.example`).
- Do not commit or push unless explicitly asked.

### Parallel branches

- Feature work happens on a branch from `dev`, in its own git worktree; the PR targets `dev`. The owner merges PRs.
- Each branch records its decisions in `docs/decisions/<branch>.md`, listing items that need the owner first. The PR description repeats that list.
- When a question isn't answered by PLAN.md, PATTERNS.md or this file: take the recommended option and record it. If not confident, take the simplest safe option, add a `TODO(decision): <what and why>` comment at that spot, and list it under "Needs your review".
