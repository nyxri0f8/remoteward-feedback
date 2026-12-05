import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/export/export_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';

/// Owner-only CSV export, gated by fingerprint / device credential.
Future<void> showExportSheet(BuildContext context, DeviceOwner owner) {
  final bloc = context.read<ExportBloc>()..add(ExportCountRequested(owner));
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _ExportSheet(owner: owner),
    ),
  );
}

class _ExportSheet extends StatelessWidget {
  const _ExportSheet({required this.owner});
  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return BlocConsumer<ExportBloc, ExportState>(
      listenWhen: (p, n) => p.status != n.status,
      listener: (_, s) {
        if (s.status == ExportStatus.success) HapticFeedback.heavyImpact();
        if (s.status == ExportStatus.denied ||
            s.status == ExportStatus.failure) {
          HapticFeedback.mediumImpact();
        }
      },
      builder: (context, s) {
        final (IconData icon, Color tint) = switch (s.status) {
          ExportStatus.success => (Icons.check_circle_rounded, c.primary),
          ExportStatus.denied => (Icons.lock_outline_rounded, c.error),
          ExportStatus.failure => (Icons.error_outline_rounded, c.error),
          _ => (Icons.fingerprint_rounded, c.primary),
        };
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedSwitcher(
                duration: Motion.medium,
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: Container(
                  key: ValueKey(icon),
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tint.withValues(alpha: 0.12),
                  ),
                  child: Icon(icon, size: 44, color: tint),
                ),
              ),
              const SizedBox(height: Gap.md),
              Text('Export feedback', style: t.headlineSmall),
              const SizedBox(height: Gap.sm),
              Text(
                switch (s.status) {
                  ExportStatus.success =>
                    'Saved ${s.collected} entries to\n${s.location}',
                  ExportStatus.denied || ExportStatus.failure =>
                    s.message ?? 'Something went wrong.',
                  ExportStatus.verifying => 'Confirm it\'s you…',
                  ExportStatus.exporting => 'Writing CSV to Downloads…',
                  ExportStatus.idle =>
                    '${s.collected} entries will be saved as a CSV file in your '
                        'Downloads folder. You\'ll need to verify with your '
                        'fingerprint or screen lock.',
                },
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: Gap.lg),
              _CsvPreview(),
              const SizedBox(height: Gap.lg),
              if (s.status == ExportStatus.success)
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ).animate().fadeIn()
              else
                FilledButton.icon(
                  onPressed: s.busy || s.collected == 0
                      ? null
                      : () => context
                          .read<ExportBloc>()
                          .add(ExportRequested(owner)),
                  icon: s.busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Icon(Icons.fingerprint_rounded),
                  label: Text(s.collected == 0
                      ? 'Nothing to export yet'
                      : 'Verify & export CSV'),
                ),
            ]),
          ),
        );
      },
    );
  }
}

class _CsvPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    const cols = [
      'Device Owner',
      'User Details',
      'Bug/Issue',
      'User Device',
      'Description & Media',
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: c.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Wrap(
        spacing: Gap.xs,
        runSpacing: Gap.xs,
        children: [
          for (final col in cols)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: Text(col,
                  style: Theme.of(context).textTheme.labelSmall),
            ),
        ],
      ),
    );
  }
}
