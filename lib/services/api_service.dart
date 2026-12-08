import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:foodprint_mobile/models/analytics_summary.dart';
import 'package:foodprint_mobile/models/article.dart';
import 'package:foodprint_mobile/models/article_comment.dart';
import 'package:foodprint_mobile/models/collection_task.dart';
import 'package:foodprint_mobile/models/report_filters.dart';
import 'package:foodprint_mobile/models/reward_status.dart';
import 'package:foodprint_mobile/models/user_profile.dart';
import 'package:foodprint_mobile/models/waste_report.dart';
import 'package:foodprint_mobile/services/api_config.dart';
import 'package:foodprint_mobile/services/auth_service.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  bool get needsLogin => statusCode == 401 || statusCode == 403;

  @override
  String toString() => message;
}

/// A 400 response where the server says which fields are wrong,
/// e.g. {"title": ["Title must be at least 3 characters."]}.
class ApiValidationException extends ApiException {
  const ApiValidationException(String message, this.fieldErrors)
    : super(400, message);

  /// Field name -> error message, ready to show under each form field.
  final Map<String, String> fieldErrors;
}

class ApiService {
  // ---------------- Low-level helpers ----------------
  // `token` is optional everywhere: when it's left out, the signed-in user's
  // token from AuthService is sent automatically.

  static Map<String, String> _headers({String? token, bool jsonBody = false}) {
    final effectiveToken = token ?? AuthService.token;
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      if (effectiveToken != null && effectiveToken.isNotEmpty)
        'Authorization': 'Token $effectiveToken',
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

  static dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  static String _errorMessage(http.Response response) {
    final body = _decode(response);
    if (body is Map && body['detail'] is String) {
      return body['detail'] as String;
    }
    return 'Request failed (HTTP ${response.statusCode}).';
  }

  /// Turns DRF's {"field": ["message", ...]} into {"field": "message"}.
  static Map<String, String> fieldErrorsFrom(Object? body) {
    if (body is! Map) return const {};
    final errors = <String, String>{};
    body.forEach((key, value) {
      if (key == 'detail') return;
      if (value is List && value.isNotEmpty) {
        errors['$key'] = value.map((message) => '$message').join(' ');
      } else if (value is String) {
        errors['$key'] = value;
      }
    });
    return errors;
  }

  /// Throws an [ApiException] for any response that isn't 2xx.
  static void _check(http.Response response) {
    final code = response.statusCode;
    if (code >= 200 && code < 300) return;

    final message = _errorMessage(response);

    // The server no longer knows our token (e.g. the database was reset).
    if ((code == 401 || code == 403) &&
        AuthService.isLoggedIn &&
        message.toLowerCase().contains('token')) {
      AuthService.clear();
    }

    if (code == 400) {
      final fieldErrors = fieldErrorsFrom(_decode(response));
      if (fieldErrors.isNotEmpty) {
        throw ApiValidationException(
          fieldErrors['non_field_errors'] ??
              'Please fix the highlighted fields.',
          fieldErrors,
        );
      }
    }
    throw ApiException(code, message);
  }

  static Future<dynamic> _get(
    String path, {
    Map<String, String>? query,
    String? token,
  }) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }
    final response = await _send(
      () => http.get(uri, headers: _headers(token: token)),
    );
    _check(response);
    return _decode(response);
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
    _check(response);
    return _decode(response);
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
    _check(response);
    return _decode(response);
  }

  static Future<void> _delete(String path, {String? token}) async {
    final response = await _send(
      () => http.delete(
        Uri.parse('$baseUrl$path'),
        headers: _headers(token: token),
      ),
    );
    _check(response);
  }

  static Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson, {
    Map<String, String>? query,
    String? token,
  }) async {
    final data = await _get(path, query: query, token: token) as List<dynamic>;
    return data.map((item) => fromJson(item as Map<String, dynamic>)).toList();
  }

  // ---------------- Sign in / sign out (used by AuthService) ----------------

  static Future<Map<String, dynamic>> requestLogin(
    String username,
    String password,
  ) async {
    // token: '' means "send no Authorization header" for the login itself.
    final data = await _post('/api/v1/auth/login/', {
      'username': username,
      'password': password,
    }, token: '');
    return data as Map<String, dynamic>;
  }

  static Future<void> requestLogout(String token) async {
    await _post('/api/v1/auth/logout/', const {}, token: token);
  }

  // ---------------- Reporting & Mapping ----------------

  static Future<List<WasteReport>> fetchReports([
    ReportFilters filters = const ReportFilters(),
  ]) => _getList(
    '/api/v1/reports/',
    WasteReport.fromJson,
    query: filters.toQueryParameters(),
  );

  static Future<WasteReport> fetchReport(int id) async =>
      WasteReport.fromJson(await _get('/api/v1/reports/$id/'));

  /// Needs a signed-in user. Throws [ApiValidationException] for bad input.
  static Future<WasteReport> createReport(Map<String, dynamic> data) async =>
      WasteReport.fromJson(await _post('/api/v1/reports/', data));

  /// Owner or staff only. Sends only the fields that are given.
  static Future<WasteReport> updateReport(
    int id,
    Map<String, dynamic> data,
  ) async => WasteReport.fromJson(await _patch('/api/v1/reports/$id/', data));

  /// Owner or staff only.
  static Future<void> deleteReport(int id) =>
      _delete('/api/v1/reports/$id/');

  // ---------------- Educational Hub ----------------

  static const _articlesPath = '/api/v1/learn/articles/';

  /// Search text and topic, sent only when they are set.
  static Map<String, String> _articleQuery(String? search, String? category) =>
      {
        if (search != null && search.trim().isNotEmpty) 'q': search.trim(),
        if (category != null && category.isNotEmpty) 'category': category,
      };

  /// Anyone can read. When signed in, `is_liked` / `is_favorited` /
  /// `can_manage` describe the signed-in user.
  static Future<List<Article>> fetchArticles({
    String? search,
    String? category,
  }) => _getList(
    _articlesPath,
    Article.fromJson,
    query: _articleQuery(search, category),
  );

  /// The signed-in user's saved articles. 401 when signed out.
  static Future<List<Article>> fetchSavedArticles({
    String? search,
    String? category,
  }) => _getList(
    '${_articlesPath}saved/',
    Article.fromJson,
    query: _articleQuery(search, category),
  );

  /// Opening an article counts one view on the server.
  static Future<Article> fetchArticle(int id) async =>
      Article.fromJson(await _get('$_articlesPath$id/'));

  /// Like or unlike. Returns the article with the new count and state.
  static Future<Article> toggleArticleLike(int id) async =>
      Article.fromJson(await _post('$_articlesPath$id/like/', const {}));

  /// Save or unsave. Returns the article with the new count and state.
  static Future<Article> toggleArticleSave(int id) async =>
      Article.fromJson(await _post('$_articlesPath$id/favorite/', const {}));

  static Future<List<ArticleComment>> fetchArticleComments(int id) =>
      _getList('$_articlesPath$id/comments/', ArticleComment.fromJson);

  /// Throws [ApiValidationException] for a bad or duplicate comment and an
  /// [ApiException] with status 429 while the comment cooldown is running.
  static Future<ArticleComment> postArticleComment(
    int id,
    String content,
  ) async => ArticleComment.fromJson(
    await _post('$_articlesPath$id/comments/', {'content': content}),
  );

  /// `data` holds title, category, summary and content.
  static Future<Article> createArticle(Map<String, dynamic> data) async =>
      Article.fromJson(await _post(_articlesPath, data));

  /// Author or staff only. Sends only the fields that are given.
  static Future<Article> updateArticle(
    int id,
    Map<String, dynamic> data,
  ) async => Article.fromJson(await _patch('$_articlesPath$id/', data));

  /// Author or staff only.
  static Future<void> deleteArticle(int id) => _delete('$_articlesPath$id/');

  // ---------------- Other modules ----------------

  static Future<AnalyticsSummary> fetchAnalyticsSummary() async =>
      AnalyticsSummary.fromJson(await _get('/api/v1/analytics/summary/'));

  static Future<UserProfile> fetchProfile() async =>
      UserProfile.fromJson(await _get('/api/v1/profile/'));

  static Future<RewardStatus> fetchRewards() async =>
      RewardStatus.fromJson(await _get('/api/v1/rewards/'));

  static Future<List<CollectionTask>> fetchMyTasks() =>
      _getList('/api/v1/tasks/', CollectionTask.fromJson);
}
