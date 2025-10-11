import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_state_notifier.dart';
import '../models/time_entry_response.dart';
import '../models/auth_exception.dart';
import '../services/time_entries_service.dart';
import '../services/network_service.dart';
import '../config/secrets.dart';
import 'package:url_launcher/url_launcher.dart';

/// Zeitübersicht-Bildschirm
///
/// Zeigt eine Tabelle mit den gebuchten Zeiten des Benutzers
class TimeOverviewScreen extends StatefulWidget {
  const TimeOverviewScreen({super.key});

  @override
  State<TimeOverviewScreen> createState() => _TimeOverviewScreenState();
}

class _TimeOverviewScreenState extends State<TimeOverviewScreen>
    with AutomaticKeepAliveClientMixin {
  late TimeEntriesService _timeEntriesService;
  List<TimeEntryData> _timeEntries = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _selectedPeriod = 'recent'; // recent, today, week, month

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initializeService();
    _loadTimeEntries();
  }

  void _initializeService() {
    final networkService = NetworkService(
      zeiterfassungkUrl: Secrets.zeiterfassungkUrl,
      apiKey: Secrets.apiKey,
      verifyUserUrl: Secrets.verifyUserUrl,
      setPasswordUrl: Secrets.setPasswordUrl,
      userCheckUrl: Secrets.userCheckUrl,
      userLoginUrl: Secrets.userLoginUrl,
      getTimeEntriesUrl: Secrets.getTimeEntriesUrl,
    );
    _timeEntriesService = TimeEntriesService(networkService: networkService);
  }

  Future<void> _loadTimeEntries() async {
    final authNotifier = context.read<AuthStateNotifier>();
    final profile = authNotifier.state.profile;

    if (profile == null) {
      setState(() {
        _errorMessage = 'Kein Benutzerprofil verfügbar';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      TimeEntryResponse response;

      switch (_selectedPeriod) {
        case 'today':
          response = await _timeEntriesService.getTodayTimeEntries(
            profile.mitarbeiterId,
          );
          break;
        case 'week':
          response = await _timeEntriesService.getWeekTimeEntries(
            profile.mitarbeiterId,
          );
          break;
        case 'recent':
        default:
          response = await _timeEntriesService.getRecentTimeEntries(
            profile.mitarbeiterId,
          );
          break;
      }

      if (response.success) {
        setState(() {
          _timeEntries = response.entries;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage =
              response.errorMessage ?? 'Fehler beim Laden der Zeiteinträge';
          _isLoading = false;
        });
      }
    } on AuthException catch (e) {
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Ein unerwarteter Fehler ist aufgetreten';
        _isLoading = false;
      });
    }
  }

  Future<void> _openGpsLocation(String? gpsLink) async {
    if (gpsLink == null || gpsLink.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keine GPS-Daten verfügbar')),
      );
      return;
    }

    try {
      final uri = Uri.parse(gpsLink);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $gpsLink';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fehler beim Öffnen der GPS-Position: $e')),
        );
      }
    }
  }

  String _getPeriodTitle() {
    switch (_selectedPeriod) {
      case 'today':
        return 'Heute';
      case 'week':
        return 'Diese Woche';
      case 'recent':
      default:
        return 'Letzte Einträge';
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_getPeriodTitle()),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedPeriod = value;
              });
              _loadTimeEntries();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'recent',
                child: Text('Letzte Einträge'),
              ),
              const PopupMenuItem(value: 'today', child: Text('Heute')),
              const PopupMenuItem(value: 'week', child: Text('Diese Woche')),
            ],
            icon: const Icon(Icons.filter_list),
          ),
          IconButton(
            onPressed: _loadTimeEntries,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Lade Zeiteinträge...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red[700], fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadTimeEntries,
              child: const Text('Erneut versuchen'),
            ),
          ],
        ),
      );
    }

    if (_timeEntries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.access_time, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Keine Zeiteinträge gefunden',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Für den gewählten Zeitraum wurden keine Einträge gefunden.',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadTimeEntries,
              child: const Text('Aktualisieren'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTimeEntries,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _timeEntries.length,
        itemBuilder: (context, index) {
          final entry = _timeEntries[index];
          return _buildTimeEntryCard(entry);
        },
      ),
    );
  }

  Widget _buildTimeEntryCard(TimeEntryData entry) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getActionColor(entry.aktion),
          child: Text(entry.actionIcon, style: const TextStyle(fontSize: 16)),
        ),
        title: Text(
          entry.actionDescription,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text('${entry.datum} um ${entry.uhrzeit}'),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Erfasst: ${entry.erfasstAmFormatted}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        trailing: entry.gpsLink != null && entry.gpsLink!.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.location_on),
                onPressed: () => _openGpsLocation(entry.gpsLink),
                tooltip: 'GPS-Position anzeigen',
              )
            : null,
        isThreeLine: true,
      ),
    );
  }

  Color _getActionColor(String aktion) {
    switch (aktion.toLowerCase()) {
      case 'arbeitsbeginn':
      case 'kommen':
        return Colors.green[100]!;
      case 'arbeitsende':
      case 'gehen':
        return Colors.red[100]!;
      case 'pausenbeginn':
      case 'pausestart':
        return Colors.orange[100]!;
      case 'pausenende':
        return Colors.blue[100]!;
      default:
        return Colors.grey[100]!;
    }
  }
}
