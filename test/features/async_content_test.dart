import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/features/async_content.dart';

void main() {
  late bool failing;
  late int loads;
  late StreamController<int> slow;

  final flakyProvider = StreamProvider<int>((ref) {
    loads++;
    return failing ? Stream.error(Exception('disk')) : Stream.value(1);
  });
  final slowProvider = StreamProvider<int>((ref) => slow.stream);

  setUp(() {
    failing = false;
    loads = 0;
    slow = StreamController<int>();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: AsyncContent(
            providers: [flakyProvider, slowProvider],
            builder: (_, _) => const Text('content'),
          ),
        ),
      ),
    ));
    await tester.pump();
  }

  final error = find.text("Couldn't load your data.");
  final loading = find.byType(CircularProgressIndicator);

  testWidgets('loads until every provider has a value', (tester) async {
    await pump(tester);
    expect(loading, findsOneWidget);
    expect(find.text('content'), findsNothing);

    slow.add(1);
    await tester.pump();
    await tester.pump();
    expect(find.text('content'), findsOneWidget);
    expect(loading, findsNothing);
  });

  testWidgets('shows the error while another provider loads, and through automatic retries', (tester) async {
    failing = true;
    await pump(tester);
    for (var i = 0; i < 40; i++) {
      expect(error, findsOneWidget, reason: 'frame $i');
      expect(loading, findsNothing, reason: 'frame $i');
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(loads, greaterThan(1), reason: 'Riverpod should have retried');
  });

  testWidgets('retry loads the failed provider again', (tester) async {
    failing = true;
    await pump(tester);
    slow.add(1);
    await tester.pump();
    expect(error, findsOneWidget);

    failing = false;
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(find.text('content'), findsOneWidget);
    expect(error, findsNothing);
  });
}
