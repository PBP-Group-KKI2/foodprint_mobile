import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

/// City (kota/kabupaten) and district (kecamatan) for a map point.
class PlaceArea {
  const PlaceArea({this.city = '', this.district = ''});

  final String city;
  final String district;
}

/// Reverse lookup through OpenStreetMap Nominatim, the same service and the
/// same address keys as the website's map (static/reporting/js/map.js).
class GeocodingService {
  static Future<PlaceArea> reverse(double latitude, double longitude) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': '$latitude',
      'lon': '$longitude',
      'format': 'jsonv2',
      'zoom': '14',
      'addressdetails': '1',
      'accept-language': 'id',
    });

    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              // Browsers send their own User-Agent and don't let apps change it.
              if (!kIsWeb)
                'User-Agent':
                    'FoodPrintMobile/1.0 (PBP Fasilkom UI student project)',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const PlaceArea();

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map) return const PlaceArea();
      final rawAddress = data['address'];
      if (rawAddress is! Map) return const PlaceArea();
      final Map<dynamic, dynamic> address = rawAddress;

      String pick(List<String> keys) {
        for (final key in keys) {
          final value = address[key];
          if (value is String && value.trim().isNotEmpty) return value.trim();
        }
        return '';
      }

      return PlaceArea(
        city: pick([
          'city',
          'town',
          'municipality',
          'county',
          'state_district',
        ]),
        district: pick(['city_district', 'district', 'subdistrict', 'suburb']),
      );
    } catch (_) {
      // The lookup is only a convenience; the user can type the area instead.
      return const PlaceArea();
    }
  }
}
