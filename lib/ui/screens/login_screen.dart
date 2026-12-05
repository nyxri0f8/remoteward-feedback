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
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, n) => n.error != null && p.error != n.error,
      listener: (context, s) => showErrorSnack(context, s.error!),
      child: Scaffold(
        body: Stack(
          children: [
            const _AuroraBackground(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Spacer(flex: 3),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: c.primaryContainer,
                        borderRadius: BorderRadius.circular(Radii.lg),
                      ),
                      child: Icon(Icons.forum_rounded,
                          size: 36, color: c.onPrimaryContainer),
                    )
                        .animate()
                        .scale(
                            begin: const Offset(0.6, 0.6),
                            duration: Motion.long,
                            curve: Curves.elasticOut)
                        .fadeIn(),
                    const SizedBox(height: Gap.xl),
                    Text('Collect feedback\nthat gets bugs fixed.',
                            style: t.displaySmall)
                        .animate(delay: 120.ms)
                        .fadeIn(duration: Motion.long)
                        .slideY(begin: 0.2, curve: Motion.emphasizedDecelerate),
                    const SizedBox(height: Gap.md),
                    Text(
                      'Capture who reported it, what went wrong and the proof, '
                      'all stored securely on this device.',
                      style: t.bodyLarge?.copyWith(color: c.onSurfaceVariant),
                    ).animate(delay: 220.ms).fadeIn(duration: Motion.long),
                    const SizedBox(height: Gap.lg),
                    const _FeatureRow(
                        icon: Icons.lock_outline_rounded,
                        text: 'Only the device owner can collect'),
                    const _FeatureRow(
                        icon: Icons.fingerprint_rounded,
                        text: 'Biometric-protected CSV export'),
                    const _FeatureRow(
                        icon: Icons.wifi_off_rounded,
                        text: 'Works fully offline after sign-in'),
                    const Spacer(flex: 4),
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, s) => _GoogleButton(
                        loading: s.status == AuthStatus.authenticating,
                        onPressed: () => context
                            .read<AuthBloc>()
                            .add(const AuthSignInRequested()),
                      ),
                    ).animate(delay: 400.ms).fadeIn().slideY(begin: 0.3),
                    const SizedBox(height: Gap.md),
                    Center(
                      child: Text(
                        'The first account to sign in becomes the device owner.',
                        textAlign: TextAlign.center,
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(height: Gap.lg),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.sm + 2),
      child: Row(children: [
        Icon(icon, size: 20, color: c.primary),
        const SizedBox(width: Gap.md),
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ]),
    ).animate(delay: 300.ms).fadeIn(duration: Motion.long).slideX(begin: -0.05);
  }
}

/// Follows Google's sign-in button branding (neutral surface + G mark).
class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed, required this.loading});
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        onPressed: loading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surfaceContainerLowest,
          side: BorderSide(color: c.outlineVariant),
        ),
        child: AnimatedSwitcher(
          duration: Motion.short,
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _GoogleMark(),
                    const SizedBox(width: Gap.md),
                    Text('Continue with Google',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ],
                ),
        ),
      ),
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();
  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (r) => const SweepGradient(colors: [
          Color(0xFF4285F4),
          Color(0xFF34A853),
          Color(0xFFFBBC05),
          Color(0xFFEA4335),
          Color(0xFF4285F4),
        ]).createShader(r),
        child: const Text('G',
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
      );
}

/// Slow-moving soft colour fields (decorative, behind content).
class _AuroraBackground extends StatelessWidget {
  const _AuroraBackground();

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    Widget blob(Color color, double size) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [
              color.withValues(alpha: 0.35),
              color.withValues(alpha: 0),
            ]),
          ),
        );
    return IgnorePointer(
      child: Stack(children: [
        Positioned(
          top: -120,
          right: -100,
          child: blob(c.primary, 380)
              .animate(onPlay: (a) => a.repeat(reverse: true))
              .move(
                  begin: Offset.zero,
                  end: const Offset(-30, 40),
                  duration: 6.seconds,
                  curve: Curves.easeInOut),
        ),
        Positioned(
          top: 160,
          left: -140,
          child: blob(c.tertiary, 320)
              .animate(onPlay: (a) => a.repeat(reverse: true))
              .move(
                  begin: Offset.zero,
                  end: const Offset(40, -20),
                  duration: 7.seconds,
                  curve: Curves.easeInOut),
        ),
      ]),
    );
  }
}
