import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Motivo por el que no se pudo obtener la ubicación.
enum LocationProblem { disabled, denied, unavailable }

class LocationException implements Exception {
  const LocationException(this.problem);
  final LocationProblem problem;
}

/// Ubicación actual del teléfono (pide permiso si hace falta).
abstract final class DeviceLocation {
  static Future<LatLng> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationProblem.disabled);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const LocationException(LocationProblem.denied);
    }
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      throw const LocationException(LocationProblem.unavailable);
    }
  }
}
