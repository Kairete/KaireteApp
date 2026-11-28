import 'package:dio/dio.dart';
import 'package:kairete/config/app_config.dart';

class XenforoApi {
  XenforoApi() {
    _dio.options.baseUrl = AppConfig.apiBaseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 15);
    _dio.options.receiveTimeout = const Duration(seconds: 20);
    _dio.options.sendTimeout = const Duration(seconds: 20);
    _dio.options.validateStatus = (status) => status != null && status < 500;
    _dio.options.headers['Accept'] = 'application/json';
    // Do not transmit an empty API key header.
    if (AppConfig.xenforoApiKey.isNotEmpty) {
      _dio.options.headers['XF-Api-Key'] = AppConfig.xenforoApiKey;
    }
    _dio.options.headers['X-Kairete-App-Id'] = AppConfig.mobileAppId;
    _applyTenantHeader();
    _applyUserHeader();
  }

  final Dio _dio = Dio();
  int? _userId;

  void setUserId(int? userId) {
    _userId = userId;
    _applyUserHeader();
  }

  /// Esegue [action] impersonando [userId] su XF-Api-User (come app legacy profilo).
  Future<T> runAsUser<T>(int userId, Future<T> Function() action) async {
    if (userId <= 0) return action();
    final previous = _userId;
    setUserId(userId);
    try {
      return await action();
    } finally {
      setUserId(previous);
    }
  }

  void _applyUserHeader() {
    _dio.options.headers['XF-Api-User'] = (_userId ?? 0).toString();
  }

  void _applyTenantHeader() {
    if (AppConfig.isTenantApp && AppConfig.tenantId > 0) {
      _dio.options.headers[AppConfig.tenantHeader] =
          AppConfig.tenantId.toString();
    } else {
      _dio.options.headers.remove(AppConfig.tenantHeader);
    }
  }

  /// Dopo [AppBranding.ensureFromPackage] aggiorna header app/tenant.
  void syncAppIdentity() {
    _dio.options.headers['X-Kairete-App-Id'] = AppConfig.mobileAppId;
    _applyTenantHeader();
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
  }) async {
    final form = FormData();
    (body ?? {}).forEach((key, value) {
      if (value == null) return;
      if (value is List) {
        // XF API array fields (es. tags[]): ripeti la chiave con [].
        for (final item in value) {
          if (item == null) continue;
          form.fields.add(MapEntry('$key[]', item.toString()));
        }
      } else {
        form.fields.add(MapEntry(key, value.toString()));
      }
    });
    final response = await _dio.post<Map<String, dynamic>>(
      path,
      data: form,
      queryParameters: query,
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    Map<String, dynamic>? fields,
    Map<String, dynamic>? query,
    Map<String, MultipartFile>? files,
    Duration? sendTimeout,
    Duration? receiveTimeout,
  }) async {
    final form = FormData();
    files?.forEach((key, file) {
      form.files.add(MapEntry(key, file));
    });
    fields?.forEach((key, value) {
      if (value != null) form.fields.add(MapEntry(key, value.toString()));
    });
    final response = await _dio.post<Map<String, dynamic>>(
      path,
      data: form,
      queryParameters: query,
      options: Options(
        sendTimeout: sendTimeout ?? const Duration(minutes: 5),
        receiveTimeout: receiveTimeout ?? const Duration(minutes: 5),
        followRedirects: false,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
  }) async {
    final params = _withLimit(query);
    if (body != null) {
      body.forEach((key, value) {
        if (value != null) params[key] = value;
      });
    }
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: params,
    );
    return response.data ?? {};
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      path,
      data: body != null ? FormData.fromMap(body) : null,
      queryParameters: _withLimit(null),
    );
    return response.data ?? {};
  }

  Map<String, dynamic> _withLimit(Map<String, dynamic>? query) {
    return {'limit': 10, ...?query};
  }

  static String? firstErrorMessage(Map<String, dynamic> json) {
    final errors = json['errors'];
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      if (first is Map) return first['message']?.toString();
      return first.toString();
    }
    return null;
  }

  /// Messaggio leggibile per errori di rete (timeout, DNS, certificato, ecc.).
  static String connectionMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      final apiMsg = firstErrorMessage(data);
      if (apiMsg != null && apiMsg.isNotEmpty) return apiMsg;
    }
    final status = error.response?.statusCode;
    if (status != null) {
      final path = error.requestOptions.path;
      // Show only the HTTP status and endpoint path, not query parameters,
      // credentials or raw server bodies.
      if (status == 401 || status == 403) {
        return 'Autenticazione API rifiutata (HTTP $status, $path). '
            'Verificare la configurazione del login XenForo.';
      }
      if (status == 404 || status == 405) {
        return 'Endpoint API non disponibile (HTTP $status, $path).';
      }
      if (status >= 500) {
        return 'Errore del server (HTTP $status, $path).';
      }
      return 'Risposta API non valida (HTTP $status, $path).';
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connessione lenta o assente. Riprova.';
      case DioExceptionType.connectionError:
        return 'Impossibile raggiungere il server. Controlla la rete.';
      case DioExceptionType.badCertificate:
        return 'Certificato del server non valido.';
      default:
        return 'Errore di connessione. Riprova.';
    }
  }
}
