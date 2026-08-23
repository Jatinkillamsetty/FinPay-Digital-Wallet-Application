import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import 'token_storage.dart';

/// Stateless HTTP service wrapping FinPay's Node.js REST API.
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    http.Client? httpClient,
    String baseUrl = AppConfig.apiBaseUrl,
  })  : _tokenStorage = tokenStorage,
        _http = httpClient ?? http.Client(),
        _baseUrl = baseUrl;

  final TokenStorage _tokenStorage;
  final http.Client _http;
  final String _baseUrl;

  Map<String, String> _headers() => <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_tokenStorage.accessToken != null)
          'Authorization': 'Bearer ${_tokenStorage.accessToken}',
      };

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    try {
      final response = await _http.get(uri, headers: _headers()).timeout(AppConfig.httpTimeout);
      return _decode(response);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const NetworkException();
    }
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final response = await _http
          .post(uri, headers: _headers(), body: jsonEncode(body ?? <String, dynamic>{}))
          .timeout(AppConfig.httpTimeout);
      return _decode(response);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const NetworkException();
    }
  }

  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$path');
    try {
      final response = await _http
          .patch(uri, headers: _headers(), body: jsonEncode(body ?? <String, dynamic>{}))
          .timeout(AppConfig.httpTimeout);
      return _decode(response);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const NetworkException();
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode == 204 || response.body.isEmpty) {
      return <String, dynamic>{};
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    final error = decoded['error'] as Map<String, dynamic>?;
    final message = (error?['message'] as String?) ?? 'Request failed (${response.statusCode}).';
    final code = (error?['code'] as String?) ?? 'API_ERROR';
    if (response.statusCode == 401) {
      throw AuthException(message, code: code);
    }
    throw AppException(message: message, code: code, statusCode: response.statusCode);
  }
}
