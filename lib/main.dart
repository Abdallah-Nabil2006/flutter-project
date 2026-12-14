import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

void main() {
  runApp(
    const ProviderScope(
      child: CatalogApp(),
    ),
  );
}

/// Compatibility alias preserving the starter template's root widget name.
typedef MyApp = CatalogApp;
