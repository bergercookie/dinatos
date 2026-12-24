import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/async_value_view.dart';
import '../../core/design_tokens.dart';
import '../../core/widgets/app_list_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/responsive_body.dart';
import 'measurements_providers.dart';

class MeasurementListScreen extends ConsumerWidget {
  const MeasurementListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final measurements = ref.watch(measurementListProvider);
    final dateFormat = DateFormat.yMMMd();

    return Scaffold(
      appBar: AppBar(title: const Text('Measurements')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New measurement',
        onPressed: () => context.go('/measurements/new'),
        child: const Icon(Icons.add),
      ),
      body: ResponsiveBody(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(measurementListProvider.future),
          child: AsyncValueView(
            value: measurements,
            onRetry: () => ref.invalidate(measurementListProvider),
            builder: (context, data) {
              if (data.isEmpty) {
                return EmptyState(
                  icon: Icons.straighten_rounded,
                  title: 'No measurements logged yet',
                  message: 'Track weight and body measurements over time to see your progress.',
                  actionLabel: 'Add measurement',
                  onAction: () => context.go('/measurements/new'),
                );
              }
              // The server lists oldest first; the latest weigh-in belongs at the
              // top, as in the other lists.
              final newestFirst = data.reversed.toList();
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                itemCount: newestFirst.length,
                separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final measurement = newestFirst[index];
                  final subtitleParts = <String>[
                    if (measurement.weightKg != null) '${measurement.weightKg} kg',
                    if (measurement.fatPercent != null) '${measurement.fatPercent}% fat',
                  ];
                  return AppListCard(
                    leading: const AppIconAvatar(icon: Icons.straighten_rounded),
                    title: dateFormat.format(measurement.measuredAt.toLocal()),
                    subtitle: subtitleParts.isEmpty ? null : Text(subtitleParts.join(' · ')),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.go('/measurements/${measurement.id}'),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
