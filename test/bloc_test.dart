import 'package:bloc_test/bloc_test.dart';
import 'package:feedback_app/blocs/auth/auth_bloc.dart';
import 'package:feedback_app/blocs/export/export_bloc.dart';
import 'package:feedback_app/blocs/feedback/feedback_bloc.dart';
import 'package:feedback_app/data/models/models.dart';
import 'package:feedback_app/data/repositories/repositories.dart';
import 'package:feedback_app/data/services/auth_service.dart';
import 'package:feedback_app/data/services/device_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepo extends Mock implements AuthRepository {}

class MockFeedbackRepo extends Mock implements FeedbackRepository {}

class MockExportRepo extends Mock implements ExportRepository {}

class MockPicker extends Mock implements MediaPickerService {}

const owner = DeviceOwner(uid: 'u1', email: 'o@x.com', displayName: 'Owner');
const user =
    UserDetails(name: 'Asha', email: 'asha@x.com', contact: '+919876543210');

void main() {
  setUpAll(() {
    registerFallbackValue(owner);
    registerFallbackValue(Severity.medium);
    registerFallbackValue(user);
  });

  group('AuthBloc', () {
    late MockAuthRepo repo;
    setUp(() => repo = MockAuthRepo());

    blocTest<AuthBloc, AuthState>(
      'restores an existing session',
      setUp: () => when(repo.restoreSession).thenAnswer((_) async => owner),
      build: () => AuthBloc(repo),
      act: (b) => b.add(const AuthStarted()),
      expect: () => [const AuthState.authenticated(owner)],
    );

    blocTest<AuthBloc, AuthState>(
      'rejects an account that is not the device owner',
      setUp: () =>
          when(repo.signIn).thenThrow(const NotDeviceOwner('o@x.com')),
      build: () => AuthBloc(repo),
      act: (b) => b.add(const AuthSignInRequested()),
      expect: () => [
        const AuthState.authenticating(),
        isA<AuthState>()
            .having((s) => s.status, 'status', AuthStatus.unauthenticated)
            .having((s) => s.error, 'error', contains('o@x.com')),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'user cancelling Google sign-in shows no error',
      setUp: () => when(repo.signIn).thenThrow(const AuthCancelled()),
      build: () => AuthBloc(repo),
      act: (b) => b.add(const AuthSignInRequested()),
      expect: () =>
          [const AuthState.authenticating(), const AuthState.unauthenticated()],
    );
  });

  group('FeedbackBloc', () {
    late MockFeedbackRepo repo;
    late MockPicker picker;
    setUp(() {
      repo = MockFeedbackRepo();
      picker = MockPicker();
    });

    blocTest<FeedbackBloc, FeedbackState>(
      'invalid user details keep you on step 1 with an error',
      build: () => FeedbackBloc(repo, picker),
      act: (b) => b.add(const UserDetailsSubmitted(
          UserDetails(name: 'A', email: 'bad', contact: '1'))),
      expect: () => [
        isA<FeedbackState>()
            .having((s) => s.step, 'step', FeedbackStep.userDetails)
            .having((s) => s.error, 'error', isNotNull),
      ],
    );

    blocTest<FeedbackBloc, FeedbackState>(
      'walks details -> issue -> media and back',
      build: () => FeedbackBloc(repo, picker),
      act: (b) => b
        ..add(const UserDetailsSubmitted(user))
        ..add(const IssueSubmitted(
            title: 'Crash',
            description: 'It crashes every time on launch.',
            severity: Severity.critical))
        ..add(const StepBackRequested()),
      skip: 2,
      expect: () => [
        isA<FeedbackState>()
            .having((s) => s.step, 'step', FeedbackStep.issue)
            .having((s) => s.forward, 'forward', false)
            .having((s) => s.severity, 'severity', Severity.critical),
      ],
    );

    blocTest<FeedbackBloc, FeedbackState>(
      'adds picked media and caps at the limit',
      setUp: () => when(picker.pickImages).thenAnswer((_) async => [
            for (var i = 0; i < 12; i++) PickedMedia('/p/$i.jpg', isVideo: false)
          ]),
      build: () => FeedbackBloc(repo, picker),
      act: (b) => b.add(const MediaPickRequested(MediaSource.gallery)),
      expect: () => [
        isA<FeedbackState>()
            .having((s) => s.status, 'status', SubmitStatus.picking),
        isA<FeedbackState>()
            .having((s) => s.media.length, 'media', FeedbackState.maxMedia),
      ],
    );

    blocTest<FeedbackBloc, FeedbackState>(
      'submit requires reporter consent',
      build: () => FeedbackBloc(repo, picker),
      act: (b) => b.add(const FeedbackSubmitted(owner)),
      expect: () => [
        isA<FeedbackState>().having((s) => s.error, 'error', contains('agreed')),
      ],
      verify: (_) => verifyNever(() => repo.submit(
            owner: any(named: 'owner'),
            user: any(named: 'user'),
            issueTitle: any(named: 'issueTitle'),
            severity: any(named: 'severity'),
            description: any(named: 'description'),
            media: any(named: 'media'),
          )),
    );

    blocTest<FeedbackBloc, FeedbackState>(
      'successful submit goes to Thank You, reset returns to step 1',
      setUp: () => when(() => repo.submit(
            owner: any(named: 'owner'),
            user: any(named: 'user'),
            issueTitle: any(named: 'issueTitle'),
            severity: any(named: 'severity'),
            description: any(named: 'description'),
            media: any(named: 'media'),
          )).thenAnswer((_) async => FeedbackEntry(
            id: 7,
            ownerUid: 'u1',
            ownerEmail: 'o@x.com',
            user: user,
            issueTitle: 'Crash',
            description: 'd',
            deviceInfo: 'Pixel',
            createdAt: DateTime(2026),
          )),
      build: () => FeedbackBloc(repo, picker),
      seed: () => const FeedbackState(step: FeedbackStep.media, consent: true),
      act: (b) async {
        b.add(const FeedbackSubmitted(owner));
        await Future<void>.delayed(Duration.zero);
        b.add(const FeedbackReset());
      },
      expect: () => [
        isA<FeedbackState>()
            .having((s) => s.status, 'status', SubmitStatus.submitting),
        isA<FeedbackState>()
            .having((s) => s.step, 'step', FeedbackStep.thankYou)
            .having((s) => s.lastSaved?.id, 'id', 7),
        isA<FeedbackState>()
            .having((s) => s.step, 'step', FeedbackStep.userDetails)
            .having((s) => s.user, 'user', UserDetails.empty)
            .having((s) => s.consent, 'consent', false),
      ],
    );
  });

  group('ExportBloc', () {
    late MockExportRepo export;
    late MockFeedbackRepo feedback;
    setUp(() {
      export = MockExportRepo();
      feedback = MockFeedbackRepo();
    });

    blocTest<ExportBloc, ExportState>(
      'does not export when biometric verification fails',
      setUp: () => when(export.verifyOwner).thenAnswer((_) async => false),
      build: () => ExportBloc(export, feedback),
      act: (b) => b.add(const ExportRequested(owner)),
      expect: () => [
        const ExportState(status: ExportStatus.verifying),
        isA<ExportState>()
            .having((s) => s.status, 'status', ExportStatus.denied),
      ],
      verify: (_) => verifyNever(() => export.export(any())),
    );

    blocTest<ExportBloc, ExportState>(
      'exports after successful verification',
      setUp: () {
        when(export.verifyOwner).thenAnswer((_) async => true);
        when(() => export.export(any())).thenAnswer((_) async =>
            const ExportResult('Download/RemoteWardFeedback/f.csv', 3));
      },
      build: () => ExportBloc(export, feedback),
      act: (b) => b.add(const ExportRequested(owner)),
      expect: () => [
        const ExportState(status: ExportStatus.verifying),
        const ExportState(status: ExportStatus.exporting),
        isA<ExportState>()
            .having((s) => s.status, 'status', ExportStatus.success)
            .having((s) => s.collected, 'rows', 3)
            .having((s) => s.location, 'location', contains('.csv')),
      ],
    );
  });
}
