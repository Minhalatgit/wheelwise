# Wheelwise — Implementation Patterns

How code is written in this repo, beyond the rules in `AGENTS.md`. Every agent and every ticket follows this file; code review checks against it. `AGENTS.md` wins if the two ever disagree. The `theme` feature is the reference implementation for the layers; copy its shape.

Items marked **(Wave 0)** don't exist yet; ticket `000-foundation` builds them, with tests, before feature work starts. Feature tickets use them and never build their own copy.

---

## 1. Feedback to the user: which UI for which situation

| Situation | UI | Where it comes from |
|---|---|---|
| A field is wrong (empty, not a number, too short) | **Inline error** under the field | `TextFormField.validator`, localized |
| A business rule fails (odometer lower than the last reading) | **Snackbar** | Use case returns `ValidationFailure(reason)` (section 6) |
| A screen or list **fails to load** | **Full `ErrorView`** with message + **Retry** | `XLoadFailure(failure)` state |
| A screen has nothing to show | **`EmptyView`** with message + optional action ("Add your first vehicle") | `XLoadSuccess` with an empty list |
| A **save / delete fails** | **Snackbar**; form keeps its values | `XSubmitFailure(failure)` state |
| A **save / delete succeeds** | Page closes (`pop(true)`) + **snackbar** ("Fuel entry added") | `XSubmitSuccess` state |
| Feature not available yet (Google sign-in, Terms / Privacy, "Email us") | **Snackbar** `l10n.commonComingSoon` | Widget `onPressed`; no Bloc |
| A destructive action (delete) | **Confirm dialog** first | `showConfirmDialog` |
| Loading | `LoadingView` on first load; spinner inside the submit button while saving | `XLoadInProgress` / `XSubmitInProgress` |

Never show a snackbar for a load failure (the screen shows `ErrorView`), and never use a dialog for errors.

### Snackbar helper **(Wave 0)** — `core/utils/snackbar.dart`

```dart
extension SnackBarX on BuildContext {
  /// Shows [message] in the app's standard snackbar, replacing any current one.
  void showAppSnackBar(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
```

- Appearance (floating, shape, colors) is set once in `SnackBarThemeData` inside `AppTheme.light` / `AppTheme.dark`. Widgets never pass colors or behavior.
- The `ScaffoldMessenger` sits above all routes, so a snackbar shown just before `pop()` appears on the previous screen.
- Snackbars are shown **only from a `BlocListener`** (or directly from a widget callback for "coming soon"). Never from inside `BlocBuilder`, never from a Bloc.

---

## 2. Failures → messages

- `failure.localizedMessage(l10n)` in `core/utils/failure_message.dart` is the **only** place a `Failure` becomes text. Its `switch` is exhaustive; adding a failure type or a validation reason without a message fails to compile.
- **One exception (approved 2026-12-03):** auth screens show an action-specific message for `AuthenticationFailure` (e.g. "Incorrect email or password.") via `features/auth/presentation/widgets/auth_failure_message.dart`, because the shared text ("session expired") is wrong there. Every other failure still goes through `localizedMessage`. No other feature may do this without asking.
- HTTP 429 from Supabase becomes `RateLimitFailure` ("Too many attempts. Please wait a minute…") via `guardSupabase`.
- `Failure.message` is for logs only, never shown.

---

## 3. Screen state patterns

### 3.1 Screens that load data (lists, detail, dashboard)

States, per AGENTS.md naming:

```dart
sealed class FuelLogState extends Equatable { ... }
final class FuelLogInitial extends FuelLogState {}
final class FuelLogLoadInProgress extends FuelLogState {}
final class FuelLogLoadSuccess extends FuelLogState { final FuelMonthSummary summary; }
final class FuelLogLoadFailure extends FuelLogState { final Failure failure; }
```

Events: `FuelLogRequested` (first load and Retry), `FuelLogRefreshed` (pull-to-refresh and after a form returns `true`), plus screen-specific ones such as `FuelLogMonthChanged(month)`.

Page body:

```dart
BlocBuilder<FuelLogBloc, FuelLogState>(
  builder: (context, state) => switch (state) {
    FuelLogInitial() || FuelLogLoadInProgress() => const LoadingView(),
    FuelLogLoadFailure(:final failure) => ErrorView(
        failure: failure,
        onRetry: () => context.read<FuelLogBloc>().add(const FuelLogRequested()),
      ),
    FuelLogLoadSuccess(:final summary) when summary.entries.isEmpty => EmptyView(
        message: context.l10n.fuelLogEmpty,
        actionLabel: context.l10n.fuelAddAction,
        onAction: () => _openAddFuel(context),
      ),
    FuelLogLoadSuccess(:final summary) => RefreshIndicator(
        onRefresh: () async =>
            context.read<FuelLogBloc>().add(const FuelLogRefreshed()),
        child: FuelLogList(summary: summary),
      ),
  },
)
```

- Pull-to-refresh keeps showing the current list (the Bloc does not emit `LoadInProgress` for `FuelLogRefreshed`); if the refresh fails, it shows a snackbar and keeps the old data (a `FuelLogRefreshFailure(summary, failure)` state, handled by a `BlocListener`).

### 3.2 Forms (add and edit share one page)

One page and one Bloc per form, used for both create and edit: `FuelFormPage` / `FuelFormBloc`, routes `fuelNew` (`/fuel/new`) and `fuelEdit` (`/fuel/:id/edit`).

```dart
sealed class FuelFormState extends Equatable { ... }
final class FuelFormInitial extends FuelFormState {}
final class FuelFormLoadInProgress extends FuelFormState {}          // edit only: loading the entry
final class FuelFormLoadFailure extends FuelFormState { final Failure failure; }
final class FuelFormReady extends FuelFormState { final FuelEntry? entry; }  // null = create
final class FuelFormSubmitInProgress extends FuelFormState {}
final class FuelFormSubmitSuccess extends FuelFormState {}
final class FuelFormSubmitFailure extends FuelFormState { final Failure failure; }
```

Events: `FuelFormStarted({String? entryId})`, `FuelFormSubmitted(values...)`, `FuelFormDeleted()`.

Rules:
- **Field values live in the widget**, in `TextEditingController`s inside a `StatefulWidget` (temporary UI state, allowed by AGENTS.md). The Bloc doesn't track each keystroke. On submit, one event carries all values.
- The form widget (`_FuelForm(initial: entry)`) is built only once the state is `FuelFormReady`, and fills its controllers in `initState`. The `BlocBuilder` uses `buildWhen` so submit states don't rebuild the form:
  ```dart
  buildWhen: (_, s) => s is FuelFormInitial || s is FuelFormLoadInProgress
      || s is FuelFormLoadFailure || s is FuelFormReady,
  ```
- The submit button watches only the busy flag:
  ```dart
  BlocSelector<FuelFormBloc, FuelFormState, bool>(
    selector: (s) => s is FuelFormSubmitInProgress,
    builder: (context, busy) =>
        SubmitButton(label: l10n.commonSave, isLoading: busy, onPressed: busy ? null : _submit),
  )
  ```
- Reactions in one listener:
  ```dart
  BlocListener<FuelFormBloc, FuelFormState>(
    listener: (context, state) {
      switch (state) {
        case FuelFormSubmitSuccess():
          context.showAppSnackBar(context.l10n.fuelSaved);
          context.pop(true);
        case FuelFormSubmitFailure(:final failure):
          context.showAppSnackBar(failure.localizedMessage(context.l10n));
        default:
          break;
      }
    },
  )
  ```
- Submit and delete handlers use the `droppable()` transformer, so double taps are ignored.
- Edit mode shows **Delete** (in the app bar), behind `showConfirmDialog`.

### 3.3 Refreshing a list after a form

```dart
Future<void> _openAddFuel(BuildContext context) async {
  final saved = await context.pushNamed<bool>(AppRouteNames.fuelNew);
  if (saved == true && context.mounted) {
    context.read<FuelLogBloc>().add(const FuelLogRefreshed());
  }
}
```

No Bloc listens to another Bloc. Data that many screens show live (the default vehicle and its odometer) comes from a stream use case instead (section 9).

---

## 4. Widgets

### Shared widgets **(Wave 0)** — `core/widgets/`

| Widget / function | Purpose |
|---|---|
| `LoadingView` | Centered progress indicator |
| `ErrorView({required Failure failure, required VoidCallback onRetry})` | Icon, localized message, Retry button. `NetworkFailure` gets its "no internet" message automatically via `localizedMessage`. |
| `EmptyView({required String message, String? actionLabel, VoidCallback? onAction})` | Empty states |
| `SubmitButton({required String label, required bool isLoading, VoidCallback? onPressed})` | Filled button; shows a spinner and is disabled while `isLoading` |
| `Future<bool> showConfirmDialog(BuildContext, {title, message, confirmLabel, bool destructive = true})` | Returns `true` only if confirmed |
| `Future<ImageSourceType?> showImageSourceSheet(BuildContext)` | Camera / Gallery bottom sheet (section 7) |
| `MonthSwitcher({required DateTime month, required ValueChanged<DateTime> onChanged})` | ‹ Dec 2026 ›, no future months (Fuel log, Expenses) |

A widget used by only one feature lives in that feature's `presentation/widgets/` (e.g. the 6-digit code input in `auth`). It moves to `core/widgets/` only when a second feature needs it.

### Rules
- **Page** = reads Blocs from `context`, lays out the screen, dispatches events. Large pieces are split into private or feature widgets that receive plain data and callbacks, so they're easy to widget-test.
- No `Colors.xxx`, hex values or `TextStyle(...)` literals: use `Theme.of(context).colorScheme`, `textTheme`, `context.statusColors`.
- **Spacing (Wave 0):** an `AppSpacing` `ThemeExtension` (`xs 4, sm 8, md 16, lg 24, xl 32`), read with `context.spacing.md`. No raw padding numbers in feature widgets.
- Every user-facing string comes from `context.l10n`.

---

## 5. Data layer

### 5.1 Supabase errors → app exceptions **(Wave 0)** — `core/error/supabase_guard.dart`

Every remote data source method wraps its Supabase call:

```dart
Future<List<FuelEntryModel>> getEntries(String vehicleId, DateTime month) =>
    guardSupabase(() async {
      final rows = await _client
          .from('fuel_entries')
          .select()
          .eq('vehicle_id', vehicleId)
          .gte('date', ...)
          .order('date', ascending: false);
      return rows.map(FuelEntryModel.fromJson).toList();
    });
```

`guardSupabase` maps:

| Caught | Thrown |
|---|---|
| `AuthRetryableFetchException`, `SocketException`, `TimeoutException` | `NetworkException` |
| `AuthException` (any other) | `AuthenticationException` |
| `PostgrestException` code `42501` (RLS) | `PermissionException` |
| `PostgrestException` code `PGRST116` (no row for `.single()`) | `NotFoundException` |
| `PostgrestException` (other) | `ServerException` |
| `StorageException` 403 / 404 / other | `PermissionException` / `NotFoundException` / `ServerException` |

Ticket 000 confirms each exception type against the installed `supabase_flutter` version in its integration tests.

### 5.2 Repository guard **(Wave 0)** — `core/error/repository_guard.dart`

```dart
/// Runs [action] and returns its value as `Success`, or the matching `Failure`.
/// Repositories use this so they never throw.
Future<Result<T>> guardResult<T>(Future<T> Function() action) async {
  try {
    return Success(await action());
  } on AppException catch (e) {
    return Err(e.toFailure());       // exhaustive switch over AppException
  } on Exception catch (e, s) {
    log('Unexpected exception', error: e, stackTrace: s);
    return Err(UnexpectedFailure(e.toString()));
  }
}
```

```dart
@override
Future<Result<List<FuelEntry>>> getEntries(String vehicleId, DateTime month) =>
    guardResult(() async {
      final models = await _remote.getEntries(vehicleId, month);
      return models.map((m) => m.toEntity()).toList();
    });
```

Data sources throw our exceptions for the cases they know; anything unknown reaches `guardResult` and becomes `UnexpectedFailure`. (The existing `ThemeRepositoryImpl` uses a manual try/catch; that's fine and doesn't need changing.)

### 5.3 Models
- JSON keys are the column names (`snake_case`); Dart fields are `camelCase`.
- Numbers: `(json['litres'] as num).toDouble()`; Postgres `numeric` arrives as `num`.
- `date` columns (fuel/expense/oil dates) ↔ `DateTime` at midnight, sent as `yyyy-MM-dd`. `timestamptz` columns ↔ UTC `DateTime`, shown with `.toLocal()`.
- `toJson()` for inserts never includes `id`, `user_id` or `created_at`: those are column defaults (`gen_random_uuid()`, `auth.uid()`, `now()`).
- Enums are stored as lowercase text (`'car'`, `'petrol'`) and mapped with an exhaustive `switch` in the model.
- Every model has a fixture in `test/fixtures/<name>.json` and a test of `fromJson` / `toJson` / `toEntity`.

### 5.4 Database conventions
- Every user table: `id uuid primary key default gen_random_uuid()`, `user_id uuid not null default auth.uid() references auth.users on delete cascade`, `created_at timestamptz not null default now()`.
- RLS on, with four explicit policies (`select / insert / update / delete` where `user_id = auth.uid()`), in the same migration that creates the table.
- Money: `numeric(12,2)`; litres: `numeric(8,2)`; km: `integer`.
- Multi-row writes that must succeed together (log oil change + its expense) are Postgres functions called with `.rpc(...)`.
- The whole v1 schema is written in Wave 0, so feature tickets don't add migrations unless their ticket says so.

---

## 6. Business rule errors: `ValidationFailure` with a reason **(Wave 0)**

Approved change to `core/error/failures.dart`:

```dart
/// Why a business rule failed. Each value has its own localized message.
enum ValidationReason { invalidInput, odometerBelowPrevious }

/// Input failed a business rule.
final class ValidationFailure extends Failure {
  const ValidationFailure(this.reason, {this.limit, String? message})
      : super(message);

  final ValidationReason reason;

  /// The bound that was broken (e.g. the last odometer reading), for the message.
  final num? limit;

  @override
  List<Object?> get props => [reason, limit, message];
}
```

`failure_message.dart` switches over the reason:

```dart
ValidationFailure(:final reason, :final limit) => switch (reason) {
  ValidationReason.invalidInput => l10n.errorValidation,
  ValidationReason.odometerBelowPrevious =>
      l10n.errorOdometerBelowPrevious(limit ?? 0),   // "Odometer can't be lower than {km} km"
},
```

- Rules live in **use cases**, which may read from repositories to check them:
  ```dart
  final last = await _vehicleRepository.getVehicle(params.vehicleId);
  switch (last) {
    case Err(:final failure): return Err(failure);
    case Success(:final data) when params.odometerKm < data.odometerKm:
      return Err(ValidationFailure(ValidationReason.odometerBelowPrevious, limit: data.odometerKm));
    case Success():
      return _fuelRepository.addEntry(...);
  }
  ```
- A ticket that needs a new rule adds one enum value + one ARB message + one test.
- Simple checks (required, number format, password length) stay in form validators and never reach the Bloc.

---

## 7. Images (avatar, receipt, support screenshot)

Picking is shared, in `core/media/` **(Wave 0)**. Uploading belongs to each feature.

```
core/media/
  domain/
    entities/picked_image.dart          PickedImage(Uint8List bytes, String fileName, String mimeType): Equatable, pure Dart
    entities/image_source_type.dart     enum ImageSourceType { camera, gallery }
    repositories/media_repository.dart  Future<Result<PickedImage?>> pickImage(ImageSourceType source)
    usecases/pick_image.dart            class PickImage implements UseCase<PickedImage?, PickImageParams>
  data/
    models/picked_image_model.dart      from XFile data; toEntity() (no JSON: never touches the network)
    datasources/image_picker_data_source.dart   interface + impl wrapping an injected ImagePicker
    repositories/media_repository_impl.dart
```

- `ImagePicker` is registered in DI and injected; nothing calls `ImagePicker()` itself.
- Pick with `maxWidth: 1600, imageQuality: 80` (no extra compression package).
- **Cancel = `Success(null)`**: the Bloc does nothing. Not a failure.
- Camera / photo access denied (`PlatformException` codes `camera_access_denied`, `photo_access_denied`) → `PermissionException` → `PermissionFailure`, shown as a snackbar.
- iOS `Info.plist` gets `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription`. Android needs no permission (system photo picker).

**Flow in a feature (avatar example):**

1. Page: `final source = await showImageSourceSheet(context);` → if not null, `add(EditProfilePhotoPicked(source))`.
2. Bloc calls `PickImage`; on success with an image, emits a state holding the `PickedImage`. The page previews it with `Image.memory(bytes)`. **Nothing is uploaded yet.**
3. On Save, `EditProfileSubmitted` → `UpdateProfile(UpdateProfileParams(fullName, phone, city, newAvatar: picked))`.
4. `ProfileRemoteDataSource` uploads with `storage.from('avatars').uploadBinary('<uid>/avatar.jpg', bytes, fileOptions: FileOptions(contentType: mimeType, upsert: true))`, then updates `profiles.avatar_path` with the **path**.

**Storage rules:**
- Buckets are private; RLS allows a user only their own `<uid>/` folder.
- The database stores the **path**, never a URL. Repositories return a **signed URL** (`createSignedUrl(path, 3600)`) on the entity for display (`Image.network` with an `errorBuilder`).
- Receipts: `<uid>/<timestamp>.jpg`. Upload first, then insert the row; if the insert fails, the repository deletes the uploaded file before returning the failure.

---

## 8. Strings, numbers and dates

- ARB keys are prefixed by feature: `fuelLogTitle`, `vehicleFormMakeLabel`, `expenseCategoryParking`. Shared words use `common`: `commonSave`, `commonCancel`, `commonDelete`, `commonRetry`, `commonComingSoon`. Every key has a `@description`.
- **Money and distance use ARB number placeholders**, not string building:
  ```json
  "amountRupees": "{amount}",
  "@amountRupees": {
    "description": "A money amount in Pakistani rupees, e.g. Rs 4,500",
    "placeholders": { "amount": { "type": "double", "format": "currency",
      "optionalParameters": { "symbol": "Rs ", "decimalDigits": 0 } } }
  }
  ```
  Same for `distanceKm` (`decimalPattern` + " km"), `volumeLitres`, `fuelEconomyKmPerLitre`.
- Dates: `AppDateFormat.day / month / time(date, context.l10n.localeName)` and `DateOnly` (Postgres `date` columns: `toIso`, `parse`, `of`, `monthOf`) in `core/utils/date_format.dart` **(Wave 0)**.
- Plurals ("3 trips") use ARB plural syntax.

---

## 9. Default vehicle (shared across features)

- `vehicles` is published to Supabase Realtime (Wave 0 migration). `VehicleRemoteDataSource.watchVehicles()` subscribes to `postgres_changes` on `vehicles` (RLS applies) and uses each event only as a "something changed" signal: it **reloads the whole list with a normal query** (debounced, and on join / re-join). Don't use `.stream(primaryKey: ...)`: integration tests showed it duplicates a row inserted just before subscribing and can leave deleted rows behind (approved 2026-12-03). Reloading also picks up what triggers do to other rows (e.g. the default flag).
- Use cases `WatchVehicles` and `WatchDefaultVehicle` (`StreamUseCase`). Any Bloc that needs the default vehicle subscribes with `emit.forEach` in a `restartable()` handler, so odometer changes made by database triggers (after a fuel entry, oil change or trip) appear without manual refreshes.
- With no vehicles, the stream emits `null`; screens show the "Add your first vehicle" `EmptyView`.
- Other lists (fuel, expenses, oil changes, trips, notifications) are fetched on demand and refreshed per section 3.3.

---

## 10. Bloc details

- Constructor takes use cases only, as private named parameters (`FuelFormBloc({required this._addFuelEntry, ...})`).
- Handlers always `switch` on the `Result`; no `if (result is Success)`.
- Transformers: submit / delete → `droppable()`; search → `restartable()` (with a debounce in the handler); stream subscriptions → `restartable()`; everything else → default.
- Events are past tense (`FuelFormSubmitted`, `FuelLogMonthChanged`); one Bloc per screen or flow.
- Created in the route builder: `BlocProvider(create: (_) => getIt<FuelFormBloc>()..add(FuelFormStarted(entryId: state.pathParameters['id'])), child: const FuelFormPage())`.

---

## 11. Files every feature touches (avoid conflicts in parallel work)

| File | Rule |
|---|---|
| `core/di/injection.dart` | Wave 0 adds an empty `_initX()` per feature. A feature edits only its own function. |
| `app/router/app_router.dart` | Wave 0 adds all route constants, the tab placeholders and an empty `_xRoutes()` per feature. A feature adds routes only in its own function and replaces only its own tab placeholder. |
| `lib/l10n/app_en.arb` | Add keys with your feature prefix, in one block. Conflicts here are resolved by keeping both sides. |
| `core/error/failures.dart` | Only to add a `ValidationReason` value (section 6). Anything else: ask. |
| `pubspec.yaml` | Only the packages the ticket names (all pre-approved in `PLAN.md` section 5). |
| `test/helpers/mocks.dart` | External and core mocks only. Feature mocks go in `test/helpers/mocks/<feature>_mocks.dart`. |
| `supabase/migrations/` | No new migration unless the ticket says so. |

---

## 12. Tests

- Use case: mocked repository interfaces; one test per success path and per failure/rule.
- Repository impl: mocked data sources; success → `Success(entity)`, and each exception → the matching `Failure`.
- Bloc: `blocTest` for every event, success and failure; `seed:` for states mid-flow; `verify` the use case was called with the right params.
- Page: `MockBloc` + `whenListen`; pump with `tester.pumpApp(...)` from `test/helpers/pump_app.dart`. Pages whose look matters run under both themes:
  ```dart
  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    testWidgets('shows entries ($name)', (tester) async {
      await tester.pumpApp(bloc.wrap(const FuelLogPage()), theme: theme);
      ...
    });
  }
  ```
  Test that the snackbar appears on `SubmitFailure`, that `ErrorView`'s Retry dispatches `XRequested`, and that `EmptyView` shows when the list is empty.
- Remote data source: integration tests tagged `integration` against `supabase start`. **(Wave 0)** `test/helpers/supabase_test_user.dart` creates a fresh confirmed user per test with the local Supabase admin API (local service-role key read from the environment, test code only, never in `lib/`), and checks RLS by asserting that a second user can't read the first user's rows.
- Image picking: `MockImagePicker` (mocktail) in the data source test; cancel, success and permission-denied cases.

---

## 13. Definition of done (every ticket)

- [ ] Follows the domain → data → presentation → wiring order; nothing outside the ticket's scope.
- [ ] Uses the shared widgets and helpers above; no local copies.
- [ ] All new use cases, repository impls, models, Blocs and pages have tests.
- [ ] `fvm flutter analyze` reports zero issues; `dart format .` applied.
- [ ] `fvm flutter test --exclude-tags integration` passes; integration tests pass after `supabase db reset` if the ticket touches remote data.
- [ ] Every new screen checked in light and dark mode; loading, empty, error and success states all reachable.
- [ ] Strings in `app_en.arb` with descriptions; no hardcoded colors or spacing.
