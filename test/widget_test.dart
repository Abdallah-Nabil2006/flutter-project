import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_project/main.dart';
import 'package:flutter_project/providers/profile_provider.dart';

class _TestProfileController extends ProfileController {
  @override
  Future<ProfileState> build() async {
    return const ProfileState(profileName: 'Test User');
  }
}

void main() {
  testWidgets('Catalog app displays the routed catalog screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith(_TestProfileController.new),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catalog'), findsOneWidget);
    expect(find.text('Catalog Screen Placeholder'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
