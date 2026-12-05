import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/export/export_bloc.dart';
import '../../blocs/feedback/feedback_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../widgets/common.dart';
import 'details_screens.dart';
import 'export_sheet.dart';
import 'media_screen.dart';
import 'thank_you_screen.dart';

/// Hosts screens 2–5. The visible screen is a pure function of
/// [FeedbackState.step]; transitions use the M3 shared-axis pattern.
class FeedbackFlow extends StatelessWidget {
  const FeedbackFlow({super.key, required this.owner});
  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<FeedbackBloc, FeedbackState>(
          listenWhen: (p, n) => n.error != null && p.error != n.error,
          listener: (context, s) => showVaultToast(context, s.error!),
        ),
        BlocListener<FeedbackBloc, FeedbackState>(
          listenWhen: (p, n) => p.step != n.step && n.step == FeedbackStep.thankYou,
          listener: (context, _) =>
              context.read<ExportBloc>().add(ExportCountRequested(owner)),
        ),
      ],
      child: BlocBuilder<FeedbackBloc, FeedbackState>(
        buildWhen: (p, n) => p.step != n.step,
        builder: (context, s) {
          final inForm = s.step != FeedbackStep.thankYou;
          return PopScope(
            canPop: s.step == FeedbackStep.userDetails,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) context.read<FeedbackBloc>().add(const StepBackRequested());
            },
            child: Scaffold(
              resizeToAvoidBottomInset: true,
              body: SafeArea(
                bottom: false,
                child: Column(children: [
                  AnimatedSize(
                    duration: Motion.medium,
                    curve: Motion.emphasized,
                    child: inForm
                        ? _Header(owner: owner, step: s.step)
                        : const SizedBox(width: double.infinity),
                  ),
                  Expanded(
                    child: PageTransitionSwitcher(
                      duration: Motion.long,
                      reverse: !s.forward,
                      transitionBuilder: (child, primary, secondary) =>
                          SharedAxisTransition(
                        animation: primary,
                        secondaryAnimation: secondary,
                        transitionType: SharedAxisTransitionType.horizontal,
                        fillColor: V.bg,
                        child: child,
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(s.step),
                        child: switch (s.step) {
                          FeedbackStep.userDetails => const UserDetailsScreen(),
                          FeedbackStep.issue => const IssueScreen(),
                          FeedbackStep.media => const MediaScreen(),
                          FeedbackStep.thankYou => const ThankYouScreen(),
                        },
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.owner, required this.step});
  final DeviceOwner owner;
  final FeedbackStep step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, 0),
      child: Column(children: [
        SizedBox(
          height: 48,
          child: Row(children: [
            AnimatedSwitcher(
              duration: Motion.short,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: step == FeedbackStep.userDetails
                  ? _Avatar(owner: owner, key: const ValueKey('a'))
                  : CircleButton(
                      key: const ValueKey('b'),
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () =>
                          context.read<FeedbackBloc>().add(const StepBackRequested()),
                    ),
            ),
            const Spacer(),
            BlocBuilder<ExportBloc, ExportState>(
              builder: (context, e) => Pressable(
                onTap: () {
                  HapticFeedback.selectionClick();
                  showExportSheet(context, owner);
                },
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: const ShapeDecoration(color: V.card, shape: StadiumBorder()),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.inventory_2_rounded, size: 18, color: V.text),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: Motion.medium,
                      transitionBuilder: (c, a) => SlideTransition(
                        position: Tween(begin: const Offset(0, 0.6), end: Offset.zero)
                            .animate(a),
                        child: FadeTransition(opacity: a, child: c),
                      ),
                      child: Text('${e.collected}',
                          key: ValueKey(e.collected),
                          style: const TextStyle(
                              color: V.text, fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    const SizedBox(width: 4),
                    const Text('reports', style: TextStyle(color: V.text2, fontSize: 15)),
                    const SizedBox(width: 6),
                    const Icon(Icons.ios_share_rounded, size: 16, color: V.text2),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: Gap.md),
        StepSegments(current: step.index),
      ]),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({super.key, required this.owner});
  final DeviceOwner owner;

  Future<void> _menu(BuildContext context) async {
    final auth = context.read<AuthBloc>();
    final out = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _bigAvatar(56),
            const SizedBox(height: 12),
            Text(owner.displayName, style: Theme.of(ctx).textTheme.headlineSmall),
            Text(owner.email, style: const TextStyle(color: V.text2)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: ShapeDecoration(
                  color: V.green.withValues(alpha: 0.15), shape: const StadiumBorder()),
              child: const Text('Device owner',
                  style: TextStyle(color: V.green, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: Gap.lg),
            PillButton(
              label: 'Sign out',
              style: PillStyle.secondary,
              icon: Icons.logout_rounded,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 8),
            const Text('Reports stay on this phone. Only this account can sign back in.',
                textAlign: TextAlign.center, style: TextStyle(color: V.text3, fontSize: 12)),
          ]),
        ),
      ),
    );
    if (out ?? false) auth.add(const AuthSignOutRequested());
  }

  Widget _bigAvatar(double size) {
    final initial = owner.displayName.isEmpty ? '?' : owner.displayName[0].toUpperCase();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: V.accent,
      foregroundImage: owner.photoUrl == null ? null : NetworkImage(owner.photoUrl!),
      child: Text(initial,
          style: TextStyle(
              color: V.text, fontWeight: FontWeight.w700, fontSize: size * 0.4)),
    );
  }

  @override
  Widget build(BuildContext context) => CircleButton(
        icon: Icons.person_rounded,
        tooltip: 'Account',
        onTap: () => _menu(context),
        child: _bigAvatar(44),
      );
}
