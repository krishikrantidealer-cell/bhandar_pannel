import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/banner_model.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  ApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

class _CacheEntry {
  final dynamic data;
  final DateTime expiry;

  _CacheEntry({required this.data, required this.expiry});

  bool get isExpired => DateTime.now().isAfter(expiry);
}

class ApiClient {
  String _baseUrl;
  String? _authToken;
  int _sessionRevision = 0;
  int _cacheRevision = 0;

  String get baseUrl => _baseUrl;
  set baseUrl(String value) {
    if (_baseUrl == value) return;
    _baseUrl = value;
    _sessionRevision++;
    clearCache();
  }

  String? get authToken => _authToken;
  set authToken(String? value) {
    if (_authToken == value) return;
    _authToken = value;
    _sessionRevision++;
    clearCache();
  }

  void _checkSession(int revision) {
    if (revision != _sessionRevision) {
      throw ApiException('The API session changed while the request was open.',
          code: 'API_SESSION_CHANGED');
    }
  }

  void Function()? onAuthExpired;
  final http.Client _httpClient;
  final Map<String, _CacheEntry> _cache = {};

  ApiClient(
      {required String baseUrl,
      String? authToken,
      this.onAuthExpired,
      http.Client? httpClient})
      : _baseUrl = baseUrl,
        _authToken = authToken,
        _httpClient = httpClient ?? http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (authToken != null && authToken!.isNotEmpty)
          'Authorization': 'Bearer $authToken',
      };

  /// Clears in-memory API cache. If prefix provided, clears matching endpoints.
  void clearCache([String? endpointPrefix]) {
    _cacheRevision++;
    if (endpointPrefix == null) {
      _cache.clear();
    } else {
      _cache.removeWhere((key, _) => key.startsWith(endpointPrefix));
    }
  }

  Future<dynamic> get(
    String endpoint, {
    bool useCache = true,
    Duration cacheDuration = const Duration(minutes: 2),
  }) async {
    if (useCache && _cache.containsKey(endpoint)) {
      final entry = _cache[endpoint]!;
      if (!entry.isExpired) {
        return entry.data;
      } else {
        _cache.remove(endpoint);
      }
    }

    final session = _sessionRevision;
    final cache = _cacheRevision;
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient.get(uri, headers: _headers).timeout(
            const Duration(seconds: 15),
          );
      _checkSession(session);
      final result = _processResponse(response);
      if (useCache && cache == _cacheRevision && result != null) {
        _cache[endpoint] = _CacheEntry(
          data: result,
          expiry: DateTime.now().add(cacheDuration),
        );
      }
      return result;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error on GET $endpoint: $e');
    }
  }

  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) async {
    final session = _sessionRevision;
    clearCache();
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient
          .post(
            uri,
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
      _checkSession(session);
      final result = _processResponse(response);
      clearCache();
      return result;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error on POST $endpoint: $e');
    }
  }

  Future<dynamic> put(String endpoint, {Map<String, dynamic>? body}) async {
    final session = _sessionRevision;
    clearCache();
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient
          .put(
            uri,
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 15));
      _checkSession(session);
      final result = _processResponse(response);
      clearCache();
      return result;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error on PUT $endpoint: $e');
    }
  }

  Future<dynamic> delete(String endpoint, {Map<String, dynamic>? body}) async {
    final session = _sessionRevision;
    clearCache();
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final response = await _httpClient
          .delete(uri,
              headers: _headers, body: body == null ? null : jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      _checkSession(session);
      final result = _processResponse(response);
      clearCache();
      return result;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error on DELETE $endpoint: $e');
    }
  }

  Future<dynamic> patch(String endpoint,
      {required Map<String, dynamic> body}) async {
    final session = _sessionRevision;
    clearCache();
    try {
      final response = await _httpClient
          .patch(Uri.parse('$baseUrl$endpoint'),
              headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      _checkSession(session);
      final result = _processResponse(response);
      clearCache();
      return result;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error on PATCH $endpoint: $e');
    }
  }

  Future<BannerImageUpload> uploadBannerBytes({
    required List<int> bytes,
    required String filename,
    required String placement,
  }) async {
    final session = _sessionRevision;
    try {
      final uri = Uri.parse('$baseUrl/api/upload/banner');
      final request = http.MultipartRequest('POST', uri);
      if (authToken != null && authToken!.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $authToken';
      }
      request.fields['placement'] = placement;
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );
      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse)
          .timeout(const Duration(seconds: 30));
      _checkSession(session);
      if (response.statusCode == 401 &&
          authToken != null &&
          authToken!.isNotEmpty) {
        onAuthExpired?.call();
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final url = decoded['url'] ?? decoded['imageUrl'];
          if (url != null && url.toString().isNotEmpty) {
            return BannerImageUpload(
                url.toString(), decoded['imageUrlMedium']?.toString() ?? '');
          }
        }
      }
      throw ApiException(
          'Banner upload failed — server returned ${response.statusCode}: ${response.body}');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed banner upload: $e');
    }
  }

  Future<String> uploadImageBytes({
    required List<int> bytes,
    required String filename,
    String folder = 'images',
  }) async {
    const taxonomySlots = {
      'category-banner',
      'category-main',
      'category-icon',
      'collection-banner',
      'collection-main',
      'collection-strip',
      'subcollection-image',
      'category-catalogue',
    };
    final isTaxonomyImage = taxonomySlots.contains(folder);
    final endpoint =
        isTaxonomyImage ? '/api/upload/taxonomy/$folder' : '/api/upload';
    final session = _sessionRevision;
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final request = http.MultipartRequest('POST', uri);

      if (authToken != null && authToken!.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $authToken';
      }
      if (!isTaxonomyImage) request.fields['folder'] = folder;

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
        ),
      );

      final streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse)
          .timeout(const Duration(seconds: 30));
      _checkSession(session);
      if (response.statusCode == 401 &&
          authToken != null &&
          authToken!.isNotEmpty) {
        onAuthExpired?.call();
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          final url = decoded['url'] ??
              decoded['imageUrl'] ??
              decoded['fileUrl'] ??
              decoded['location'] ??
              decoded['path'] ??
              (decoded['data'] is Map
                  ? (decoded['data']['url'] ??
                      decoded['data']['imageUrl'] ??
                      decoded['data']['fileUrl'])
                  : null);
          if (url != null && url.toString().isNotEmpty) {
            return url.toString();
          }
        }
      }
      throw ApiException(
          'Upload failed — server returned ${response.statusCode}: ${response.body}');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed upload to $endpoint: $e');
    }
  }

  dynamic _processResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      try {
        return jsonDecode(response.body);
      } catch (e) {
        return response.body;
      }
    } else {
      if (response.statusCode == 401 &&
          authToken != null &&
          authToken!.isNotEmpty) {
        onAuthExpired?.call();
      }
      String errorMessage = 'Server returned code ${response.statusCode}';
      String? errorCode;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded.containsKey('message')) {
          errorMessage = decoded['message'].toString();
        } else if (decoded is Map && decoded.containsKey('error')) {
          errorMessage = decoded['error'].toString();
        }
        if (decoded is Map && decoded['code'] is String) {
          errorCode = decoded['code'] as String;
        }
      } catch (_) {}
      throw ApiException(errorMessage,
          statusCode: response.statusCode, code: errorCode);
    }
  }
}
