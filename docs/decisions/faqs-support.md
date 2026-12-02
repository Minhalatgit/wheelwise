# Decisions — `faqs-support` branch

Round 1, PLAN.md feature rows 12 (FAQs) and 13 (Contact support), step 8 without Delete account. Everything follows `AGENTS.md`, `docs/PLAN.md` and `docs/PATTERNS.md`; below are the choices those documents didn't settle.

## ⚠️ Needs your review / action

| # | Item | What I did | What you need to do |
|---|---|---|---|
| 1 | No way to reach the screens yet | The `faqs` and `support` routes are wired in `_helpRoutes()`, but nothing links to them until Profile is built. Both pages are covered by widget tests in light and dark. | The Profile branch adds the FAQs and Contact support rows (`context.pushNamed(AppRouteNames.faqs)` / `AppRouteNames.support`). |
| 2 | Who reads support tickets | Tickets go into `support_tickets` and screenshots into `support-attachments`. Users can only see their own. Nobody is notified, and only the dashboard / service role can read them. | Decide how the team gets tickets (dashboard, an email from a trigger or Edge Function, a helpdesk). This is out of scope for the app. |
| 3 | "Email us" | Shows the shared `commonComingSoon` snackbar, as PLAN.md says. The row has no subtitle because the address isn't known yet (the prototype shows `support@[YOUR DOMAIN]`). | When the support domain is decided, add `url_launcher` (already approved) and open a `mailto:` link. |
| 4 | FAQ search is done on the device | All FAQs are loaded once. Search filters that list on the device: every word of the query has to appear in the question or answer, ignoring case. It keeps the restartable + 300 ms debounce from PATTERNS.md §10. | Fine while the list is short (tens of FAQs). If it grows into hundreds, move search to Postgres (`ilike` or full-text search) behind the same `SearchFaqs` use case. |
| 5 | Topic has no default | The topic dropdown starts empty and is required ("Choose a topic"). The prototype pre-selects "Trip tracking". I left it empty so tickets don't land in the wrong topic just because nobody changed the default. | Say if you'd rather pre-select a topic. |

## Feature layout

- **One feature, `features/help/`**, to match the foundation's `_initHelp()` / `_helpRoutes()` names. It has two screens, each with its own Bloc (`FaqsBloc`, `SupportFormBloc`) and its own repository (`FaqRepository`, `SupportRepository`), because the two have nothing in common at the data level.
- **ARB keys use the `help` prefix** (`helpFaqs…`, `helpSupport…`, `helpContactSupport`), in one block at the end of `app_en.arb`.
- Feature mocks are in `test/helpers/mocks/help_mocks.dart`. Fixtures are in `test/fixtures/` (`faq.json`, `support_ticket.json`, `new_support_ticket.json`).

## FAQs

- **`GetFaqs`** loads every row ordered by `sort_order`, then `created_at`. Note: postgrest-dart's `.order()` sorts **descending** by default, so the data source passes `ascending: true`. The integration test caught this.
- **`SearchFaqs`** is a use case even though it doesn't call a repository, so the matching rule lives in the domain and has its own tests. The Bloc keeps the full list, the query and the results in `FaqsLoaded` (a sealed parent of `FaqsLoadSuccess` and `FaqsRefreshFailure`), so pull-to-refresh keeps the current search.
- The debounce duration is a constructor value on `FaqsBloc` (300 ms by default), so tests can use zero. AGENTS.md allows plain values next to use cases.
- **States on screen**: loading → `LoadingView`; error → `ErrorView` + Retry; no FAQs at all → `EmptyView` "No questions here yet." + Contact support; search with no match → `EmptyView` 'No questions match "…".' + Contact support, with the search box still shown; list → expandable cards + a "Still stuck? / Contact support" card at the end (it replaces the prototype's "Ask the Wheelwise assistant"). A failed refresh keeps the list and shows a snackbar.
- No "Chat with assistant" entry anywhere (chatbot deferred to v1.1). The widget tests check this.

## Contact support

- **Topics**: `SupportTopic { tripTracking, fuelOrExpenses, account, other }` ↔ `trip_tracking | fuel_or_expenses | account | other`. "Something else" is `other`. An unknown value read back from the DB maps to `other`.
- **Message limit**: `SupportTicket.maxMessageLength = 2000`, used by the form's `maxLength` and by `SubmitSupportTicket`. The use case trims the message and counts **code points** (`runes`), as Postgres `char_length` does. Empty or too long → `ValidationFailure(invalidInput)` without calling the backend. (The text field counts characters, which can be fewer than code points for some emoji, so in rare cases the snackbar "Please check your input" appears instead of the counter stopping input. Not worth a new `ValidationReason`.)
- **Screenshot**: picked with the shared `PickImage` + `showImageSourceSheet`. Cancel does nothing; access denied shows the permission snackbar. The Bloc holds the picked image and the page previews it with a remove button. Nothing is uploaded until Send.
- **Upload then insert** (as for receipts in PATTERNS.md §7): `support-attachments/<uid>/<millisecondsSinceEpoch>.<ext>`, with the extension taken from the MIME type (jpg / png / webp / heic). If the insert fails, the repository tries to delete the uploaded file and still reports the insert failure. If that cleanup fails, it is only logged.
- **The ticket row is returned** (`insert().select().single()`) and mapped to a `SupportTicket` entity. The page doesn't use it, but this keeps the model shape AGENTS.md asks for (`fromJson` / `toJson` / `toEntity`). The insert payload is a separate `NewSupportTicketModel`, so `id`, `user_id` and `created_at` are never sent.
- **On success**: snackbar "Thanks! Your message has been sent." and `pop(true)`. On failure: snackbar, and the form keeps its values and the screenshot. Send uses `droppable()` and is ignored after a success.

## Schema

- No migration needed. `support_tickets` (topic check, 1–2000 chars, `attachment_path`, select/insert-own RLS) and the private `support-attachments` bucket (10 MB, images only, `<uid>/` folder policies) from the foundation cover everything.
- Users can't update or delete tickets (no policies). That's fine for v1: the app only creates them.

## Files touched outside `features/help/`

- `lib/app/router/app_router.dart`: imports + `_helpRoutes()` only.
- `lib/core/di/injection.dart`: imports + `_initHelp()` only.
- `lib/l10n/app_en.arb`: one block of `help…` keys at the end.
- `test/helpers/mocks/help_mocks.dart`, `test/fixtures/*.json` (new files).

## Verification

- `dart format .` applied; `fvm flutter analyze`: no issues.
- `fvm flutter test --exclude-tags integration`: 206 passed (96 new).
- `fvm flutter test --tags integration` against the shared local Supabase: 27 passed (15 new: FAQ order and anonymous read; ticket insert for every topic, the 2000 code-point limit, signed-out rejection; upload / download / delete; RLS: other users can't read tickets, read or delete screenshots, or insert tickets for someone else).
- Pages tested in light and dark in widget tests. Not run on a simulator: there is no way to reach the screens until Profile exists.
