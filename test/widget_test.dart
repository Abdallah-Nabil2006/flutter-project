import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_project/main.dart';

void main() {
  testWidgets('Catalog app displays foundation home page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Catalog Explorer'), findsWidgets);

    expect(
      find.textContaining('Foundation ready:'),
      findsOneWidget,
    );

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
