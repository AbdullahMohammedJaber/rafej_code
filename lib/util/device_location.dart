import 'package:easy_localization/easy_localization.dart';
import 'package:geolocator/geolocator.dart';
import 'package:rafeg/view/shared/widgets/app_toast.dart';

/// The device's current position (geolocator), asking for the permission
/// when needed. null when location is off, refused or fails; the user is
/// told why with a toast.
class DeviceLocation {
  DeviceLocation._();

  static Future<Position?> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      AppToast.warning('dashboard.branch_form.location_off'.tr());
      return null;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      AppToast.warning('dashboard.branch_form.location_denied'.tr());
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (_) {
      AppToast.warning('dashboard.branch_form.location_failed'.tr());
      return null;
    }
  }
}
