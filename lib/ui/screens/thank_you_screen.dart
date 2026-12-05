import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/feedback/feedback_bloc.dart';
import '../../core/theme/app_theme.dart';

/// Screen 5 — success, then auto-redirect back to User Details.
class ThankYouScreen extends StatefulWidget {
  const ThankYouScreen({super.key, this.redirectAfter = const Duration(seconds: 4)});
  final Duration redirectAfter;

  @override
  State<ThankYouScreen> createState() => _ThankYouScreenState();
}

class _ThankYouScreenState extends State<ThankYouScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _countdown =
      AnimationController(vsync: this, duration: widget.redirectAfter)
        ..forward();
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
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final saved = context.select((FeedbackBloc b) => b.state.lastSaved);
    final firstName = saved?.user.name.split(' ').first ?? '';

    return Padding(
      padding: const EdgeInsets.all(Gap.lg),
      child: Column(children: [
        const Spacer(flex: 2),
        Stack(alignment: Alignment.center, children: [
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.primaryContainer.withValues(alpha: 0.5),
            ),
          )
              .animate(onPlay: (a) => a.repeat(reverse: true))
              .scale(
                  begin: const Offset(0.9, 0.9),
                  end: const Offset(1.05, 1.05),
                  duration: 1400.ms,
                  curve: Curves.easeInOut),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.primary),
            child: Icon(Icons.check_rounded, size: 64, color: c.onPrimary)
                .animate()
                .scale(
                    delay: 250.ms,
                    begin: Offset.zero,
                    duration: 500.ms,
                    curve: Curves.elasticOut),
          ).animate().scale(
              begin: const Offset(0.3, 0.3),
              duration: 450.ms,
              curve: Motion.emphasizedDecelerate),
        ]),
        const SizedBox(height: Gap.xl),
        Text(
          firstName.isEmpty ? 'Thank you!' : 'Thank you, $firstName!',
          textAlign: TextAlign.center,
          style: t.headlineMedium,
        ).animate(delay: 300.ms).fadeIn().slideY(begin: 0.3),
        const SizedBox(height: Gap.sm),
        Text(
          'Your feedback has been saved securely.\nOur team will look into it.',
          textAlign: TextAlign.center,
          style: t.bodyLarge?.copyWith(color: c.onSurfaceVariant),
        ).animate(delay: 400.ms).fadeIn(),
        if (saved != null) ...[
          const SizedBox(height: Gap.lg),
          Chip(
            avatar: const Icon(Icons.tag_rounded, size: 18),
            label: Text('Ticket #${saved.id.toString().padLeft(4, '0')}'),
          ).animate(delay: 500.ms).fadeIn(),
        ],
        const Spacer(flex: 3),
        AnimatedBuilder(
          animation: _countdown,
          builder: (context, _) {
            final left = (widget.redirectAfter.inSeconds *
                    (1 - _countdown.value))
                .ceil();
            return Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _countdown.value,
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: Gap.sm),
              Text('Next entry in ${left}s',
                  style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
            ]);
          },
        ),
        const SizedBox(height: Gap.md),
        FilledButton.tonal(
          onPressed: _next,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          child: const Text('Collect another now'),
        ),
        SizedBox(height: MediaQuery.paddingOf(context).bottom),
      ]),
    );
  }
}
