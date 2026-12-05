import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/common.dart';

/// Screen 1 — Google Sign-In for the device owner.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, n) => n.error != null && p.error != n.error,
      listener: (context, s) => showVaultToast(context, s.error!),
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: Gap.xl),
                        const Center(child: _RingHero()),
                        const SizedBox(height: Gap.xl),
                        Text('Every bug,\nfiled properly.', style: t.displaySmall)
                            .animate(delay: 250.ms)
                            .fadeIn(duration: Motion.long)
                            .slideY(begin: 0.15, curve: Motion.emphasizedDecelerate),
                        const SizedBox(height: Gap.md),
                        Text(
                          'Collect who reported it, what broke and the proof. '
                          'Stored on this phone, exported when you say so.',
                          style: t.bodyLarge?.copyWith(color: V.text2, height: 1.4),
                        ).animate(delay: 350.ms).fadeIn(duration: Motion.long),
                        const SizedBox(height: Gap.lg),
                        const Group(children: [
                          _Feature(Icons.lock_rounded, V.accent, 'Owner-only access',
                              'First Google account becomes the owner'),
                          _Feature(Icons.fingerprint_rounded, V.green, 'Biometric export',
                              'CSV unlocks with your fingerprint'),
                          _Feature(Icons.cloud_off_rounded, V.orange, 'Offline first',
                              'Nothing leaves the device'),
                        ]).animate(delay: 450.ms).fadeIn(duration: Motion.long).slideY(begin: 0.08),
                        const Spacer(),
                        const SizedBox(height: Gap.lg),
                        BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, s) => _GoogleButton(
                            loading: s.status == AuthStatus.authenticating,
                            onTap: () => context
                                .read<AuthBloc>()
                                .add(const AuthSignInRequested()),
                          ),
                        ).animate(delay: 600.ms).fadeIn().slideY(begin: 0.4, curve: Motion.spring),
                        const SizedBox(height: 12),
                        Center(
                          child: Text('By continuing you become this device\'s owner.',
                              style: t.bodySmall?.copyWith(color: V.text3)),
                        ),
                        const SizedBox(height: Gap.md),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingHero extends StatelessWidget {
  const _RingHero();
  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 168,
      child: Stack(alignment: Alignment.center, children: [
        const SweepRing(size: 168, stroke: 6, progress: 0.78, color: V.accent, track: V.card, child: SizedBox()),
        const SweepRing(
            size: 128,
            stroke: 6,
            progress: 0.56,
            color: V.green,
            track: V.card,
            duration: Duration(milliseconds: 1300), child: SizedBox()),
        const SweepRing(
            size: 88,
            stroke: 6,
            progress: 0.92,
            color: V.text,
            track: V.card,
            duration: Duration(milliseconds: 1500), child: SizedBox()),
        const Icon(Icons.bug_report_rounded, size: 34, color: V.text)
            .animate()
            .scale(delay: 500.ms, duration: 500.ms, curve: Motion.spring),
      ]),
    )
        .animate(onPlay: (a) => a.repeat())
        .rotate(begin: 0, end: 1, duration: 40.seconds);
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.color, this.title, this.sub);
  final IconData icon;
  final Color color;
  final String title;
  final String sub;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 12),
        child: Row(children: [
          IconTile(icon: icon, color: color, size: 34),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      color: V.text, fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(color: V.text2, fontSize: 13)),
            ]),
          ),
        ]),
      );
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onTap, required this.loading});
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: loading ? null : onTap,
      child: Container(
        height: 58,
        decoration: const ShapeDecoration(color: V.text, shape: StadiumBorder()),
        alignment: Alignment.center,
        child: AnimatedSwitcher(
          duration: Motion.short,
          child: loading
              ? const SizedBox(
                  key: ValueKey('l'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: V.bg))
              : const Row(key: ValueKey('t'), mainAxisSize: MainAxisSize.min, children: [
                  _GMark(),
                  SizedBox(width: 12),
                  Text('Continue with Google',
                      style: TextStyle(
                          color: V.bg,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3)),
                ]),
        ),
      ),
    );
  }
}

class _GMark extends StatelessWidget {
  const _GMark();
  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => const SweepGradient(colors: [
          Color(0xFFEA4335),
          Color(0xFFFBBC05),
          Color(0xFF34A853),
          Color(0xFF4285F4),
          Color(0xFFEA4335),
        ]).createShader(r),
        child: const Text('G',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
      );
}
