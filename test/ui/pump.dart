import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/theme/app_theme.dart';

/// Pumps one shared component, without a database or provider scope.
Future<void> pumpComponent(WidgetTester tester, Widget child, {ThemeData? theme}) =>
    tester.pumpWidget(MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ));

/// Uses the tightest layout the app supports: 360 dp wide, text scale 2.0.
void useNarrowPhoneWithLargeText(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(360, 800);
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}
