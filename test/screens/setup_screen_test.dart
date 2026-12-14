import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/core/theme/app_theme.dart';
import 'package:flutter_project/providers/profile_provider.dart';
import 'package:flutter_project/router/app_router.dart';
import 'package:flutter_project/screens/catalog_screen.dart';
import 'package:flutter_project/screens/setup_screen.dart';
import 'package:flutter_project/services/preference_store.dart';

class FakePreferenceStore extends PreferenceStore {
  String? savedName;
  int saveCount = 0;
  bool failSaving = false;
  Completer<void>? saveGate;

  @override
  Future<String?> loadProfileName() async => savedName;

  @override
  Future<void> saveProfileName(String profileName) async {
    saveCount++;

    if (saveGate != null) {
      await saveGate!.future;
    }

    if (failSaving) {
      throw Exception('Saving profile failed');
    }

    savedName = profileName.trim();
  }
}

void main() {
  late FakePreferenceStore store;
  late ProviderContainer container;

  setUp(() {
    store = FakePreferenceStore();
    container = ProviderContainer(
      overrides: [preferenceStoreProvider.overrideWithValue(store)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  Widget buildApp() {
    return UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) {
          return MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: ref.watch(appRouterProvider),
          );
        },
      ),
    );
  }

  // Starts the real app router: the guard lands on /setup because no profile
  // name is saved yet.
  Future<void> pumpSetupScreen(WidgetTester tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.byType(SetupScreen), findsOneWidget);
  }

  testWidgets('rejects an empty name', (tester) async {
    await pumpSetupScreen(tester);

    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your profile name'), findsOneWidget);
    expect(store.saveCount, 0);
    expect(find.byType(SetupScreen), findsOneWidget);
  });

  testWidgets('rejects a name with only spaces', (tester) async {
    await pumpSetupScreen(tester);

    await tester.enterText(find.byType(TextFormField), '   ');
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your profile name'), findsOneWidget);
    expect(store.saveCount, 0);
  });

  testWidgets('saves the name without the extra spaces', (tester) async {
    await pumpSetupScreen(tester);

    await tester.enterText(find.byType(TextFormField), '  Mohammed  ');
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    expect(store.saveCount, 1);
    expect(store.savedName, 'Mohammed');
  });

  testWidgets('does not save twice when the button is tapped twice', (
    tester,
  ) async {
    store.saveGate = Completer<void>();
    await pumpSetupScreen(tester);

    await tester.enterText(find.byType(TextFormField), 'Mohammed');
    await tester.tap(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(store.saveCount, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    store.saveGate!.complete();
    await tester.pumpAndSettle();

    expect(store.savedName, 'Mohammed');
  });

  testWidgets('shows the save error and saves after a retry', (tester) async {
    store.failSaving = true;
    await pumpSetupScreen(tester);

    await tester.enterText(find.byType(TextFormField), 'Mohammed');
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    expect(
      find.text('Unable to save your profile. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(SetupScreen), findsOneWidget);

    store.failSaving = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(store.savedName, 'Mohammed');
  });

  testWidgets('the router guard moves to the catalog after saving', (
    tester,
  ) async {
    await pumpSetupScreen(tester);

    await tester.enterText(find.byType(TextFormField), 'Mohammed');
    await tester.tap(find.text('Save and continue'));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogScreen), findsOneWidget);
    expect(find.byType(SetupScreen), findsNothing);
  });
}
