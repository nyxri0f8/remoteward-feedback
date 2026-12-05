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

/// Hosts screens 2–5. Which screen is visible is derived purely from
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
          listener: (context, s) => showErrorSnack(context, s.error!),
        ),
        // Keep the "collected" counter fresh after every submission.
        BlocListener<FeedbackBloc, FeedbackState>(
          listenWhen: (p, n) =>
              p.step != n.step && n.step == FeedbackStep.thankYou,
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
              if (!didPop) {
                context.read<FeedbackBloc>().add(const StepBackRequested());
              }
            },
            child: Scaffold(
              appBar: inForm ? _FlowAppBar(owner: owner, step: s.step) : null,
              body: SafeArea(
                top: !inForm,
                bottom: false,
                child: PageTransitionSwitcher(
                  duration: Motion.long,
                  reverse: !s.forward,
                  transitionBuilder: (child, primary, secondary) =>
                      SharedAxisTransition(
                    animation: primary,
                    secondaryAnimation: secondary,
                    transitionType: SharedAxisTransitionType.horizontal,
                    fillColor: Theme.of(context).colorScheme.surface,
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
            ),
          );
        },
      ),
    );
  }
}

class _FlowAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _FlowAppBar({required this.owner, required this.step});
  final DeviceOwner owner;
  final FeedbackStep step;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 22);

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return AppBar(
      leading: step == FeedbackStep.userDetails
          ? null
          : IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () =>
                  context.read<FeedbackBloc>().add(const StepBackRequested()),
            ),
      automaticallyImplyLeading: false,
      title: BlocBuilder<ExportBloc, ExportState>(
        builder: (context, e) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New feedback',
                style: Theme.of(context).textTheme.titleMedium),
            Text('${e.collected} collected on this device',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: c.onSurfaceVariant)),
          ],
        ),
      ),
      actions: [
        IconButton.filledTonal(
          tooltip: 'Export CSV',
          icon: const Icon(Icons.ios_share_rounded),
          onPressed: () {
            HapticFeedback.selectionClick();
            showExportSheet(context, owner);
          },
        ),
        const SizedBox(width: Gap.xs),
        _OwnerMenu(owner: owner),
        const SizedBox(width: Gap.sm),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(22),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.md),
          child: StepProgress(current: step.index),
        ),
      ),
    );
  }
}

class _OwnerMenu extends StatelessWidget {
  const _OwnerMenu({required this.owner});
  final DeviceOwner owner;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final initial =
        owner.displayName.isEmpty ? '?' : owner.displayName[0].toUpperCase();
    return PopupMenuButton<String>(
      tooltip: 'Account',
      position: PopupMenuPosition.under,
      onSelected: (v) async {
        if (v != 'signout') return;
        final auth = context.read<AuthBloc>();
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.logout_rounded),
            title: const Text('Sign out?'),
            content: const Text(
                'Collected feedback stays on this device. Only this account can sign back in.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Sign out')),
            ],
          ),
        );
        if (ok ?? false) auth.add(const AuthSignOutRequested());
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(owner.displayName),
            subtitle: Text(owner.email),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'signout',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout_rounded),
            title: Text('Sign out'),
          ),
        ),
      ],
      child: CircleAvatar(
        radius: 18,
        backgroundColor: c.primaryContainer,
        foregroundImage:
            owner.photoUrl == null ? null : NetworkImage(owner.photoUrl!),
        child: Text(initial,
            style: TextStyle(
                color: c.onPrimaryContainer, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
