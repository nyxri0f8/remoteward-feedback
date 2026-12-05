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

/// Screen 4 — attach screenshots, photos or videos, review and submit.
class MediaScreen extends StatelessWidget {
  const MediaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocBuilder<FeedbackBloc, FeedbackState>(
      builder: (context, s) {
        final bloc = context.read<FeedbackBloc>();
        final submitting = s.status == SubmitStatus.submitting;
        final full = s.media.length >= FeedbackState.maxMedia;
        void pick(MediaSource src) => bloc.add(MediaPickRequested(src));

        return Stack(children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.md, Gap.lg, 200),
            children: [
              const LargeTitle(
                title: 'Show us the proof',
                caption: 'Screenshots or a short screen recording. Optional.',
              ),
              const SizedBox(height: Gap.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _Action(Icons.photo_library_rounded, 'Gallery',
                      full || submitting ? null : () => pick(MediaSource.gallery)),
                  _Action(Icons.photo_camera_rounded, 'Camera',
                      full || submitting ? null : () => pick(MediaSource.camera)),
                  _Action(Icons.video_library_rounded, 'Video',
                      full || submitting ? null : () => pick(MediaSource.video)),
                  _Action(Icons.videocam_rounded, 'Record',
                      full || submitting ? null : () => pick(MediaSource.cameraVideo)),
                ],
              ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.2),
              const SizedBox(height: Gap.lg),
              AnimatedSize(
                duration: Motion.medium,
                curve: Motion.emphasized,
                alignment: Alignment.topCenter,
                child: s.media.isEmpty && s.status != SubmitStatus.picking
                    ? _EmptyMedia()
                    : _MediaGrid(
                        media: s.media,
                        picking: s.status == SubmitStatus.picking,
                        onRemove: submitting ? null : (i) => bloc.add(MediaRemoved(i)),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
                child: Text('${s.media.length} of ${FeedbackState.maxMedia} attached',
                    style: t.bodySmall?.copyWith(color: V.text3)),
              ),
              const SectionLabel('REVIEW'),
              Group(children: [
                _ReviewRow('Reporter', s.user.name),
                _ReviewRow('Contact', '${s.user.email}\n${s.user.contact}'),
                _ReviewRow('Issue', s.issueTitle),
                _ReviewRow(
                  'Severity',
                  s.severity.name[0].toUpperCase() + s.severity.name.substring(1),
                ),
                if (s.issueDevice != null) _ReviewRow('Device', s.issueDevice!),
              ]),
              const SizedBox(height: Gap.lg),
              Group(
                footer: 'Required. Their name, contact and attachments are stored '
                    'on this phone and included in exports.',
                children: [
                  SwitchListTile(
                    value: s.consent,
                    onChanged: submitting
                        ? null
                        : (v) {
                            HapticFeedback.selectionClick();
                            bloc.add(ConsentChanged(v));
                          },
                    contentPadding: const EdgeInsets.symmetric(horizontal: Gap.md),
                    title: const Text('Reporter agreed to share this',
                        style: TextStyle(color: V.text, fontSize: 16)),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomBar(
              child: PillButton(
                label: 'Submit report',
                icon: Icons.arrow_upward_rounded,
                loading: submitting,
                onPressed: !s.consent
                    ? null
                    : () {
                        final owner = context.read<AuthBloc>().state.owner;
                        if (owner != null) bloc.add(FeedbackSubmitted(owner));
                      },
              ),
            ),
          ),
        ]);
      },
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: AnimatedOpacity(
          opacity: onTap == null ? 0.35 : 1,
          duration: Motion.short,
          child: Column(children: [
            Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(color: V.card, shape: BoxShape.circle),
              child: Icon(icon, color: V.text, size: 26),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(color: V.text2, fontSize: 13)),
          ]),
        ),
      );
}

class _EmptyMedia extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        height: 132,
        decoration: BoxDecoration(
          color: V.card,
          borderRadius: BorderRadius.circular(Radii.lg),
        ),
        child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.image_outlined, color: V.text3, size: 32),
          SizedBox(height: 8),
          Text('No attachments yet', style: TextStyle(color: V.text2, fontSize: 15)),
        ]),
      );
}

class _MediaGrid extends StatelessWidget {
  const _MediaGrid({required this.media, required this.picking, required this.onRemove});
  final List<MediaAttachment> media;
  final bool picking;
  final void Function(int)? onRemove;

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
        itemCount: media.length + (picking ? 1 : 0),
        itemBuilder: (_, i) {
          if (i == media.length) {
            return Container(
              decoration: BoxDecoration(
                  color: V.card, borderRadius: BorderRadius.circular(Radii.md)),
              child: const Center(
                  child: SizedBox(
                      width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
            );
          }
          return _Thumb(
            key: ValueKey(media[i].localPath),
            media: media[i],
            onRemove: onRemove == null ? null : () => onRemove!(i),
          )
              .animate()
              .fadeIn(duration: Motion.medium)
              .scale(begin: const Offset(0.85, 0.85), curve: Motion.spring);
        },
      );
}

class _Thumb extends StatelessWidget {
  const _Thumb({super.key, required this.media, required this.onRemove});
  final MediaAttachment media;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) {
    final video = media.type == MediaType.video;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.md),
      child: Stack(fit: StackFit.expand, children: [
        if (video)
          Container(
            color: V.cardHi,
            child: const Icon(Icons.play_arrow_rounded, color: V.text, size: 40),
          )
        else
          Image.file(File(media.localPath),
              fit: BoxFit.cover,
              cacheWidth: 320,
              errorBuilder: (_, _, _) => Container(
                  color: V.cardHi, child: const Icon(Icons.broken_image_outlined, color: V.text3))),
        if (video)
          const Positioned(
            left: 8,
            bottom: 8,
            child: Icon(Icons.videocam_rounded, color: V.text, size: 16),
          ),
        if (onRemove != null)
          Positioned(
            top: 6,
            right: 6,
            child: Pressable(
              onTap: () {
                HapticFeedback.lightImpact();
                onRemove!();
              },
              child: Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(color: Color(0xCC000000), shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 16, color: V.text),
              ),
            ),
          ),
      ]),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 92,
            child: Text(label, style: const TextStyle(color: V.text2, fontSize: 15)),
          ),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.right,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: V.text, fontSize: 15, height: 1.35)),
          ),
        ]),
      );
}
