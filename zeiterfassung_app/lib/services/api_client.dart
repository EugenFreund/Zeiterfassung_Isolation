import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'token_manager.dart';
import '../config/service_locator.dart';
import '../config/api_config.dart';
import '../config/environment_config.dart';
import '../models/api_exception.dart';

/// HTTP-Client für REST-API-Kommunikation mit JWT-Authentifizierung
class ApiClient implements Disposable {
  final Dio _dio;
  final TokenManager _tokenManager;
  final Logger _logger;

  ApiClient({
    required String baseUrl,
    required TokenManager tokenManager,
    required Logger logger,
  }) : _tokenManager = tokenManager,
       _logger = logger,
       _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: ApiConfig.connectTimeout,
           receiveTimeout: ApiConfig.receiveTimeout,
           sendTimeout: ApiConfig.sendTimeout,
           headers: ApiHeaders.defaultHeaders,
           validateStatus: (status) => status != null && status < 500,
           followRedirects: false,
           maxRedirects: 0,
         ),
       ) {
    _setupInterceptors();
    _logger.i('ApiClient initialized at: $baseUrl');
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            options.headers[ApiHeaders.contentType] =
                ApiHeaders.applicationJson;
            options.headers[ApiHeaders.accept] = ApiHeaders.applicationJson;

            final validationResult = await _tokenManager.validateToken();
            if (validationResult.isValid) {
              final token = await _tokenManager.getToken();
              if (token != null) {
                options.headers[ApiHeaders.authorization] =
                    '${ApiHeaders.bearerPrefix}$token';
              }
            } else if (validationResult.isExpired) {
              await _tokenManager.performAutomaticLogout(
                reason: 'Session expired',
              );
              throw DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
              );
            }
            handler.next(options);
          } catch (e) {
            handler.reject(DioException(requestOptions: options, error: e));
          }
        },
      ),
    );

    if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
      _dio.interceptors.add(CompactLogInterceptor(_logger));
    }
  }

  Future<T> post<T>(
    String path, {
    Map<String, dynamic>? data,
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _deserializeResponse<T>(response, responseType);
    } on DioException catch (e) {
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      rethrow;
    }
  }

  Future<T> get<T>(
    String path, {
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return _deserializeResponse<T>(response, responseType);
    } on DioException catch (e) {
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      rethrow;
    }
  }

  Future<T> put<T>(
    String path, {
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _deserializeResponse<T>(response, responseType);
    } on DioException catch (e) {
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      await _dio.delete(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      rethrow;
    }
  }

  Future<T> patch<T>(
    String path, {
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _deserializeResponse<T>(response, responseType);
    } on DioException catch (e) {
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      rethrow;
    }
  }

  T _deserializeResponse<T>(
    Response response,
    T Function(Map<String, dynamic>) responseType,
  ) {
    if (response.statusCode == null ||
        response.statusCode! < 200 ||
        response.statusCode! >= 300) {
      throw ApiException(
        message: 'Unexpected status code: ${response.statusCode}',
        statusCode: response.statusCode,
        errorType: ApiErrorType.serverError,
      );
    }
    final data = response.data;
    if (data is Map<String, dynamic>) {
      // Wenn es eine Standard ApiResponse-Struktur ist, entpacken wir 'data',
      // mischen aber 'success' und 'message' Felder hinein, falls sie fehlen.
      if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
        final Map<String, dynamic> innerData = Map<String, dynamic>.from(
          data['data'] as Map<String, dynamic>,
        );

        // Envelope-Felder in die Daten mischen, falls dort nicht vorhanden
        final envelopeKeys = [
          'success',
          'message',
          'errorMessage',
          'errorCode',
        ];
        for (final key in envelopeKeys) {
          if (data.containsKey(key) && !innerData.containsKey(key)) {
            innerData[key] = data[key];
          }
        }
        return responseType(innerData);
      }
      return responseType(data);
    }
    throw ApiException(
      message: 'Invalid response format',
      statusCode: response.statusCode,
      errorType: ApiErrorType.parseError,
    );
  }

  ApiException _mapDioExceptionToApiException(DioException dioError) {
    String? backendMessage;
    if (dioError.response?.data is Map<String, dynamic>) {
      final data = dioError.response!.data as Map<String, dynamic>;
      backendMessage =
          data['message'] ??
          data['Message'] ??
          data['errorMessage'] ??
          data['ErrorMessage'];
    }

    return ApiException(
      message: backendMessage ?? dioError.message ?? 'Network error',
      statusCode: dioError.response?.statusCode,
      errorType: _mapStatusCodeToErrorType(dioError.response?.statusCode),
      originalError: dioError,
    );
  }

  ApiErrorType _mapStatusCodeToErrorType(int? statusCode) {
    if (statusCode == null) return ApiErrorType.networkError;
    if (statusCode == 401) return ApiErrorType.authenticationError;
    if (statusCode == 403) return ApiErrorType.authorizationError;
    if (statusCode == 400) return ApiErrorType.validationError;
    if (statusCode == 404) return ApiErrorType.notFoundError;
    if (statusCode == 409) return ApiErrorType.conflictError;
    if (statusCode >= 500) return ApiErrorType.serverError;
    return ApiErrorType.unknown;
  }

  @override
  Future<void> dispose() async {
    _dio.close();
  }
}

/// A very compact log interceptor for minimal noise
class CompactLogInterceptor extends Interceptor {
  final Logger logger;
  CompactLogInterceptor(this.logger);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    logger.i('🚀 [HTTP] ${options.method} ${options.path}');
    if (options.data != null) {
      logger.d('📦 [DATA] ${options.data}');
    }
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    logger.i('✅ [HTTP] ${response.statusCode} ${response.requestOptions.path}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    logger.e(
      '❌ [HTTP] ${err.response?.statusCode ?? 'ERROR'} ${err.requestOptions.path}: ${err.message}',
    );
    handler.next(err);
  }
}

extension RequestOptionsExtension on RequestOptions {
  RequestOptions copyWith({
    String? method,
    String? baseUrl,
    String? path,
    Map<String, dynamic>? queryParameters,
    dynamic data,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
  }) {
    return RequestOptions(
      method: method ?? this.method,
      baseUrl: baseUrl ?? this.baseUrl,
      path: path ?? this.path,
      queryParameters: queryParameters ?? this.queryParameters,
      data: data ?? this.data,
      headers: headers ?? this.headers,
      extra: extra ?? this.extra,
    );
  }
}
