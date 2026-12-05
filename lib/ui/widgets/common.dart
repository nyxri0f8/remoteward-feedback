import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_theme.dart';

/// HIG-style large title with a supporting line, animated in.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow.toUpperCase(),
            style: t.labelMedium?.copyWith(
              color: c.primary,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: Gap.sm),
        Text(title, style: t.headlineMedium),
        const SizedBox(height: Gap.sm),
        Text(subtitle,
            style: t.bodyLarge?.copyWith(color: c.onSurfaceVariant)),
      ]
          .animate(interval: 60.ms)
          .fadeIn(duration: Motion.medium, curve: Motion.emphasizedDecelerate)
          .slideY(begin: 0.15, end: 0, curve: Motion.emphasizedDecelerate),
    );
  }
}

/// Segmented progress bar (Details · Issue · Media).
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.current, this.total = 3});
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Step ${current + 1} of $total',
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            Expanded(
              child: AnimatedContainer(
                duration: Motion.long,
                curve: Motion.emphasized,
                height: 6,
                decoration: BoxDecoration(
                  color: i <= current ? c.primary : c.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            if (i < total - 1) const SizedBox(width: Gap.sm),
          ],
        ],
      ),
    );
  }
}

/// Bottom-anchored primary action (thumb zone), with loading state.
class BottomCta extends StatelessWidget {
  const BottomCta({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.secondary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
          Gap.lg, Gap.md, Gap.lg, Gap.md + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.outlineVariant.withValues(alpha: 0.4))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (secondary != null) ...[secondary!, const SizedBox(height: Gap.sm)],
          FilledButton(
            onPressed: loading
                ? null
                : onPressed == null
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        onPressed!();
                      },
            child: AnimatedSwitcher(
              duration: Motion.short,
              child: loading
                  ? SizedBox(
                      key: const ValueKey('loading'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: c.onPrimary),
                    )
                  : Row(
                      key: const ValueKey('label'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label),
                        if (icon != null) ...[
                          const SizedBox(width: Gap.sm),
                          Icon(icon, size: 20),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

void showErrorSnack(BuildContext context, String message) {
  HapticFeedback.mediumImpact();
  final c = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: c.errorContainer,
      content: Row(children: [
        Icon(Icons.error_outline_rounded, color: c.onErrorContainer),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Text(message, style: TextStyle(color: c.onErrorContainer)),
        ),
      ]),
    ));
}
