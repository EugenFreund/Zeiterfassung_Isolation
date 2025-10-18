# Design Document

## Overview

Das Design beschreibt die Migration der Flutter-App von n8n-Webhook-basierten Backend-Calls zu einer modernen REST-API-Integration mit der ASP.NET Core Web API. Die Migration fokussiert sich auf die Implementierung von JWT-basierter Authentifizierung, typisierte HTTP-Clients und die Anpassung der Flutter-Services an REST-Standards, ohne die veralteten n8n-Workflow-Strukturen zu übernehmen.

## Architecture

### Current State (n8n-based)
```
┌─────────────────┐    HTTP POST     ┌─────────────────┐    SQL Queries    ┌─────────────────┐
│   Flutter App   │ ──────────────► │   n8n Webhooks  │ ──────────────► │   PostgreSQL    │
│                 │   JSON Payload   │                 │                  │                 │
└─────────────────┘                  └─────────────────┘                  └─────────────────┘
```

### Target State (ASP.NET REST API)
```
┌─────────────────┐    REST + JWT    ┌─────────────────┐    EF Core ORM    ┌─────────────────┐
│   Flutter App   │ ──────────────► │  ASP.NET API    │ ──────────────► │   PostgreSQL    │
│                 │   JSON + Auth    │                 │                  │                 │
└─────────────────┘                  └─────────────────┘                  └─────────────────┘
```

### Technology Stack Migration

#### Flutter App Changes
- **HTTP Client:** Dio Package mit Interceptors für JWT-Token
- **Authentication:** JWT Token Storage mit Flutter Secure Storage
- **Models:** Erweiterte Dart-Models für ASP.NET API-Responses
- **Services:** Refactored Services für REST-Endpoints

#### Backend Changes
- **From:** n8n Webhooks mit direkten SQL-Queries
- **To:** ASP.NET Core Web API mit Entity Framework Core

## API Endpoint Mapping

### Authentication Endpoints

#### n8n Webhooks → ASP.NET REST API

| n8n Webhook | ASP.NET Endpoint | Method | Changes |
|-------------|------------------|--------|---------|
| `/webhook/auth/verify` | `/api/v1/auth/verify` | POST | JWT Response statt einfacher Success |
| `/webhook/auth/login` | `/api/v1/auth/login` | POST | JWT Token + User Profile Response |
| `/webhook/auth/set-password` | `/api/v1/auth/set-password` | POST | Standardisierte ApiResponse Wrapper |

#### Request/Response Format Changes

**n8n Verify Request:**
```json
{
  "firstName": "Max",
  "lastName": "Mustermann",
  "initialPassword": "temp123"
}
```

**ASP.NET Verify Request:**
```json
{
  "firstName": "Max",
  "lastName": "Mustermann", 
  "initialPassword": "temp123"
}
```

**n8n Verify Response:**
```json
{
  "success": true,
  "userId": "123",
  "firstName": "Max",
  "lastName": "Mustermann"
}
```

**ASP.NET Verify Response:**
```json
{
  "success": true,
  "message": "Benutzer erfolgreich verifiziert",
  "data": {
    "userId": "123e4567-e89b-12d3-a456-426614174000"
  }
}
```

**ASP.NET Login Response (NEW):**
```json
{
  "success": true,
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "userId": "123e4567-e89b-12d3-a456-426614174000",
  "vorname": "Max",
  "nachname": "Mustermann",
  "rolle": "user",
  "isAdmin": false,
  "expiresAt": "2024-01-15T16:00:00Z",
  "message": "Login erfolgreich"
}
```

### Time Entry Endpoints

| n8n Webhook | ASP.NET Endpoint | Method | Changes |
|-------------|------------------|--------|---------|
| `/webhook/timeentry` | `/api/v1/timeentries` | POST | JWT Auth + Validation |
| `/webhook/get-timeentries` | `/api/v1/timeentries` | GET | Query Parameters + JWT Auth |
| N/A | `/api/v1/timeentries/{id}` | GET | New: Get specific entry |
| N/A | `/api/v1/timeentries/last` | GET | New: Get last entry |
| N/A | `/api/v1/timeentries/statistics` | GET | New: Get statistics |

#### Time Entry Request Format Changes

**n8n TimeEntry Request:**
```json
{
  "timestamp": "2024-01-15T08:00:00Z",
  "aktion": "start",
  "lat": "52.520008",
  "lon": "13.404954",
  "user_id": "123"
}
```

**ASP.NET TimeEntry Request:**
```json
{
  "entryType": "start",
  "timestamp": "2024-01-15T08:00:00Z",
  "notes": "Arbeitsbeginn",
  "locationInfo": {
    "latitude": 52.520008,
    "longitude": 13.404954,
    "accuracy": 5.0
  },
  "deviceInfo": "iPhone 15 Pro"
}
```

### Admin Endpoints

| n8n Webhook | ASP.NET Endpoint | Method | Changes |
|-------------|------------------|--------|---------|
| `/webhook/admin/users` | `/api/v1/admin/users` | GET | JWT Auth + Role Check |
| `/webhook/admin/create-user` | `/api/v1/admin/users` | POST | JWT Auth + Validation |
| `/webhook/admin/reset-password` | `/api/v1/admin/users/{id}/reset-password` | POST | RESTful URL Structure |

## Flutter Service Refactoring

### AuthService Changes

#### Current Implementation (n8n-based)
```dart
class AuthService {
  final NetworkService _networkService;
  
  Future<AuthResponse> verifyUser(AuthRequest request) async {
    // Direct webhook call
    final response = await _networkService.verifyUser(request);
    return response;
  }
}
```

#### New Implementation (REST-based)
```dart
class AuthService {
  final ApiClient _apiClient;
  final TokenManager _tokenManager;
  
  Future<LoginResponse> login(LoginRequest request) async {
    final response = await _apiClient.post<LoginResponse>(
      '/auth/login',
      data: request.toJson(),
      responseType: LoginResponse.fromJson,
    );
    
    // Store JWT token
    await _tokenManager.saveToken(response.token);
    return response;
  }
  
  Future<void> logout() async {
    await _tokenManager.clearToken();
  }
}
```

### HTTP Client Architecture

#### New ApiClient Implementation
```dart
class ApiClient {
  final Dio _dio;
  final TokenManager _tokenManager;
  
  ApiClient({required String baseUrl, required TokenManager tokenManager})
      : _tokenManager = tokenManager,
        _dio = Dio(BaseOptions(baseUrl: baseUrl)) {
    _setupInterceptors();
  }
  
  void _setupInterceptors() {
    // JWT Token Interceptor
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _tokenManager.getToken();
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        options.headers['Content-Type'] = 'application/json';
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          // Token expired, redirect to login
          await _tokenManager.clearToken();
          // Trigger app-wide logout
        }
        handler.next(error);
      },
    ));
    
    // Logging Interceptor
    _dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
    ));
  }
  
  Future<T> post<T>(
    String path, {
    required Map<String, dynamic> data,
    required T Function(Map<String, dynamic>) responseType,
  }) async {
    try {
      final response = await _dio.post(path, data: data);
      return responseType(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }
  
  AuthException _handleDioError(DioException e) {
    switch (e.response?.statusCode) {
      case 400:
        return AuthException(AuthErrorType.invalidCredentials, 
            e.response?.data['message'] ?? 'Ungültige Anfrage');
      case 401:
        return AuthException(AuthErrorType.invalidCredentials, 
            'Authentifizierung fehlgeschlagen');
      case 403:
        return AuthException(AuthErrorType.insufficientPermissions, 
            'Keine Berechtigung');
      case 404:
        return AuthException(AuthErrorType.userNotFound, 
            'Ressource nicht gefunden');
      case 500:
        return AuthException(AuthErrorType.serverError, 
            'Server-Fehler');
      default:
        return AuthException(AuthErrorType.networkError, 
            'Netzwerk-Fehler');
    }
  }
}
```

### Token Management

#### TokenManager Implementation
```dart
class TokenManager {
  final FlutterSecureStorage _secureStorage;
  static const String _tokenKey = 'jwt_token';
  static const String _expiryKey = 'token_expiry';
  
  TokenManager() : _secureStorage = const FlutterSecureStorage();
  
  Future<void> saveToken(String token) async {
    // Decode JWT to get expiry
    final payload = _decodeJwtPayload(token);
    final expiry = DateTime.fromMillisecondsSinceEpoch(
      payload['exp'] * 1000,
    );
    
    await _secureStorage.write(key: _tokenKey, value: token);
    await _secureStorage.write(key: _expiryKey, value: expiry.toIso8601String());
  }
  
  Future<String?> getToken() async {
    final token = await _secureStorage.read(key: _tokenKey);
    if (token == null) return null;
    
    // Check if token is expired
    final expiryStr = await _secureStorage.read(key: _expiryKey);
    if (expiryStr != null) {
      final expiry = DateTime.parse(expiryStr);
      if (DateTime.now().isAfter(expiry)) {
        await clearToken();
        return null;
      }
    }
    
    return token;
  }
  
  Future<void> clearToken() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _expiryKey);
  }
  
  Map<String, dynamic> _decodeJwtPayload(String token) {
    final parts = token.split('.');
    final payload = parts[1];
    final normalized = base64Url.normalize(payload);
    final decoded = utf8.decode(base64Url.decode(normalized));
    return json.decode(decoded);
  }
}
```

## Data Model Updates

### Enhanced Flutter Models

#### Updated AuthResponse Model
```dart
class LoginResponse {
  final bool success;
  final String token;
  final String userId;
  final String vorname;
  final String nachname;
  final String rolle;
  final bool isAdmin;
  final DateTime expiresAt;
  final String message;
  
  LoginResponse({
    required this.success,
    required this.token,
    required this.userId,
    required this.vorname,
    required this.nachname,
    required this.rolle,
    required this.isAdmin,
    required this.expiresAt,
    required this.message,
  });
  
  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      success: json['success'] as bool,
      token: json['token'] as String,
      userId: json['userId'] as String,
      vorname: json['vorname'] as String,
      nachname: json['nachname'] as String,
      rolle: json['rolle'] as String,
      isAdmin: json['isAdmin'] as bool,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      message: json['message'] as String,
    );
  }
}
```

#### Updated TimeEntry Models
```dart
class CreateTimeEntryRequest {
  final String entryType;
  final DateTime timestamp;
  final String? notes;
  final LocationInfo? locationInfo;
  final String? deviceInfo;
  
  CreateTimeEntryRequest({
    required this.entryType,
    required this.timestamp,
    this.notes,
    this.locationInfo,
    this.deviceInfo,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'entryType': entryType,
      'timestamp': timestamp.toIso8601String(),
      'notes': notes,
      'locationInfo': locationInfo?.toJson(),
      'deviceInfo': deviceInfo,
    };
  }
}

class TimeEntryResponse {
  final String id;
  final String entryType;
  final DateTime timestamp;
  final DateTime workDate;
  final String? notes;
  final LocationInfo? locationInfo;
  
  TimeEntryResponse({
    required this.id,
    required this.entryType,
    required this.timestamp,
    required this.workDate,
    this.notes,
    this.locationInfo,
  });
  
  factory TimeEntryResponse.fromJson(Map<String, dynamic> json) {
    return TimeEntryResponse(
      id: json['id'] as String,
      entryType: json['entryType'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      workDate: DateTime.parse(json['workDate'] as String),
      notes: json['notes'] as String?,
      locationInfo: json['locationInfo'] != null 
          ? LocationInfo.fromJson(json['locationInfo']) 
          : null,
    );
  }
}
```

## Configuration Management

### Environment-specific API Configuration

#### Development Configuration
```dart
class ApiConfig {
  static const String devBaseUrl = 'https://localhost:7001/api/v1';
  static const String prodBaseUrl = 'https://api.zeiterfassung.com/api/v1';
  
  static String get baseUrl {
    return kDebugMode ? devBaseUrl : prodBaseUrl;
  }
}
```

#### Service Registration
```dart
class ServiceLocator {
  static void setup() {
    final tokenManager = TokenManager();
    final apiClient = ApiClient(
      baseUrl: ApiConfig.baseUrl,
      tokenManager: tokenManager,
    );
    
    GetIt.instance.registerSingleton<TokenManager>(tokenManager);
    GetIt.instance.registerSingleton<ApiClient>(apiClient);
    GetIt.instance.registerSingleton<AuthService>(
      AuthService(apiClient: apiClient, tokenManager: tokenManager),
    );
    GetIt.instance.registerSingleton<TimeEntryService>(
      TimeEntryService(apiClient: apiClient),
    );
    GetIt.instance.registerSingleton<AdminService>(
      AdminService(apiClient: apiClient),
    );
  }
}
```

## Error Handling Strategy

### Unified Exception Handling
```dart
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;
  
  ApiException(this.message, {this.statusCode, this.errorCode});
  
  factory ApiException.fromResponse(Map<String, dynamic> response, int statusCode) {
    return ApiException(
      response['message'] ?? 'Unbekannter Fehler',
      statusCode: statusCode,
      errorCode: response['errorCode'],
    );
  }
}

// Convert to existing AuthException for compatibility
AuthException _convertToAuthException(ApiException e) {
  switch (e.statusCode) {
    case 400:
      return AuthException(AuthErrorType.invalidCredentials, e.message);
    case 401:
      return AuthException(AuthErrorType.invalidCredentials, e.message);
    case 403:
      return AuthException(AuthErrorType.insufficientPermissions, e.message);
    case 404:
      return AuthException(AuthErrorType.userNotFound, e.message);
    case 500:
      return AuthException(AuthErrorType.serverError, e.message);
    default:
      return AuthException(AuthErrorType.networkError, e.message);
  }
}
```

## Migration Strategy

### Phase 1: Infrastructure Setup
1. **Add Dependencies:** Dio, JWT decoder packages
2. **Create ApiClient:** HTTP client with JWT interceptors
3. **Implement TokenManager:** Secure token storage
4. **Update Models:** Add new response models for ASP.NET API

### Phase 2: Service Migration
1. **AuthService:** Migrate to JWT-based authentication
2. **TimeEntryService:** Update to REST endpoints
3. **AdminService:** Implement admin functionality with role checks

### Phase 3: UI Updates
1. **Update Error Handling:** Handle new error formats
2. **Token Expiry Handling:** Automatic logout on token expiry
3. **Loading States:** Update for new async patterns

### Phase 4: Testing & Deployment
1. **Integration Testing:** Test with ASP.NET API
2. **Environment Configuration:** Setup dev/prod API URLs
3. **Deployment:** Update deployment configuration

## Security Considerations

### JWT Token Security
- **Storage:** Flutter Secure Storage for token persistence
- **Expiry Handling:** Automatic token refresh or logout
- **Transport:** HTTPS only for all API calls

### API Security
- **Authentication:** Bearer token in Authorization header
- **Authorization:** Role-based access control
- **Input Validation:** Client-side validation + server-side validation

### Data Protection
- **Sensitive Data:** No sensitive data in logs
- **Local Storage:** Encrypted storage for user data
- **Network:** Certificate pinning for production