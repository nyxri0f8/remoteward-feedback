import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/feedback/feedback_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/common.dart';

/// Screen 5 — success, then auto-redirect back to User Details.
class ThankYouScreen extends StatefulWidget {
  const ThankYouScreen({super.key, this.redirectAfter = const Duration(seconds: 5)});
  final Duration redirectAfter;
  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _count =
      AnimationController(vsync: this, duration: widget.redirectAfter)..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    _timer = Timer(widget.redirectAfter, _next);
  }

  void _next() {
    _timer?.cancel();
    if (mounted) context.read<FeedbackBloc>().add(const FeedbackReset());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final saved = context.select((FeedbackBloc b) => b.state.lastSaved);
    final first = saved?.user.name.split(' ').first ?? '';
    final ticket = '#${(saved?.id ?? 0).toString().padLeft(4, '0')}';

    return Padding(
      padding: EdgeInsets.fromLTRB(
          Gap.lg, Gap.xl, Gap.lg, Gap.md + MediaQuery.paddingOf(context).bottom),
      child: Column(children: [
        const Spacer(),
        SweepRing(
          size: 132,
          stroke: 8,
          color: V.green,
          duration: const Duration(milliseconds: 900),
          child: const Icon(Icons.check_rounded, color: V.green, size: 60)
              .animate()
              .scale(delay: 650.ms, duration: 450.ms, curve: Motion.spring, begin: Offset.zero),
        ),
        const SizedBox(height: Gap.xl),
        Text('Report filed', style: t.bodyLarge?.copyWith(color: V.text2))
            .animate(delay: 300.ms)
            .fadeIn(),
        const SizedBox(height: 6),
        Text(ticket, style: t.displaySmall?.copyWith(fontSize: 56))
            .animate(delay: 380.ms)
            .fadeIn()
            .slideY(begin: 0.25, curve: Motion.emphasizedDecelerate),
        const SizedBox(height: Gap.sm),
        Text(
          first.isEmpty ? 'Thanks for the feedback.' : 'Thanks, $first. We\'re on it.',
          style: t.bodyLarge?.copyWith(color: V.text2),
        ).animate(delay: 460.ms).fadeIn(),
        const SizedBox(height: Gap.xl),
        if (saved != null)
          Group(children: [
            _Row('Issue', saved.issueTitle),
            _Row('Severity',
                saved.severity.name[0].toUpperCase() + saved.severity.name.substring(1)),
            _Row('Attachments', '${saved.media.length}'),
          ]).animate(delay: 540.ms).fadeIn().slideY(begin: 0.1),
        const Spacer(flex: 2),
        AnimatedBuilder(
          animation: _count,
          builder: (_, _) {
            final left =
                (widget.redirectAfter.inSeconds * (1 - _count.value)).ceil();
            return PillButton(
              label: 'New report  ·  ${left}s',
              style: PillStyle.secondary,
              onPressed: _next,
            );
          },
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.l, this.v);
  final String l;
  final String v;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 14),
        child: Row(children: [
          Text(l, style: const TextStyle(color: V.text2, fontSize: 15)),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: V.text, fontSize: 15)),
          ),
        ]),
      );
}
