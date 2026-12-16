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

class _FakePreferenceStore extends PreferenceStore {
  String? savedName;
  String? savedContact;
  String? savedPassword;
  int saveCount = 0;
  bool authenticated = false;
  bool failSaving = false;
  Completer<void>? saveGate;

  @override
  Future<String?> loadProfileName() async => savedName;

  @override
  Future<String?> loadEmailOrContact() async => savedContact;

  @override
  Future<bool> loadIsAuthenticated() async => authenticated;

  @override
  Future<void> saveAuthDetails({
    required String name,
    required String emailOrContact,
    required String password,
  }) async {
    saveCount++;
    if (saveGate != null) await saveGate!.future;
    if (failSaving) throw Exception('Saving account failed');
    savedName = name.trim();
    savedContact = emailOrContact.trim();
    savedPassword = password;
    authenticated = true;
  }

  @override
  Future<bool> authenticate({
    required String emailOrContact,
    required String password,
  }) async {
    authenticated =
        savedContact?.toLowerCase() == emailOrContact.trim().toLowerCase() &&
        savedPassword == password;
    return authenticated;
  }
}

void main() {
  late _FakePreferenceStore store;
  late ProviderContainer container;

  setUp(() {
    store = _FakePreferenceStore();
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
            theme: AppTheme.darkTheme,
            routerConfig: ref.watch(appRouterProvider),
          );
        },
      ),
    );
  }

  Future<void> pumpSetupScreen(WidgetTester tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    expect(find.byType(SetupScreen), findsOneWidget);
  }

  Future<void> enterSignUpDetails(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const ValueKey('profile-name')),
      'Mohammed',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-contact')),
      'mohammed@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-password')),
      'secret12',
    );
  }

  testWidgets('validates required signup name, contact, and password', (
    tester,
  ) async {
    await pumpSetupScreen(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter your profile name'), findsOneWidget);
    expect(
      find.text('Please enter your email or contact number'),
      findsOneWidget,
    );
    expect(find.text('Please enter a password'), findsOneWidget);
    expect(store.saveCount, 0);
  });

  testWidgets('rejects invalid email/contact values', (tester) async {
    await pumpSetupScreen(tester);
    await tester.enterText(
      find.byKey(const ValueKey('profile-name')),
      'Mohammed',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-contact')),
      'bad',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-password')),
      'secret12',
    );

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid email address or contact number'),
      findsOneWidget,
    );
    expect(store.saveCount, 0);
  });

  testWidgets('creates an account and continues to the catalog', (
    tester,
  ) async {
    await pumpSetupScreen(tester);
    await enterSignUpDetails(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(store.saveCount, 1);
    expect(store.savedName, 'Mohammed');
    expect(store.savedContact, 'mohammed@example.com');
    expect(store.savedPassword, 'secret12');
    expect(find.byType(CatalogScreen), findsOneWidget);
  });

  testWidgets('does not save twice while registration is pending', (
    tester,
  ) async {
    store.saveGate = Completer<void>();
    await pumpSetupScreen(tester);
    await enterSignUpDetails(tester);

    await tester.tap(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(store.saveCount, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    store.saveGate!.complete();
    await tester.pumpAndSettle();
    expect(store.savedName, 'Mohammed');
  });

  testWidgets('shows a storage error and allows retry', (tester) async {
    store.failSaving = true;
    await pumpSetupScreen(tester);
    await enterSignUpDetails(tester);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(
      find.text('Unable to save your account. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);

    store.failSaving = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(CatalogScreen), findsOneWidget);
  });

  testWidgets('sign in verifies the saved contact and password', (
    tester,
  ) async {
    store
      ..savedName = 'Mohammed'
      ..savedContact = 'mohammed@example.com'
      ..savedPassword = 'secret12';
    await pumpSetupScreen(tester);
    await tester.tap(find.text('Already have an account? Sign In'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('profile-contact')),
      'mohammed@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('profile-password')),
      'incorrect',
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(
      find.text('Email/contact or password is incorrect.'),
      findsOneWidget,
    );
    expect(find.byType(SetupScreen), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('profile-password')),
      'secret12',
    );
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.byType(CatalogScreen), findsOneWidget);
  });
}
