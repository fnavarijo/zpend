import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/database.dart';
import 'features/alerts/alert_notifier.dart';
import 'features/alerts/local_alert_notifier.dart';
import 'providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  AlertNotifier notifier = const NoopAlertNotifier();
  if (!kIsWeb) {
    try {
      notifier = await LocalAlertNotifier.init();
    } catch (e) {
      debugPrint('Local notifications unavailable: $e');
    }
  }
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        alertNotifierProvider.overrideWithValue(notifier),
      ],
      child: const ZpendApp(),
    ),
  );
}
