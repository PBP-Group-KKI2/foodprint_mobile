import 'package:foodprint_mobile/services/api_service.dart';

/// Who is signed in to the app.
///
/// The app signs in with POST /api/v1/auth/login/ and gets a token back.
/// ApiService sends it as `Authorization: Token <key>` on every request, so
/// any module can call a protected endpoint without passing the token itself.
/// It is kept in memory, so restarting the app signs you out.
class AuthService {
  static String? _token;
  static String? _username;
  static bool _isStaff = false;
  static bool _isDispatcher = false;

  static String? get token => _token;
  static String? get username => _username;
  static bool get isStaff => _isStaff;

  /// Officials and staff: they may open Task Dispatch.
  static bool get isDispatcher => _isDispatcher;

  static bool get isLoggedIn => _token != null;

  static Future<void> login(String username, String password) async {
    final data = await ApiService.requestLogin(username, password);
    _token = data['token'] as String;
    _username = data['username'] as String;
    _isStaff = data['is_staff'] as bool? ?? false;
    _isDispatcher = data['is_dispatcher'] as bool? ?? false;
  }

  static Future<void> logout() async {
    final token = _token;
    clear();
    if (token == null) return;
    try {
      await ApiService.requestLogout(token);
    } on ApiException {
      // Already signed out on the server; forgetting the token is enough.
    }
  }

  /// Forget the session without asking the server.
  static void clear() {
    _token = null;
    _username = null;
    _isStaff = false;
    _isDispatcher = false;
  }
}
