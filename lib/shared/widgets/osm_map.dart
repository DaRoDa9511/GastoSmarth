import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Punto que se dibuja en el mapa.
class MapPin {
  const MapPin({
    required this.point,
    required this.color,
    required this.icon,
    this.onTap,
  });

  final LatLng point;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
}

/// Mapa libre de OpenStreetMap (flutter_map) con la atribución visible que
/// exige la licencia de OSM.
class OsmMap extends StatelessWidget {
  const OsmMap({
    super.key,
    required this.center,
    this.zoom = 15,
    this.pins = const [],
    this.onTap,
    this.interactive = true,
    this.controller,
    this.fitPins = false,
  });

  /// Centro cuando no hay puntos (o cuando no se ajusta a ellos).
  final LatLng center;
  final double zoom;
  final List<MapPin> pins;

  /// Toque en el mapa (para elegir una ubicación).
  final ValueChanged<LatLng>? onTap;
  final bool interactive;
  final MapController? controller;

  /// Encuadra todos los puntos al abrir.
  final bool fitPins;

  /// Centro por defecto: Latinoamérica completa.
  static const latinAmerica = LatLng(-8, -62);

  @override
  Widget build(BuildContext context) {
    final fit = fitPins && pins.length > 1
        ? CameraFit.coordinates(
            coordinates: [for (final p in pins) p.point],
            padding: const EdgeInsets.fromLTRB(40, 72, 40, 56),
            maxZoom: 16,
          )
        : null;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: pins.length == 1 && fitPins ? pins.first.point : center,
        initialZoom: zoom,
        initialCameraFit: fit,
        onTap: onTap == null ? null : (_, point) => onTap!(point),
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          // La política de uso de OSM pide identificar la app.
          userAgentPackageName: 'com.gastosmart.app',
        ),
        MarkerLayer(
          markers: [
            for (final pin in pins)
              Marker(
                point: pin.point,
                width: 40,
                height: 46,
                alignment: Alignment.topCenter,
                child: GestureDetector(
                  onTap: pin.onTap,
                  child: _PinIcon(color: pin.color, icon: pin.icon),
                ),
              ),
          ],
        ),
        // Atribución visible exigida por la licencia ODbL de OpenStreetMap.
        // ignore: deprecated_member_use
        const SimpleAttributionWidget(
          source: Text('OpenStreetMap contributors'),
          backgroundColor: Color(0xCCFFFFFF),
        ),
      ],
    );
  }
}

class _PinIcon extends StatelessWidget {
  const _PinIcon({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.card, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, size: 18, color: AppColors.card),
        ),
        Container(width: 3, height: 8, color: color),
      ],
    );
  }
}
