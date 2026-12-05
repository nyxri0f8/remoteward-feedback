import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/services/device_services.dart';

// ---------------- Events ----------------
sealed class ExportEvent extends Equatable {
  const ExportEvent();
  @override
  List<Object?> get props => [];
}

final class ExportCountRequested extends ExportEvent {
  const ExportCountRequested(this.owner);
  final DeviceOwner owner;
  @override
  List<Object?> get props => [owner];
}

final class ExportRequested extends ExportEvent {
  const ExportRequested(this.owner);
  final DeviceOwner owner;
  @override
  List<Object?> get props => [owner];
}

// ---------------- State ----------------
enum ExportStatus { idle, verifying, exporting, success, denied, failure }

final class ExportState extends Equatable {
  const ExportState({
    this.status = ExportStatus.idle,
    this.collected = 0,
    this.location,
    this.message,
  });

  final ExportStatus status;
  final int collected;
  final String? location;
  final String? message;

  bool get busy =>
      status == ExportStatus.verifying || status == ExportStatus.exporting;

  ExportState copyWith({
    ExportStatus? status,
    int? collected,
    String? location,
    String? message,
  }) =>
      ExportState(
        status: status ?? this.status,
        collected: collected ?? this.collected,
        location: location,
        message: message,
      );

  @override
  List<Object?> get props => [status, collected, location, message];
}

// ---------------- Bloc ----------------
class ExportBloc extends Bloc<ExportEvent, ExportState> {
  ExportBloc(this._export, this._feedback) : super(const ExportState()) {
    on<ExportCountRequested>(_onCount);
    on<ExportRequested>(_onExport);
  }

  final ExportRepository _export;
  final FeedbackRepository _feedback;

  Future<void> _onCount(ExportCountRequested e, Emitter<ExportState> emit) async {
    final n = await _feedback.count(e.owner.uid);
    emit(state.copyWith(status: ExportStatus.idle, collected: n));
  }

  Future<void> _onExport(ExportRequested e, Emitter<ExportState> emit) async {
    if (state.busy) return;
    emit(state.copyWith(status: ExportStatus.verifying));
    try {
      if (!await _export.verifyOwner()) {
        emit(state.copyWith(
          status: ExportStatus.denied,
          message: 'Authentication failed. Export cancelled.',
        ));
        return;
      }
      emit(state.copyWith(status: ExportStatus.exporting));
      final result = await _export.export(e.owner);
      emit(state.copyWith(
        status: ExportStatus.success,
        collected: result.rows,
        location: result.location,
        message: 'Exported ${result.rows} entries',
      ));
    } on BiometricUnavailable catch (err) {
      emit(state.copyWith(status: ExportStatus.denied, message: err.toString()));
    } on NothingToExport catch (err) {
      emit(state.copyWith(status: ExportStatus.failure, message: err.toString()));
    } catch (_) {
      emit(state.copyWith(
        status: ExportStatus.failure,
        message: 'Export failed. Please try again.',
      ));
    }
  }
}
