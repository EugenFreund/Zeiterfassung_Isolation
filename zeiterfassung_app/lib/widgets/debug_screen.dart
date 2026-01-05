import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/environment_config.dart';
import '../utils/api_tester.dart';
import '../utils/error_handler.dart';

/// Debug-Screen für lokales API-Testing
///
/// Nur in Development-Umgebung verfügbar
class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  ApiTestReport? _lastReport;
  bool _isRunningTests = false;
  String _logOutput = '';

  @override
  void initState() {
    super.initState();
    ApiTester.initialize();
  }

  @override
  Widget build(BuildContext context) {
    // Nur in Development-Umgebung anzeigen
    if (!EnvironmentConfig.current.isDevelopment) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Debug-Screen nur in Development-Umgebung verfügbar',
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('API Debug & Testing'),
        backgroundColor: Colors.orange[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _clearLogs,
            icon: const Icon(Icons.clear_all),
            tooltip: 'Logs löschen',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildEnvironmentInfo(),
            const SizedBox(height: 24),
            _buildTestControls(),
            const SizedBox(height: 24),
            if (_lastReport != null) _buildTestResults(),
            const SizedBox(height: 24),
            _buildApiEndpoints(),
            const SizedBox(height: 24),
            _buildLogOutput(),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvironmentInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info, color: Colors.blue[700]),
                const SizedBox(width: 8),
                const Text(
                  'Umgebungsinformationen',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Umgebung', EnvironmentConfig.current.name),
            _buildInfoRow('API-URL', EnvironmentConfig.fullApiUrl),
            _buildInfoRow(
              'Timeout',
              '${EnvironmentConfig.requestTimeout.inSeconds}s',
            ),
            _buildInfoRow(
              'SSL-Validierung',
              EnvironmentConfig.validateSslCertificates
                  ? 'Aktiviert'
                  : 'Deaktiviert',
            ),
            _buildInfoRow(
              'Debug-Modus',
              EnvironmentConfig.isDebugMode ? 'Aktiviert' : 'Deaktiviert',
            ),
            _buildInfoRow('Log-Level', EnvironmentConfig.logLevel.name),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestControls() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.play_arrow, color: Colors.green[700]),
                const SizedBox(width: 8),
                const Text(
                  'API-Tests',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton.icon(
                  onPressed: _isRunningTests ? null : _testConnection,
                  icon: const Icon(Icons.wifi),
                  label: const Text('Verbindung testen'),
                ),
                ElevatedButton.icon(
                  onPressed: _isRunningTests ? null : _testAuthEndpoints,
                  icon: const Icon(Icons.security),
                  label: const Text('Auth-Endpoints'),
                ),
                ElevatedButton.icon(
                  onPressed: _isRunningTests ? null : _testTimeEntryEndpoints,
                  icon: const Icon(Icons.access_time),
                  label: const Text('TimeEntry-Endpoints'),
                ),
                ElevatedButton.icon(
                  onPressed: _isRunningTests ? null : _testAdminEndpoints,
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text('Admin-Endpoints'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isRunningTests ? null : _runAllTests,
                icon: _isRunningTests
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_circle),
                label: Text(
                  _isRunningTests ? 'Tests laufen...' : 'Alle Tests ausführen',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestResults() {
    final report = _lastReport!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  report.allTestsPassed ? Icons.check_circle : Icons.error,
                  color: report.allTestsPassed
                      ? Colors.green[700]
                      : Colors.red[700],
                ),
                const SizedBox(width: 8),
                const Text(
                  'Test-Ergebnisse',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Chip(
                  label: Text('${report.successfulTests}/${report.totalTests}'),
                  backgroundColor: report.allTestsPassed
                      ? Colors.green[100]
                      : Colors.red[100],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Verbindungstest
            _buildTestResultTile('Verbindung', report.connectionTest),

            // Auth-Tests
            if (report.authTests.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Authentication:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              ...report.authTests.map(
                (test) => _buildTestResultTile(test.testName, test),
              ),
            ],

            // TimeEntry-Tests
            if (report.timeEntryTests.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'TimeEntry:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              ...report.timeEntryTests.map(
                (test) => _buildTestResultTile(test.testName, test),
              ),
            ],

            // Admin-Tests
            if (report.adminTests.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Admin:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              ...report.adminTests.map(
                (test) => _buildTestResultTile(test.testName, test),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTestResultTile(String name, TestResult result) {
    IconData icon;
    Color color;

    if (result.isSuccess) {
      icon = Icons.check_circle;
      color = Colors.green;
    } else if (result.isWarning) {
      icon = Icons.warning;
      color = Colors.orange;
    } else {
      icon = Icons.error;
      color = Colors.red;
    }

    return ListTile(
      dense: true,
      leading: Icon(icon, color: color, size: 20),
      title: Text(name),
      subtitle: Text(result.message),
      trailing: result.details != null
          ? IconButton(
              icon: const Icon(Icons.info_outline, size: 16),
              onPressed: () => _showTestDetails(name, result),
            )
          : null,
    );
  }

  Widget _buildApiEndpoints() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.api, color: Colors.purple[700]),
                const SizedBox(width: 8),
                const Text(
                  'API-Endpoints',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildEndpointGroup('Authentication', [
              'POST /auth/verify',
              'POST /auth/login',
              'POST /auth/set-password',
              'POST /auth/logout',
            ]),
            _buildEndpointGroup('TimeEntry', [
              'GET /timeentries',
              'POST /timeentries',
              'GET /timeentries/last',
              'GET /timeentries/statistics',
            ]),
            _buildEndpointGroup('Admin', [
              'GET /admin/users',
              'POST /admin/users',
              'PUT /admin/users/{id}',
              'DELETE /admin/users/{id}',
              'POST /admin/users/{id}/reset-password',
              'GET /admin/dashboard',
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildEndpointGroup(String title, List<String> endpoints) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        ...endpoints.map(
          (endpoint) => Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    endpoint,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 16),
                  onPressed: () => _copyToClipboard(
                    '${EnvironmentConfig.fullApiUrl}${endpoint.split(' ')[1]}',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildLogOutput() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.terminal, color: Colors.grey[700]),
                const SizedBox(width: 8),
                const Text(
                  'Log-Output',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _copyLogsToClipboard,
                  icon: const Icon(Icons.copy),
                  label: const Text('Kopieren'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              height: 200,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  _logOutput.isEmpty ? 'Keine Logs verfügbar...' : _logOutput,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Event Handlers
  Future<void> _testConnection() async {
    setState(() => _isRunningTests = true);
    try {
      final result = await ApiTester.testConnection();
      _addLog('Verbindungstest: ${result.message}');
    } catch (e) {
      _addLog('Verbindungstest fehlgeschlagen: $e');
    } finally {
      setState(() => _isRunningTests = false);
    }
  }

  Future<void> _testAuthEndpoints() async {
    setState(() => _isRunningTests = true);
    try {
      final results = await ApiTester.testAuthEndpoints();
      for (final result in results) {
        _addLog('${result.testName}: ${result.message}');
      }
    } catch (e) {
      _addLog('Auth-Tests fehlgeschlagen: $e');
    } finally {
      setState(() => _isRunningTests = false);
    }
  }

  Future<void> _testTimeEntryEndpoints() async {
    setState(() => _isRunningTests = true);
    try {
      final results = await ApiTester.testTimeEntryEndpoints();
      for (final result in results) {
        _addLog('${result.testName}: ${result.message}');
      }
    } catch (e) {
      _addLog('TimeEntry-Tests fehlgeschlagen: $e');
    } finally {
      setState(() => _isRunningTests = false);
    }
  }

  Future<void> _testAdminEndpoints() async {
    setState(() => _isRunningTests = true);
    try {
      final results = await ApiTester.testAdminEndpoints();
      for (final result in results) {
        _addLog('${result.testName}: ${result.message}');
      }
    } catch (e) {
      _addLog('Admin-Tests fehlgeschlagen: $e');
    } finally {
      setState(() => _isRunningTests = false);
    }
  }

  Future<void> _runAllTests() async {
    setState(() => _isRunningTests = true);
    _addLog('Starte vollständige API-Tests...');

    final report = ApiTestReport();

    try {
      // 1. Connection Test
      _addLog('Starte Verbindungstest...');
      report.connectionTest = await ApiTester.testConnection();
      _addLog('Verbindung: ${report.connectionTest.message}');

      // 2. Auth Tests
      _addLog('Starte Auth-Tests...');
      report.authTests = await ApiTester.testAuthEndpoints();
      for (final result in report.authTests) {
        _addLog('${result.testName}: ${result.message}');
      }

      // 3. TimeEntry Tests
      _addLog('Starte TimeEntry-Tests...');
      report.timeEntryTests = await ApiTester.testTimeEntryEndpoints();
      for (final result in report.timeEntryTests) {
        _addLog('${result.testName}: ${result.message}');
      }

      // 4. Admin Tests
      _addLog('Starte Admin-Tests...');
      report.adminTests = await ApiTester.testAdminEndpoints();
      for (final result in report.adminTests) {
        _addLog('${result.testName}: ${result.message}');
      }

      setState(() => _lastReport = report);
      _addLog(
        'Tests abgeschlossen: ${report.successfulTests}/${report.totalTests} erfolgreich',
      );
    } catch (e) {
      _addLog('Kritischer Fehler beim Ausführen der Tests: $e');
      if (mounted) {
        ErrorHandler.showErrorSnackBar(context, e);
      }
    } finally {
      setState(() => _isRunningTests = false);
    }
  }

  void _showTestDetails(String testName, TestResult result) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(testName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Status: ${result.message}'),
              if (result.details != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'Details:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  result.details.toString(),
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Schließen'),
          ),
        ],
      ),
    );
  }

  void _addLog(String message) {
    final timestamp = DateTime.now().toString().substring(11, 19);
    setState(() {
      _logOutput += '[$timestamp] $message\n';
    });
  }

  void _clearLogs() {
    setState(() {
      _logOutput = '';
      _lastReport = null;
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('In Zwischenablage kopiert'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _copyLogsToClipboard() {
    if (_logOutput.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: _logOutput));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Logs in Zwischenablage kopiert'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }
}
