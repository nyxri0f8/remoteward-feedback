import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/feedback/feedback_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../widgets/common.dart';

/// Screen 4 — attach screenshots, photos or videos.
class MediaScreen extends StatelessWidget {
  const MediaScreen({super.key});

  Future<void> _chooseSource(BuildContext context) async {
    HapticFeedback.selectionClick();
    final bloc = context.read<FeedbackBloc>();
    final source = await showModalBottomSheet<MediaSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _SourceTile(Icons.photo_library_outlined, 'Screenshots & photos',
                'Pick up to 10 from your gallery', MediaSource.gallery),
            _SourceTile(Icons.photo_camera_outlined, 'Take a photo',
                'Use the camera', MediaSource.camera),
            _SourceTile(Icons.video_library_outlined, 'Choose a video',
                'Screen recordings work great', MediaSource.video),
            _SourceTile(Icons.videocam_outlined, 'Record a video',
                'Up to 2 minutes', MediaSource.cameraVideo),
          ]),
        ),
      ),
    );
    if (source != null) bloc.add(MediaPickRequested(source));
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return BlocBuilder<FeedbackBloc, FeedbackState>(
      builder: (context, s) {
        final submitting = s.status == SubmitStatus.submitting;
        return Column(children: [
          Expanded(
            child: CustomScrollView(slivers: [
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.lg),
                sliver: SliverToBoxAdapter(
                  child: StepHeader(
                    eyebrow: 'Step 3 · Evidence',
                    title: 'Show us the problem',
                    subtitle:
                        'Screenshots or a short video make bugs much faster to fix. Optional.',
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: Gap.sm,
                    crossAxisSpacing: Gap.sm,
                  ),
                  itemCount: s.media.length + 1,
                  itemBuilder: (context, i) {
                    if (i == s.media.length) {
                      return _AddTile(
                        busy: s.status == SubmitStatus.picking,
                        enabled: s.media.length < FeedbackState.maxMedia &&
                            !submitting,
                        onTap: () => _chooseSource(context),
                      );
                    }
                    return _MediaTile(
                      key: ValueKey(s.media[i].localPath),
                      media: s.media[i],
                      onRemove: submitting
                          ? null
                          : () => context
                              .read<FeedbackBloc>()
                              .add(MediaRemoved(i)),
                    ).animate().scale(
                        begin: const Offset(0.8, 0.8),
                        duration: Motion.medium,
                        curve: Motion.emphasizedDecelerate);
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(Gap.lg),
                sliver: SliverToBoxAdapter(
                  child: _SummaryCard(state: s),
                ),
              ),
            ]),
          ),
          BottomCta(
            label: s.media.isEmpty ? 'Submit without media' : 'Submit feedback',
            icon: Icons.send_rounded,
            loading: submitting,
            onPressed: !s.consent
                ? null
                : () {
              final owner = context.read<AuthBloc>().state.owner;
              if (owner != null) {
                context.read<FeedbackBloc>().add(FeedbackSubmitted(owner));
              }
            },
            secondary: Column(mainAxisSize: MainAxisSize.min, children: [
              CheckboxListTile(
                value: s.consent,
                onChanged: submitting
                    ? null
                    : (v) => context
                        .read<FeedbackBloc>()
                        .add(ConsentChanged(v ?? false)),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  'The reporter agreed to share these details and attachments.',
                  style: t.bodySmall,
                ),
              ),
              Text(
                '${s.media.length} / ${FeedbackState.maxMedia} attached',
                style: t.labelMedium?.copyWith(color: c.onSurfaceVariant),
              ),
            ]),
          ),
        ]);
      },
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile(this.icon, this.title, this.subtitle, this.source);
  final IconData icon;
  final String title;
  final String subtitle;
  final MediaSource source;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return ListTile(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
      leading: CircleAvatar(
        backgroundColor: c.secondaryContainer,
        child: Icon(icon, color: c.onSecondaryContainer),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () => Navigator.pop(context, source),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap, required this.busy, required this.enabled});
  final VoidCallback onTap;
  final bool busy;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Material(
      color: c.primaryContainer.withValues(alpha: enabled ? 0.6 : 0.2),
      borderRadius: BorderRadius.circular(Radii.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: enabled && !busy ? onTap : null,
        child: Center(
          child: busy
              ? const CircularProgressIndicator(strokeWidth: 2.5)
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_photo_alternate_outlined,
                      size: 30, color: c.onPrimaryContainer),
                  const SizedBox(height: Gap.xs),
                  Text('Add',
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: c.onPrimaryContainer)),
                ]),
        ),
      ),
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({super.key, required this.media, required this.onRemove});
  final MediaAttachment media;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final isVideo = media.type == MediaType.video;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.md),
      child: Stack(fit: StackFit.expand, children: [
        if (isVideo)
          Container(
            color: c.inverseSurface,
            child: Icon(Icons.play_circle_fill_rounded,
                size: 40, color: c.onInverseSurface),
          )
        else
          Image.file(
            File(media.localPath),
            fit: BoxFit.cover,
            cacheWidth: 300,
            errorBuilder: (_, _, _) => Container(
              color: c.surfaceContainerHighest,
              child: const Icon(Icons.broken_image_outlined),
            ),
          ),
        if (isVideo)
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: const Text('VIDEO',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        if (onRemove != null)
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.lightImpact();
                  onRemove!();
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 18, color: Colors.white),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Review card so the collector can double-check before submitting.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state});
  final FeedbackState state;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    Widget row(IconData i, String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: Gap.sm),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 18, color: c.onSurfaceVariant),
            const SizedBox(width: Gap.sm),
            SizedBox(
                width: 64,
                child: Text(label,
                    style: t.labelMedium?.copyWith(color: c.onSurfaceVariant))),
            Expanded(
                child: Text(value,
                    style: t.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis)),
          ]),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Review', style: t.titleMedium),
          const SizedBox(height: Gap.md),
          row(Icons.person_outline_rounded, 'Reporter',
              '${state.user.name} · ${state.user.email}'),
          row(Icons.phone_outlined, 'Contact', state.user.contact),
          row(Icons.bug_report_outlined, 'Issue',
              '${state.issueTitle} · ${state.severity.name}'),
          row(Icons.notes_rounded, 'Details', state.description),
        ]),
      ),
    );
  }
}
