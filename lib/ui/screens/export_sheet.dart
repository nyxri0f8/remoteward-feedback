import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/export/export_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../widgets/common.dart';

/// Owner-only CSV export, gated by fingerprint / device credential.
Future<void> showExportSheet(BuildContext context, DeviceOwner owner) {
  final bloc = context.read<ExportBloc>()..add(ExportCountRequested(owner));
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(value: bloc, child: _ExportSheet(owner: owner)),
  );
}

class _ExportSheet extends StatelessWidget {
  const _ExportSheet({required this.owner});
  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocConsumer<ExportBloc, ExportState>(
      listenWhen: (p, n) => p.status != n.status,
      listener: (_, s) {
        if (s.status == ExportStatus.success) HapticFeedback.heavyImpact();
        if (s.status == ExportStatus.denied || s.status == ExportStatus.failure) {
          HapticFeedback.mediumImpact();
        }
      },
      builder: (context, s) {
        final done = s.status == ExportStatus.success;
        final bad = s.status == ExportStatus.denied || s.status == ExportStatus.failure;
        final ringColor = done ? V.green : (bad ? V.red : V.text);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SweepRing(
                size: 150,
                stroke: 9,
                color: ringColor,
                track: V.cardHi,
                progress: s.collected == 0 ? 0 : 1,
                child: AnimatedSwitcher(
                  duration: Motion.medium,
                  child: done
                      ? const Icon(Icons.check_rounded,
                          key: ValueKey('d'), color: V.green, size: 54)
                      : bad
                          ? const Icon(Icons.lock_rounded,
                              key: ValueKey('b'), color: V.red, size: 44)
                          : Column(
                              key: const ValueKey('n'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${s.collected}',
                                    style: t.displaySmall?.copyWith(fontSize: 44)),
                                Text(s.collected == 1 ? 'report' : 'reports',
                                    style: const TextStyle(color: V.text2)),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: Gap.lg),
              Text(
                done
                    ? 'Exported'
                    : bad
                        ? (s.status == ExportStatus.denied ? 'Not verified' : 'Export failed')
                        : 'Export reports',
                style: t.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                switch (s.status) {
                  ExportStatus.success => s.location ?? '',
                  ExportStatus.denied || ExportStatus.failure => s.message ?? '',
                  ExportStatus.verifying => 'Confirm it\'s you',
                  ExportStatus.exporting => 'Writing CSV…',
                  ExportStatus.idle => 'One CSV with every report collected on this phone.',
                },
                textAlign: TextAlign.center,
                style: const TextStyle(color: V.text2, height: 1.4),
              ),
              const SizedBox(height: Gap.lg),
              Container(
                decoration: BoxDecoration(
                    color: V.cardHi, borderRadius: BorderRadius.circular(Radii.lg)),
                child: const Column(children: [
                  _Info(Icons.table_chart_rounded, V.green, 'Format', 'CSV · Excel-ready'),
                  Divider(height: 0.5, thickness: 0.5, indent: 58, color: V.hairline),
                  _Info(Icons.folder_rounded, V.accent, 'Saved to',
                      'Downloads/RemoteWardFeedback'),
                  Divider(height: 0.5, thickness: 0.5, indent: 58, color: V.hairline),
                  _Info(Icons.fingerprint_rounded, V.orange, 'Protected by',
                      'Fingerprint or screen lock'),
                ]),
              ),
              const SizedBox(height: Gap.lg),
              if (done)
                PillButton(label: 'Done', onPressed: () => Navigator.pop(context))
                    .animate()
                    .fadeIn()
              else
                PillButton(
                  label: s.collected == 0
                      ? 'Nothing to export yet'
                      : (bad ? 'Try again' : 'Verify and export'),
                  icon: Icons.fingerprint_rounded,
                  loading: s.busy,
                  onPressed: s.collected == 0
                      ? null
                      : () => context.read<ExportBloc>().add(ExportRequested(owner)),
                ),
            ]),
          ),
        );
      },
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.icon, this.color, this.label, this.value);
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 12),
        child: Row(children: [
          IconTile(icon: icon, color: color),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: V.text, fontSize: 15)),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: V.text2, fontSize: 14)),
          ),
        ]),
      );
}
