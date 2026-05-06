import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import '../config/app_logger.dart';
import '../config/environment_config.dart';

/// Utility-Klasse für lokales API-Testing
///
/// Bietet Methoden zum Testen aller API-Endpoints während der Entwicklung
class ApiTester {
  static final Logger _logger = AppLogger.create();
  static Dio? _dio;

  /// Initialisiert den API-Tester
  static void initialize() {
    if (_dio != null) return; // Bereits initialisiert

    _dio = Dio(
      BaseOptions(
        baseUrl: EnvironmentConfig.fullApiUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
    _logger.i('API-Tester initialisiert für: ${EnvironmentConfig.fullApiUrl}');
  }

  /// Gibt die Dio-Instanz zurück, initialisiert sie falls nötig
  static Dio get dio {
    if (_dio == null) initialize();
    return _dio!;
  }

  /// Testet die Basis-Konnektivität zur API
  static Future<TestResult> testConnection() async {
    _logger.i('Teste API-Verbindung...');

    try {
      final dio = Dio();
      dio.options.connectTimeout = const Duration(seconds: 5);
      dio.options.receiveTimeout = const Duration(seconds: 5);

      final response = await dio.get('${EnvironmentConfig.apiBaseUrl}/health');

      if (response.statusCode == 200) {
        _logger.i('✅ API-Verbindung erfolgreich');
        return TestResult.success('API ist erreichbar', response.data);
      } else {
        _logger.w('⚠️ API antwortet mit Status: ${response.statusCode}');
        return TestResult.warning(
          'Unerwarteter Status-Code',
          response.statusCode,
        );
      }
    } catch (e) {
      _logger.e('❌ API-Verbindung fehlgeschlagen: $e');
      return TestResult.error('Verbindung fehlgeschlagen', e.toString());
    }
  }

  /// Testet alle Authentication-Endpoints
  static Future<List<TestResult>> testAuthEndpoints() async {
    _logger.i('Teste Authentication-Endpoints...');

    final results = <TestResult>[];

    // Test 1: Verify User Endpoint
    try {
      final testData = {
        'firstName': 'Test',
        'lastName': 'User',
        'initialPassword': 'test123',
      };

      await dio.post('/auth/verify', data: testData);
      results.add(TestResult.success('Verify User Endpoint', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Verify User Endpoint', e.toString()));
    }

    // Test 2: Login Endpoint
    try {
      final testData = {
        'firstName': 'Test',
        'lastName': 'User',
        'password': 'test123',
      };

      await dio.post('/auth/login', data: testData);
      results.add(TestResult.success('Login Endpoint', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Login Endpoint', e.toString()));
    }

    // Test 3: Set Password Endpoint
    try {
      final testData = {
        'userId': 'test-user-id',
        'newPassword': 'newPassword123',
        'confirmPassword': 'newPassword123',
      };

      await dio.post('/auth/set-password', data: testData);
      results.add(TestResult.success('Set Password Endpoint', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Set Password Endpoint', e.toString()));
    }

    return results;
  }

  /// Testet alle TimeEntry-Endpoints
  static Future<List<TestResult>> testTimeEntryEndpoints() async {
    _logger.i('Teste TimeEntry-Endpoints...');

    final results = <TestResult>[];

    // Test 1: Create TimeEntry
    try {
      final testData = {
        'entryType': 'start',
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'notes': 'Test-Eintrag',
      };

      await dio.post('/timeentries', data: testData);
      results.add(TestResult.success('Create TimeEntry', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Create TimeEntry', e.toString()));
    }

    // Test 2: Get TimeEntries
    try {
      await dio.get('/timeentries');
      results.add(TestResult.success('Get TimeEntries', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Get TimeEntries', e.toString()));
    }

    // Test 3: Get Last TimeEntry
    try {
      await dio.get('/timeentries/last');
      results.add(TestResult.success('Get Last TimeEntry', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Get Last TimeEntry', e.toString()));
    }

    // Test 4: Get Statistics
    try {
      await dio.get('/timeentries/statistics');
      results.add(TestResult.success('Get Statistics', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Get Statistics', e.toString()));
    }

    return results;
  }

  /// Testet alle Admin-Endpoints
  static Future<List<TestResult>> testAdminEndpoints() async {
    _logger.i('Teste Admin-Endpoints...');

    final results = <TestResult>[];

    // Test 1: Get Users
    try {
      await dio.get('/admin/users');
      results.add(TestResult.success('Get Users', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Get Users', e.toString()));
    }

    // Test 2: Create User
    try {
      final testData = {
        'firstName': 'Test',
        'lastName': 'Admin',
        'email': 'test@example.com',
        'role': 'user',
      };

      await dio.post('/admin/users', data: testData);
      results.add(TestResult.success('Create User', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Create User', e.toString()));
    }

    // Test 3: Get Dashboard
    try {
      await dio.get('/admin/dashboard');
      results.add(TestResult.success('Get Dashboard', 'Erreichbar'));
    } catch (e) {
      results.add(TestResult.error('Get Dashboard', e.toString()));
    }

    return results;
  }

  /// Führt alle API-Tests aus
  static Future<ApiTestReport> runAllTests() async {
    _logger.i('🧪 Starte vollständige API-Tests...');

    final report = ApiTestReport();

    // Basis-Konnektivität
    report.connectionTest = await testConnection();

    // Authentication-Tests
    report.authTests = await testAuthEndpoints();

    // TimeEntry-Tests
    report.timeEntryTests = await testTimeEntryEndpoints();

    // Admin-Tests
    report.adminTests = await testAdminEndpoints();

    _logger.i('✅ API-Tests abgeschlossen');
    _printTestReport(report);

    return report;
  }

  /// Druckt einen formatierten Test-Report
  static void _printTestReport(ApiTestReport report) {
    _logger.i('\n${'=' * 50}');
    _logger.i('📊 API-TEST-REPORT');
    _logger.i('=' * 50);

    // Connection Test
    _logger.i('\n🔗 Verbindungstest:');
    _printTestResult(report.connectionTest);

    // Auth Tests
    _logger.i('\n🔐 Authentication-Tests:');
    for (final test in report.authTests) {
      _printTestResult(test);
    }

    // TimeEntry Tests
    _logger.i('\n⏰ TimeEntry-Tests:');
    for (final test in report.timeEntryTests) {
      _printTestResult(test);
    }

    // Admin Tests
    _logger.i('\n👑 Admin-Tests:');
    for (final test in report.adminTests) {
      _printTestResult(test);
    }

    // Summary
    final totalTests =
        1 +
        report.authTests.length +
        report.timeEntryTests.length +
        report.adminTests.length;
    final successfulTests = [
      report.connectionTest,
      ...report.authTests,
      ...report.timeEntryTests,
      ...report.adminTests,
    ].where((test) => test.isSuccess).length;

    _logger.i('\n📈 Zusammenfassung:');
    _logger.i('   Erfolgreich: $successfulTests/$totalTests Tests');
    _logger.i(
      '   Erfolgsrate: ${(successfulTests / totalTests * 100).toStringAsFixed(1)}%',
    );
    _logger.i('=' * 50);
  }

  static void _printTestResult(TestResult result) {
    final icon = result.isSuccess
        ? '✅'
        : result.isWarning
        ? '⚠️'
        : '❌';
    _logger.i('   $icon ${result.testName}: ${result.message}');
    if (result.details != null && !result.isSuccess) {
      _logger.d('      Details: ${result.details}');
    }
  }
}

/// Ergebnis eines einzelnen API-Tests
class TestResult {
  final String testName;
  final String message;
  final dynamic details;
  final TestStatus status;

  TestResult._(this.testName, this.message, this.details, this.status);

  factory TestResult.success(String testName, dynamic details) {
    return TestResult._(testName, 'Erfolgreich', details, TestStatus.success);
  }

  factory TestResult.warning(String testName, dynamic details) {
    return TestResult._(testName, 'Warnung', details, TestStatus.warning);
  }

  factory TestResult.error(String testName, String error) {
    return TestResult._(testName, 'Fehlgeschlagen', error, TestStatus.error);
  }

  bool get isSuccess => status == TestStatus.success;
  bool get isWarning => status == TestStatus.warning;
  bool get isError => status == TestStatus.error;
}

enum TestStatus { success, warning, error }

/// Vollständiger API-Test-Report
class ApiTestReport {
  late TestResult connectionTest;
  List<TestResult> authTests = [];
  List<TestResult> timeEntryTests = [];
  List<TestResult> adminTests = [];

  /// Gibt die Gesamtanzahl der Tests zurück
  int get totalTests =>
      1 + authTests.length + timeEntryTests.length + adminTests.length;

  /// Gibt die Anzahl erfolgreicher Tests zurück
  int get successfulTests {
    final allTests = [
      connectionTest,
      ...authTests,
      ...timeEntryTests,
      ...adminTests,
    ];
    return allTests.where((test) => test.isSuccess).length;
  }

  /// Gibt die Erfolgsrate in Prozent zurück
  double get successRate => (successfulTests / totalTests) * 100;

  /// Prüft ob alle Tests erfolgreich waren
  bool get allTestsPassed => successfulTests == totalTests;
}
