import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/models/models.dart';
import '../../providers.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(alertRepoProvider).markAllSeen());
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(alertsProvider).value ?? const [];
    final catNames = ref.watch(categoryNamesProvider);
    final cardNames = ref.watch(cardNamesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      body: alerts.isEmpty
          ? const Center(child: Text('No alerts yet. You will hear from us at 75% and 100%.'))
          : ListView.builder(
              itemCount: alerts.length,
              itemBuilder: (context, i) {
                final a = alerts[i];
                final subject = switch (a.scope) {
                  AlertScope.category => catNames[a.scopeId] ?? 'Category',
                  AlertScope.card => cardNames[a.scopeId] ?? 'Card',
                  AlertScope.cardUsd => '${cardNames[a.scopeId] ?? 'Card'} \$',
                  AlertScope.month => 'Monthly income',
                };
                final scheme = Theme.of(context).colorScheme;
                return ListTile(
                  leading: Icon(
                    a.threshold >= 100 ? Icons.error : Icons.warning_amber,
                    color: a.threshold >= 100 ? scheme.error : Colors.orange,
                  ),
                  title: Text('$subject reached ${a.threshold}%'),
                  subtitle: Text('Period ${a.periodKey} · ${DateFormat.yMMMd().add_jm().format(a.firedAt)}'),
                );
              },
            ),
    );
  }
}
