import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:rafeg/util/animation/app_animations.dart';
import 'package:rafeg/util/constants/app_colors.dart';
import 'package:rafeg/util/constants/app_text_styles.dart';
import 'package:rafeg/util/device_location.dart';
import 'package:rafeg/util/maps_availability.dart';
import 'package:rafeg/util/widgets/gradient_button.dart';
import 'package:rafeg/view/shared/widgets/dash_page.dart';

/// Picks a branch location on a Google map (Eng. Ola: the backend only
/// needs `latitude` / `longitude`; the device's position is the starting
/// value and the owner moves the pin to adjust it). The pin stays at the
/// map's centre: dragging the map (or tapping a spot) moves it. Pops with
/// the picked [LatLng].
///
/// The Maps key is set per platform (`MAPS_API_KEY`, restricted to the app's
/// package). Without it Android shows blank tiles, and iOS (where a map
/// without a key crashes) shows [_NoMap] through [MapGate]: the device
/// position button still sets the location.
class LocationPickerPage extends StatefulWidget {
  /// Where the pin starts (the device's position, or the current value).
  final LatLng? initial;

  const LocationPickerPage({super.key, this.initial});

  /// Kuwait City, when there is no starting position.
  static const _fallback = LatLng(29.3759, 47.9774);

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  GoogleMapController? _map;
  late LatLng _target = widget.initial ?? LocationPickerPage._fallback;
  bool _moving = false;
  bool _locating = false;

  @override
  void dispose() {
    _map?.dispose();
    super.dispose();
  }

  Future<void> _goTo(LatLng target) async {
    await _map?.animateCamera(CameraUpdate.newLatLngZoom(target, 17));
    if (mounted) setState(() => _target = target);
  }

  Future<void> _myLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final position = await DeviceLocation.current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (position != null) {
      _goTo(LatLng(position.latitude, position.longitude));
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashPage(
      title: 'dashboard.branch_form.map_title'.tr(),
      body: Stack(
        children: [
          Positioned.fill(
            child: MapGate(
              fallback: _NoMap(target: _target),
              map:
                  (context) => GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _target,
                      zoom: widget.initial == null ? 11 : 17,
                    ),
                    onMapCreated: (controller) => _map = controller,
                    onCameraMoveStarted: () => setState(() => _moving = true),
                    onCameraMove: (camera) => _target = camera.target,
                    onCameraIdle: () => setState(() => _moving = false),
                    onTap: _goTo,
                    myLocationEnabled: false,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    compassEnabled: false,
                  ),
            ),
          ),
          // The pin: its tip marks the map's centre.
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: AnimatedSlide(
                  duration: AppMotion.fast,
                  offset: Offset(0, _moving ? -0.15 : 0),
                  child: const Icon(
                    Icons.location_on,
                    size: 44,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 14,
            start: 14,
            end: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'dashboard.branch_form.map_hint'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.cairo(11.5, color: AppColors.muted),
              ),
            ),
          ),
          PositionedDirectional(
            bottom: 24,
            start: 16,
            end: 16,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Pressable(
                    onTap: _myLocation,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(color: Color(0x22000000), blurRadius: 10),
                        ],
                      ),
                      child:
                          _locating
                              ? const Padding(
                                padding: EdgeInsets.all(15),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                              : const Icon(
                                LucideIcons.locateFixed,
                                color: AppColors.primary,
                              ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      label: 'dashboard.branch_form.map_confirm'.tr(),
                      onTap: () => Navigator.of(context).pop(_target),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// In place of the map when it can't be shown: a note and the picked
/// coordinates (set by the device position button).
class _NoMap extends StatelessWidget {
  final LatLng target;

  const _NoMap({required this.target});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF1F3EF),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 140),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.mapPinOff, size: 44, color: AppColors.faint),
              const SizedBox(height: 12),
              Text(
                'dashboard.branch_form.map_unavailable'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.cairo(12.5, color: AppColors.muted),
              ),
              const SizedBox(height: 8),
              Text(
                '${target.latitude.toStringAsFixed(6)}, '
                '${target.longitude.toStringAsFixed(6)}',
                textDirection: TextDirection.ltr,
                style: AppTextStyles.cairo(12, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
