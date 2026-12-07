import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/widgets/report_card.dart';

/// Fasilkom UI, Depok: where maps open when there is nothing to show yet.
final LatLng defaultMapCenter = LatLng(-6.3646, 106.8286);

const String osmTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const String osmUserAgentPackage = 'id.ac.ui.cs.pbp.foodprint_mobile';

/// OpenStreetMap tiles, as every FoodPrint map uses them.
TileLayer osmTileLayer() => TileLayer(
  urlTemplate: osmTileUrl,
  userAgentPackageName: osmUserAgentPackage,
);

/// The credit OpenStreetMap asks for, in the map's bottom-right corner.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.bottomRight,
      child: ColoredBox(
        color: Colors.white70,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text(
            '© OpenStreetMap contributors',
            style: TextStyle(fontSize: 11),
          ),
        ),
      ),
    );
  }
}

/// A pin whose tip sits exactly on [point], coloured by severity.
Marker reportPin(
  LatLng point,
  String severity, {
  VoidCallback? onTap,
  String? tooltip,
}) {
  Widget pin = Icon(
    Icons.location_pin,
    size: 40,
    color: severityColor(severity),
  );
  if (tooltip != null) pin = Tooltip(message: tooltip, child: pin);
  if (onTap != null) pin = GestureDetector(onTap: onTap, child: pin);
  return Marker(
    point: point,
    width: 40,
    height: 40,
    alignment: Alignment.topCenter,
    child: pin,
  );
}

/// All reports as pins. Tap a pin to open it; long-press the map to report
/// at that spot.
class ReportMap extends StatelessWidget {
  const ReportMap({
    super.key,
    required this.reports,
    required this.onReportTap,
    this.onLongPress,
  });

  final List<WasteReport> reports;
  final ValueChanged<WasteReport> onReportTap;
  final ValueChanged<LatLng>? onLongPress;

  @override
  Widget build(BuildContext context) {
    final located = reports.where((report) => report.hasLocation).toList();
    final points = [
      for (final report in located) LatLng(report.latitude!, report.longitude!),
    ];
    final longPress = onLongPress;

    return FlutterMap(
      options: MapOptions(
        initialCenter: points.isEmpty ? defaultMapCenter : points.first,
        initialZoom: 15,
        // With two or more pins, zoom so all of them fit on screen.
        initialCameraFit: points.length < 2
            ? null
            : CameraFit.coordinates(
                coordinates: points,
                padding: const EdgeInsets.all(56),
                maxZoom: 16,
              ),
        onLongPress: longPress == null
            ? null
            : (tapPosition, point) => longPress(point),
      ),
      children: [
        osmTileLayer(),
        MarkerLayer(
          markers: [
            for (final report in located)
              reportPin(
                LatLng(report.latitude!, report.longitude!),
                report.severity,
                tooltip: report.title,
                onTap: () => onReportTap(report),
              ),
          ],
        ),
        const OsmAttribution(),
      ],
    );
  }
}
