import 'package:geolocator/geolocator.dart';

import 'api_exception.dart';

/// Resolves the device position for attendance check-in/out, translating
/// every failure mode into a message the employee can act on.
class LocationService {
  const LocationService._();

  static Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw ApiException('Утасны байршлын үйлчилгээг асаана уу');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw ApiException('Ирц бүртгэхэд байршлын зөвшөөрөл шаардлагатай');
    }
    if (permission == LocationPermission.deniedForever) {
      throw ApiException(
        'Байршлын зөвшөөрөл хаагдсан байна. Тохиргооноос нээнэ үү.',
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } catch (_) {
      // A cached fix is better than blocking the punch entirely.
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
      throw ApiException('Байршил тодорхойлж чадсангүй. Дахин оролдоно уу.');
    }
  }
}
