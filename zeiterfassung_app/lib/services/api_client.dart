import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'token_manager.dart';
import '../config/service_locator.dart';
import '../config/api_config.dart';
import '../config/environment_config.dart';
import '../models/api_exception.dart';
import 'dart:io';

/// HTTP-Client für REST-API-Kommunikation mit JWT-Authentifizierung
/// Implementiert moderne REST-API-Standards mit Interceptors und Error-Handling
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
       _dio = Dio(BaseOptions(
         baseUrl: baseUrl,
         connectTimeout: ApiConfig.connectTimeout,
         receiveTimeout: ApiConfig.receiveTimeout,
         sendTimeout: ApiConfig.sendTimeout,
         headers: ApiHeaders.defaultHeaders,
         // Zusätzliche Konfiguration für REST-API
         validateStatus: (status) {
           // Akzeptiere alle Status-Codes für eigene Error-Behandlung
           return status != null && status < 500;
         },
         followRedirects: false,
         maxRedirects: 0,
       )) {
    _setupInterceptors();
    _logger.i('ApiClient initialisiert mit Base-URL: $baseUrl');
  }

  /// Setup von Dio-Interceptors für JWT-Authentifizierung und Logging
  void _setupInterceptors() {
    _logger.d('ApiClient._setupInterceptors() - Konfiguriere Interceptors');
    
    // 1. Request Interceptor für automatische Header-Injection
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        await _handleRequest(options, handler);
      },
      onResponse: (response, handler) async {
        await _handleResponse(response, handler);
      },
      onError: (error, handler) async {
        await _handleError(error, handler);
      },
    ));
    
    // 2. Logging Interceptor (nur in Development)
    if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
      _dio.interceptors.add(LogInterceptor(
        requestBody: true,
        responseBody: true,
        requestHeader: true,
        responseHeader: false,
        error: true,
        logPrint: (obj) => _logger.d('[HTTP] $obj'),
      ));
    }
    
    _logger.i('Interceptors erfolgreich konfiguriert');
  }

  /// Behandelt ausgehende Requests mit JWT-Token-Injection und Validierung
  Future<void> _handleRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      _logger.d('Request: ${options.method} ${options.path}');
      
      // Content-Type und Accept Headers automatisch setzen
      options.headers[ApiHeaders.contentType] = ApiHeaders.applicationJson;
      options.headers[ApiHeaders.accept] = ApiHeaders.applicationJson;
      
      // JWT-Token validieren und hinzufügen
      await _injectJwtToken(options);
      
      handler.next(options);
    } catch (e) {
      _logger.e('Fehler beim Request-Handling: $e');
      handler.reject(DioException(
        requestOptions: options,
        error: 'Request-Verarbeitung fehlgeschlagen: $e',
        type: DioExceptionType.unknown,
      ));
    }
  }

  /// Injiziert JWT-Token nach Validierung in Request-Headers
  Future<void> _injectJwtToken(RequestOptions options) async {
    try {
      // Token-Validierung vor jedem Request
      final validationResult = await _tokenManager.validateToken();
      
      if (validationResult.isValid) {
        final token = await _tokenManager.getToken();
        if (token != null) {
          options.headers[ApiHeaders.authorization] = '${ApiHeaders.bearerPrefix}$token';
          _logger.d('Gültiges JWT-Token zu Request hinzugefügt');
        }
      } else if (validationResult.isExpired) {
        _logger.w('Token ist abgelaufen - automatisches Logout wird durchgeführt');
        await _tokenManager.performAutomaticLogout(
          reason: 'Token vor Request-Ausführung abgelaufen',
          notifyUser: true,
        );
        throw DioException(
          requestOptions: options,
          error: 'JWT-Token ist abgelaufen',
          type: DioExceptionType.cancel,
          response: Response(
            requestOptions: options,
            statusCode: ApiStatusCodes.unauthorized,
            data: {'message': 'Token ist abgelaufen'},
          ),
        );
      } else {
        _logger.w('Ungültiges Token erkannt - Request ohne Authentifizierung');
        // Für öffentliche Endpoints (login, verify) ist kein Token erforderlich
        if (_requiresAuthentication(options.path)) {
          await _tokenManager.performAutomaticLogout(
            reason: 'Ungültiges Token erkannt',
            notifyUser: true,
          );
          throw DioException(
            requestOptions: options,
            error: 'Ungültiges JWT-Token',
            type: DioExceptionType.cancel,
            response: Response(
              requestOptions: options,
              statusCode: ApiStatusCodes.unauthorized,
              data: {'message': 'Ungültiges Token'},
            ),
          );
        }
      }
    } catch (e) {
      if (e is DioException) rethrow;
      _logger.e('Fehler bei JWT-Token-Injection: $e');
      // Bei unerwarteten Fehlern Request ohne Token fortsetzen
    }
  }

  /// Prüft ob ein Endpoint Authentifizierung erfordert
  bool _requiresAuthentication(String path) {
    // Öffentliche Endpoints die keine Authentifizierung benötigen
    final publicEndpoints = [
      ApiEndpoints.login,
      ApiEndpoints.verify,
      ApiEndpoints.setPassword,
    ];
    
    return !publicEndpoints.any((endpoint) => path.endsWith(endpoint));
  }

  /// Behandelt eingehende Responses
  Future<void> _handleResponse(Response response, ResponseInterceptorHandler handler) async {
    try {
      _logger.d('Response: ${response.statusCode} ${response.requestOptions.path}');
      handler.next(response);
    } catch (e) {
      _logger.e('Fehler beim Response-Handling: $e');
      handler.next(response);
    }
  }

  /// Behandelt HTTP-Errors mit automatischem Logout und Retry-Logic
  Future<void> _handleError(DioException error, ErrorInterceptorHandler handler) async {
    try {
      final statusCode = error.response?.statusCode;
      final path = error.requestOptions.path;
      
      _logger.w('HTTP-Error: $statusCode $path');
      
      // 401 Unauthorized - Token abgelaufen oder ungültig
      if (statusCode == ApiStatusCodes.unauthorized) {
        await _handle401Unauthorized(error, handler);
        return;
      }
      
      // 403 Forbidden - Unzureichende Berechtigung
      if (statusCode == ApiStatusCodes.forbidden) {
        _logger.w('403 Forbidden - Unzureichende Berechtigung für: $path');
        // Keine automatische Aktion - Fehler an UI weiterleiten
      }
      
      // 5xx Server-Errors - Retry-Logic implementieren
      if (statusCode != null && statusCode >= 500) {
        final retryAttempt = await _handleServerError(error, handler);
        if (retryAttempt) return; // Retry wurde durchgeführt
      }
      
      handler.next(error);
    } catch (e) {
      _logger.e('Fehler beim Error-Handling: $e');
      handler.next(error);
    }
  }

  /// Behandelt 401 Unauthorized Responses mit automatischem Logout
  Future<void> _handle401Unauthorized(DioException error, ErrorInterceptorHandler handler) async {
    final path = error.requestOptions.path;
    
    // Prüfe ob es sich um einen Login-Request handelt
    if (path.contains(ApiEndpoints.login)) {
      _logger.d('401 bei Login-Request - Ungültige Anmeldedaten');
      handler.next(error);
      return;
    }
    
    // Für alle anderen Endpoints: Automatisches Logout
    _logger.w('401 Unauthorized - Führe automatisches Logout durch');
    await _tokenManager.performAutomaticLogout(
      reason: 'Session abgelaufen (401 Unauthorized)',
      notifyUser: true,
    );
    
    // Fehler mit angepasster Nachricht weiterleiten
    final modifiedError = DioException(
      requestOptions: error.requestOptions,
      error: 'Authentifizierung fehlgeschlagen - bitte erneut anmelden',
      type: error.type,
      response: error.response,
    );
    
    handler.next(modifiedError);
  }

  /// Behandelt Server-Errors (5xx) mit Retry-Logic
  Future<bool> _handleServerError(DioException error, ErrorInterceptorHandler handler) async {
    final retryCount = error.requestOptions.extra['retryCount'] as int? ?? 0;
    final maxRetries = ApiConfig.maxRetries;
    
    if (retryCount < maxRetries) {
      _logger.i('Server-Error ${error.response?.statusCode} - Retry ${retryCount + 1}/$maxRetries');
      
      // Exponential Backoff: 2^retryCount * retryDelay
      final delay = Duration(
        milliseconds: ApiConfig.retryDelay.inMilliseconds * (1 << retryCount),
      );
      
      await Future.delayed(delay);
      
      // Request mit erhöhtem Retry-Counter wiederholen
      final retryOptions = error.requestOptions.copyWith();
      retryOptions.extra['retryCount'] = retryCount + 1;
      
      try {
        final response = await _dio.fetch(retryOptions);
        handler.resolve(response);
        return true; // Retry erfolgreich
      } catch (retryError) {
        if (retryError is DioException) {
          // Wenn Retry auch fehlschlägt, original Error weiterleiten
          handler.next(error);
        } else {
          handler.next(DioException(
            requestOptions: error.requestOptions,
            error: retryError,
            type: DioExceptionType.unknown,
          ));
        }
        return true; // Retry wurde versucht
      }
    }
    
    _logger.w('Max Retries ($maxRetries) erreicht für ${error.requestOptions.path}');
    return false; // Keine weiteren Retries
  }

  /// Konvertiert DioException zu strukturierter ApiException für UI-Handling
  ApiException _mapDioExceptionToApiException(DioException dioError) {
    final statusCode = dioError.response?.statusCode;
    final path = dioError.requestOptions.path;
    final method = dioError.requestOptions.method;
    
    _logger.e('Mapping DioException: $statusCode $method $path');
    
    // Netzwerk-spezifische Fehler
    switch (dioError.type) {
      case DioExceptionType.connectionTimeout:
        return ApiException(
          message: 'Verbindung zum Server konnte nicht hergestellt werden (Timeout)',
          statusCode: null,
          errorType: ApiErrorType.networkError,
          originalError: dioError,
        );
      
      case DioExceptionType.sendTimeout:
        return ApiException(
          message: 'Anfrage konnte nicht gesendet werden (Timeout)',
          statusCode: null,
          errorType: ApiErrorType.networkError,
          originalError: dioError,
        );
      
      case DioExceptionType.receiveTimeout:
        return ApiException(
          message: 'Server-Antwort dauert zu lange (Timeout)',
          statusCode: null,
          errorType: ApiErrorType.networkError,
          originalError: dioError,
        );
      
      case DioExceptionType.connectionError:
        return _mapConnectionError(dioError);
      
      case DioExceptionType.badResponse:
        return _mapHttpStatusError(dioError);
      
      case DioExceptionType.cancel:
        return ApiException(
          message: 'Anfrage wurde abgebrochen',
          statusCode: null,
          errorType: ApiErrorType.cancelled,
          originalError: dioError,
        );
      
      case DioExceptionType.unknown:
      default:
        return _mapUnknownError(dioError);
    }
  }

  /// Behandelt Verbindungsfehler (Netzwerk, DNS, etc.)
  ApiException _mapConnectionError(DioException dioError) {
    final error = dioError.error;
    
    if (error is SocketException) {
      if (error.osError?.errorCode == 7) {
        // No address associated with hostname
        return ApiException(
          message: 'Server nicht erreichbar - bitte Internetverbindung prüfen',
          statusCode: null,
          errorType: ApiErrorType.networkError,
          originalError: dioError,
        );
      } else if (error.osError?.errorCode == 61) {
        // Connection refused
        return ApiException(
          message: 'Server ist nicht verfügbar - bitte später versuchen',
          statusCode: null,
          errorType: ApiErrorType.serverUnavailable,
          originalError: dioError,
        );
      }
    }
    
    return ApiException(
      message: 'Netzwerkfehler - bitte Verbindung prüfen',
      statusCode: null,
      errorType: ApiErrorType.networkError,
      originalError: dioError,
    );
  }

  /// Behandelt HTTP-Status-Code-basierte Fehler
  ApiException _mapHttpStatusError(DioException dioError) {
    final statusCode = dioError.response?.statusCode;
    final responseData = dioError.response?.data;
    
    // Versuche Server-Fehlermeldung zu extrahieren
    String? serverMessage;
    if (responseData is Map<String, dynamic>) {
      serverMessage = responseData['message'] as String? ?? 
                     responseData['error'] as String? ??
                     responseData['errorMessage'] as String?;
    }
    
    switch (statusCode) {
      case ApiStatusCodes.badRequest:
        return ApiException(
          message: serverMessage ?? 'Ungültige Anfrage - bitte Eingaben prüfen',
          statusCode: statusCode,
          errorType: ApiErrorType.validationError,
          originalError: dioError,
          validationErrors: _extractValidationErrors(responseData),
        );
      
      case ApiStatusCodes.unauthorized:
        return ApiException(
          message: serverMessage ?? 'Authentifizierung fehlgeschlagen',
          statusCode: statusCode,
          errorType: ApiErrorType.authenticationError,
          originalError: dioError,
        );
      
      case ApiStatusCodes.forbidden:
        return ApiException(
          message: serverMessage ?? 'Keine Berechtigung für diese Aktion',
          statusCode: statusCode,
          errorType: ApiErrorType.authorizationError,
          originalError: dioError,
        );
      
      case ApiStatusCodes.notFound:
        return ApiException(
          message: serverMessage ?? 'Angeforderte Ressource nicht gefunden',
          statusCode: statusCode,
          errorType: ApiErrorType.notFoundError,
          originalError: dioError,
        );
      
      case ApiStatusCodes.conflict:
        return ApiException(
          message: serverMessage ?? 'Konflikt - Ressource bereits vorhanden',
          statusCode: statusCode,
          errorType: ApiErrorType.conflictError,
          originalError: dioError,
        );
      
      case ApiStatusCodes.unprocessableEntity:
        return ApiException(
          message: serverMessage ?? 'Daten konnten nicht verarbeitet werden',
          statusCode: statusCode,
          errorType: ApiErrorType.validationError,
          originalError: dioError,
          validationErrors: _extractValidationErrors(responseData),
        );
      
      case ApiStatusCodes.internalServerError:
        return ApiException(
          message: 'Server-Fehler - bitte später versuchen',
          statusCode: statusCode,
          errorType: ApiErrorType.serverError,
          originalError: dioError,
        );
      
      case ApiStatusCodes.badGateway:
      case ApiStatusCodes.serviceUnavailable:
      case ApiStatusCodes.gatewayTimeout:
        return ApiException(
          message: 'Service temporär nicht verfügbar - bitte später versuchen',
          statusCode: statusCode,
          errorType: ApiErrorType.serverUnavailable,
          originalError: dioError,
        );
      
      default:
        return ApiException(
          message: serverMessage ?? 'Unbekannter Server-Fehler (HTTP $statusCode)',
          statusCode: statusCode,
          errorType: ApiErrorType.serverError,
          originalError: dioError,
        );
    }
  }

  /// Behandelt unbekannte Fehler
  ApiException _mapUnknownError(DioException dioError) {
    final error = dioError.error;
    
    if (error is FormatException) {
      return ApiException(
        message: 'Server-Antwort konnte nicht verarbeitet werden',
        statusCode: dioError.response?.statusCode,
        errorType: ApiErrorType.parseError,
        originalError: dioError,
      );
    }
    
    return ApiException(
      message: 'Unerwarteter Fehler: ${error?.toString() ?? 'Unbekannt'}',
      statusCode: dioError.response?.statusCode,
      errorType: ApiErrorType.unknown,
      originalError: dioError,
    );
  }

  /// Extrahiert Validierungsfehler aus Server-Response
  Map<String, List<String>>? _extractValidationErrors(dynamic responseData) {
    if (responseData is! Map<String, dynamic>) return null;
    
    // ASP.NET Core Validation Error Format
    if (responseData.containsKey('errors')) {
      final errors = responseData['errors'];
      if (errors is Map<String, dynamic>) {
        final validationErrors = <String, List<String>>{};
        
        errors.forEach((field, messages) {
          if (messages is List) {
            validationErrors[field] = messages.cast<String>();
          } else if (messages is String) {
            validationErrors[field] = [messages];
          }
        });
        
        return validationErrors.isNotEmpty ? validationErrors : null;
      }
    }
    
    // Fallback für einfache Fehlermeldungen
    if (responseData.containsKey('message')) {
      return {
        'general': [responseData['message'] as String]
      };
    }
    
    return null;
  }

  /// Erweiterte Logging-Funktionalität für Debugging
  void _logRequestDetails(RequestOptions options) {
    if (!EnvironmentConfig.apiConfig.enableNetworkLogging) return;
    
    _logger.d('=== REQUEST DETAILS ===');
    _logger.d('Method: ${options.method}');
    _logger.d('URL: ${options.baseUrl}${options.path}');
    _logger.d('Headers: ${options.headers}');
    
    if (options.queryParameters.isNotEmpty) {
      _logger.d('Query Parameters: ${options.queryParameters}');
    }
    
    if (options.data != null) {
      _logger.d('Request Body: ${options.data}');
    }
    
    _logger.d('Timeout: Connect=${options.connectTimeout}, Receive=${options.receiveTimeout}');
    _logger.d('========================');
  }

  /// Erweiterte Response-Logging
  void _logResponseDetails(Response response) {
    if (!EnvironmentConfig.apiConfig.enableNetworkLogging) return;
    
    // Nur bei Fehlern loggen (Status >= 400)
    if (response.statusCode != null && response.statusCode! >= 400) {
      _logger.w('=== API ERROR ===');
      _logger.w('Status: ${response.statusCode} ${response.statusMessage}');
      _logger.w('URL: ${response.requestOptions.baseUrl}${response.requestOptions.path}');
      
      if (response.data != null) {
        _logger.w('Error Response: ${response.data}');
      }
    }
    // Erfolgreiche Requests werden nicht mehr geloggt
  }



  /// Deserialisiert Response-Daten mit Typ-Validierung und Error-Handling
  T _deserializeResponse<T>(
    Response response,
    T Function(Map<String, dynamic>) responseType,
  ) {
    try {
      // Response-Daten validieren
      final responseData = response.data;
      
      // Status-Code validieren
      if (response.statusCode == null || response.statusCode! < 200 || response.statusCode! >= 300) {
        // Versuche Server-Fehlermeldung zu extrahieren
        String? serverMessage;
        if (responseData is Map<String, dynamic>) {
          serverMessage = responseData['message'] as String? ?? 
                         responseData['error'] as String? ??
                         responseData['errorMessage'] as String?;
        }
        
        // Bestimme den Error-Typ basierend auf Status-Code
        final errorType = _getErrorTypeFromStatusCode(response.statusCode);
        
        throw ApiException(
          message: serverMessage ?? 'Unerwarteter Status-Code: ${response.statusCode}',
          statusCode: response.statusCode,
          errorType: errorType,
        );
      }
      
      if (responseData == null) {
        throw ApiException(
          message: 'Leere Server-Antwort erhalten',
          statusCode: response.statusCode,
          errorType: ApiErrorType.parseError,
        );
      }
      
      // JSON-Format validieren
      if (responseData is! Map<String, dynamic>) {
        throw ApiException(
          message: 'Server-Antwort ist kein gültiges JSON-Objekt',
          statusCode: response.statusCode,
          errorType: ApiErrorType.parseError,
        );
      }
      
      // ASP.NET API Response-Format prüfen
      if (responseData.containsKey('success')) {
        final success = responseData['success'] as bool?;
        if (success == false) {
          // Server meldet Fehler trotz 2xx Status-Code
          final message = responseData['message'] as String? ?? 
                         responseData['errorMessage'] as String? ?? 
                         'Server-Fehler';
          
          throw ApiException(
            message: message,
            statusCode: response.statusCode,
            errorType: ApiErrorType.serverError,
          );
        }
        
        // Erfolgreiche Response - Daten aus 'data' Feld extrahieren
        final data = responseData['data'];
        if (data is Map<String, dynamic>) {
          return responseType(data);
        } else {
          // Fallback: Gesamte Response verwenden
          return responseType(responseData);
        }
      } else {
        // Direkte Response ohne Wrapper
        return responseType(responseData);
      }
      
    } catch (e) {
      if (e is ApiException) rethrow;
      
      _logger.e('Fehler bei Response-Deserialisierung: $e');
      throw ApiException(
        message: 'Response konnte nicht verarbeitet werden: $e',
        statusCode: response.statusCode,
        errorType: ApiErrorType.parseError,
      );
    }
  }

  /// Bestimmt den Error-Typ basierend auf HTTP Status-Code
  ApiErrorType _getErrorTypeFromStatusCode(int? statusCode) {
    switch (statusCode) {
      case 400:
        return ApiErrorType.validationError;
      case 401:
        return ApiErrorType.authenticationError;
      case 403:
        return ApiErrorType.authorizationError;
      case 404:
        return ApiErrorType.notFoundError;
      case 409:
        return ApiErrorType.conflictError;
      case 422:
        return ApiErrorType.validationError;
      case 500:
        return ApiErrorType.serverError;
      case 502:
      case 503:
      case 504:
        return ApiErrorType.serverUnavailable;
      default:
        return ApiErrorType.serverError;
    }
  }



  /// POST-Request mit typisierter Response und automatischer JSON-Serialisierung
  Future<T> post<T>(
    String path, {
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      _logger.d('POST Request: $path');
      
      // Request-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logRequestDetails(RequestOptions(
          method: 'POST',
          baseUrl: _dio.options.baseUrl,
          path: path,
          data: data,
          queryParameters: queryParameters ?? {},
        ));
      }
      
      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      
      // Response-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logResponseDetails(response);
      }
      
      // Response-Validierung und Deserialisierung
      return _deserializeResponse<T>(response, responseType);
      
    } on DioException catch (e) {
      _logger.e('POST Request failed: ${e.requestOptions.path} - ${e.message}');
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      _logger.e('Unexpected error in POST request: $e');
      throw ApiException(
        message: 'Unerwarteter Fehler bei POST-Request: $e',
        errorType: ApiErrorType.unknown,
      );
    }
  }

  /// GET-Request mit typisierter Response und Query-Parameter-Unterstützung
  Future<T> get<T>(
    String path, {
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      _logger.d('GET Request: $path');
      
      // Request-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logRequestDetails(RequestOptions(
          method: 'GET',
          baseUrl: _dio.options.baseUrl,
          path: path,
          queryParameters: queryParameters ?? {},
        ));
      }
      
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
      );
      
      // Response-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logResponseDetails(response);
      }
      
      // Response-Validierung und Deserialisierung
      return _deserializeResponse<T>(response, responseType);
      
    } on DioException catch (e) {
      _logger.e('GET Request failed: ${e.requestOptions.path} - ${e.message}');
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      _logger.e('Unexpected error in GET request: $e');
      throw ApiException(
        message: 'Unerwarteter Fehler bei GET-Request: $e',
        errorType: ApiErrorType.unknown,
      );
    }
  }

  /// PUT-Request mit typisierter Response für Update-Operationen
  Future<T> put<T>(
    String path, {
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      _logger.d('PUT Request: $path');
      
      // Request-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logRequestDetails(RequestOptions(
          method: 'PUT',
          baseUrl: _dio.options.baseUrl,
          path: path,
          data: data,
          queryParameters: queryParameters ?? {},
        ));
      }
      
      final response = await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      
      // Response-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logResponseDetails(response);
      }
      
      // Response-Validierung und Deserialisierung
      return _deserializeResponse<T>(response, responseType);
      
    } on DioException catch (e) {
      _logger.e('PUT Request failed: ${e.requestOptions.path} - ${e.message}');
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      _logger.e('Unexpected error in PUT request: $e');
      throw ApiException(
        message: 'Unerwarteter Fehler bei PUT-Request: $e',
        errorType: ApiErrorType.unknown,
      );
    }
  }

  /// DELETE-Request für Lösch-Operationen
  Future<void> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      _logger.d('DELETE Request: $path');
      
      // Request-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logRequestDetails(RequestOptions(
          method: 'DELETE',
          baseUrl: _dio.options.baseUrl,
          path: path,
          queryParameters: queryParameters ?? {},
        ));
      }
      
      final response = await _dio.delete(
        path,
        queryParameters: queryParameters,
      );
      
      // Response-Details loggen
      if (EnvironmentConfig.apiConfig.enableNetworkLogging) {
        _logResponseDetails(response);
      }
      
      // Erfolgreiche DELETE-Requests haben normalerweise 204 No Content
      if (response.statusCode != 204 && response.statusCode != 200) {
        _logger.w('Unerwarteter Status-Code für DELETE: ${response.statusCode}');
      }
      
    } on DioException catch (e) {
      _logger.e('DELETE Request failed: ${e.requestOptions.path} - ${e.message}');
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      _logger.e('Unexpected error in DELETE request: $e');
      throw ApiException(
        message: 'Unerwarteter Fehler bei DELETE-Request: $e',
        errorType: ApiErrorType.unknown,
      );
    }
  }

  /// DELETE-Request mit typisierter Response (für APIs die Daten zurückgeben)
  Future<T> deleteWithResponse<T>(
    String path, {
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      _logger.d('DELETE Request with Response: $path');
      
      final response = await _dio.delete(
        path,
        queryParameters: queryParameters,
      );
      
      // Response-Validierung und Deserialisierung
      return _deserializeResponse<T>(response, responseType);
      
    } on DioException catch (e) {
      _logger.e('DELETE Request with Response failed: ${e.requestOptions.path} - ${e.message}');
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      _logger.e('Unexpected error in DELETE request with response: $e');
      throw ApiException(
        message: 'Unerwarteter Fehler bei DELETE-Request: $e',
        errorType: ApiErrorType.unknown,
      );
    }
  }

  /// PATCH-Request für partielle Updates
  Future<T> patch<T>(
    String path, {
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) responseType,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      _logger.d('PATCH Request: $path');
      
      final response = await _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      
      return _deserializeResponse<T>(response, responseType);
      
    } on DioException catch (e) {
      _logger.e('PATCH Request failed: ${e.requestOptions.path} - ${e.message}');
      throw _mapDioExceptionToApiException(e);
    } catch (e) {
      _logger.e('Unexpected error in PATCH request: $e');
      throw ApiException(
        message: 'Unerwarteter Fehler bei PATCH-Request: $e',
        errorType: ApiErrorType.unknown,
      );
    }
  }

  @override
  Future<void> dispose() async {
    _logger.d('ApiClient disposed');
    _dio.close();
  }
}



/// Extension für RequestOptions um copyWith-Funktionalität hinzuzufügen
extension RequestOptionsExtension on RequestOptions {
  RequestOptions copyWith({
    String? method,
    String? baseUrl,
    String? path,
    Map<String, dynamic>? queryParameters,
    dynamic data,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
  }) {
    return RequestOptions(
      method: method ?? this.method,
      baseUrl: baseUrl ?? this.baseUrl,
      path: path ?? this.path,
      queryParameters: queryParameters ?? this.queryParameters,
      data: data ?? this.data,
      headers: headers ?? this.headers,
      extra: extra ?? this.extra,
      connectTimeout: connectTimeout ?? this.connectTimeout,
      receiveTimeout: receiveTimeout ?? this.receiveTimeout,
      sendTimeout: sendTimeout ?? this.sendTimeout,
    );
  }
}
