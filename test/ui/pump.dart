import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zpend/theme/app_theme.dart';

/// Pumps one shared component, without a database or provider scope.
Future<void> pumpComponent(WidgetTester tester, Widget child, {ThemeData? theme, double textScale = 1}) =>
    tester.pumpWidget(MaterialApp(
      theme: theme ?? AppTheme.light,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: app!,
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ));

/// Shrinks the test surface to a narrow phone.
void useNarrowPhone(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(360, 800);
  addTearDown(tester.view.reset);
}
