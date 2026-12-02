import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rafeg/core/data/request/driver/driver_request.dart';
import 'package:rafeg/core/data/response/driver/driver_models.dart';
import 'package:rafeg/core/server/result.dart';
import 'package:rafeg/core/user_case_state/user_case_state.dart';
import 'package:rafeg/managment/driver/driver_location.dart';
import 'package:rafeg/managment/shared/list_cubit.dart';
import 'package:rafeg/managment/shared/submit_cubit.dart';

class DriverState {
  final ListStatus status;
  final DriverProfile? profile;
  final List<Delivery> deliveries;

  /// The offer on screen (from `offers/current`), null when there's none.
  final DeliveryOffer? offer;

  /// The load failure message.
  final String message;

  /// Going online / offline is in progress.
  final bool toggling;

  const DriverState({
    this.status = ListStatus.loading,
    this.profile,
    this.deliveries = const [],
    this.offer,
    this.message = '',
    this.toggling = false,
  });

  bool get isOnline => profile?.isOnline ?? false;

  Delivery? delivery(int orderId) {
    for (final delivery in deliveries) {
      if (delivery.orderId == orderId) return delivery;
    }
    return null;
  }

  DriverState copyWith({
    ListStatus? status,
    DriverProfile? profile,
    List<Delivery>? deliveries,
    DeliveryOffer? offer,
    bool clearOffer = false,
    String? message,
    bool? toggling,
  }) => DriverState(
    status: status ?? this.status,
    profile: profile ?? this.profile,
    deliveries: deliveries ?? this.deliveries,
    offer: clearOffer ? null : (offer ?? this.offer),
    message: message ?? this.message,
    toggling: toggling ?? this.toggling,
  );
}

/// The outcome of a driver action: [message] to show (the backend's, or
/// the app's when it has none) and, for a missing location, the [problem].
class DriverResult {
  final bool ok;
  final String message;
  final LocationProblem? problem;

  /// 409 (status changed, offer expired…) or 404: the data was reloaded.
  final bool stale;

  const DriverResult({
    required this.ok,
    this.message = '',
    this.problem,
    this.stale = false,
  });
}

/// The driver's session (guide section 7): profile, online state, active
/// deliveries and the current offer.
///
/// While online it asks `offers/current` about every 15 s (push may be late
/// or missing, and there's no Firebase yet) and the location is sent every
/// 30 s ([DriverLocation]). The notification of an offer is only an alert:
/// the data always comes from the endpoint.
class DriverCubit extends Cubit<DriverState> {
  static const _pollEvery = Duration(seconds: 15);

  final _useCase = UserCaseState().driverUseCase;
  Timer? _poll;

  DriverCubit() : super(const DriverState()) {
    load();
  }

  @override
  Future<void> close() {
    _poll?.cancel();
    return super.close();
  }

  /// `driver/me` + `driver/deliveries`; keeps the location sending in step
  /// with the backend's `isOnline` (also after the app was closed).
  Future<void> load() async {
    final results = await Future.wait([_useCase.me(), _useCase.deliveries()]);
    if (isClosed) return;
    final me = results[0];
    if (!me.isSuccess) {
      emit(
        state.copyWith(
          status: state.profile == null ? ListStatus.failed : state.status,
          message: SubmitCubit.messageOf(me),
        ),
      );
      return;
    }
    final profile = DriverProfile.fromJson(me.data);
    emit(
      state.copyWith(
        status: ListStatus.loaded,
        profile: profile,
        deliveries:
            results[1].isSuccess
                ? Delivery.listFromJson(results[1].data)
                : null,
        message: '',
      ),
    );
    _syncOnline(profile.isOnline);
    // On app open the offer is asked for whatever the status (guide
    // section 5); online already asked in `_syncOnline`.
    if (!profile.isOnline) checkOffer();
  }

  Future<void> reloadDeliveries() async {
    final result = await _useCase.deliveries();
    if (isClosed || !result.isSuccess) return;
    emit(state.copyWith(deliveries: Delivery.listFromJson(result.data)));
  }

  /// "Available" needs the location (guide section 7, a.5).
  Future<DriverResult> setOnline(bool online) async {
    if (state.toggling) return const DriverResult(ok: false);
    emit(state.copyWith(toggling: true));
    DriverLocationRequest? location;
    if (online) {
      location = await DriverLocation.currentRequest();
      if (location == null) {
        emit(state.copyWith(toggling: false));
        return DriverResult(ok: false, problem: DriverLocation.problem.value);
      }
    }
    final result = await _useCase.setStatus(
      DriverStatusRequest(
        isOnline: online,
        latitude: location?.latitude,
        longitude: location?.longitude,
      ),
    );
    if (isClosed) return const DriverResult(ok: false);
    if (!result.isSuccess) {
      emit(state.copyWith(toggling: false));
      return DriverResult(ok: false, message: SubmitCubit.messageOf(result));
    }
    emit(
      state.copyWith(
        toggling: false,
        profile: state.profile?.copyWith(isOnline: online),
      ),
    );
    _syncOnline(online);
    return DriverResult(ok: true, message: result.messageAsString);
  }

  void _syncOnline(bool online) {
    if (online) {
      DriverLocation.start();
      _poll ??= Timer.periodic(_pollEvery, (_) => _tick());
      checkOffer();
    } else {
      DriverLocation.stop();
      _poll?.cancel();
      _poll = null;
    }
  }

  /// Every 15 s while online: the offer, and the active deliveries when
  /// there are any. Push isn't wired yet (no Firebase), so a delivery the
  /// business or the admin cancelled (`DeliveryCancelled`) is noticed here:
  /// it leaves the list and its screen closes (guide sections 5 and 14).
  void _tick() {
    checkOffer();
    if (state.deliveries.isNotEmpty) reloadDeliveries();
  }

  /// Asks for the current offer (on open, on resume, every 15 s while
  /// online, and on a `DeliveryOffer` notification). An offer that's gone
  /// (expired, taken back, cancelled) clears [DriverState.offer], which
  /// closes its sheet.
  Future<void> checkOffer() async {
    final result = await _useCase.currentOffer();
    if (isClosed || !result.isSuccess) return;
    final offer = DeliveryOffer.fromJson(result.data);
    if (offer == null) {
      if (state.offer != null) emit(state.copyWith(clearOffer: true));
      return;
    }
    if (offer.assignmentId != state.offer?.assignmentId) {
      emit(state.copyWith(offer: offer));
    }
  }

  /// The offer screen closed (accepted, rejected or expired).
  void offerClosed() {
    if (state.offer != null) emit(state.copyWith(clearOffer: true));
    reloadDeliveries();
  }

  Future<DriverResult> accept(DeliveryOffer offer) =>
      _offerAction(_useCase.acceptOffer(offer.assignmentId));

  Future<DriverResult> reject(DeliveryOffer offer) =>
      _offerAction(_useCase.rejectOffer(offer.assignmentId));

  Future<DriverResult> _offerAction(Future<ApiResult<dynamic>> call) async {
    final result = await call;
    if (result.isSuccess) {
      await load();
      return DriverResult(ok: true, message: result.messageAsString);
    }
    // 409 "offer expired" (or withdrawn): the screen closes.
    return DriverResult(
      ok: false,
      message: SubmitCubit.messageOf(result),
      stale: result.statusCode == 409 || result.statusCode == 404,
    );
  }

  /// One delivery step with the current location. A step out of order
  /// returns 409: show the message and reload (guide section 7, c).
  Future<DriverResult> step(Delivery delivery, DeliveryStep step) async {
    final location = await DriverLocation.currentRequest();
    if (location == null) {
      return DriverResult(ok: false, problem: DriverLocation.problem.value);
    }
    return _deliveryAction(_useCase.step(delivery.orderId, step, location));
  }

  /// Drop a delivery: before pickup only, reason required.
  Future<DriverResult> cancel(Delivery delivery, String reason) async {
    final location = await DriverLocation.currentRequest();
    if (location == null) {
      return DriverResult(ok: false, problem: DriverLocation.problem.value);
    }
    return _deliveryAction(
      _useCase.cancel(
        delivery.orderId,
        DriverCancelRequest(
          reason: reason,
          latitude: location.latitude,
          longitude: location.longitude,
        ),
      ),
    );
  }

  Future<DriverResult> _deliveryAction(Future<ApiResult<dynamic>> call) async {
    final result = await call;
    final stale = result.statusCode == 409 || result.statusCode == 404;
    // After any answer (or a lost connection) the real state comes from the
    // backend: never assume the step went through.
    if (result.isSuccess || stale || result.isNoInternet) await load();
    if (result.isSuccess) {
      return DriverResult(ok: true, message: result.messageAsString);
    }
    return DriverResult(
      ok: false,
      message: SubmitCubit.messageOf(result),
      stale: stale,
    );
  }

  /// The text for a location problem.
  static String problemText(LocationProblem? problem) => switch (problem) {
    LocationProblem.serviceOff => 'driver.location.off'.tr(),
    LocationProblem.denied ||
    LocationProblem.deniedForever => 'driver.location.denied'.tr(),
    _ => 'driver.location.failed'.tr(),
  };
}
