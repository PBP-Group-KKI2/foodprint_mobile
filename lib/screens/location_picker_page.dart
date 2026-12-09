import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import 'package:foodprint_mobile/widgets/report_map.dart';

/// Full-screen OpenStreetMap. Tap to drop the pin, then confirm.
/// Pops with the chosen [LatLng].
class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key, this.initial});

  final LatLng? initial;

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  LatLng? _picked;

  @override
  void initState() {
    super.initState();
    _picked = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final picked = _picked;

    return Scaffold(
      appBar: AppBar(title: const Text('Pick the location')),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: picked ?? defaultMapCenter,
              initialZoom: 16,
              onTap: (tapPosition, point) => setState(() => _picked = point),
            ),
            children: [
              osmTileLayer(),
              if (picked != null)
                MarkerLayer(markers: [reportPin(picked, 'HIGH')]),
              const OsmAttribution(),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  picked == null
                      ? 'Tap the map where you found the food waste.'
                      : 'Pin at ${picked.latitude.toStringAsFixed(5)}, '
                            '${picked.longitude.toStringAsFixed(5)}. '
                            'Tap again to move it.',
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: picked == null
                ? null
                : () => Navigator.pop(context, picked),
            icon: const Icon(Icons.check),
            label: const Text('Use this location'),
          ),
        ),
      ),
    );
  }
}
