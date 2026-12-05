import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/validators.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/services/device_services.dart';

/// The four in-app steps after login. Navigation is a pure function of
/// [FeedbackState.step], so the whole flow is driven by this BLoC.
enum FeedbackStep { userDetails, issue, media, thankYou }

// ---------------- Events ----------------
sealed class FeedbackEvent extends Equatable {
  const FeedbackEvent();
  @override
  List<Object?> get props => [];
}

final class UserDetailsSubmitted extends FeedbackEvent {
  const UserDetailsSubmitted(this.details);
  final UserDetails details;
  @override
  List<Object?> get props => [details];
}

final class IssueSubmitted extends FeedbackEvent {
  const IssueSubmitted({
    required this.title,
    required this.description,
    this.severity = Severity.medium,
    this.issueDevice,
  });
  final String title;
  final String description;
  final Severity severity;

  /// null = happened on this (collecting) device.
  final String? issueDevice;
  @override
  List<Object?> get props => [title, description, severity, issueDevice];
}

enum MediaSource { gallery, camera, video, cameraVideo }

final class MediaPickRequested extends FeedbackEvent {
  const MediaPickRequested(this.source);
  final MediaSource source;
  @override
  List<Object?> get props => [source];
}

final class MediaRemoved extends FeedbackEvent {
  const MediaRemoved(this.index);
  final int index;
  @override
  List<Object?> get props => [index];
}

/// Reporter agreed to their details and media being stored.
final class ConsentChanged extends FeedbackEvent {
  const ConsentChanged(this.value);
  final bool value;
  @override
  List<Object?> get props => [value];
}

final class StepBackRequested extends FeedbackEvent {
  const StepBackRequested();
}

final class FeedbackSubmitted extends FeedbackEvent {
  const FeedbackSubmitted(this.owner);
  final DeviceOwner owner;
  @override
  List<Object?> get props => [owner];
}

/// Clears the draft and returns to the User Details step.
final class FeedbackReset extends FeedbackEvent {
  const FeedbackReset();
}

// ---------------- State ----------------
enum SubmitStatus { idle, picking, submitting, failure }

final class FeedbackState extends Equatable {
  const FeedbackState({
    this.step = FeedbackStep.userDetails,
    this.user = UserDetails.empty,
    this.issueTitle = '',
    this.severity = Severity.medium,
    this.description = '',
    this.consent = false,
    this.issueDevice,
    this.media = const [],
    this.status = SubmitStatus.idle,
    this.error,
    this.lastSaved,
    this.forward = true,
  });

  static const maxMedia = 10;

  final FeedbackStep step;
  final UserDetails user;
  final String issueTitle;
  final Severity severity;
  final String description;
  final bool consent;
  final String? issueDevice;
  final List<MediaAttachment> media;
  final SubmitStatus status;
  final String? error;
  final FeedbackEntry? lastSaved;

  /// Direction of the last step change (drives the shared-axis animation).
  final bool forward;

  int get stepIndex => step.index;

  FeedbackState copyWith({
    FeedbackStep? step,
    UserDetails? user,
    String? issueTitle,
    Severity? severity,
    String? description,
    bool? consent,
    String? Function()? issueDevice,
    List<MediaAttachment>? media,
    SubmitStatus? status,
    String? Function()? error,
    FeedbackEntry? lastSaved,
    bool? forward,
  }) =>
      FeedbackState(
        step: step ?? this.step,
        user: user ?? this.user,
        issueTitle: issueTitle ?? this.issueTitle,
        severity: severity ?? this.severity,
        description: description ?? this.description,
        consent: consent ?? this.consent,
        issueDevice: issueDevice != null ? issueDevice() : this.issueDevice,
        media: media ?? this.media,
        status: status ?? this.status,
        error: error != null ? error() : this.error,
        lastSaved: lastSaved ?? this.lastSaved,
        forward: forward ?? this.forward,
      );

  @override
  List<Object?> get props => [
        step,
        user,
        issueTitle,
        severity,
        description,
        consent,
        issueDevice,
        media,
        status,
        error,
        lastSaved,
        forward,
      ];
}

// ---------------- Bloc ----------------
class FeedbackBloc extends Bloc<FeedbackEvent, FeedbackState> {
  FeedbackBloc(this._repo, this._picker) : super(const FeedbackState()) {
    on<UserDetailsSubmitted>(_onUserDetails);
    on<IssueSubmitted>(_onIssue);
    on<MediaPickRequested>(_onPick);
    on<MediaRemoved>(_onRemove);
    on<ConsentChanged>((e, emit) => emit(state.copyWith(consent: e.value, error: () => null)));
    on<StepBackRequested>(_onBack);
    on<FeedbackSubmitted>(_onSubmit);
    on<FeedbackReset>((_, emit) => emit(const FeedbackState(forward: false)));
  }

  final FeedbackRepository _repo;
  final MediaPickerService _picker;

  void _onUserDetails(UserDetailsSubmitted e, Emitter<FeedbackState> emit) {
    final d = e.details;
    final invalid = Validators.name(d.name) ??
        Validators.email(d.email) ??
        Validators.contact(d.contact);
    if (invalid != null) {
      emit(state.copyWith(error: () => invalid));
      return;
    }
    emit(state.copyWith(
      user: UserDetails(
        name: d.name.trim(),
        email: d.email.trim().toLowerCase(),
        contact: d.contact.trim(),
      ),
      step: FeedbackStep.issue,
      forward: true,
      error: () => null,
    ));
  }

  void _onIssue(IssueSubmitted e, Emitter<FeedbackState> emit) {
    final invalid = Validators.issueTitle(e.title) ??
        Validators.description(e.description) ??
        (e.issueDevice == null ? null : Validators.issueDevice(e.issueDevice));
    if (invalid != null) {
      emit(state.copyWith(error: () => invalid));
      return;
    }
    emit(state.copyWith(
      issueTitle: e.title.trim(),
      severity: e.severity,
      issueDevice: () => e.issueDevice?.trim(),
      description: e.description.trim(),
      step: FeedbackStep.media,
      forward: true,
      error: () => null,
    ));
  }

  Future<void> _onPick(MediaPickRequested e, Emitter<FeedbackState> emit) async {
    if (state.status == SubmitStatus.picking) return;
    final remaining = FeedbackState.maxMedia - state.media.length;
    if (remaining <= 0) {
      emit(state.copyWith(
          error: () => 'You can attach up to ${FeedbackState.maxMedia} files.'));
      return;
    }
    emit(state.copyWith(status: SubmitStatus.picking, error: () => null));
    try {
      final picked = switch (e.source) {
        MediaSource.gallery => await _picker.pickImages(),
        MediaSource.camera => [?await _picker.capturePhoto()],
        MediaSource.video => [?await _picker.pickVideo()],
        MediaSource.cameraVideo => [?await _picker.pickVideo(fromCamera: true)],
      };
      final added = [
        for (final p in picked.take(remaining))
          MediaAttachment(
            localPath: p.path,
            type: p.isVideo ? MediaType.video : MediaType.image,
          ),
      ];
      emit(state.copyWith(
        media: [...state.media, ...added],
        status: SubmitStatus.idle,
      ));
    } catch (_) {
      emit(state.copyWith(
        status: SubmitStatus.idle,
        error: () => 'Couldn\'t access the camera or gallery. Check permissions.',
      ));
    }
  }

  void _onRemove(MediaRemoved e, Emitter<FeedbackState> emit) {
    if (e.index < 0 || e.index >= state.media.length) return;
    emit(state.copyWith(media: [...state.media]..removeAt(e.index)));
  }

  void _onBack(StepBackRequested e, Emitter<FeedbackState> emit) {
    final prev = switch (state.step) {
      FeedbackStep.issue => FeedbackStep.userDetails,
      FeedbackStep.media => FeedbackStep.issue,
      _ => null,
    };
    if (prev != null) {
      emit(state.copyWith(step: prev, forward: false, error: () => null));
    }
  }

  Future<void> _onSubmit(FeedbackSubmitted e, Emitter<FeedbackState> emit) async {
    if (state.status == SubmitStatus.submitting) return;
    if (!state.consent) {
      emit(state.copyWith(
          error: () => 'Please confirm the reporter agreed to share these details.'));
      return;
    }
    emit(state.copyWith(status: SubmitStatus.submitting, error: () => null));
    try {
      final saved = await _repo.submit(
        owner: e.owner,
        user: state.user,
        issueTitle: state.issueTitle,
        severity: state.severity,
        description: state.description,
        media: state.media,
        issueDevice: state.issueDevice,
      );
      emit(state.copyWith(
        status: SubmitStatus.idle,
        step: FeedbackStep.thankYou,
        lastSaved: saved,
        forward: true,
      ));
    } catch (_) {
      emit(state.copyWith(
        status: SubmitStatus.failure,
        error: () => 'Couldn\'t save the feedback. Please try again.',
      ));
    }
  }
}
