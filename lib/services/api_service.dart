import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart'
    show kIsWeb, debugPrint, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

class ApiConfig {
  ApiConfig._();

  /// Atur URL backend saat menjalankan app (paling fleksibel):
  ///
  ///   HP fisik via USB (setelah `adb reverse tcp:3000 tcp:3000`):
  ///     flutter run -d RRGYC094E7K --dart-define=API_BASE_URL=http://127.0.0.1:3000/api/v1
  ///
  ///   HP fisik via WiFi (ganti dengan IPv4 laptop dari `ipconfig`):
  ///     flutter run -d RRGYC094E7K --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1
  ///
  ///   Web (Chrome):
  ///     flutter run -d chrome
  ///
  /// Tanpa --dart-define, dipakai nilai default di bawah.
  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String? _resolvedUrl;

  /// Daftar kandidat URL backend (web, HP fisik via USB adb reverse,
  /// HP fisik via Wi-Fi LAN laptop, dan Android Emulator).
  /// Tetap menyertakan kandidat cadangan meskipun `--dart-define=API_BASE_URL`
  /// digunakan, sehingga bila `adb reverse` terputus otomatis beralih ke IP Wi-Fi.
  static List<String> get candidateBaseUrls {
    if (_override.isNotEmpty) return [_override];
    if (kIsWeb) {
      return [
        if (_override.isNotEmpty) _override,
        'http://localhost:3000/api/v1',
      ];
    }
    final ordered = <String>[];
    void addUnique(String url) {
      final clean = url.trim();
      if (clean.isNotEmpty && !ordered.contains(clean)) {
        ordered.add(clean);
      }
    }

    if (_resolvedUrl != null) addUnique(_resolvedUrl!);
    if (_override.isNotEmpty) addUnique(_override);

    if (defaultTargetPlatform == TargetPlatform.android) {
      addUnique('http://127.0.0.1:3000/api/v1');
      addUnique('http://10.124.229.101:3000/api/v1');
      addUnique('http://10.0.2.2:3000/api/v1');
      return ordered;
    }
    addUnique('http://localhost:3000/api/v1');
    addUnique('http://127.0.0.1:3000/api/v1');
    return ordered;
  }

  static String get baseUrl => _resolvedUrl ?? candidateBaseUrls.first;

  /// Alamat server tanpa awalan /api/v1, dipakai untuk file statis
  /// seperti gambar di /uploads/.
  static String get serverOrigin =>
      baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');

  static void markResolved(String url) {
    _resolvedUrl = url;
  }
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  String? _token;
  http.Client? _clientForTesting;

  void setToken(String? token) {
    _token = token;
  }

  void setClientForTesting(http.Client? client) {
    _clientForTesting = client;
  }

  String? get token => _token;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Future<dynamic> get(String endpoint, {Map<String, String>? queryParams}) {
    return _request(
      'GET',
      endpoint,
      queryParams: queryParams,
      timeout: const Duration(seconds: 20),
    );
  }

  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) {
    return _request(
      'POST',
      endpoint,
      body: body,
      timeout: const Duration(seconds: 20),
    );
  }

  Future<dynamic> put(String endpoint, {Map<String, dynamic>? body}) {
    return _request(
      'PUT',
      endpoint,
      body: body,
      timeout: const Duration(seconds: 20),
    );
  }

  Future<dynamic> delete(String endpoint) {
    return _request('DELETE', endpoint, timeout: const Duration(seconds: 20));
  }

  /// Kirim formulir multipart (teks + file gambar), mis. membuat utas dengan
  /// foto. [files] berisi byte gambar; field-nya bernama [fileField].
  Future<dynamic> postMultipart(
    String endpoint, {
    required Map<String, String> fields,
    required List<Uint8List> files,
    String fileField = 'photos',
  }) async {
    final candidates = ApiConfig.candidateBaseUrls;
    Object? lastError;

    for (final candidateBase in candidates) {
      final uri = Uri.parse('$candidateBase$endpoint');
      final sw = Stopwatch()..start();
      try {
        // MultipartRequest hanya bisa dikirim sekali, jadi dibuat per percobaan.
        final request = http.MultipartRequest('POST', uri)
          ..headers['Accept'] = 'application/json'
          ..fields.addAll(fields);
        if (_token != null) {
          request.headers['Authorization'] = 'Bearer $_token';
        }
        for (var i = 0; i < files.length; i++) {
          final mime = _imageMime(files[i]);
          final ext = mime.subtype == 'jpeg' ? 'jpg' : mime.subtype;
          request.files.add(
            http.MultipartFile.fromBytes(
              fileField,
              files[i],
              filename: 'foto${i + 1}.$ext',
              contentType: mime,
            ),
          );
        }
        final streamed = await (_clientForTesting?.send(request) ??
                request.send())
            .timeout(const Duration(seconds: 60));
        final response = await http.Response.fromStream(streamed);
        ApiConfig.markResolved(candidateBase);
        debugPrint(
          '[API] POST $uri -> ${response.statusCode} (${sw.elapsedMilliseconds}ms)',
        );
        return _processResponse(response);
      } on ApiException {
        rethrow;
      } catch (e) {
        debugPrint('[API] POST $uri GAGAL (${sw.elapsedMilliseconds}ms): $e');
        lastError = e;
      }
    }

    throw ApiException(
      _errorMessage(lastError),
      lastError is ApiException ? lastError.statusCode : null,
    );
  }

  /// Menebak jenis gambar dari byte pertamanya.
  static MediaType _imageMime(Uint8List b) {
    if (b.length > 3 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E) {
      return MediaType('image', 'png');
    }
    if (b.length > 3 && b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) {
      return MediaType('image', 'gif');
    }
    if (b.length > 12 &&
        b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
        b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
      return MediaType('image', 'webp');
    }
    return MediaType('image', 'jpeg');
  }

  Future<dynamic> _request(
    String method,
    String endpoint, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? body,
    required Duration timeout,
  }) async {
    final candidates = ApiConfig.candidateBaseUrls;
    Object? lastError;

    for (var i = 0; i < candidates.length; i++) {
      final candidateBase = candidates[i];
      final uri = Uri.parse('$candidateBase$endpoint')
          .replace(queryParameters: queryParams);
      final sw = Stopwatch()..start();
      final perAttemptTimeout = timeout;

      try {
        http.Response response;
        switch (method) {
          case 'POST':
            response =
                await (_clientForTesting?.post(
                          uri,
                          headers: _headers,
                          body: jsonEncode(body ?? {}),
                        ) ??
                        http.post(
                          uri,
                          headers: _headers,
                          body: jsonEncode(body ?? {}),
                        ))
                    .timeout(perAttemptTimeout);
            break;
          case 'PUT':
            response =
                await (_clientForTesting?.put(
                          uri,
                          headers: _headers,
                          body: jsonEncode(body ?? {}),
                        ) ??
                        http.put(
                          uri,
                          headers: _headers,
                          body: jsonEncode(body ?? {}),
                        ))
                    .timeout(perAttemptTimeout);
            break;
          case 'DELETE':
            response =
                await (_clientForTesting?.delete(uri, headers: _headers) ??
                        http.delete(uri, headers: _headers))
                    .timeout(perAttemptTimeout);
            break;
          default:
            response =
                await (_clientForTesting?.get(uri, headers: _headers) ??
                        http.get(uri, headers: _headers))
                    .timeout(perAttemptTimeout);
        }

        ApiConfig.markResolved(candidateBase);
        debugPrint(
          '[API] $method $uri -> ${response.statusCode} (${sw.elapsedMilliseconds}ms)',
        );
        return _processResponse(response);
      } on ApiException {
        rethrow;
      } catch (e) {
        debugPrint(
          '[API] $method $uri GAGAL (${sw.elapsedMilliseconds}ms): $e',
        );
        lastError = e;
      }
    }

    throw ApiException(
      _errorMessage(lastError),
      lastError is ApiException ? lastError.statusCode : null,
    );
  }

  dynamic _processResponse(http.Response response) {
    dynamic body;
    try {
      body = jsonDecode(response.body);
    } catch (_) {
      body = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body is Map && body.containsKey('data')) {
        return body['data'];
      }
      return body;
    }

    final message =
        (body is Map && (body['error'] != null || body['message'] != null))
        ? (body['error'] ?? body['message'])
        : 'Terjadi kesalahan (Kode: ${response.statusCode})';
    throw ApiException(message.toString(), response.statusCode);
  }

  String _errorMessage(dynamic error) {
    if (error is ApiException) return error.message;
    final str = error.toString().toLowerCase();
    if (str.contains('connection refused') ||
        str.contains('socketexception') ||
        str.contains('clientexception') ||
        str.contains('failed to fetch') ||
        str.contains('timeout') ||
        str.contains('timed out')) {
      return 'Tidak dapat terhubung ke server backend (${ApiConfig.baseUrl}). '
          'Pastikan server aktif dan alamatnya benar untuk perangkat ini.';
    }
    return error.toString();
  }
}
