import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/export/export_bloc.dart';
import 'blocs/feedback/feedback_bloc.dart';
import 'core/di/injection.dart';
import 'core/theme/app_theme.dart';
import 'ui/screens/feedback_flow.dart';
import 'ui/screens/login_screen.dart';

class FeedbackApp extends StatelessWidget {
  const FeedbackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthBloc(sl())..add(const AuthStarted()),
      child: MaterialApp(
        title: 'Feedback Collector',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: const _AuthGate(),
      ),
    );
  }
}

/// Routes purely on [AuthState]; no imperative navigation for auth.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      buildWhen: (p, n) =>
          p.status != n.status && n.status != AuthStatus.authenticating ||
          p.owner != n.owner,
      builder: (context, s) {
        final owner = s.owner;
        final Widget child;
        if (s.status == AuthStatus.unknown) {
          child = const Scaffold(
              key: ValueKey('splash'),
              body: Center(child: CircularProgressIndicator()));
        } else if (owner == null) {
          child = const LoginScreen(key: ValueKey('login'));
        } else {
          // Fresh blocs per signed-in session, so no data leaks across owners.
          child = MultiBlocProvider(
            key: ValueKey(owner.uid),
            providers: [
              BlocProvider(create: (_) => FeedbackBloc(sl(), sl())),
              BlocProvider(
                  create: (_) =>
                      ExportBloc(sl(), sl())..add(ExportCountRequested(owner))),
            ],
            child: FeedbackFlow(owner: owner),
          );
        }
        return AnimatedSwitcher(duration: Motion.long, child: child);
      },
    );
  }
}
