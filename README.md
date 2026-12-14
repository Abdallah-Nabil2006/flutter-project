# مشروع Flutter النهائي: مستكشف الكتالوج (Catalog Explorer)

## حدود التوثيق وافتراضات التخطيط (Evidence Boundary & Planning Assumptions)

يحتوي المستودع (Repository) مبدئيًا على ملف `README.md` هذا فقط، ولا يتضمن ملفات `pubspec.yaml` أو كود Flutter أو اختبارات أو ورقة المتطلبات الرسمية للمادة (Course Handout). بناءً على ذلك، فإن هذه الخطة لا تدّعي الاقتباس من المتطلبات الرسمية للمادة، بل تترجم المتطلبات المذكورة بوضوح في وصف المشروع إلى معايير قبول (Acceptance Criteria). قبل اعتبار التنفيذ مطابقًا تمامًا لمتطلبات المادة، يجب على الفريق مقارنة هذه القائمة مع ورقة المتطلبات الفعلية الخاصة بالمحاضر وإضافة أي معايير إضافية.

التطبيق هو مستكشف كتالوج (**Catalog Explorer**): يقوم المستخدم بإكمال ملفه الشخصي محليًا (Local Profile)، وتصفح كتالوج مقسم إلى صفحات (Paginated Catalog) من واجهة برمجة تطبيقات حقيقية (HTTP API)، وفتح تفاصيل أي عنصر، وحفظ المفضلة محليًا. لم يتم فرض API أو Endpoint أو شكل JSON معين هنا؛ بل يتولى **Issue #1** اختيار والتحقق من Public API مناسب وتكييفه مع العقود البرمجية (Contracts) الموضحة أدناه. يُمنع رفع أي بيانات سرية (Secrets/API Keys) في الكود؛ استخدم Endpoint عامًا أو `--dart-define` موثقًا محليًا إذا تطلبت الخدمة إعدادات خاصة.

---

## العقود المشتركة وقواعد التنفيذ (Shared Contracts & Implementation Rules)

تمثل هذه العقود حدود التكامل (Integration Boundary) بين المهام الست (Issues #1–#6):

* **`CatalogItem`**: كائن غير قابل للتغيير (Immutable) يحتوي على `id`، `title`، `description`، و`imageUrl` و`category` (قابلة للقيمة الفارغة `nullable`)، ويتم تحليله عبر `fromJson`.
* **`CatalogPage`**: كائن غير قابل للتغيير يحتوي على `items`، `page`، و`hasMore`، ومُوحّد بناءً على استجابة التصفح (Pagination) الموثقة من الـ API المختار.
* **`CatalogService`**: يوفر الدوال `Future<CatalogPage> fetchPage({required int page, String? query})` و`Future<CatalogItem> fetchItem(String id)`. يمتلك نسخة مُهيأة من `Dio`، ويُترجم أخطاء `DioException` إلى كائن خطأ آمن ومفهوم للمستخدم (`CatalogFailure`)، ولا يكشف `Dio` للـ Widgets أبدًا. يجب اختيار API يدعم البحث والتقسيم إلى صفحات، والتحقق من شكل استجابته وتوثيقه بجانب الخدمة.
* **`PreferenceStore`**: قراءة وكتابة اسم الملف الشخصي (Profile Name) ومعرّفات المفضلة (Favorite IDs) بشكل غير متزامن (Asynchronous) باستخدام `shared_preferences`. يُمنع تخزين أي بيانات اعتماد (Credentials).
* **عقد المسارات (Route Contract)**: المسارات المعتمدة هي `/startup`، `/setup`، `/catalog`، `/item/:id`، و`/favorites`. تستقبل شاشة التفاصيل معرّف العنصر في المسار (`id`) وقد تستقبل كائن `CatalogItem` في `extra` لتحسين الأداء؛ ويجب أن تتمكن الشاشة من جلب العنصر عبر المعرّف في حال غياب `extra` أو عدم صلاحيته. يقوم `redirect` بحماية شاشات الكتالوج والمفضلة حتى يتم حفظ الملف الشخصي، ويُوجّه المستخدم صاحب الملف المحفوظ مباشرةً لتجاوز شاشة الإعداد. تتعامل شاشة `/startup` مع الفحص غير المتزامن للملف الشخصي دون إظهار الشاشات المحمية بشكل خاطئ.
* **عقد إدارة الحالة (State Contract)**: تتولى مكتبة `flutter_riverpod` منطق تحميل الكتالوج والتصفح، والملف الشخصي، والمفضلة. تستهلك واجهة المستخدم (UI) حالة الـ Providers وتعرض حالات التحميل (Loading)، والفراغ (Empty)، والخطأ مع زر إعادة المحاولة (Error with Retry)، والبيانات المحملة (Loaded)؛ ولا تتصل الـ Widgets بـ `Dio` أو `SharedPreferences` مباشرةً.
* **معايير الجودة المشتركة (Shared Quality Bar)**: الالتزام بتسميات Dart القياسية (`lowerCamelCase` للمتغيرات والدوال، `UpperCamelCase` للأنواع، و`lower_snake_case` لأسماء الملفات)؛ تفضيل استخدام `const`، واستخدام `super.key`، وإبقاء كلاسات الحالة خاصة (`_...State`)، والتخلص من كل `TextEditingController` عبر `dispose()`. استخدام تخطيطات متجاوبة وآمنة (Null-safe & Accessible) بدون أي تجاوز للحواف (No Overflow). إضافة اختبارات مركزة لكل عقد جديد وتشغيل `dart format` و`flutter analyze` و`flutter test`.

---

## Issue #1 — تأسيس التطبيق، الثيم، نماذج البيانات، وخدمة الشبكة (App Foundation, Theme, Catalog Models & HTTP Service)

**الدور المسؤول (Owner Role):** مطور البنية التحتية وعقود البيانات (Foundation and data-contract developer).

**الهدف وسلسلة الاعتمادية (Objective & Dependency Chain):** تهيئة مشروع Flutter في المستودع، وتأسيس عقود الكتالوج، والثيم (`AppTheme`)، وتسجيل الصور المحلية، وبناء محوّل `Dio` يعمل مع API حقيقي يدعم البحث والتقسيم إلى صفحات. لا يعتمد هذا الجزء على أي Issue سابق، ويُسلّم `CatalogItem`، `CatalogPage`، `CatalogService`، و`AppTheme`/الأصول إلى **Issue #2** وبقية المهام.

**الملفات المستهدفة (Target Files):**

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

**المتطلبات المغطاة (Requirements Covered):** تأسيس التطبيق؛ `ThemeData`؛ صورة محلية مسجلة لـ `Image.asset`؛ خدمة `dio`؛ معالجة `DioException`؛ تحليل `JSON fromJson`؛ ربط البحث والـ Pagination؛ اختبارات النماذج والخدمات.

**نقاط التقييم الفردي (Individual Evaluation Focus):** شرح شكل استجابة الـ API المختار، وكيفية ربطها بالنموذجين، وكيفية تقدم وتوقف الصفحات (`hasMore`)، وكيفية تحويل أخطاء Dio إلى أخطاء آمنة، ومكان حفظ إعدادات الرابط الأساسي (`Base URL`).

**برومبت التنفيذ الجاهز للنسخ (Copy-paste English Execution Prompt):**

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

---

## Issue #2 — التخزين المحلي والتحقق من المدخلات (Local Preferences & Input Validators)

**الدور المسؤول (Owner Role):** مطور التخزين المحلي والتحقق (Local persistence and validation developer).

**الهدف وسلسلة الاعتمادية (Objective & Dependency Chain):** البناء على أساس وعقود **Issue #1** لإضافة التخزين المحلي غير المتزامن ودوال التحقق القابلة لإعادة الاستخدام دون ربط التخزين بالشاشات. تسليم عقود `PreferenceStore` ودوال التحقق (`validators`) إلى **Issue #3** و**Issue #5**.

**الملفات المستهدفة (Target Files):**

```text
pubspec.yaml
lib/services/preference_store.dart
lib/utils/validators.dart
test/services/preference_store_test.dart
test/utils/validators_test.dart
```

**المتطلبات المغطاة (Requirements Covered):** استمرارية البيانات عبر `shared_preferences` بعد إعادة تشغيل التطبيق؛ تحقق قابل لإعادة الاستخدام للنماذج؛ عدم تخزين أي بيانات سرية.

**نقاط التقييم الفردي (Individual Evaluation Focus):** شرح التهيئة غير المتزامنة، والمفاتيح الثابتة وصيغ البيانات المخزنة، وكيفية التعامل مع القيم الفارغة أو المفقودة، وكيفية إرجاع رسائل الخطأ على مستوى الحقل.

**برومبت التنفيذ الجاهز للنسخ (Copy-paste English Execution Prompt):**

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

---

## Issue #3 — إدارة الحالة ومنطق الأعمال عبر Riverpod (Riverpod State & Business Logic)

**الدور المسؤول (Owner Role):** مطور إدارة الحالة (State-management developer).

**الهدف وسلسلة الاعتمادية (Objective & Dependency Chain):** استهلاك `CatalogService` من **Issue #1** و`PreferenceStore`/دوال التحقق من **Issue #2**، وبناء متحكمات (Controllers/Notifiers) للكتالوج، والتصفح، والملف الشخصي، والمفضلة مع حالات غير متزامنة واضحة وإمكانية إعادة المحاولة (`retry`). تسليم الـ Providers والإجراءات المستقرة إلى المسارات والشاشات في **Issues #4–#6**.

**الملفات المستهدفة (Target Files):**

```text
pubspec.yaml
lib/providers/catalog_providers.dart
lib/providers/profile_provider.dart
lib/providers/favorites_provider.dart
test/providers/catalog_providers_test.dart
test/providers/profile_provider_test.dart
test/providers/favorites_provider_test.dart
```

**المتطلبات المغطاة (Requirements Covered):** استخدام `flutter_riverpod`؛ عزل منطق الأعمال عن الواجهة؛ حالات التحميل، الفراغ، الخطأ، إعادة المحاولة، وتحميل المزيد من الصفحات؛ مزامنة حالة الملف الشخصي والمفضلة مع التخزين المحلي.

**نقاط التقييم الفردي (Individual Evaluation Focus):** شرح اعتماديات الـ Providers، وتحولات الحالة (State Transitions)، وآلية عمل `retry` و`loadMore`، وكيفية تعافي تحديثات المفضلة من أخطاء التخزين.

**برومبت التنفيذ الجاهز للنسخ (Copy-paste English Execution Prompt):**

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

---

## Issue #4 — التوجيه، حراس المسارات، تمرير البيانات، وهيكل التطبيق (GoRouter, Redirect Guards, Data Passing & App Shell)

**الدور المسؤول (Owner Role):** مطور التنقل وهيكل التطبيق (Navigation and application-shell developer).

**الهدف وسلسلة الاعتمادية (Objective & Dependency Chain):** استهلاك `profileProvider` وعقود الحالة من **Issue #3**، وبناء نظام المسارات، وحراس التوجيه (`redirect`) التي تنتظر تهيئة الملف الشخصي، وتمرير البيانات بين الشاشات مع دعم الجلب الاحتياطي بالمعرّف، وهيكل التنقل المشترك (`AppShell`). تسليم المسارات ومساعدات التنقل إلى **Issues #5–#6**.

**الملفات المستهدفة (Target Files):**

```text
pubspec.yaml
lib/router/app_router.dart
lib/screens/startup_screen.dart
lib/widgets/app_shell.dart
test/router/app_router_test.dart
```

**المتطلبات المغطاة (Requirements Covered):** `go_router`؛ حارس المسارات `redirect`؛ تمرير معرّف العنصر في المسار وبيانات العنصر الاختيارية في `extra`؛ شاشة بداية آمنة أثناء تحميل الملف الشخصي؛ هيكل تنقل مشترك.

**نقاط التقييم الفردي (Individual Evaluation Focus):** شرح مطابقة المسارات، وقرارات `redirect` لحالات التحميل/وجود الملف الشخصي/غيابه، وسلوك `path`/`extra`، والـ Deep-link fallback عند غياب `extra`.

**برومبت التنفيذ الجاهز للنسخ (Copy-paste English Execution Prompt):**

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

---

## Issue #5 — نموذج إعداد الملف الشخصي والتحقق من الإدخال (Profile Setup Form & Validation)

**الدور المسؤول (Owner Role):** مطور النماذج ومدخلات المستخدم (Forms and user-input developer).

**الهدف وسلسلة الاعتمادية (Objective & Dependency Chain):** استهلاك دوال التحقق و`PreferenceStore` من **Issue #2**، وإجراءات الملف الشخصي من **Issue #3**، ومسار `/setup` من **Issue #4**. تنفيذ شاشة إعداد الملف الشخصي لأول مرة والانتقال الآمن إلى الكتالوج المحمي. يستهلك **Issue #6** الملف الشخصي المحفوظ بنفس العقود دون تعديل.

**الملفات المستهدفة (Target Files):**

```text
lib/screens/setup_screen.dart
test/screens/setup_screen_test.dart
```

**المتطلبات المغطاة (Requirements Covered):** `Form`، `TextFormField`، `GlobalKey<FormState>`، التحقق القابل لإعادة الاستخدام، التخلص من الكنترولرز (`dispose`)، استمرارية البيانات بعد إعادة التشغيل، والانتقال المحمي عبر المسارات.

**نقاط التقييم الفردي (Individual Evaluation Focus):** شرح مفتاح النموذج (`FormKey`) وعقد التحقق، ودورة حياة الكنترولر، وسلوك الحفظ غير المتزامن والأخطاء، وكيفية تحديث حالة حارس المسارات بعد الحفظ الناجح.

**برومبت التنفيذ الجاهز للنسخ (Copy-paste English Execution Prompt):**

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

---

## Issue #6 — شاشات الكتالوج، التفاصيل، المفضلة، والواجهة المتجاوبة (Catalog, Details, Favorites & Responsive UI)

**الدور المسؤول (Owner Role):** مطور تجربة الكتالوج والواجهات المتجاوبة (Catalog experience and responsive-UI developer).

**الهدف وسلسلة الاعتمادية (Objective & Dependency Chain):** دمج العقود المكتملة من **Issues #1–#5**، وتقديم شاشات الكتالوج، والتفاصيل، والبحث، والمفضلة، وحالات التحميل/الفراغ/الخطأ/إعادة المحاولة، والتخطيطات المتجاوبة، والصورة المحلية الاحتياطية. يُعد هذا الجزء المسؤول النهائي عن التكامل ولا يجوز له استبدال عقود الخدمات أو الـ Providers أو التخزين أو المسارات السابقة.

**الملفات المستهدفة (Target Files):**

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

**المتطلبات المغطاة (Requirements Covered):** القوائم والتفاصيل والمفضلة الوظيفية؛ `Row`، `Column`، `Stack`، `ListView.builder`، `GridView`؛ تخطيطات متجاوبة بدون Overflow؛ حالات التحميل/الفراغ/الخطأ/إعادة المحاولة؛ التحقق من البحث؛ تمرير البيانات والـ Fallback في التفاصيل؛ حفظ المفضلة محليًا؛ `ThemeData`؛ والصورة المحلية الاحتياطية `Image.asset`.

**نقاط التقييم الفردي (Individual Evaluation Focus):** شرح كيفية تفاعل حالات الشاشات مع حالة الـ Provider، وآلية عمل البحث والـ Pagination والمفضلة بالكامل، وكيفية تجنب الـ Overflow في نقاط التوقف (Breakpoints) بين القائمة والشبكة، وآلية عمل التنقل للتفاصيل مع أو بدون `extra`.

**برومبت التنفيذ الجاهز للنسخ (Copy-paste English Execution Prompt):**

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

---

## مصفوفة التسليم والتحقق (Handoff & Verification Matrix)

| التسليم (Handoff) | العقد المُسلّم للمرحلة التالية | التحقق الشامل (End-to-End Verification) |
| :--- | :--- | :--- |
| **Issue #1 → #2** | تطبيق Flutter، `CatalogItem`، `CatalogPage`، `CatalogService`، الثيم، والصورة المحلية المسجلة | تشغيل `flutter pub get`؛ اختبارات النماذج والخدمات تؤكد ربط الـ API، وسلوك الـ Pagination، ومعالجة أخطاء Dio |
| **Issue #2 → #3** | دوال `PreferenceStore` للملف الشخصي والمفضلة ودوال التحقق القابلة لإعادة الاستخدام | اختبارات التخزين تغطي القيم المفقودة، والكتابة والقراءة، والحدود القصوى لدوال التحقق |
| **Issue #3 → #4** | Providers وإجراءات مستقرة للملف الشخصي والكتالوج والمفضلة عبر Riverpod | اختبارات الـ Providers تغطي التحميل، النجاح، الفراغ، الخطأ، إعادة المحاولة، الـ Pagination، وحفظ المفضلة |
| **Issue #4 → #5** | مسار `/setup`، و`redirect`، وهيكل `AppShell`، وحارس التحميل غير المتزامن | اختبارات المسارات تغطي التحميل عند البدء، التوجيه لـ `/setup` عند غياب الملف، والتوجيه لـ `/catalog` عند وجوده دون حلقات تكرار |
| **Issue #5 → #6** | نموذج إعداد متحقق منه يحفظ الملف الشخصي عبر الـ Provider ويستجيب له الـ `redirect` | اختبارات الواجهة تؤكد رفض المدخلات الفارغة، وحفظ البيانات الصحيحة، والتعافي من الأخطاء، والدخول للكتالوج |
| **Issue #6 → النهائي** | شاشات القائمة والتفاصيل والمفضلة تستهلك جميع العقود المعتمدة | اختبارات الواجهة تغطي حالات التحميل/الفراغ/الخطأ/إعادة المحاولة، التجاوب بين List/Grid، المسارات مع/بدون `extra`، الصورة الاحتياطية، وتبديل المفضلة |

---

## قائمة الفحص النهائية قبل التسليم (Final Verification Checklist)

1. مقارنة ورقة متطلبات المحاضر الفعلية مع معايير القبول أعلاه للتأكد من استيفاء جميع الشروط.
2. التأكد من قدرة كل عضو من أعضاء الفريق الستة على شرح الجزء الخاص به وتعديله عند الطلب.
3. تشغيل الأوامر التالية والتأكد من نجاحها دون أخطاء:
   ```bash
   dart format --set-exit-if-changed lib test
   flutter analyze
   flutter test
   ```
4. **التحقق اليدوي الكامل (Manual End-to-End Flow):**
   * تشغيل التطبيق لأول مرة (Fresh Install) ← شاشة `/startup` ← إدخال اسم صحيح في `/setup` ← تصفح الكتالوج المقسم إلى صفحات ← فتح تفاصيل عنصر من البطاقة ومباشرةً عبر المعرّف (`/item/:id`) ← إضافة/إزالة من المفضلة ← إغلاق التطبيق وإعادة فتحه ← التأكد من بقاء الاسم والمفضلة محفوظين.
   * التأكد من أن الـ Public API المختار متاح وأن ربط الاستجابة يطابق عقد الخدمة الموثق.
