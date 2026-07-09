import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:my_first_app/main.dart';

void main() {
  setUpAll(() async {
    // Initialize timezone database
    tz.initializeTimeZones();

    // Setup an isolated directory for Hive testing
    final tempDir = Directory('test_hive_db');
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
    
    Hive.init('test_hive_db');
    await Hive.openBox('settings_box');
    await Hive.openBox('transactions_box');
    await Hive.openBox('wallets_box');
    await Hive.openBox('categories_box');
    await Hive.openBox('savings_box');
  });

  tearDownAll(() async {
    await Hive.close();
    final tempDir = Directory('test_hive_db');
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  testWidgets('App renders correctly on launch', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    // Verify that the MaterialApp is rendered
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
