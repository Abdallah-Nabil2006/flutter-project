# Flutter Final Project: Catalog Explorer

## Evidence boundary and planning assumptions

The repository currently contains only this README. It has no `pubspec.yaml`,
Flutter source, tests, or course requirements handout. Therefore this plan does
not claim to quote or verify the course's official mandatory requirements.
It translates the requirements explicitly listed in the project request into
acceptance criteria. Before implementation is considered course-compliant, the
team must compare this checklist with the instructor's actual handout and add
any missing criteria.

The app is a small **Catalog Explorer**: a user completes a local profile,
browses a paginated catalog from a real HTTP API, opens an item, and saves
favorites locally. No particular API, endpoint, JSON format, credentials, or
course rubric is asserted here. Issue #1 must choose and verify a suitable
public API, then adapt it to the app-facing contract below. Do not commit
secrets; use a public endpoint or a documented local `--dart-define` if the
chosen service requires configuration.

## Shared contracts and implementation rules

These contracts are the integration boundary for all six issues:

- `CatalogItem`: immutable item with `id`, `title`, `description`,
  nullable `imageUrl`, and nullable `category`; parsed by `fromJson`.
- `CatalogPage`: immutable `items`, `page`, and `hasMore`, normalized from the
  selected API's verified pagination response.
- `CatalogService`: `Future<CatalogPage> fetchPage({required int page,
  String? query})` and `Future<CatalogItem> fetchItem(String id)`. It owns a
  configured `Dio`, translates `DioException` into a typed, user-safe
  `CatalogFailure`, and does not expose Dio to widgets. Choose an API that
  supports catalog search and pagination, verify its response mapping, and
  document that mapping alongside the service.
- `PreferenceStore`: asynchronous profile-name read/write and favorite-ID
  read/write backed by `shared_preferences`. Never persist credentials.
- Route contract: `/startup`, `/setup`, `/catalog`, `/item/:id`, and
  `/favorites`. Item details receive the item ID in the path and may receive a
  `CatalogItem` in `extra` as an optimization; the detail screen must still
  resolve by ID when `extra` is absent or invalid. `redirect` protects the
  catalog and favorites until a profile is saved and sends an existing profile
  past setup. Startup handles the asynchronous profile check without flashing
  protected screens.
- State contract: Riverpod owns catalog loading/pagination, profile, and
  favorites logic. UI consumes provider state and exposes loading, empty,
  error-with-retry, and loaded states as applicable; widgets do not call Dio or
  SharedPreferences directly.
- Shared quality bar: use Dart lowerCamelCase for variables/methods,
  UpperCamelCase for types, and lower_snake_case filenames; prefer `const`
  widgets, use `super.key`, keep state classes private (`_...State`), and
  dispose every owned `TextEditingController`. Use null-safe, accessible
  layouts with no overflow. Add focused tests for each new contract and run
  `dart format`, `flutter analyze`, and the relevant `flutter test` targets
  when the Flutter SDK is available.

## Issue #1 — App Foundation, Theme, Catalog Models & HTTP Service

**Owner role:** Foundation and data-contract developer.

**Objective and dependency chain:** Bootstrap the Flutter app in this
README-only repository. Establish the app-facing catalog contracts, theme,
asset registration, and a working Dio adapter for a verified real API with
search and pagination. There is no previous issue to
consume. Hand `CatalogItem`, `CatalogPage`, `CatalogService`, and the
`AppTheme`/asset contract to Issue #2 and the later provider/UI issues.

**Target files:**

```text
pubspec.yaml
assets/images/catalog_placeholder.png
lib/main.dart
lib/app.dart
lib/core/config/app_config.dart
lib/core/theme/app_theme.dart
lib/models/catalog_item.dart
lib/models/catalog_page.dart
lib/services/catalog_service.dart
test/models/catalog_item_test.dart
test/services/catalog_service_test.dart
```

**Requirements covered:** App foundation; `ThemeData`; registered local image
for `Image.asset`; `dio` service; `DioException` handling; JSON `fromJson`;
search and pagination mapping; focused model/service tests. These are
request-derived acceptance criteria, not verified quotations from the absent
course handout.

**Individual evaluation focus:** Explain the selected API's verified response
shape, how it maps to the two models, how paging advances/stops, how Dio
failures become safe errors, and where the base URL/configuration lives.

**Copy-paste English execution prompt:**

> In this repository, implement Issue #1 of the Catalog Explorer plan in
> `README.md`. The repository currently has only a README; first inspect the
> working tree and available Flutter/Dart SDK, then create the smallest valid
> Flutter app foundation without overwriting unrelated files. Do not assume
> an existing API or course rubric. Select and verify a public catalog API
> whose item, search, and pagination responses can be mapped to this app
> contract.
> Record the actual chosen endpoint and verified response mapping in
> `lib/services/catalog_service.dart` (or adjacent documentation); do not
> invent response fields. Never commit credentials. Implement immutable
> `CatalogItem(id, title, description, imageUrl?, category?)` and
> `CatalogPage(items, page, hasMore)` with robust `fromJson` parsing, and
> `CatalogService.fetchPage({required int page, String? query})` plus
> `CatalogService.fetchItem(String id)` using Dio. The selected API must
> support search and pagination; verify its actual response shape and map it
> to the app contract. Keep Dio in the service and translate `DioException`
> to a typed safe failure. Add `ThemeData` in
> `lib/core/theme/app_theme.dart`, a real local placeholder image at
> `assets/images/catalog_placeholder.png`, and register the asset in
> `pubspec.yaml`. Add only the dependencies this issue needs (`dio`; keep
> later dependencies for their issues). Create the exact files listed under
> Issue #1 in the README and focused tests for JSON parsing, malformed data,
> pagination termination, and Dio failure translation. Follow Dart naming
> conventions, use `const` where possible and `super.key`, keep state classes
> private, and avoid UI overflow. Preserve the shared contracts and quality
> bar in the README. Run formatting, analysis, and targeted tests if the SDK
> is available; report unavailable tooling rather than claiming success.

## Issue #2 — Local Preferences & Input Validators

**Owner role:** Local persistence and validation developer.

**Objective and dependency chain:** Build on Issue #1's app foundation and
contracts. Add asynchronous persistence and reusable validators without
coupling storage to screens. Hand `PreferenceStore` and validator function
contracts to Issue #3 and Issue #5.

**Target files:**

```text
pubspec.yaml
lib/services/preference_store.dart
lib/utils/validators.dart
test/services/preference_store_test.dart
test/utils/validators_test.dart
```

**Requirements covered:** `shared_preferences` persistence across app
restarts; reusable form validation; no credentials in local storage.

**Individual evaluation focus:** Explain asynchronous initialization, the
stable preference keys and value formats, how empty/missing values behave,
and how validators return field-level error messages.

**Copy-paste English execution prompt:**

> Implement Issue #2 of the Catalog Explorer plan from `README.md` on top of
> Issue #1. Preserve all existing files and the README contracts. Add
> `shared_preferences` to `pubspec.yaml` and implement
> `PreferenceStore` in `lib/services/preference_store.dart` with asynchronous
> methods to read/save an optional profile name and read/save a set of
> favorite item IDs. Use stable documented keys, handle missing values as
> `null`/an empty set, and persist changes so they survive a process restart.
> Do not store passwords, tokens, or other credentials. Add pure reusable
> validators in `lib/utils/validators.dart` for a required trimmed profile
> name and a non-empty catalog search query; return `null` for valid input and
> a concise error string otherwise. Keep persistence code independent of
> widgets and expose no SharedPreferences calls to the UI. Add focused tests
> for absent values, round-trips, restart-equivalent reads, empty/whitespace
> and valid inputs, using the repository's available test conventions. Use
> Dart naming conventions, `const` where possible, `super.key` for any
> widgets, private state classes, and dispose owned controllers. Run
> formatting, analysis, and targeted tests if available; do not claim
> unsupported course requirements as verified.

## Issue #3 — Riverpod State & Business Logic

**Owner role:** State-management developer.

**Objective and dependency chain:** Consume Issue #1's `CatalogService` and
Issue #2's `PreferenceStore`/validators. Add provider-owned catalog,
pagination, profile, and favorite behavior with explicit async states and
retry. Hand stable providers and actions to the router and screens in Issues
#4–#6.

**Target files:**

```text
pubspec.yaml
lib/providers/catalog_providers.dart
lib/providers/profile_provider.dart
lib/providers/favorites_provider.dart
test/providers/catalog_providers_test.dart
test/providers/profile_provider_test.dart
test/providers/favorites_provider_test.dart
```

**Requirements covered:** Strongly recommended `flutter_riverpod`;
business logic outside UI; loading, empty, error, retry, and pagination states;
profile/favorites state synchronized with persistence.

**Individual evaluation focus:** Explain provider dependencies, state
transitions, how retry and load-more work, and how optimistic/persisted
favorite updates recover from storage errors.

**Copy-paste English execution prompt:**

> Implement Issue #3 of the Catalog Explorer plan in `README.md`, building
> only on Issues #1 and #2. Add `flutter_riverpod` and implement the exact
> providers in the Issue #3 target list. Provide a `CatalogService` provider
> and a catalog controller/notifier that exposes initial loading, loaded
> items, empty results, errors with a retry action, and paginated load-more
> without duplicate requests/items. Add profile and favorites controllers
> backed by the existing `PreferenceStore`; do not call Dio or
> SharedPreferences from widgets and keep business logic out of UI. Make
> provider dependencies overrideable for tests. Ensure the saved profile and
> favorite IDs are loaded asynchronously before they are treated as final;
> favorites toggle by stable item ID and are persisted. Expose stable names
> `catalogServiceProvider`, `catalogControllerProvider`, `profileProvider`,
> and `favoritesProvider`; provide catalog `search`, `retry`, and `loadMore`
> actions, plus profile-save and favorite-toggle actions for Issues #4–#6.
> Add provider tests for loading/success/empty/error/retry, pagination,
> persistence round-trip, and toggling favorites. Follow the README's shared
> quality bar: Dart naming conventions, `const`, `super.key`, private state
> classes, and disposed controllers. Run formatting, analysis, and the
> focused tests if tools are available.

## Issue #4 — GoRouter, Redirect Guards, Data Passing & App Shell

**Owner role:** Navigation and application-shell developer.

**Objective and dependency chain:** Consume Issue #3's profile provider and
stable state contracts. Implement typed route construction, redirects that
wait for profile initialization, route data passing/fallback lookup, and a
shared shell. Hand route names/locations and navigation helpers to Issues
#5–#6.

**Target files:**

```text
pubspec.yaml
lib/router/app_router.dart
lib/screens/startup_screen.dart
lib/widgets/app_shell.dart
test/router/app_router_test.dart
```

**Requirements covered:** `go_router`; `redirect` route guard; item ID path
and optional item data passing; safe startup while persisted profile loads;
shared app shell.

**Individual evaluation focus:** Explain route matching, redirect decisions
for loading/profile-present/profile-absent states, path/extra data behavior,
and deep-link fallback when no extra is passed.

**Copy-paste English execution prompt:**

> Implement Issue #4 of the Catalog Explorer plan in `README.md` on top of
> Issues #1–#3. Add `go_router` and create `lib/router/app_router.dart`,
> `lib/screens/startup_screen.dart`, and `lib/widgets/app_shell.dart`. Use
> exactly these locations: `/startup`, `/setup`, `/catalog`, `/item/:id`,
> `/favorites`. Implement a `redirect` that reads the existing Riverpod
> profile state: while it is loading, keep navigation on `/startup`; once
> resolved, send users without a saved profile to `/setup`, and users with a
> profile away from `/setup` to `/catalog`. Protect `/catalog`, `/favorites`,
> and `/item/:id`. Do not flash protected screens
> while the async preference read is unresolved. Use the supported
> Riverpod/GoRouter refresh mechanism and dispose any owned listener. Pass an
> item ID in `/item/:id` and optionally a `CatalogItem` in `extra`; detail
> navigation/deep links must work without `extra` by resolving the ID through
> the existing catalog service/provider. Put shared navigation in the app
> shell, not duplicated in screens. Keep `/startup` able to show loading or
> initialization errors with retry. Add compile-safe placeholder pages for
> routes whose feature screens arrive in Issues #5–#6, and replace those
> placeholders in the respective issues. Add router tests for every redirect
> state, route locations, valid extra, and missing-extra fallback. Preserve
> existing contracts and apply the README quality bar (`const`,
> `super.key`, private state classes, Dart naming conventions, no overflow,
> disposed controllers). Run formatting, analysis, and targeted tests if
> available.

## Issue #5 — Profile Setup Form & Validation

**Owner role:** Forms and user-input developer.

**Objective and dependency chain:** Consume Issue #2's validators and
`PreferenceStore`, Issue #3's profile actions, and Issue #4's `/setup` route.
Implement the first-run profile form and successful handoff into the guarded
catalog. Issue #6 consumes the saved profile and must use the route/provider
contracts unchanged.

**Target files:**

```text
lib/screens/setup_screen.dart
test/screens/setup_screen_test.dart
```

**Requirements covered:** `Form`, `TextFormField`,
`GlobalKey<FormState>`, reusable validation, controller disposal, persistence
across restart, guarded route transition.

**Individual evaluation focus:** Explain the form key and validator contract,
controller lifecycle, async save/error behavior, and how route guard state
updates after a valid submission.

**Copy-paste English execution prompt:**

> Implement Issue #5 of the Catalog Explorer plan in `README.md` on top of
> Issues #1–#4. Create `lib/screens/setup_screen.dart` and its focused widget
> test. Build a real `Form` with a `GlobalKey<FormState>` and a
> `TextFormField` for the profile name, using the Issue #2 validator and
> Issue #3 profile provider/action. On submit, validate first, save through
> the existing provider/PreferenceStore flow, show a clear pending state,
> prevent duplicate submissions, and display a recoverable error if saving
> fails. Dispose every `TextEditingController`. After a successful save,
> update provider state so the Issue #4 redirect sends the user to
> `/catalog`; do not bypass the router or write preferences directly from the
> screen. Include keyboard-safe scrolling and accessible labels. Test invalid
> blank/whitespace input, valid submission, persistence action, loading, and
> save failure. Follow the README quality bar: `const`, `super.key`, private
> state classes, Dart naming conventions, and no overflow. Run formatting,
> analysis, and targeted tests if available.

## Issue #6 — Catalog, Details, Favorites & Responsive UI

**Owner role:** Catalog experience and responsive-UI developer.

**Objective and dependency chain:** Integrate the completed contracts from
Issues #1–#5. Deliver the user-facing catalog, details, search, favorites,
loading/empty/error/retry states, responsive layouts, and registered local
image fallback. This issue is the final integration owner; it must not
replace prior service, provider, storage, or routing contracts.

**Target files:**

```text
lib/screens/catalog_screen.dart
lib/screens/item_details_screen.dart
lib/screens/favorites_screen.dart
lib/widgets/catalog_item_card.dart
lib/widgets/catalog_state_view.dart
test/screens/catalog_screen_test.dart
test/screens/item_details_screen_test.dart
test/screens/favorites_screen_test.dart
```

**Requirements covered:** Functional listing/details/favorites; `Row`,
`Column`, `Stack`, `ListView.builder`, `GridView`; responsive no-overflow
layouts; provider loading/empty/error/retry; search validation; details route
data passing/fallback; local favorite persistence; `ThemeData`; registered
`Image.asset` fallback.

**Individual evaluation focus:** Explain how screen states follow provider
state, how pagination/search/favorites work end-to-end, how list/grid
breakpoints avoid overflow, and how detail navigation works with and without
route `extra`.

**Copy-paste English execution prompt:**

> Implement Issue #6 of the Catalog Explorer plan in `README.md` on top of
> Issues #1–#5. Create all Issue #6 target files and integrate only through
> the established Riverpod providers and GoRouter routes. The catalog screen
> must show initial loading, empty, error with retry, and loaded states;
> provide validated search and pagination/load-more; and render catalog data
> without calling Dio or storage directly. Use `ListView.builder` on compact
> widths and `GridView.builder` at an appropriate wider breakpoint, with
> responsive `Row`/`Column` layouts and no overflow. Add a reusable card that
> uses the registered local `Image.asset` placeholder when remote images are
> missing or fail. Compose a `Stack` only where it improves the card/details
> presentation. The details screen must resolve `/item/:id` whether or not a
> valid `CatalogItem` is passed as route `extra`, and provide a favorite
> toggle using the existing provider. The favorites screen must reflect
> persisted IDs and offer a clear empty state. Reuse `ThemeData`; keep
> semantics/labels usable and loading/error content accessible. Add widget
> tests for states, narrow/wide layouts, fallback image behavior, route data
> fallback, and favorite toggling. Use `const`, `super.key`, private state
> classes, Dart naming conventions, and dispose owned controllers. Run
> formatting, `flutter analyze`, and focused tests; fix issues introduced by
> this change and report any unavailable tooling honestly.

## Handoff & Verification Matrix

| Handoff | Contract passed forward | End-to-end verification |
|---|---|---|
| Issue #1 → #2 | Flutter app, `CatalogItem`, `CatalogPage`, `CatalogService`, theme and registered placeholder asset | `flutter pub get`; model/service tests confirm verified API mapping, pagination behavior, and Dio failure handling |
| Issue #2 → #3 | `PreferenceStore` profile/favorite methods and reusable validators | Persistence tests cover missing values, writes/readbacks, and validator boundary inputs |
| Issue #3 → #4 | Stable Riverpod profile, catalog, and favorites providers/actions | Provider tests cover loading, success, empty, error, retry, pagination, and persisted favorites |
| Issue #4 → #5 | `/setup` route, `redirect`, shell, async startup/profile guard | Router tests cover startup loading, no-profile setup, saved-profile catalog redirect, and no redirect loop |
| Issue #5 → #6 | Validated setup form saves profile via provider; redirect observes it | Widget tests verify blank input rejected, valid save persists, failures recover, and profile now enters catalog |
| Issue #6 → final | Listing/detail/favorites screens consume all established contracts | Widget tests cover loading/empty/error/retry, pagination, responsive list/grid, route ID with/without `extra`, image fallback, and persistent favorite toggle |

Before calling the project complete, compare the actual instructor handout
against the acceptance criteria above (the handout is absent from this
repository), confirm all six issue owners can explain their contribution,
then run `dart format --set-exit-if-changed lib test`, `flutter analyze`, and
`flutter test`. Manually verify the full path: fresh install → `/startup` →
valid `/setup` submission → paginated catalog → item details from both a card
tap and an ID-only route → favorite/unfavorite → app restart → favorite and
profile still present. Also verify the selected public API is available and
its response mapping matches the documented service contract.
