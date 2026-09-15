/// Delivers an alert to the OS notification tray. Abstracted so tests and
/// unsupported platforms can use [NoopAlertNotifier].
abstract class AlertNotifier {
  Future<void> show({required int id, required String title, required String body});
}

class NoopAlertNotifier implements AlertNotifier {
  const NoopAlertNotifier();
  @override
  Future<void> show({required int id, required String title, required String body}) async {}
}
