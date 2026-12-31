import 'dart:async' as async;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:splittr/core/errors/exceptions.dart';

/// Low-level HTTP client used by datasources.
/// Throws typed [NetworkException] / [ServerException] / [UnauthorizedException].
/// No BuildContext dependency — auth headers injected via [tokenProvider].
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokenProvider,
    this.onTokenRenewed,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 10),
  });

  final String baseUrl;
  final String? Function() tokenProvider;

  /// Called with the renewed token from a response and the token that was sent.
  final void Function(String renewed, String sentToken)? onTokenRenewed;

  /// Called with the token the server rejected. Not called for requests sent
  /// without a token (e.g. a failed login).
  final void Function(String rejectedToken)? onUnauthorized;

  final Duration timeout;

  Future<Map<String, dynamic>> get(String path) => _send(
      (headers) => http.get(Uri.parse('$baseUrl$path'), headers: headers));

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _send((headers) => http.post(Uri.parse('$baseUrl$path'),
          headers: headers, body: jsonEncode(body)));

  Future<Map<String, dynamic>> delete(String path) => _send(
      (headers) => http.delete(Uri.parse('$baseUrl$path'), headers: headers));

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function(Map<String, String> headers) request,
  ) async {
    final token = tokenProvider() ?? '';
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': token,
    };
    final http.Response res;
    try {
      res = await request(headers).timeout(timeout);
    } on http.ClientException {
      throw const NetworkException();
    } on async.TimeoutException {
      throw const NetworkException('Request timed out.');
    }
    return _parse(res, token);
  }

  Map<String, dynamic> _parse(http.Response res, String sentToken) {
    if (res.statusCode == 401) _unauthorized(sentToken, null);
    if (res.statusCode != 200) {
      throw ServerException('HTTP ${res.statusCode}',
          statusCode: res.statusCode);
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    if (data['status'] == 401) _unauthorized(sentToken, data['message']);
    final renewed = data['token'];
    if (renewed is String && renewed.isNotEmpty && sentToken.isNotEmpty) {
      onTokenRenewed?.call(renewed, sentToken);
    }
    return data;
  }

  Never _unauthorized(String sentToken, Object? message) {
    if (sentToken.isNotEmpty) {
      onUnauthorized?.call(sentToken);
      throw const UnauthorizedException(
          'Session expired. Please log in again.');
    }
    throw UnauthorizedException(message?.toString() ?? 'Unauthorized.');
  }
}
