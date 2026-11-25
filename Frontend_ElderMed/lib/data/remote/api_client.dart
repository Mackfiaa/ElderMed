import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class ApiException implements Exception {
  const ApiException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient(
    this.httpClient, {
    required this.apiBase,
    required this.authBase,
    required this.publicKey,
  });
  final http.Client httpClient;
  final String apiBase, authBase, publicKey;
  String? _access, _refresh;
  DateTime? _expires;
  Future<void>? _refreshing;
  String? role, userId;
  void Function()? onSessionExpired;

  Uri _uri(String base, String path, [Map<String, String>? query]) {
    final origin = Uri.tryParse(base);
    if (origin == null ||
        origin.host.isEmpty ||
        origin.userInfo.isNotEmpty ||
        origin.hasQuery ||
        origin.hasFragment ||
        !(origin.scheme == 'https' ||
            origin.scheme == 'http' &&
                [
                  '127.0.0.1',
                  'localhost',
                  '10.0.2.2',
                  '::1',
                ].contains(origin.host))) {
      throw const ApiException(
        0,
        'Konfigurasi URL layanan ElderMed belum valid.',
      );
    }
    return origin.replace(
      path: '${origin.path.replaceFirst(RegExp(r'/$'), '')}/$path',
      queryParameters: query,
    );
  }

  void install(Json session) {
    _access = session['access_token'] as String;
    _refresh = session['refresh_token'] as String;
    _expires = DateTime.now().add(
      Duration(seconds: session['expires_in'] as int),
    );
  }

  bool get signedIn => _access != null;
  void clear() {
    _access = null;
    _refresh = null;
    _expires = null;
    role = null;
    userId = null;
  }

  Future<http.Response> _send(
    http.BaseRequest request,
    Duration timeout,
  ) async {
    request.followRedirects = false;
    try {
      return await httpClient
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        0,
        'Waktu tunggu layanan habis. Muat ulang sebelum mencoba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(0, 'Layanan ElderMed tidak terjangkau.');
    }
  }

  Future<Json> auth(
    String path,
    Json body, {
    Map<String, String>? query,
    bool bearer = false,
  }) async {
    if (publicKey.isEmpty) {
      throw const ApiException(0, 'Publishable key Supabase belum tersedia.');
    }
    final request = http.Request('POST', _uri(authBase, 'auth/v1/$path', query))
      ..headers.addAll({
        'apikey': publicKey,
        'Content-Type': 'application/json',
        if (bearer && _access != null) 'Authorization': 'Bearer $_access',
      })
      ..body = jsonEncode(body);
    final response = await _send(request, const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        response.statusCode == 429
            ? 'Terlalu banyak percobaan. Coba kembali nanti.'
            : 'Autentikasi gagal. Periksa akun dan konfirmasi email.',
      );
    }
    return response.bodyBytes.isEmpty
        ? {}
        : jsonDecode(utf8.decode(response.bodyBytes)) as Json;
  }

  Future<void> _renew(String token) async {
    try {
      final session = await auth(
        'token',
        {'refresh_token': token},
        query: {'grant_type': 'refresh_token'},
      );
      if (_refresh == token) install(session);
    } on ApiException catch (e) {
      if (_refresh == token && [400, 401, 403].contains(e.status)) {
        clear();
        onSessionExpired?.call();
      }
      rethrow;
    }
  }

  Future<dynamic> request(
    String method,
    String path, {
    Json? body,
    Map<String, String>? query,
    bool public = false,
    http.MultipartFile? file,
  }) async {
    final owner = userId;
    if (!public &&
        _refresh != null &&
        !DateTime.now().add(const Duration(seconds: 30)).isBefore(_expires!)) {
      await (_refreshing ??= _renew(_refresh!)
          .whenComplete(() => _refreshing = null));
    }
    if (!public && owner != userId) {
      throw const ApiException(401, 'Sesi telah berubah.');
    }
    final access = _access;
    if (!public && access == null) {
      throw const ApiException(401, 'Silakan masuk kembali.');
    }
    final uri = _uri(apiBase, path, query);
    final http.BaseRequest req;
    if (file != null) {
      req = http.MultipartRequest(method, uri)
        ..files.add(file)
        ..fields.addAll(Map<String, String>.from(body ?? {}));
    } else {
      final json = http.Request(method, uri);
      if (body != null) {
        json.headers['Content-Type'] = 'application/json';
        json.body = jsonEncode(body);
      }
      req = json;
    }
    if (!public) req.headers['Authorization'] = 'Bearer $access';
    final response = await _send(
      req,
      Duration(seconds: file == null ? 25 : 120),
    );
    if (!public && access != _access && userId != owner) {
      throw const ApiException(401, 'Sesi telah berubah.');
    }
    if (response.statusCode == 401 && !public && _access == access) {
      clear();
      onSessionExpired?.call();
    }
    if (response.statusCode == 204) return null;
    dynamic payload;
    try {
      payload = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException(response.statusCode, 'Respons layanan tidak valid.');
    }
    if (payload is! Json ||
        payload['code'] != response.statusCode ||
        !payload.containsKey('data')) {
      throw ApiException(
        response.statusCode,
        'Format respons ElderMed tidak sesuai kontrak.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(response.statusCode, payload['message'] as String);
    }
    return payload['data'];
  }
}

List<T> decodeList<T>(dynamic data, T Function(Json) decode) =>
    (data as List).map((row) => decode(row as Json)).toList();

Future<T?> nullableDetail<T>(
  Future<dynamic> result,
  T Function(Json) decode,
) async {
  try {
    final data = await result;
    return data == null ? null : decode(data as Json);
  } on ApiException catch (e) {
    if (e.status == 404) return null;
    rethrow;
  }
}
