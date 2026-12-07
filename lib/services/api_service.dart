import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:foodprint_mobile/models/analytics_summary.dart';
import 'package:foodprint_mobile/models/dashboard_preset.dart';
import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/models/reward_status.dart';
import 'package:foodprint_mobile/models/user_profile.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/services/api_config.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  bool get needsLogin => statusCode == 401 || statusCode == 403;

  @override
  String toString() => message;
}

class ApiService {
  static Map<String, String> _headers({String? token, bool jsonBody = false}) {
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  static Future<http.Response> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request().timeout(const Duration(seconds: 10));
    } on http.ClientException {
      throw const ApiException(
        0,
        'Cannot reach the FoodPrint server at $baseUrl.',
      );
    } on TimeoutException {
      throw const ApiException(
        0,
        'The FoodPrint server took too long to answer.',
      );
    }
  }
  
  static Future<dynamic> _get(String path, {String? token}) async {
    final response = await _send(
      () => http.get(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token),
      ),
    );

    if (response.statusCode != 200) {
      throw ApiException(response.statusCode, _errorMessage(response));
    }
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  static Future<dynamic> _post(
    String path,
    Map<String, dynamic> body, {
      String? token,
  }) async {
      final response = await _send(
        () => http.post(
          Uri.parse('$baseUrl$path'),
          headers: _headers(token: token, jsonBody: true),
          body: jsonEncode(body),
        ),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw ApiException(response.statusCode, _errorMessage(response));
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    }

  static Future<dynamic> _patch(
    String path,
    Map<String, dynamic> body, {
      String? token,
  }) async {
      final response = await _send(
        () => http.patch(
          Uri.parse('$baseUrl$path'),
          headers: _headers(token: token, jsonBody: true),
          body: jsonEncode(body),
        ),
      );

      if (response.statusCode != 200) {
        throw ApiException(response.statusCode, _errorMessage(response));
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    } 

  static Future<void> _delete(String path, {String? token}) async {
    final response = await _send(
      () => http.delete(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token),
      ),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw ApiException(response.statusCode, _errorMessage(response));
    }
  }

  static String _errorMessage(http.Response response) {
    final fallback = 'Request failed (HTTP ${response.statusCode}).';
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map && body['detail'] is String) {
        return body['detail'] as String;
      }
    } on FormatException {
      return fallback;
    }
    return fallback;
  }

  static Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson, {
    String? token,
  }) async {
    final data = await _get(path, token: token) as List<dynamic>;
    return data.map((item) => fromJson(item as Map<String, dynamic>)).toList();
  }

  static Future<List<WasteReport>> fetchReports() =>
      _getList('/api/v1/reports/', WasteReport.fromJson);

  static Future<List<Article>> fetchArticles() =>
      _getList('/api/v1/learn/articles/', Article.fromJson);

  // ===========
  //  Analytics
  // ===========
  static Future<AnalyticsSummary> fetchAnalyticsSummary({
    int? presetId,
    String? city,
    String? district,
    String? wasteType,
    String? severity,
    String? token,
  }) async {
    final queryParams = <String, String>{};

    if (presetId != null) {
      queryParams['preset'] = presetId.toString();
    } else {
      if (city != null && city.trim().isNotEmpty) {
        queryParams['city'] = city.trim();
      }
      if (district != null && district.trim().isNotEmpty) {
        queryParams['district'] = district.trim();
      }
      if (wasteType != null && wasteType.trim().isNotEmpty) {
        queryParams['waste_type'] = wasteType.trim();
      }
      if (severity != null && severity.trim().isNotEmpty) {
        queryParams['severity'] = severity.trim();
      }
    }

    final path = Uri(
      path: '/api/v1/analytics/summary/',
      queryParameters: queryParams.isEmpty ? null : queryParams,
    ).toString();

    return AnalyticsSummary.fromJson(
      await _get(path, token: token) as Map<String, dynamic>,
    );
  }

  static Future<List<DashboardPreset>> fetchPresets({String? token}) =>
      _getList('/api/v1/analytics/presets/', DashboardPreset.fromJson,
          token: token);

  static Future<DashboardPreset> createPreset(
    DashboardPreset preset, {
    String? token,
  }) async =>
      DashboardPreset.fromJson(
        await _post('/api/v1/analytics/presets/', preset.toJson(), token: token)
            as Map<String, dynamic>,
      );

  static Future<DashboardPreset> updatePreset(
    int id,
    DashboardPreset preset, {
    String? token,
  }) async =>
      DashboardPreset.fromJson(
        await _patch(
          '/api/v1/analytics/presets/$id/',
          preset.toJson(),
          token: token,
        ) as Map<String, dynamic>,
      );

  static Future<void> deletePreset(int id, {String? token}) =>
      _delete('/api/v1/analytics/presets/$id/', token: token);

  static Future<UserProfile> fetchProfile() async =>
      UserProfile.fromJson(await _get('/api/v1/profile/'));

  static Future<RewardStatus> fetchRewards() async =>
      RewardStatus.fromJson(await _get('/api/v1/rewards/'));

  static Future<List<CollectionTask>> fetchMyTasks() =>
      _getList('/api/v1/tasks/', CollectionTask.fromJson);
}
